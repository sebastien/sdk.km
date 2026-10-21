---
"type" = "signal"
"key" = "aws-completer-artifact"
"topic" = "aws-installer"
"source" = "VALIDATION.md"
---
PT-06: src/km/sdk/aws.kmk groups PATH_RUN/bin/aws and PATH_RUN/bin/aws_completer as the AWS CLI artifact; missing only the completer now triggers reinstall. Fake installer only; full Linux native C Kame 0.3.3 acceptance passed 2026-10-26. Source: VALIDATION.md.