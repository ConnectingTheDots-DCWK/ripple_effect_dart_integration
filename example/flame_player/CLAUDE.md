# The examples

The terminal player (`example/ripplefx_engine_example.dart`) and the Flame game in `example/flame_player/`. Root: `../../CLAUDE.md`.

See also:
- `../../tool/CLAUDE.md` (optional): `check-android.sh` and `check-ios.sh`, which build this app.

## What is here

| Path | What it is |
| --- | --- |
| `example/ripplefx_engine_example.dart` | A terminal player over any bundle folder; pub.dev's example. |
| `example/flame_player/` | A Flutter + Flame game playing a campaign from its assets, with an example speaker over flame_audio; `tool/prepare.dart` copies a bundle in, `integration_test/` plays it to its ending on a device. |

## Traps

- **The Flame example on a Linux desktop needs gstreamer's headers**
  (`libgstreamer1.0-dev`, `libgstreamer-plugins-base1.0-dev`), for
  audioplayers; without them `flutter build linux` fails in CMake.
- **Xcode enforces a deployment-target floor, and a pod ignores the app's.**
  Xcode 15+ refuses a macOS target below 12.0 or an iOS **simulator** target
  below 15.0 (`supported deployment target versions is …`), and
  `flutter_additional_*_build_settings` only raises a pod to Flutter's old
  default (10.14 / 12.0), so a plugin pod like `audioplayers_darwin` keeps a
  target Xcode rejects and the build fails before it links. The example's
  `macos/Podfile` and `ios/Podfile` declare the floor (`platform`) and a
  `post_install` hook pins every pod target to it; the iOS floor is 15.0, the
  macOS 12.0, both above the engine's own 13.0/Monterey. `flutter create`'s
  runner also writes the old floor into `project.pbxproj` — raise it there too.
- **The engine ships an arm64 iOS simulator slice only**
  (`aarch64-apple-ios-sim`; there is no x86_64 one), so `flutter build ios
  --simulator` — which builds a fat app for every simulator architecture —
  asks for an engine that does not exist and fails. `check-ios.sh` therefore
  builds and statically checks the **device** app only; the simulator is held
  by the integration test, which targets one booted arm64 simulator and so
  takes just the slice there is. On an Intel Mac there is no simulator story.

## Check

```sh
(cd example/flame_player && dart run tool/prepare.dart && flutter test integration_test -d <device>)
(cd example/flame_player && flutter drive --release [--wasm] [--dart-define=RIPPLEFX_PYTHON=false] \
   --driver=test_driver/integration_test.dart --target=integration_test/story_test.dart \
   -d web-server --browser-name=chrome --headless)     # with chromedriver on :4444
```

`<device>` is `linux`, `macos`, an Android emulator or a booted iOS simulator;
each plays the-choir to its ending through the bundled engine. `check-ios.sh`
is the iOS analogue of `check-android.sh` — it holds the device app's
`ripple_effect_engine.framework` to the pinned engine's `aarch64-apple-ios`
build. The simulator is held by the integration test rather than that script,
for the reason in the traps below.
