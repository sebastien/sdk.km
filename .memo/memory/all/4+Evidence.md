---
"type" = "signal"
"key" = "terraform-workspaces"
"topic" = "terraform"
"source" = "src/km/sdk/tf.kmk"
---
Clear TF_WORKSPACE after CMD/mise wrappers so explicit workspace selection wins; do not retry init/login or auto-approve. tf-reinit uses -reconfigure; refresh uses apply -refresh-only. Ordered tracked backend files precede raw config. Source: src/km/sdk/tf.kmk