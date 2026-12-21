"""Module: log — Stream one CLI invocation to a private append-only operation log."""

from __future__ import annotations

import os
from pathlib import Path
import signal
import stat
import subprocess
import sys


# -----------------------------------------------------------------------------
# API
# -----------------------------------------------------------------------------

def _interrupt(signum: int, frame: object) -> None:
	"""Translate SIGTERM into KeyboardInterrupt for child teardown."""
	raise KeyboardInterrupt

def main() -> int:
	"""Run one logged command, streaming combined output to stdout and the log."""
	path = Path(sys.argv[1])
	phase = sys.argv[2]
	command = sys.argv[3:]
	if not path.is_absolute() or not path.is_relative_to(Path.cwd()) or ".." in path.parts:
		raise ValueError("log must stay inside the project")
	if path.name != ".sdk-operations.log" or phase not in {"init", "select", "operation", "export"} or not command:
		raise ValueError("invalid operation log arguments")
	if any(parent.is_symlink() for parent in path.parents):
		raise ValueError("log parents must not contain symlinks")
	fd = os.open(path, os.O_WRONLY | os.O_APPEND | os.O_CREAT | os.O_NOFOLLOW | os.O_NONBLOCK, 0o600)
	with os.fdopen(fd, "ab") as log:
		info = os.fstat(log.fileno())
		if not stat.S_ISREG(info.st_mode) or info.st_nlink != 1:
			raise ValueError("log must be a singly linked regular file")
		os.fchmod(log.fileno(), 0o600)
		# Deliberately omit argv and environment; vendor output itself is not redacted.
		# ponytail: no rotation; the consumer manages log retention and size limits.
		log.write(f"\n[sdk-terraform {phase}]\n".encode())
		log.flush()
		with subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, bufsize=0) as process:
			try:
				while chunk := process.stdout.read(65536):
					log.write(chunk)
					log.flush()
					sys.stdout.buffer.write(chunk)
					sys.stdout.buffer.flush()
				status = process.wait()
			except BaseException:
				process.kill()
				raise
		status = status if status >= 0 else 128 - status
		log.write(f"\n[sdk-terraform {phase} status={status}]\n".encode())
		log.flush()
	return status


if __name__ == "__main__":
	# SIGTERM must reach the child teardown below, not leak an orphan producer.
	signal.signal(signal.SIGTERM, _interrupt)
	try:
		sys.exit(main())
	except (OSError, ValueError):
		print("SDK Terraform: operation logging failed", file=sys.stderr)
		sys.exit(1)
	except KeyboardInterrupt:
		# An interrupted operation has no known status; never record a success.
		print("SDK Terraform: operation logging interrupted", file=sys.stderr)
		sys.exit(130)

# EOF
