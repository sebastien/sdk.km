---
"type" = "signal"
"key" = "terraform-import"
"topic" = "terraform"
"source" = "src/sh/tf-run.sh"
---
Rich import uses typed TF_IMPORT because native C named whitespace args fail. Bash startup uses authored helper because inline Bash gets misparsed by Kash. Source: src/km/sdk/tf.kmk; src/sh/tf-run.sh