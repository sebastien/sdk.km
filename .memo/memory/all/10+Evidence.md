---
"type" = "signal"
"key" = "aws-installer"
"topic" = "aws-installer"
"source" = "src/sh/install-aws.sh, src/km/sdk/aws.kmk, docs/ref-integrations.md; /tmp/opencode/sdk-aws-install-acceptance.log"
---
Update mutates vendor tree without transactional rollback; no pinning/signature verification, managed macOS, or proven vendor interoperability. No real install/auth or credential access.