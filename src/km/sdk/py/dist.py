"""Module: dist — Record Python copies and explicitly prune unchanged stale files."""

from __future__ import annotations

from contextlib import contextmanager, nullcontext
import fcntl
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import stat
import sys
from uuid import uuid4

FORMAT = "sdk.km Python copies v1"
READ_FLAGS = os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK
PROJECT = Path.cwd()


# -----------------------------------------------------------------------------
# OPERATIONS
# -----------------------------------------------------------------------------

def localPath(value: str) -> Path:
	"""Validate a lexical project-local path without following links."""
	if ".." in Path(value).parts:
		raise ValueError("parent traversal is not allowed")
	path = Path(os.path.abspath(value))
	if not path.is_relative_to(PROJECT) or path == PROJECT:
		raise ValueError("paths must stay inside the project")
	if path.relative_to(PROJECT).parts[0] in {".git", ".jj", ".kame"}:
		raise ValueError("VCS and engine state are protected")
	return path


@contextmanager
def directory(path: Path, create: bool = False, mode: int = 0o755):
	"""Anchor traversal to project directories, rejecting every directory link."""
	fd = os.open(PROJECT, os.O_RDONLY | os.O_DIRECTORY)
	try:
		for part in path.relative_to(PROJECT).parts:
			if create:
				try:
					os.mkdir(part, mode, dir_fd=fd)
				except FileExistsError:
					pass
			nextFd = os.open(part, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW, dir_fd=fd)
			os.close(fd)
			fd = nextFd
		yield fd
	finally:
		os.close(fd)


def signature(parentFd: int, name: str) -> dict:
	"""Fingerprint a regular file's identity, bytes, mode and modification time."""
	with os.fdopen(os.open(name, READ_FLAGS, dir_fd=parentFd), "rb") as stream:
		before = os.fstat(stream.fileno())
		if not stat.S_ISREG(before.st_mode):
			raise ValueError("preserving a nonregular output")
		digest = hashlib.file_digest(stream, "sha256").hexdigest()
		after = os.fstat(stream.fileno())
		if (before.st_size, before.st_mtime_ns, before.st_ctime_ns) != (after.st_size, after.st_mtime_ns, after.st_ctime_ns):
			raise ValueError("file changed while being inspected")
		return dict(device=after.st_dev, inode=after.st_ino, mode=stat.S_IMODE(after.st_mode),
			size=after.st_size, mtime=after.st_mtime_ns, sha256=digest)


def recordName(output: Path) -> str:
	"""Keep arbitrary output filenames out of receipt filenames."""
	return hashlib.sha256(os.fsencode(output)).hexdigest() + ".json"


def readRecord(stateFd: int, name: str) -> dict:
	"""Validate receipt structure and project/path identity before using it."""
	with os.fdopen(os.open(name, READ_FLAGS, dir_fd=stateFd), encoding="utf-8") as stream:
		metadata = os.fstat(stream.fileno())
		if not stat.S_ISREG(metadata.st_mode) or metadata.st_uid != os.geteuid() or metadata.st_mode & 0o022:
			raise ValueError("ownership records must be regular, user-owned and not writable by others")
		record = json.load(stream)
	if not isinstance(record, dict) or set(record) != {"format", "project", "root", "output", "signature"}:
		raise ValueError("invalid Python ownership record")
	if record["format"] != FORMAT or record["project"] != str(PROJECT):
		raise ValueError("ownership record belongs to another format/project; review it manually")
	root, output = localPath(record["root"]), localPath(record["output"])
	if root.parts[-2:] != ("lib", "py") or not output.is_relative_to(root) or output == root or recordName(output) != name:
		raise ValueError("invalid Python ownership destination")
	proof = record["signature"]
	if not isinstance(proof, dict) or set(proof) != {"device", "inode", "mode", "size", "mtime", "sha256"}:
		raise ValueError("invalid Python ownership signature")
	if any(type(proof[key]) is not int for key in proof if key != "sha256") or not isinstance(proof["sha256"], str) or not re.fullmatch(r"[0-9a-f]{64}", proof["sha256"]):
		raise ValueError("invalid Python ownership signature values")
	return record


def writeRecord(stateFd: int, name: str, record: dict) -> None:
	"""Publish a complete receipt without replacing it with partial JSON."""
	temporary = ".record-" + uuid4().hex
	try:
		fd = os.open(temporary, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600, dir_fd=stateFd)
		with os.fdopen(fd, "w", encoding="utf-8") as stream:
			json.dump(record, stream, sort_keys=True)
			stream.write("\n")
		os.replace(temporary, name, src_dir_fd=stateFd, dst_dir_fd=stateFd)
	finally:
		try:
			os.unlink(temporary, dir_fd=stateFd)
		except FileNotFoundError:
			pass


@contextmanager
def movedAside(parentFd: int, output: Path, expected: dict):
	"""Keep replaced/edited files safe while checking the actual renamed inode."""
	name = ".py-copy-" + uuid4().hex
	os.mkdir(name, 0o700, dir_fd=parentFd)
	fd = os.open(name, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW, dir_fd=parentFd)
	try:
		os.rename(output.name, "file", src_dir_fd=parentFd, dst_dir_fd=fd)
		if signature(fd, "file") != expected:
			raise ValueError(f"preserving changed output: {output}")
		yield
		if signature(fd, "file") != expected:
			raise ValueError(f"preserving concurrently edited output: {output}")
		os.unlink("file", dir_fd=fd)
	finally:
		try:
			# A hard link restores without overwriting a concurrent replacement.
			os.link("file", output.name, src_dir_fd=fd, dst_dir_fd=parentFd, follow_symlinks=False)
			os.unlink("file", dir_fd=fd)
		except FileNotFoundError:
			pass
		except OSError:
			print(f"SDK Python copy preserved for review: {output.parent / name / 'file'}", file=sys.stderr)
		os.close(fd)
		try:
			os.rmdir(name, dir_fd=parentFd)
		except OSError:
			pass  # Never recursively delete a quarantine containing user changes.


def copyFile(stateFd: int, root: Path, source: str, output: Path) -> None:
	"""Copy a regular source without adopting unmanaged or modified destinations."""
	name = recordName(output)
	try:
		record = readRecord(stateFd, name)
		if record["root"] != str(root) or record["output"] != str(output):
			raise ValueError("conflicting ownership record")
	except FileNotFoundError:
		record = None
	with directory(output.parent, create=True) as parentFd:
		try:
			current = signature(parentFd, output.name)
		except FileNotFoundError:
			current = None
		if current is not None and (record is None or current != record["signature"]):
			raise ValueError(f"preserving unmanaged or modified output: {output}")
		temporary = ".py-copy-" + uuid4().hex
		try:
			fd = os.open(temporary, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600, dir_fd=parentFd)
			with os.fdopen(fd, "wb") as target, os.fdopen(os.open(source, READ_FLAGS), "rb") as origin:
				before = os.fstat(origin.fileno())
				if not stat.S_ISREG(before.st_mode):
					raise ValueError("Python copy source must be a regular file")
				shutil.copyfileobj(origin, target)
				after = os.fstat(origin.fileno())
				if (before.st_size, before.st_mtime_ns, before.st_ctime_ns) != (after.st_size, after.st_mtime_ns, after.st_ctime_ns):
					raise ValueError("Python copy source changed during copying")
				os.fchmod(target.fileno(), stat.S_IMODE(before.st_mode))
			with movedAside(parentFd, output, current) if current is not None else nullcontext():
				# No-clobber publication also protects newly appeared unmanaged files.
				os.link(temporary, output.name, src_dir_fd=parentFd, dst_dir_fd=parentFd, follow_symlinks=False)
				writeRecord(stateFd, name, dict(format=FORMAT, project=str(PROJECT), root=str(root),
					output=str(output), signature=signature(parentFd, output.name)))
		finally:
			try:
				os.unlink(temporary, dir_fd=parentFd)
			except FileNotFoundError:
				pass


def prune(stateFd: int, root: Path, wanted: set[Path]) -> bool:
	"""Delete unchanged stale copies; return false when any conflict is preserved."""
	# Validate all records before considering any deletion; never adopt unrecorded files.
	records = [(name, readRecord(stateFd, name)) for name in sorted(os.listdir(stateFd)) if name.endswith(".json")]
	clean = True
	for name, record in records:
		output = Path(record["output"])
		if record["root"] != str(root) or output in wanted:
			continue
		try:
			with directory(output.parent) as parentFd:
				if signature(parentFd, output.name) != record["signature"]:
					raise ValueError("preserving a modified or replaced output")
				with movedAside(parentFd, output, record["signature"]):
					pass
		except FileNotFoundError:
			pass
		except (OSError, ValueError) as error:
			print(f"SDK Python prune preserved {output}: {error}", file=sys.stderr)
			clean = False
			continue
		os.unlink(name, dir_fd=stateFd)
	return clean


# -----------------------------------------------------------------------------
# API
# -----------------------------------------------------------------------------

def main() -> int:
	"""Serialize explicit operations against persistent project-local ownership."""
	if sys.version_info < (3, 11):
		raise ValueError("Python distribution requires Python 3.11 or newer")
	action, dist, state, *operands = sys.argv[1:]
	root, stateRoot = localPath(dist) / "lib/py", localPath(state)
	if stateRoot.is_relative_to(root) or root.is_relative_to(stateRoot):
		raise ValueError("ownership state and Python output trees must be disjoint")
	outputs = [localPath(value) for value in (operands[1:] if action == "copy" else operands)]
	if any(not output.is_relative_to(root) or output == root for output in outputs):
		raise ValueError("Python outputs must stay beneath PATH_DIST/lib/py")
	if action not in {"copy", "prune"} or (action == "copy" and len(operands) != 2):
		raise ValueError("expected copy DIST STATE SOURCE OUTPUT, or prune DIST STATE OUTPUT...")
	with directory(stateRoot, create=True, mode=0o700) as stateFd:
		metadata = os.fstat(stateFd)
		if metadata.st_uid != os.geteuid() or metadata.st_mode & 0o022:
			raise ValueError("ownership directory must be user-owned and not writable by others")
		with os.fdopen(os.open(".lock", os.O_RDWR | os.O_CREAT | os.O_NOFOLLOW | os.O_NONBLOCK, 0o600, dir_fd=stateFd), "r+") as lock:
			metadata = os.fstat(lock.fileno())
			if not stat.S_ISREG(metadata.st_mode) or metadata.st_uid != os.geteuid() or metadata.st_mode & 0o022:
				raise ValueError("ownership lock must be regular, user-owned and not writable by others")
			# ponytail: serialize copy/prune operations per ledger; batch only if needed.
			fcntl.flock(lock, fcntl.LOCK_EX)
			if action == "copy":
				copyFile(stateFd, root, operands[0], outputs[0])
				return 0
			return 0 if prune(stateFd, root, set(outputs)) else 1


if __name__ == "__main__":
	try:
		raise SystemExit(main())
	except (OSError, ValueError, TypeError) as error:
		print(f"SDK Python copies: {error}", file=sys.stderr)
		raise SystemExit(1) from None

# EOF
