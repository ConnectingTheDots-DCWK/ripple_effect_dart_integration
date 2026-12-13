# The native backend

The `dart:ffi` backend in `lib/src/native/` and its generated interop in `lib/src/interop/`. Root: `../../../CLAUDE.md`.

See also:
- `../CLAUDE.md` (mandatory): the shared half both backends implement, and the build hook that brings the engine.
- `../../../tool/CLAUDE.md` (optional): the generator that writes the interop.

## What is here

| Path | What it is |
| --- | --- |
| `lib/src/native/` | The `dart:ffi` backend: `Campaign`, `Session`, `Mixer`, `RippleEngine` over the C ABI. `from.dart` reads the engine's structs into records; `arena.dart`, `internal.dart`, `call.dart` and `check.dart` lay arguments out and read answers and failures back. |
| `lib/src/interop/ripple.g.dart` | **Generated**: the header as `@Native` functions resolved by asset id, by ffigen, C names kept. Never edited; `tool/generate` rewrites it. |

## Decisions

- **`dart:ffi` over the C ABI, not flutter_rust_bridge.** The editor's bridge
  is its own surface — the compiler, the design-time Python, the telemetry —
  and FRB is generated from Rust sources a public binding has no business
  needing. The C ABI is the host interface every binding shares, and its
  hash is frozen with the contract.
- **The interop is generated, and checked against its header twice.** ffigen
  writes `ripple.g.dart` from the pinned archive's `ripple.h`; CI regenerates
  it and fails on any difference, and the layout test holds every struct's
  size and every field's first byte to clang's layout of the same header, on
  every platform CI runs. C names are kept.
- **The generator is a package of its own** (`tool/generate`), because the
  ffigen that reads this header needs hooks 2.x and the bindings must stay on
  hooks 1.x (see the trap below). Nothing the bindings resolve ever sees it.

## Traps

- **A permission kind crosses as a bare `uint32_t`.** The header declares
  `RipplePermissionKind`, but `ripple_session_permit`, `RipplePermit.kinds`
  and `RippleNotice.kind` are typed `uint32_t`, so ffigen leaves them `int`.
  The native backend maps each way through the generated enum by an
  exhaustive switch, never by `PermissionKind.index`; the web indexes its
  WIT table by `PermissionKind`, and `tables_test.dart` holds both orders.
- **ffigen names a C enum field `<name>AsInt`**, with a getter of the enum's
  own name beside it. The generator maps it back to the C name for the layout
  record; anything reading the bindings by field name has to as well.
