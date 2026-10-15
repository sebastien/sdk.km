# Kame integration surprises

## Quoted literal file-rule outputs do not register the expected producer

On the native development build at `4f873363ec41`, this read-only probe lists
`./out file` only as an external input, without its authored producer:

```sh
kame do plan --json -c 'default : "./out file"
"./out file" :
	true'
```

Using `@(joinpath ./ "out file")` for the output registers a concrete file
producer correctly. SDK acceptance fixtures use that computed-output form for
space-bearing paths. This is an engine integration limitation, not a reason to
serialize paths through a shell or drop spaces from typed values.

## Ownership cleanup is backend-dependent and deliberately conservative

The same consumer fixture builds on native and WASM. On WASM, bare `clean`
reports no rule, while `do clean` reports that descriptor-relative ownership is
unavailable and preserves files. Native `do clean` can preserve unchanged SDK
consumer outputs with `context-unverifiable`; a successful command is not proof
that every historical output was removed. The SDK documents `do clean` and never
falls back to directory-wide removal.
