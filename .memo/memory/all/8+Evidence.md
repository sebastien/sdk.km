---
"type" = "signal"
"key" = "aws-installer"
"topic" = "aws-installer"
"source" = "src/sh/install-aws.sh, src/km/sdk/aws.kmk, docs/ref-integrations.md"
---
Linux x86_64/aarch64 install, symlink/version checks, repeat reuse, and explicit aws-update via vendor --update are verified; external CLI is user-managed and update refuses it.