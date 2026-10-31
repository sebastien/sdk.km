"""Module: project-shell — Attach Bash to the controlling terminal, then restore it."""

from __future__ import annotations

import os
import signal
import subprocess
import sys


# -----------------------------------------------------------------------------
# API
# -----------------------------------------------------------------------------

def main() -> int:
	try:
		terminal = os.open("/dev/tty", os.O_RDWR)
	except OSError:
		print("SDK shell: a controlling terminal is required; set PROJECT_SHELL for a scripted command", file=sys.stderr)
		return 1
	foreground = os.tcgetpgrp(terminal)
	# The task starts in a background process group. Without foreground transfer,
	# interactive Bash stops on SIGTTIN before it can display a prompt.
	previous = signal.signal(signal.SIGTTOU, signal.SIG_IGN)
	try:
		os.tcsetpgrp(terminal, os.getpgrp())
		status = subprocess.call(["bash", "--noprofile"], stdin=terminal, stdout=terminal, stderr=terminal)
		return status if status >= 0 else 128 - status
	finally:
		os.tcsetpgrp(terminal, foreground)
		os.close(terminal)
		signal.signal(signal.SIGTTOU, previous)


if __name__ == "__main__":
	sys.exit(main())

# EOF
