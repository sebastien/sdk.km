# Kame execution findings

Open issues and still-relevant constraints/workarounds. Remove findings when
confirmed resolved; older version-specific observations are not current retests.

- Native C 0.3.5 (`500cda95f326` development build): put inspection overrides
  after the subcommand (`kame do plan --set 'NAME=VALUE' TARGET`). Starting with
  `kame --set ... do plan TARGET` selects build mode and treats `do` and `plan`
  as targets; it can execute recipes rather than performing read-only inspection.
  Not retested on 0.4.0.

- Native C 0.4.0 (`18987c06f7f0`): nonempty `for`, global Kash callable reuse,
  and `.kmk`-formatted shared includes passed focused probes. Those 0.3.5
  workarounds are not required on this binary. This is not a Node/WASM result.
