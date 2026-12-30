#!/bin/bash
# Assemble dist/sd/ with the SD-card layout (run files only; no game data unless GK3_DATA_DIR is set).
# Requires: port/gk3/gk3 (scripts/build_gk3.sh), work/gengine/Assets, deps/aarch64/lib,
#           WESTON_PKG=/path/to/weston_pkg_0.2.squashfs.
set -euo pipefail
P="$(cd "$(dirname "$0")/.." && pwd)"
SD="$P/dist/sd"
D="$P/deps/aarch64/lib"
WESTON_PKG="${WESTON_PKG:-$P/weston_pkg_0.2.squashfs}"

[ -f "$P/port/gk3/gk3" ] || { echo "ERROR: port/gk3/gk3 missing; run scripts/build_gk3.sh first" >&2; exit 1; }
[ -d "$P/work/gengine/Assets" ] || { echo "ERROR: work/gengine/Assets missing; run scripts/fetch_engine.sh + build_gk3.sh" >&2; exit 1; }
[ -f "$WESTON_PKG" ] || { echo "ERROR: weston pack missing; set WESTON_PKG=/path/to/weston_pkg_0.2.squashfs (see README)" >&2; exit 1; }

rm -rf "$SD"
mkdir -p "$SD/Data/ports/gk3/libs.aarch64" "$SD/Data/ports/gk3/conf/save" \
         "$SD/Data/ports/gk3/gamedata" "$SD/Data/ports/gk3/licenses" "$SD/Data/ports/gk3/Assets" \
         "$SD/Ports/portmaster-gk3" "$SD/Roms/PORTS"

cp -a "$P/port/gk3.sh" "$SD/Data/ports/gk3.sh"
cp -a "$P/port/gk3/run_inner.sh" "$P/port/gk3/gk3.gptk" "$P/port/gk3/GK3.ini" \
      "$P/port/gk3/glmode.txt" "$P/port/gk3/westonmode.txt" "$SD/Data/ports/gk3/"
cp -a "$P/port/gk3/conf/Prefs.default.ini" "$SD/Data/ports/gk3/conf/"
cp -a "$P/port/gk3/licenses/." "$SD/Data/ports/gk3/licenses/"
cp -a "$P/port/gk3/gk3" "$SD/Data/ports/gk3/gk3"
cp -aL "$P/work/gengine/Assets/." "$SD/Data/ports/gk3/Assets/"
cp -aL "$WESTON_PKG" "$SD/Data/ports/gk3/weston_pkg.squashfs"
touch "$SD/Data/ports/gk3/conf/save/.keep"

# Runtime shared libraries (copied as real files; exFAT has no symlinks).
for lib in libSDL2-2.0.so.0 libGLEW.so.2.1 libavcodec.so.62 libavformat.so.62 libavutil.so.60 \
           libswresample.so.6 libswscale.so.9 libpng16.so.16 libz.so.1 libstdc++.so.6 libgcc_s.so.1; do
    src="$(readlink -f "$D/$lib" 2>/dev/null || true)"
    [ -n "$src" ] && [ -f "$src" ] || { echo "ERROR: missing runtime library $lib in $D" >&2; exit 1; }
    cp -L "$src" "$SD/Data/ports/gk3/libs.aarch64/$lib"
done

# PortMaster menu entry + roms-mode launcher.
cp -a "$P/port/portmaster-gk3/." "$SD/Ports/portmaster-gk3/"
cp -a "$P/port/gk3.sh" "$SD/Roms/PORTS/gk3.sh"

# Optional: copy your own game data if GK3_DATA_DIR is set.
if [ -n "${GK3_DATA_DIR:-}" ] && [ -d "$GK3_DATA_DIR" ]; then
    find "$GK3_DATA_DIR" -maxdepth 1 -type f \( -iname '*.brn' -o -iname '*.bik' -o -iname '*.avi' \) \
        -exec cp -f {} "$SD/Data/ports/gk3/gamedata/" \;
    echo "Copied game data from $GK3_DATA_DIR"
else
    cat > "$SD/Data/ports/gk3/gamedata/README.txt" <<'TXT'
Copy YOUR OWN Gabriel Knight 3 data files here:
all .brn, .bik and .avi files from the game's Data folder (48 files, ~1.4 GB).
core.brn must be present. Game files are not included in this package.
TXT
fi

printf 'SD-card layout ready in %s\n' "$SD"
du -sh "$SD"
