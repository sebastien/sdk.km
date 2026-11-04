#!/usr/bin/env python3
"""Stage membership check for js-bundle!. Names are NUL-delimited."""

import os
import sys


def names(path: str) -> list[str]:
    return [item.decode() for item in open(path, "rb").read().split(b"\0") if item]


def main() -> int:
    mode = sys.argv[1]
    if mode == "append":
        with open(sys.argv[2], "ab") as handle:
            handle.write(sys.argv[3].encode() + b"\0")
        return 0
    if mode == "first":
        sys.stdout.buffer.write(names(sys.argv[2])[0].encode())
        return 0
    if mode == "duplicates":
        listed = names(sys.argv[2])
        if len(listed) != len(set(listed)):
            sys.stderr.write("SDK bundle: duplicate output paths\n")
            return 1
        return 0
    if mode != "compare":
        sys.stderr.write("SDK bundle: invalid check\n")
        return 1
    stage = sys.argv[2]
    listed = names(sys.argv[3])
    root = os.path.join(stage, "")
    found = []
    for dirpath, dirnames, filenames in os.walk(stage):
        for name in filenames:
            found.append(os.path.join(dirpath, name)[len(root):])
        for name in dirnames:
            path = os.path.join(dirpath, name)
            if os.path.islink(path):
                found.append(path[len(root):])
    unsafe = [
        path for path in found
        if os.path.islink(os.path.join(stage, path)) or not os.path.isfile(os.path.join(stage, path))
    ]
    if unsafe:
        sys.stderr.write("SDK bundle: emitted links or nonregular files are not publishable\n")
        return 1
    if sorted(found) != sorted(listed):
        sys.stderr.write("SDK bundle: emitted files must exactly match the declared output group\nDeclared:\n")
        sys.stderr.write("".join(f"  {name}\n" for name in listed))
        sys.stderr.write("Emitted:\n")
        sys.stderr.write("".join(f"  {name}\n" for name in sorted(found)))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
