#!/bin/bash
# A DPF piece on Apple platforms, in one go (the piece's apple/CMakeLists.txt,
# through EnkerliDpf.cmake, does the work). Run by the piece's own
# apple/build.sh, which says who the piece is:
#
#   EDPF_NAME=Twirl                 the app's and the bundles' name
#   EDPF_TARGET=twirl               the CMake target (twirl_ios_host, …)
#   EDPF_BUNDLE_ID=com.enkerli.twirl
#   EDPF_VAR=TWIRL                  the CMake options' prefix (TWIRL_INSTALL, TWIRL_IOS_TEAM)
#   EDPF_ROOT=…/twirl-dpf           the piece's folder (with apple/)
#   EDPF_CMAKE_ARGS=(…)             optional: more -D arguments (an array, exported as lines)
#
# and passes its arguments on:
#   --no-install   macOS, built only (build-mac/)
#   --ios          iPadOS: the app with its AUv3, signed, installed on the iPad
#
# For --ios: IOS_TEAM (or <VAR>_IOS_TEAM), the Apple team that signs it, and
# IPAD, the iPad's name or UDID (xcrun devicectl list devices); without IPAD,
# or with --no-install, the app is built only (build-ios/Release-iphoneos).
# DPF gets enkerli-dpf's patches first (they apply once).
set -euo pipefail

die() { echo "FAIL: $*" >&2; exit 1; }
for v in EDPF_NAME EDPF_TARGET EDPF_BUNDLE_ID EDPF_VAR EDPF_ROOT; do
  [ -n "${!v:-}" ] || die "$v is not set (the piece's apple/build.sh sets it)"
done
[ "$(uname)" = Darwin ] || die "this builds for the Mac and the iPad; on Linux, run make in $EDPF_ROOT"

ENKERLI_DPF="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NAME="$EDPF_NAME"; TARGET="$EDPF_TARGET"; VAR="$EDPF_VAR"; ROOT="$EDPF_ROOT"
EXTRA=()
if [ -n "${EDPF_CMAKE_ARGS:-}" ]; then
  while IFS= read -r line; do [ -n "$line" ] && EXTRA+=("$line"); done <<< "$EDPF_CMAKE_ARGS"
fi

INSTALL=1; IOS=0
for a in "$@"; do
  case "$a" in
    --no-install) INSTALL=0 ;;
    --ios) IOS=1 ;;
    *) die "unknown option: $a" ;;
  esac
done

[ -f "$ENKERLI_DPF/dpf/distrho/DistrhoPluginMain.cpp" ] \
  || git -C "$ENKERLI_DPF" submodule update --init --recursive dpf
for p in "$ENKERLI_DPF"/patches/*.patch; do
  git -C "$ENKERLI_DPF/dpf" apply --reverse --check "$p" 2>/dev/null || git -C "$ENKERLI_DPF/dpf" apply "$p"
done

if [ $IOS = 0 ]; then
  B="$ROOT/build-mac"; mkdir -p "$B"
  echo "== $NAME for macOS"
  cmake -S "$ROOT/apple" -B "$B" -DCMAKE_BUILD_TYPE=Release -D${VAR}_INSTALL=$([ $INSTALL = 1 ] && echo ON || echo OFF) \
        ${EXTRA[@]+"${EXTRA[@]}"} > "$B/configure.log" 2>&1 || die "configure failed (see $B/configure.log)"
  cmake --build "$B" --config Release -j "$(sysctl -n hw.ncpu)" > "$B/build.log" 2>&1 || die "build failed (see $B/build.log)"
  if [ $INSTALL = 1 ]; then
    # The AUv2 just changed: have macOS look at it again.
    killall -9 AudioComponentRegistrar 2>/dev/null || true
    echo "  installed $NAME.clap, $NAME.vst3, $NAME.component in ~/Library/Audio/Plug-Ins"
  else
    echo "  built in $B"
  fi
  exit 0
fi

TEAM_VAR="${VAR}_IOS_TEAM"
TEAM="${IOS_TEAM:-${!TEAM_VAR:-}}"
[ -n "$TEAM" ] || die "--ios needs IOS_TEAM (the Apple team that signs the app)"
B="$ROOT/build-ios"; mkdir -p "$B"
echo "== $NAME for iPadOS (team $TEAM)"
cmake -S "$ROOT/apple" -B "$B" -G Xcode -DCMAKE_SYSTEM_NAME=iOS -D${VAR}_IOS_TEAM="$TEAM" \
      ${EXTRA[@]+"${EXTRA[@]}"} > "$B/configure.log" 2>&1 || die "configure failed (see $B/configure.log)"
xcodebuild -project "$B/$NAME.xcodeproj" -target ${TARGET}_ios_host -configuration Release -sdk iphoneos \
           -allowProvisioningUpdates DEVELOPMENT_TEAM="$TEAM" > "$B/build.log" 2>&1 || die "xcodebuild failed (see $B/build.log)"
APP="$B/Release-iphoneos/$NAME.app"
[ -d "$APP/PlugIns/$NAME.appex" ] || die "no $NAME.app with its AUv3 in $B/Release-iphoneos"
if [ $INSTALL = 1 ] && [ -n "${IPAD:-}" ]; then
  echo "  installing $NAME.app on $IPAD"
  xcrun devicectl device install app --device "$IPAD" "$APP" 2>&1 | grep -E "App installed|rejecting|ERROR" || true
  xcrun devicectl device info apps --device "$IPAD" --bundle-id "$EDPF_BUNDLE_ID" 2>/dev/null | grep -q "$EDPF_BUNDLE_ID" \
    || die "$NAME.app is not on $IPAD (an install signed by another team is the usual cause)"
else
  echo "  built: $APP"
fi
