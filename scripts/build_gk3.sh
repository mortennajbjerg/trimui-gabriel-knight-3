#!/bin/bash
# Cross-build G-Engine (gk3) for TrimUI Smart Pro S / TG5050 (aarch64).
# See docs/BUILD.md for toolchain/dependency setup.
set -euo pipefail
P="$(cd "$(dirname "$0")/.." && pwd)"
D="$P/deps/aarch64"
SRC="$P/work/gengine"
BUILD="$P/work/build-aarch64"
CMAKE="${CMAKE:-$(command -v cmake)}"

[ -x "$P/toolchain/aarch64/bin/aarch64-linux-gcc" ] || { echo "ERROR: toolchain missing (see docs/BUILD.md step 1)" >&2; exit 1; }
[ -x "$P/toolchain/aarch64-toolchain.cmake" ] || { echo "ERROR: missing toolchain/aarch64-toolchain.cmake" >&2; exit 1; }
[ -d "$D/include" ] && [ -f "$D/lib/libSDL2-2.0.so.0" ] || { echo "ERROR: deps missing; run ./deps/build_deps.sh first" >&2; exit 1; }
if [ ! -e "$D/lib/libGL.so" ]; then
    echo "ERROR: deps/aarch64/lib/libGL.so missing (gl4es link library, see docs/BUILD.md step 2)" >&2
    exit 1
fi
[ -d "$SRC/.git" ] || { echo "ERROR: G-Engine source missing; run ./scripts/fetch_engine.sh first" >&2; exit 1; }

# 1) Apply patches if not already applied.
for patch in audio/audio.patch gl/graphics.patch compat/diagnostics.patch \
             compat/filesystem-dtype.patch compat/soundtrack-wait-typos.patch \
             diag/cache-invalidate-and-trace.patch; do
    if git -C "$SRC" apply --check "$P/patches/$patch" 2>/dev/null; then
        git -C "$SRC" apply "$P/patches/$patch" && echo "applied $patch"
    else
        echo "$patch already applied"
    fi
done

# 2) Point the CMakeLists Linux library paths at our aarch64 deps.
L="$SRC/Libraries"
for d in SDL zlib libpng ffmpeg; do
    rm -rf "$L/$d/linux"; mkdir -p "$L/$d/linux"
    ln -s "$D/include" "$L/$d/linux/include"; ln -s "$D/lib" "$L/$d/linux/lib"
done
rm -f "$L/SDL/linux/include"; ln -s "$D/include/SDL2" "$L/SDL/linux/include"
rm -rf "$L/GLEW/lib/linux"; mkdir -p "$L/GLEW/lib/linux"; ln -s "$D/lib"/libGLEW.so* "$L/GLEW/lib/linux/"

# 3) Configure + build.
mkdir -p "$P/logs"
rm -rf "$BUILD"
"$CMAKE" -S "$SRC" -B "$BUILD" \
    -DCMAKE_TOOLCHAIN_FILE="$P/toolchain/aarch64-toolchain.cmake" \
    -DUSE_SDL_AUDIO=ON -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_SKIP_BUILD_RPATH=ON \
    -DCMAKE_EXE_LINKER_FLAGS="-L$D/lib -Wl,-rpath-link,$D/lib -Wl,--allow-shlib-undefined -rdynamic" \
    > "$P/logs/cmake-configure.log" 2>&1
"$CMAKE" --build "$BUILD" -j"${JOBS:-$(nproc)}" > "$P/logs/build-aarch64.log" 2>&1
if [ "${STRIP:-0}" = "1" ]; then
    "$P/toolchain/aarch64/bin/aarch64-linux-strip" --strip-unneeded "$BUILD/gk3" 2>/dev/null || true
fi
mkdir -p "$P/port/gk3"
cp "$BUILD/gk3" "$P/port/gk3/gk3"
echo "OK: port/gk3/gk3 built ($(stat -c%s "$P/port/gk3/gk3") bytes)"
