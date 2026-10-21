---
"type" = "signal"
"key" = "font-anonymize"
"topic" = "font-anonymize"
"source" = "bin/sdk-font-anonymize"
---
sdk-font-anonymize is standalone Python 3.10+ with no SDK runtime deps. Legacy basename/family hashes remain deterministic (10 SHA512 rounds, then SHA1 prefixed F); not content hashes or metadata privacy. Copies opaque font bytes; WOFF2 discovery is nonrecursive.