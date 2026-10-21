---
"type" = "signal"
"key" = "sdk-interface-legacy-map"
"topic" = "sdk-interface"
"source" = "docs/ref-sdk-interface.md"
"dismissed" = true
"dismissal_reason" = "Superseded: mappings are candidate migrations only; consumer review required per PT-05. Do not state formal retirement; use current docs/ref-sdk-interface.md wording."
---
Legacy: PATH_RUN_TASK/PATH_RUN_DEPS map to Kame task/artifact state; PATH_DIST_PACKAGE retired (old docs only); BASE_PATH/BASE_PYTHONPATH use caller env or typed CMD; BASE_LDLIBRARYPATH unused. Read-only comparison. Sources: docs/ref-sdk-interface.md, ../sdk.mk.