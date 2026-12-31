#!/bin/bash
# Build the native, separately replaceable LAME library. No global installation.
set -euo pipefail
export LC_ALL=C COPYFILE_DISABLE=1
ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
OUT="$ROOT/.build/lame"
VERSION=4.1
NAME="lame-$VERSION"
ARCHIVE="$NAME.tar.gz"
SHA=9e429838b6f7d222c1c8b13aba22adf51a3dbb5e85ef835a1a9dc3d17967bb11
URL="https://downloads.sourceforge.net/project/lame/lame/$VERSION/$ARCHIVE"
mkdir -p "$OUT"
STAGE="$(mktemp -d "$OUT/stage.XXXXXXXX")"
trap 'rm -r -- "$STAGE"' EXIT
fail() { printf '%s\n' "$*" >&2; exit 1; }

# An explicit archive is always used offline, even if another version was cached.
if [[ -n "${LAME_ARCHIVE:-}" ]]; then
    [[ -f "$LAME_ARCHIVE" ]] || fail "File not found: $LAME_ARCHIVE"
    cp "$LAME_ARCHIVE" "$STAGE/$ARCHIVE"
elif [[ -f "$OUT/$ARCHIVE" ]]; then
    cp "$OUT/$ARCHIVE" "$STAGE/$ARCHIVE"
else
    echo "Downloading $NAME from SourceForge"
    curl -fLsS --proto '=https' --proto-redir '=https' --retry 2 \
        --connect-timeout 15 --max-time 120 "$URL" -o "$STAGE/$ARCHIVE" ||
        fail "Download failed. For an offline build, set LAME_ARCHIVE to the original $ARCHIVE."
fi
cd "$STAGE"
printf '%s  %s\n' "$SHA" "$ARCHIVE" | shasum -a 256 -c - ||
    fail "Checksum mismatch. Check LAME_ARCHIVE or replace .build/lame/$ARCHIVE."
mv "$ARCHIVE" "$OUT/$ARCHIVE"
tar -xzf "$OUT/$ARCHIVE" --exclude='*/testcase.mp3' --exclude='*/testcase.wav' --exclude='*/AGENTS.md'
mkdir LAME build
for license in COPYING LICENSE; do
    cmp "$NAME/$license" "$ROOT/Licenses/LAME/$license" ||
        fail "Update the bundled $license to match the verified release."
    cp "$NAME/$license" LAME/
done
cp "$ROOT/Licenses/LAME/README.txt" LAME/
# Ship the library source, configure script and makefiles alongside the binary.
tar -czf "LAME/$NAME-source.tar.gz" "$NAME"

echo "Building $NAME for $(uname -m)"
export MACOSX_DEPLOYMENT_TARGET=14.0
export CC=clang
cd build
# Only build libmp3lame. The fixed prefix controls the initial install name.
# No make install is run.
"../$NAME/configure" --disable-static --enable-shared --disable-frontend \
    --disable-decoder --prefix=/usr/local >configure.log 2>&1 ||
    { grep -E "error:|fatal:|ld: " config.log >&2 || tail -n 60 configure.log >&2; exit 1; }
make -j4 -C libmp3lame >build.log 2>&1 ||
    { tail -n 60 build.log >&2; exit 1; }
cp libmp3lame/.libs/libmp3lame.0.dylib ../libmp3lame.dylib
cd ..
install_name_tool -id '@rpath/libmp3lame.dylib' libmp3lame.dylib
codesign --force --sign - libmp3lame.dylib
codesign --verify libmp3lame.dylib
lipo -verify_arch "$(uname -m)" libmp3lame.dylib
mkdir -p "$OUT/LAME"
cp LAME/* "$OUT/LAME/"
mv libmp3lame.dylib "$OUT/"
echo "Built $OUT/libmp3lame.dylib"
