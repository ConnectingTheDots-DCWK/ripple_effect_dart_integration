# The shared half and the build hook

The backend-free half of the package in `lib/src/` and `lib/ripplefx_engine.dart`, and the build hook (`hook/build.dart`, `lib/src/engine_release.dart`). Root: `../../CLAUDE.md`.

See also:
- `native/CLAUDE.md` (optional): the `dart:ffi` backend the facades pick natively.
- `web/CLAUDE.md` (optional): the backend the facades pick on the web.

## What is here

| Path | What it is |
| --- | --- |
| `lib/ripplefx_engine.dart`, `lib/src/*.dart` | The shared half, with no backend in it: the records, the sealed `Effect` and `Value` hierarchies, the exceptions, the session's and the mixer's plain types, `Speaker`/`Voice`, `SoundscapeDriver`, `Player`. `campaign.dart`, `session.dart`, `mixer.dart`, `engine.dart` and `story_text.dart` are one-line facades: `export 'native/x.dart' if (dart.library.js_interop) 'web/x.dart'`. |
| `hook/build.dart`, `lib/src/engine_release.dart` | The build hook: the pinned C archive for the platform being built, downloaded into the hook's shared output and checked against `engine.json`, or an `engine_dir`/`engine_tree` user-define's library; handed to the SDK as a `CodeAsset`. `engine_release.dart` is the pin and the verified cache, shared with `tool/engine.dart`; no exported library imports it. |

## Decisions

- **The layer copies out of every batch**, as `ripple.hpp` and the C# layer
  do: an `Effect` holds Dart strings, and the engine's batch is freed before
  a verb returns. `RippleEngine.outstanding` is zero whenever no call is in
  flight, and a test holds it there.
- **Opening a campaign is a `Future`; everything after it is synchronous.**
  Nothing native needs the wait; the web does — its engine is a component to
  fetch, compile and instantiate — and every WIT export is synchronous, so
  instantiation is the only await there is. `RippleEngine.load({base})` is
  the same wait made explicit, a no-op natively.
- **Sealed hierarchies for `switch`.** `Effect` has `Turn` and `Over` as
  sealed middles, so `switch (batch.last)` is exhaustive over the Turns;
  `Value` is a sealed class per kind, so a pattern reads an Int as an Int.
  The names are flat (`Show`, not `Effect.Show`): Dart has no nested classes.
- **A disposed handle throws `StateError`**, and a forgotten `dispose` is a
  `NativeFinalizer`'s: `Campaign`, `Session` and `Mixer` implement
  `Finalizable`, which also keeps one alive through a call that reads its
  pointer. A session outlives its campaign, as in the engine.
- **Exceptions, typed by the engine's code**: a sealed `RippleException` with
  one class per kind of failure, the engine's `RippleError` copied into
  `Failure`.
- **Interfaces for the speaker**, and `open` synchronous: a speaker over an
  asynchronous audio plugin creates its player in `open` and lets it start
  when ready. The driver's inbox makes a voice's reports safe to post from
  any callback.
- **The driver and the player own no clock and no timer**: a `Clock` of
  milliseconds, `Clocks.steady()` unless a test passes a number. A game loop
  is the timer — Flame's `update(dt)` calls `update()` on both.
- **The player runs a passage's countdown by default**, from `update()` on
  that clock, timing its end from when it was due rather than from the frame
  that noticed; `countdowns: false` runs none, for a reader who wants no
  time limit and for the conformance driver, whose moves say when. A
  re-rendered passage — `setLocale` — is the same visit and keeps its
  countdown. Its wall clock is a separate `wallClock`, handed to `setNow`
  before every verb that can step: the story's time and the loop's are not
  one clock.
- **The 1.6 senses are flat, as the effects are**: `Permit` is a Turn and
  `Notice` an effect with its fields on it, `PermissionKind` an enum in the C
  ABI's order carrying its wire name, and `Moment` and `Position` plain
  records. `permit` takes `granted:` by name, because `permit(kind, true)`
  says nothing at the call site.
- **The engine comes with the build, not the package.** A build hook fetches
  the pinned C archive for the platform being built, so the package is a few
  hundred kilobytes of Dart, pub.dev is never asked to host the engine, and a
  program takes exactly one platform's library. The digests are the release's
  signed manifest's, written into `engine.json` by `pin-engine.sh`, which is
  where the signature is checked; the hook trusts the digests.
- **A target with no engine build bundles nothing, and builds.** 32-bit
  Android is in every default `flutter build apk`; failing the hook there
  would fail every Android app. The hook returns without an asset, and
  `ensureLoaded` throws `EngineNotFoundException` on such a device.

## Traps

- **Hooks 2.x cannot be resolved into a Flutter app.** `hooks` 2.x and
  `code_assets` 2.x need `record_use` 1.x, which needs a `meta` newer than
  the one the Flutter SDK pins (3.41 pins 1.17), so a package on them makes
  `flutter pub get` fail in every app that adds it. Stay on 1.x until a
  Flutter stable resolves 2.x. The editor's `ripple_native` hook is on 1.x
  for the same reason.
- **A hook sees no environment.** The hooks runner passes `HOME`, `PATH` and
  little else, so `RIPPLE_ENGINE_TREE` — the variable the other bindings read
  — never reaches it; `engine_tree` is a user-define. Proxy variables do not
  arrive either: a build behind a proxy uses `engine_dir`.
- **User-defines are read from the root pubspec only** — not from the
  package's own, not from `pubspec_overrides.yaml`, which pub refuses for
  anything but overrides — so the suite's no-python leg needs the block
  written into the root pubspec (`tool/variant.dart`), and the Flame
  example's into its own (`check-android.sh` does it).
- **`input.userDefines.path` keeps what was written.** `engine_dir: ../lib`
  has no trailing slash, and resolving the library against it replaced the
  last segment instead of descending into it; the hook adds the slash.
- **The SDK renames every dylib a hook bundles**, with `install_name_tool
  -id`, and a dylib linked without header room cannot take a longer name:
  engine 1.5.3's macOS library failed every macOS build here with *larger
  updated load commands do not fit*. Engine 1.5.4 links its Apple libraries
  with `-headerpad_max_install_names` and its archive step tests a rename;
  the binding needs 1.5.4 on macOS as well as on iOS.
- **`when` cannot name a pattern variable.** `final when => …` in a switch
  is a compile error; a `Position.when` read in a pattern takes another name.
- **`while (x case …)` is not Dart.** Pattern matching in a condition is
  `if`-case only; a loop over a nullable Turn is a `for` with the read in its
  update.
