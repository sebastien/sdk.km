# Porting notes

Port of `sdk.mk` onto Kame. High-level phases and vendor CLIs are kept. Make metaprogramming is not.

## Layout

- `Makefile.kmk` is this repository. `src/km/sdk.kmk` is the library front door.
- One `.kmk` per module. Make's `config.mk` / `rules.mk` / `lib.mk` split is gone.
- `etc/` stays installed data. It is not Kame source.
- No `.ktmpl` or `.kash` file. Recipes are vendor CLI invocations. A template or Kash script appears when a module has a real document or process graph, not to fill the sketch.
- `bin/sdk-meta`, `sdk-symbols`, `sdk-typecheck`, `sdk-font-*`, and `sdk-collate` are deferred. Nothing in the module graph calls them.
- Empty NaturalDocs sections are omitted. A module with only rules does not grow blank SYMBOLS and ARTIFACTS banners.

## Consumer model

- Includes are relative to the file that contains them. The SDK cannot search the consumer tree for `src/mk/config.mk`, `*.pre.mk`, or `*.post.mk`.
- Set symbols before `(include ./deps/sdk/src/km/sdk.kmk)`, then append to phase lists.
- `SDK_PATH` is required and must be an explicit path. This repo sets `SDK_PATH = ./`.
- `SDK_MODULES` is a space-separated string. A Kame list does not survive `--define`, which replaces a definition with literal text.
- There is no git clone while loading. Clone `deps/sdk` yourself.

## CLI

- `tf-plan@staging` is `kame tf-plan workspace=staging`.
- `aws-sso-auth--role@account` is `kame aws-sso-auth account=... role=...`.
- `workspace=auto` means `PROJECT-COMPONENT-ENVIRONMENT-DEPLOYMENT`. Argument defaults are literal text, not references, so the computed name cannot be the default itself.
- `print-%`, `list-%`, `def-%`, and `live-%` are not ported. Use `kame do cat NAME`, `kame do plan`, and `kame --watch`.

## Phases

- `PREP_ALL` and the other phase lists are Kame contributions (`+=`), not mutated Make variables.
- Phase names are bare tasks. Reusable work is a file rule. `task` (cached) is unused: the expensive steps already have file outputs.
- `www-run` and `cloudflare-dev` are services. `kame run` does not start them. Make's `run` did not start the server either; it built `RUN_ALL` links.
- Catch-all `run/%` and `%.gz` rules are not ported. They matched too much.

## Corrections

- Archives are `./dist/archive/PROJECT.tar.*`, not `PROJECT-REVISION`. Output paths cannot run `git` or `date`. `info` prints the revision. `--mtime=@0` keeps the archive from depending on the clock. The `@` is escaped because `@0` is a recipe selector.
- Secrets are written to `./run/secrets.env` by `secrets-export`. Loading does not call `littlesecrets`. Later recipes do not inherit those exports. Source the file in a recipe that needs it.
- `py-fmt` runs `ruff check --fix` and `uv fmt`. Make defined `uv fmt` and never called it.
- `td-init` / `td-unlock` typos are not ported.
- Help reads a contributed `HELP` list. It does not grep `##` comments.
- Terraform plan does not retry init. Run `tf-init` yourself. The Make retry lived inside a shell macro and called Make again.
- AWS identity is `AWS_ACCOUNT`, `AWS_REGION`, and `AWS_ROLE`. There is no generated `AWS_ENV_<tenancy>_<environment>` variable.
- OpenCode prep links the selected skills and agents. It does not unlink other files while the file is loading.
- Dotfiles are an explicit list, not a scan of `SDK_PATH`. `.ruff.toml` is requested only when Python sources exist.
- `file_find`'s 10-level cap is `**`.
- Distribution identity for appdeploy is the declared `env`, `run`, and `check` scripts. The copy rule is still a pattern; `DIST_ALL` is the declared set.
- XML transformed to HTML stays under `build/xml`. Make also copied it to `dist/www/*.html`, which collides with tidied HTML of the same stem.
- `curl | sh` for mise, and the OpenCode installer, stay explicit process pipes. They are not wrapped.
- Recipes are Kash (`SHELL = kash`), not bash. `CMD` is a three-word argv, spliced as `$CMD.0 $CMD.1 $CMD.2`. Lists splice; strings do not split.
- `release` does not auto-bump an existing tag. Kash has no `while`. Bump `VERSION` and run it again.
- `package.json` is rewritten with Kame `json`, not tab-indented Node.
- `sh-test` fails on the first failing test instead of counting them.

## What a module may assume

- `std` is always loaded. Other modules are not. `USE_TOOLS` lives in `std` so `mise` can read it when `tools` is disabled.
- `www` defines fallback `BUN` and `JS_BUNDLE_OUTPUT` when `js` is off.
- `secrets-export` needs the `littlesecrets` file rule from `tools`.
