# ripple_effect_dart_integration

The Dart bindings of the Ripple Effect engine, published to pub.dev as
`ripplefx_engine`: one API over **two backends**, picked by a conditional
import. Natively, `dart:ffi` over the engine's C ABI, generated from its
header, with the engine brought by a build hook rather than shipped in the
package. On the web, `dart:js_interop` over the engine's WebAssembly
component, which the package does carry, generated at publish time.

**The engine is not built here.** It is
released from the private `ripple_effect` repository as `engine-v<version>`
in the public `ripple_engine_releases`, and this repository pins one
(`engine.json`). Why the C ABI is shaped as it is lives in that repository,
as ADR *the-engine-speaks-c* and *docs/internals/integrating-a-host.md*;
neither is repeated here.

The C# binding (`ripple_effect_csharp_integration`)
is the sibling this one follows name for name, and the C/C++ one
(`ripple_effect_c_cpp_integration`) the one both follow. **Flame is the
ecosystem it is for first**: `example/flame_player` is the proof, and a
`flame_ripplefx` companion package may follow, with the Flame team.

Generic conventions come from the ctd plugin and are not repeated here.

## Where things live

| Path | Scope |
| --- | --- |
| `lib/src/` | The shared half, the facades, and the build hook's pin and cache; see `lib/src/CLAUDE.md` |
| `lib/src/native/`, `lib/src/interop/` | The `dart:ffi` backend and its generated interop; see `lib/src/native/CLAUDE.md` |
| `lib/src/web/` | The `dart:js_interop` backend over the engine's component; see `lib/src/web/CLAUDE.md` |
| `hook/build.dart` | The build hook; see `lib/src/CLAUDE.md` |
| `test/` | The suite, on the VM and in a browser, and playing an unreleased engine; see `test/CLAUDE.md` |
| `tool/` | The pin, the generator, the web build, the platform checks and publishing; see `tool/CLAUDE.md` |
| `example/` | The terminal player and the Flame game; see `example/flame_player/CLAUDE.md` |
| `doc/consuming.md`, `doc/speaker.md` | How a program takes the package, and the speaker contract. |

## Cross-area reading

| Change type | Read |
| --- | --- |
| A new engine or contract | `tool/CLAUDE.md`, `test/CLAUDE.md`, both backends' files |
| The public API (records, effects, values, errors) | `lib/src/CLAUDE.md`, `lib/src/native/CLAUDE.md`, `lib/src/web/CLAUDE.md` |

## Verifying a change

```sh
bash tool/check.sh                    # format, analysis, both variants on the VM and in Chrome
bash tool/check.sh test no-python     # one leg; the script's header lists them
```

`tool/check.sh` is the pre-push hook's and CI's definition of green. The
pin, the generator, the archive and the platform builds have their own
checks (`tool/CLAUDE.md`, `example/flame_player/CLAUDE.md`).

## Environment

Dart 3.10 or later; on the maintainer's machine the Flutter SDK's, under
fvm at `.fvmrc`'s version, which CI's Flutter jobs read too. Node,
TruffleHog, pre-commit and jq are pinned in `mise.toml`; `ctd-doctor` checks
those and the hooks, and `mise run doctor` (`tool/doctor.sh`) the rest:
`.fvmrc`'s SDK, the `dart` on PATH against the pubspec's floor, Chrome for
the hook's web leg, and each platform's tools.

## Repo-wide decisions

- **The web is a second backend, not a second API.** The facades pick it by
  `dart.library.js_interop`, and the shared half — records, effects, values,
  errors, `Player`, `SoundscapeDriver` — imports no backend. What the two
  must agree on and cannot read from each other is held on the VM:
  `tables_test.dart` checks the web's WIT names against the C enums, and the
  web's constant `SessionOptions()` against `ripple_session_options_default`.
