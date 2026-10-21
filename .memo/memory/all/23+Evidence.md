---
"type" = "signal"
"key" = "www-debug-bundle"
"topic" = "www-debug-bundle"
"source" = "src/km/sdk/www.kmk"
---
WWW_BUNDLE_DEBUG=:true builds index.debug.html and adds debug JS/CSS/maps to DIST_ALL. Off preserves authored page/stale bundles. Cloudflare checks debug root closure pre-deploy. Focused fake-tool acceptance passed; full suite running.