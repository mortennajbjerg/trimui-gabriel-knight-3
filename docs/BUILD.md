# Building from source

The port is a patched build of [G-Engine](https://github.com/kromenak/gengine) cross-compiled for
aarch64 (glibc ≤ 2.29, runs on the device's glibc 2.33). A prebuilt binary is available in the
GitHub releases; this document describes how to rebuild it yourself.

## Host requirements

Linux x86_64 host with: `git`, `curl`, `make`, a C/C++ host toolchain, `cmake` ≥ 3.16,
`pkg-config`, `squashfs-tools` (`unsquashfs`), ~3 GB free disk.

## 1. Cross toolchain (Bootlin, glibc 2.31)

Download the Bootlin toolchain pinned in `toolchain/aarch64--glibc--stable-2020.08-1.sha256`:

```bash
cd toolchain
curl -fLO https://toolchains.bootlin.com/downloads/releases/toolchains/aarch64/tarballs/aarch64--glibc--stable-2020.08-1.tar.bz2
sha256sum -c aarch64--glibc--stable-2020.08-1.sha256
tar xjf aarch64--glibc--stable-2020.08-1.tar.bz2
mv aarch64--glibc--stable-2020.08-1 aarch64
rm aarch64--glibc--stable-2020.08-1.tar.bz2
```

Verify: `toolchain/aarch64/bin/aarch64-linux-gcc --version` (gcc 9.3.0).

## 2. aarch64 dependencies

`deps/build_deps.sh` cross-builds and installs into `deps/aarch64/`:
zlib 1.3.1, libpng 1.6.47, SDL2 2.26.2 (X11 video, ALSA audio), GLEW 2.1.0 and
FFmpeg 8.1.2 (only the demuxers/decoders G-Engine needs). It also fetches the X11 headers needed by
SDL2 from Ubuntu ports and verifies every download with sha256.

```bash
./deps/build_deps.sh
```

### gl4es `libGL.so` for linking

G-Engine links against `libGL.so.1`. On the device this is gl4es, preloaded by `westonwrap`. For the
cross-link, extract the gl4es library from the PortMaster weston pack (the same `weston_pkg_0.2.squashfs`
included in the release zip; also available in a PortMaster install under
`Apps/PortMaster/PortMaster/libs/`):

```bash
unsquashfs -f -d work/weston weston_pkg_0.2.squashfs lib_aarch64/graphics/gl4es_x11/libGL.so*
cp work/weston/lib_aarch64/graphics/gl4es_x11/libGL.so deps/aarch64/lib/libGL.so
```

## 3. Fetch G-Engine and build

```bash
./scripts/fetch_engine.sh     # clones upstream into work/gengine at commit cb71f5e
./scripts/build_gk3.sh        # applies patches/*, cmake cross-build -> port/gk3/gk3
```

`scripts/build_gk3.sh` applies the patches in this order:
`patches/audio/audio.patch`, `patches/gl/graphics.patch`, `patches/compat/diagnostics.patch`,
`patches/compat/filesystem-dtype.patch`, `patches/compat/soundtrack-wait-typos.patch`,
`patches/diag/cache-invalidate-and-trace.patch`.
Set `STRIP=1` to strip the binary (smaller; keep it unstripped if you want crash backtraces).
`CMAKE` can be set to point at a specific CMake binary.

## 4. Assemble the SD-card layout

```bash
WESTON_PKG=/path/to/weston_pkg_0.2.squashfs \
GK3_DATA_DIR=/path/to/your/GK3/Data \
./scripts/assemble_port.sh
```

This creates `dist/sd/` with `Data/ports/gk3.sh`, `Data/ports/gk3/` (binary, `libs.aarch64/`,
`Assets/`, config, weston pack, and — if `GK3_DATA_DIR` was given — the game's `.brn/.bik/.avi`
files) and `Ports/portmaster-gk3/`. Copy `dist/sd/.` to the SD card root (use `cp -rL` or `rsync -aL`;
exFAT has no symlinks, so all libs are copied as real files).

`GK3_DATA_DIR` is optional: without it, `gamedata/` gets only a README telling you what to copy.

## 5. Release packaging

The release zip is simply the SD-card layout (`dist/sd/`) **without** `gamedata/` game files (an empty
`gamedata/` folder with a README is fine), plus a copy of this `README.md` at the root. Game files must
never be committed to the repository or bundled in releases.
