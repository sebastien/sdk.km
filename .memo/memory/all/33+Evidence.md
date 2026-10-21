---
"type" = "signal"
"key" = "sdk-cloudflare-tools"
"topic" = "sdk-cloudflare"
"source" = "src/km/sdk/tools.kmk,src/km/sdk/cloudflare.kmk,automation/acceptance.sh"
---
Omitted manager uses TOOLS_MANAGER via default sentinel; explicit auto autodetects and concrete manager wins. Pages default follows WWW_DIST_PATH when www selected, else PATH_DIST/www; explicit path wins. Focused fake fixtures passed; full suite status unverified.