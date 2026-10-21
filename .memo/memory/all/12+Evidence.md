---
"type" = "signal"
"key" = "sdk-diagnostics-shell"
"topic" = "sdk-diagnostics"
"source" = "src/sh/project-shell.py"
---
Default shell uses POSIX Python tty attach/normal-exit foreground restore; requires controlling tty. Isolated PTY Bash startup/exit tested with fixture HOME; detached noTTY fails usefully. PROJECT_SHELL overrides work and CMD/mise wrappers run without preparation.