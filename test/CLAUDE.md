# The suite

The tests in `test/`, on the VM and in a browser. Root: `../CLAUDE.md`.

See also:
- `../tool/CLAUDE.md` (optional): the fetching and variant tools the suite runs on.

## What is here

| Path | What it is |
| --- | --- |
| `test/` | `package:test`, on the VM and in a browser: conformance through `Session` and `Player`, the driver, lifetimes, the variant and the senses (`senses_test.dart`: the Permit turn, readings and their refusals, a clock stand-in's default zone, countdowns by hand and by `Player`, a form's labels, placeholders and options) on both backends; the layout, the native arena and the web tables (`tables_test.dart`) on the VM; the web arena and the 64-bit Int on the web. `support/fixtures_{io,web}.dart` read a fixture from disk or over HTTP. |

## What it holds

The suite plays every conformance fixture of the pinned release through
`Session` and through `Player`, in the variant configured: 33 with Python, 27
without, skipping 6 — counts asserted, and the engine asked, not the
configuration (`variant_test.dart`, against `RIPPLE_VARIANT`). It checks
nothing the engine handed out is left over, holds the driver to the
scheduler on a recording speaker and a numeric clock, compares Dart's layout
of all 75 structs with clang's, holds a disposed handle to refusing a call
and a campaign opened from its files to one opened from its folder.

A hundred and fourteen on the VM, and twenty-four in a browser on each compiler.

**A test
has to be able to fail**, and these were seen red: a passage's title written into its text (every fixture, both
hosts); one `uint32_t` field of `RippleRunPlace` widened in the bindings (the
layout test, naming the size of it and of `RippleRunEvent`); the variant
test run against the other engine; `check-android.sh`'s first, byte-for-byte
version, which no APK could pass (`../tool/CLAUDE.md`); `check-ios.sh` with the engine left
out — an `engine_dir` at an empty folder — so the build hook throws and the
build, and the script, go red.

On the web, a passage's title written into
its text by the web reader (conformance, dart2wasm), and the web suite
loading the other engine than out/variant.json asks for (`variant_test`).

For 1.6: a countdown's default read from the wrong field and a notice's kind
numbered the other way round natively — again once mapped through the
generated `RipplePermissionKind` (conformance and `senses_test`), a
field's `optional` dropped by the web reader (conformance, dart2wasm), and
in `senses_test` natively: a field's placeholder read from its label, a
`Player.beginCountdown()` left unrecorded, and a clock stand-in's default
offset taken from today rather than from the date typed (under
`TZ=Europe/Rome`; in a zone without summer time that test cannot fail).

## Against an unreleased engine

Between a contract's freeze and its engine release there is nothing to pin,
and the suite plays a ripple_effect checkout instead — the variable the other
bindings read, spelled where each step needs it:

```sh
export RIPPLE_ENGINE_TREE=../ripple_effect      # a checkout; its tool/build_wasm.sh run for the web
dart run tool/engine.dart fetch --conformance --web    # the tree's fixtures and components, into out/engine/tree/
node tool/web/build.mjs                                # from out/engine/tree/
dart run tool/variant.dart python && RIPPLE_VARIANT=python dart test
dart run tool/variant.dart no-python && RIPPLE_VARIANT=no-python dart test
dart test -p chrome,firefox --compiler dart2js,dart2wasm   # after each variant
(cd tool/generate && dart run bin/generate.dart)       # the tree's header
unset RIPPLE_ENGINE_TREE && dart run tool/variant.dart python   # the block out again
```

`tool/variant.dart` writes `engine_tree` into the root pubspec's block, so
the hook builds the C ABI there with cargo — into the tree's own `target/`,
shared with whoever else builds there — and the native suite reads the
tree's fixtures straight from it; the browser suite plays out/engine/tree/
whenever the engine it loaded is not the pin's.

The block is never
committed, and neither is anything under `out/`. The Flame example takes
`engine_tree` in its own pubspec the same way, and plays on a Linux desktop;
a phone needs a published engine (`engine_tree` builds desktop engines only).
The pin's checks — `pin-engine.sh --verify`, the generator's diff against the
pinned header, `check-android.sh`, `check-ios.sh` — wait for the release.
