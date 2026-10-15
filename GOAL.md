Your goal is to port ../sdk.mk to Kame, expected layout should be

```
README.md                                   # README file
VERSION                                     # VERSION file
Makefile.kmk                                # Kamefile for this project
src/km/sdk.kmk                              # Main include
src/km/sdk/{module}.kmk                     # One file per module
src/km/sdk/{module}/{template}.{ext}.ktmpl  # Module templates
src/km/sdk/{module}/{script}.kash           # Kash scripts (when needed)
```

File structure should be like this, using NaturalDocs commenting style:

```
# Module: modulename
# Module description

include ...

# -----------------------------------------------------------------------------
#
# SYMBOLS
#
# -----------------------------------------------------------------------------

# Symbol: SYMBOL_NAME
# Description
SYMBOL_NAME = ...

# -----------------------------------------------------------------------------
#
# FUNCTIONS
#
# -----------------------------------------------------------------------------

# Function: prefix-function
# Description
(prefix-function ARG) = ...

# -----------------------------------------------------------------------------
#
# RULES
#
# -----------------------------------------------------------------------------

# Target: prefix-target
# Description
prefix-target : ...

# Service: prefix-service
# Description
service prefix-service : ...

# Task: prefix-task
# Description
task prefix-task : ...

# -----------------------------------------------------------------------------
#
# ARTIFACTS
#
# -----------------------------------------------------------------------------

# Artifact: ...
# Description
./path-to/artifact :

# EOF
```

When writing Kame, ensure that:
- You use the Kame skill
- You use good spacing and formatting for readability
- You leverage Kame's features and syntax (like the `|` composition)

For the port:
- Keep high-level feature equivalent, but you can take liberty in the details
- Correct inconsistencies and issues, documenting in PORTING_NOTES.md
- Keep track of your decisions in PORTING_NOTES.md
- If you run into kame bugs, write a KAME_BUGS.md
- If you run into kame surprises, write a KAME_SURPRISES.md
- If you run into kame shortcomings, write a KAME_TODO.md

