"""Module: metadata — validate and stage release-owned version metadata."""

from __future__ import annotations

import json
import os
from pathlib import Path
import re
import stat
import sys
import tempfile

# -----------------------------------------------------------------------------
#
# OPERATIONS
#
# -----------------------------------------------------------------------------

def checkPath(path: Path) -> os.stat_result | None:
	"""Allow only absent or singly-linked regular files, with real parents."""
	for parent in reversed(path.absolute().parents):
		if not stat.S_ISDIR(parent.lstat().st_mode):
			raise ValueError(f"metadata parent must be a directory without symlinks: {parent}")
	try:
		info = path.lstat()
	except FileNotFoundError:
		return None
	if not stat.S_ISREG(info.st_mode) or info.st_nlink != 1:
		raise ValueError(f"metadata must be a singly-linked regular file without symlinks: {path}")
	return info


def readPackage(path: Path, expected: os.stat_result) -> dict:
	"""Read only the validated regular package file, never a substituted link."""
	fd = os.open(path, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK)
	with os.fdopen(fd, encoding="utf-8") as source:
		info = os.fstat(source.fileno())
		if not stat.S_ISREG(info.st_mode) or info.st_nlink != 1 or (info.st_dev, info.st_ino) != (expected.st_dev, expected.st_ino):
			raise ValueError("package.json changed during validation")
		package = json.load(source)
	if not isinstance(package, dict):
		raise ValueError("package.json must contain a JSON object")
	return package


def syncMetadata(version: str, paths: list[Path], infos: list[os.stat_result | None], package: dict | None) -> None:
	"""Stage every write before publishing; replacements are atomic per file only."""
	contents = [(paths[0], infos[0], version + "\n")]
	if package is not None:
		package["version"] = version
		contents.append((paths[1], infos[1], json.dumps(package, ensure_ascii=False, allow_nan=False, indent=2) + "\n"))
	staged = []
	try:
		for path, info, content in contents:
			fd, name = tempfile.mkstemp(prefix=f".{path.name}.", dir=path.parent)
			staged.append((path, Path(name)))
			with os.fdopen(fd, "w", encoding="utf-8", newline="\n") as target:
				target.write(content)
				target.flush()
				os.fchmod(target.fileno(), stat.S_IMODE(info.st_mode) if info else 0o644)
				os.fsync(target.fileno())
		# Recheck both destinations after staging and before publishing either.
		for path in paths:
			checkPath(path)
		for path, temporary in staged:
			checkPath(path)
			os.replace(temporary, path)
	finally:
		for _, temporary in staged:
			temporary.unlink(missing_ok=True)


# -----------------------------------------------------------------------------
#
# API
#
# -----------------------------------------------------------------------------

def main(arguments: list[str]) -> None:
	"""Run read-only `check` or `sync MAJOR.MINOR.PATCH` in the project root."""
	if arguments != ["check"] and not (len(arguments) == 2 and arguments[0] == "sync" and re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", arguments[1])):
		raise ValueError("usage: metadata.py check | sync MAJOR.MINOR.PATCH")
	paths = [Path("VERSION"), Path("package.json")]
	infos = [checkPath(path) for path in paths]
	package = readPackage(paths[1], infos[1]) if infos[1] else None
	if arguments[0] == "sync":
		syncMetadata(arguments[1], paths, infos, package)


if __name__ == "__main__":
	try:
		main(sys.argv[1:])
	except (OSError, ValueError) as error:
		print(f"release metadata: {error}", file=sys.stderr)
		sys.exit(1)

# EOF
