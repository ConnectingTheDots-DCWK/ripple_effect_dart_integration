#!/usr/bin/env bash
# The one definition of green, run by the pre-push hook (tool/pre_push.json)
# and by CI's jobs, each a leg of it:
#
#   tool/check.sh                     everything below, both variants
#   tool/check.sh format              dart format, check only
#   tool/check.sh analyze             dart analyze --fatal-infos
#   tool/check.sh test <variant>      the suite on the VM, on the pinned engine
#   tool/check.sh web <variant>       the suite in a browser, both web compilers
#
# <variant> is python or no-python. The web leg runs in Chrome; set
# RIPPLE_BROWSERS (e.g. chrome,firefox) for more, and run Firefox under
# xvfb-run. Locally the SDK is .fvmrc's, through fvm; in CI (CI set) it is
# the `dart` the job installed from the same pin. The root pubspec's variant
# block is always put back to python, the committed state.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

die() {
  echo "check: $*" >&2
  exit 1
}

if [[ -n ${CI:-} ]]; then
  dart=(dart)
else
  command -v fvm >/dev/null 2>&1 || die "fvm is not on PATH; see https://fvm.app (the SDK is pinned in .fvmrc)"
  dart=(fvm dart)
fi

restore_variant() { "${dart[@]}" run tool/variant.dart python >/dev/null; }

variant_of() {
  case "${1:-}" in
    python | no-python) echo "$1" ;;
    *) die "usage: tool/check.sh $2 <python|no-python>" ;;
  esac
}

format() { "${dart[@]}" format --output=none --set-exit-if-changed .; }

analyze() { "${dart[@]}" analyze --fatal-infos lib test hook tool example; }

native_suite() {
  local variant
  variant="$(variant_of "${1:-}" test)"
  "${dart[@]}" run tool/engine.dart fetch --conformance >/dev/null
  trap restore_variant EXIT
  "${dart[@]}" run tool/variant.dart "$variant" >/dev/null
  RIPPLE_VARIANT="$variant" "${dart[@]}" test
}

web_suite() {
  local variant
  variant="$(variant_of "${1:-}" web)"
  command -v node >/dev/null 2>&1 || die "node is not on PATH; run \`mise install\` (pinned in mise.toml)"
  "${dart[@]}" run tool/engine.dart fetch --conformance --web >/dev/null
  [[ -d tool/web/node_modules ]] || (cd tool/web && npm ci --ignore-scripts >/dev/null)
  node tool/web/build.mjs >/dev/null
  trap restore_variant EXIT
  "${dart[@]}" run tool/variant.dart "$variant" >/dev/null
  "${dart[@]}" test -p "${RIPPLE_BROWSERS:-chrome}" --compiler dart2js,dart2wasm
}

case "${1:-all}" in
  all)
    "${dart[@]}" pub get >/dev/null
    format
    analyze
    for variant in python no-python; do
      native_suite "$variant"
      web_suite "$variant"
    done
    ;;
  format) format ;;
  analyze) analyze ;;
  test) native_suite "${2:-}" ;;
  web) web_suite "${2:-}" ;;
  *) die "usage: tool/check.sh [format|analyze|test <variant>|web <variant>]" ;;
esac
