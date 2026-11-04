#!/bin/sh
# Entry point for the acceptance oracle. Recipes call std-require-dist-files!.
exec kame do run --lang kash "$(dirname -- "$0")/process.kash" -c '(std-check-dist-members! args.0 (slice 1 args))' -- "$@"
