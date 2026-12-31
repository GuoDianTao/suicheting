#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mode="${1:-app}"
arch="$(uname -m)"
export MACOSX_DEPLOYMENT_TARGET=14.0
export COPYFILE_DISABLE=1
library=".build/lame/libmp3lame.dylib"
if [[ -n "${LAME_ARCHIVE:-}" || ! -f "$library" || ! -f .build/lame/LAME/lame-4.1-source.tar.gz || scripts/build-lame.sh -nt "$library" ]] ||
    ! lipo -verify_arch "$arch" "$library" >/dev/null 2>&1; then
    bash scripts/build-lame.sh
fi

flags=(-swift-version 5 -target "$arch-apple-macosx$MACOSX_DEPLOYMENT_TARGET")
case "$mode" in
    app)
        bundle=".build/随车听.app"
        executable=RoadPlayer
        sources=(Sources/*.swift)
        flags+=(-O)
        xcrun swift scripts/Icon.swift
        ;;
    test)
        bundle=".build/Smoke.app"
        executable=Smoke
        sources=(Sources/AudioRouter.swift Sources/MP3Encoder.swift Sources/Export.swift Tests/Smoke.swift)
        ;;
    *) echo 'Usage: bash scripts/build.sh [app|test]' >&2; exit 2 ;;
esac

# Compile into a fresh bundle. Do not copy Finder metadata into the signature.
stage="$(mktemp -d "${TMPDIR:-/tmp}/suicheting.XXXXXXXX")"
trap 'rm -r -- "$stage"' EXIT
app="$stage/$executable.app"
root="$app/Contents"
mkdir -p "$root/MacOS" "$root/Resources" "$root/Frameworks"
cp Resources/Info.plist "$root/Info.plist"
if [[ "$mode" == app ]]; then
    cp .build/AppIcon.icns "$root/Resources/"
    cp -R .build/lame/LAME "$root/Resources/"
else
    plutil -replace CFBundleExecutable -string Smoke "$root/Info.plist"
    plutil -replace CFBundleIdentifier -string local.suicheting.tests "$root/Info.plist"
fi
cp "$library" "$root/Frameworks/"
xcrun swiftc "${flags[@]}" "${sources[@]}" -o "$root/MacOS/$executable"
codesign --force --sign - "$root/Frameworks/libmp3lame.dylib"
xattr -rd com.apple.FinderInfo "$app" 2>/dev/null || true
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
if [[ "$mode" == test ]]; then
    "$root/MacOS/$executable"
else
    rm -rf "$bundle"
    mv "$app" "$bundle"
    echo "Built $bundle ($arch)"
fi
