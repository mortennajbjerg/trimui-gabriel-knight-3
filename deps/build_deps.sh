#!/bin/bash
# Reproducible cross-build of aarch64 dependencies for G-Engine / GK3.
#
# Installs into deps/aarch64/{include,lib}:
#   zlib 1.3.1, libpng 1.6.47, SDL2 2.26.2, GLEW 2.1.0,
#   FFmpeg 8.1.2 (avcodec/avformat/avutil/swresample/swscale, gengine configure)
#
# Idempotent: each component is skipped if its installed library exists.
# Run with FORCE=1 to rebuild everything from scratch.
# Downloads are verified by sha256 and deleted after a successful build.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
TC="$ROOT/toolchain/aarch64"
CROSS="$TC/bin/aarch64-linux-"
CROSS_BR="$TC/bin/aarch64-buildroot-linux-gnu-"
SYSROOT="$TC/aarch64-buildroot-linux-gnu/sysroot"
PREFIX="$HERE/aarch64"
BUILD="$HERE/build"
SRC="$HERE/sources"
JOBS="$(nproc)"

if [ ! -x "${CROSS}gcc" ]; then
    echo "ERROR: cross toolchain not found at $TC (see docs/BUILD.md)" >&2
    exit 1
fi

if [ "${FORCE:-0}" = "1" ]; then
    echo "FORCE=1: removing $PREFIX, $BUILD, $SRC"
    rm -rf "$PREFIX" "$BUILD" "$SRC"
fi
mkdir -p "$PREFIX/include" "$PREFIX/lib" "$BUILD" "$SRC"

# Minimal GLU shim: <GL/glew.h> includes <GL/glu.h> unless GLEW_NO_GLU is
# defined. G-Engine does not use GLU; gl4es/GLES has no GLU library.
mkdir -p "$PREFIX/include/GL"
cat > "$PREFIX/include/GL/glu.h" <<'EOF'
/* Minimal GLU header shim for cross builds.
 * GLEW's <GL/glew.h> includes <GL/glu.h> unless GLEW_NO_GLU is defined.
 * G-Engine does not call GLU, and gl4es/GLES provides no GLU library.
 * Defining GLEW_NO_GLU is preferred; this header keeps plain builds working.
 */
#ifndef __glu_h__
#define __glu_h__
#ifdef __cplusplus
extern "C" {
#endif
/* No GLU functions are provided. */
#ifdef __cplusplus
}
#endif
#endif /* __glu_h__ */
EOF

fetch() {
    local name="$1" url="$2" sha="$3"
    local dest="$SRC/$name"
    if [ ! -f "$dest" ]; then
        echo ">> downloading $url"
        curl -fL --retry 3 -o "$dest" "$url"
    fi
    echo "$sha  $dest" | sha256sum -c - >/dev/null
}

# ---------------------------------------------------------------- zlib 1.3.1
if [ ! -f "$PREFIX/lib/libz.so.1.3.1" ]; then
    echo "== building zlib 1.3.1 =="
    fetch zlib-1.3.1.tar.gz \
        https://github.com/madler/zlib/releases/download/v1.3.1/zlib-1.3.1.tar.gz \
        9a93b2b7dfdac77ceba5a558a580e74667dd6fede4585b91eefb60f03b72df23
    rm -rf "$BUILD/zlib-1.3.1"
    tar xzf "$SRC/zlib-1.3.1.tar.gz" -C "$BUILD"
    (
        cd "$BUILD/zlib-1.3.1"
        CC="${CROSS}gcc" AR="${CROSS}ar" RANLIB="${CROSS}ranlib" \
            ./configure --prefix="$PREFIX" --shared
        make -j"$JOBS"
        make install
    )
    rm -f "$SRC/zlib-1.3.1.tar.gz"
    rm -rf "$BUILD/zlib-1.3.1"
else
    echo "-- zlib already installed"
fi

# -------------------------------------------------------------- libpng 1.6.47
if [ ! -f "$PREFIX/lib/libpng16.so.16.47.0" ]; then
    echo "== building libpng 1.6.47 =="
    fetch libpng-1.6.47.tar.xz \
        https://download.sourceforge.net/libpng/libpng-1.6.47.tar.xz \
        b213cb381fbb1175327bd708a77aab708a05adde7b471bc267bd15ac99893631
    rm -rf "$BUILD/libpng-1.6.47"
    tar xJf "$SRC/libpng-1.6.47.tar.xz" -C "$BUILD"
    (
        cd "$BUILD/libpng-1.6.47"
        CC="${CROSS}gcc" AR="${CROSS}ar" RANLIB="${CROSS}ranlib" \
        CPPFLAGS="-I$PREFIX/include" LDFLAGS="-L$PREFIX/lib" \
            ./configure --host=aarch64-linux-gnu --prefix="$PREFIX" \
            --disable-static --enable-shared
        make -j"$JOBS"
        make install
    )
    rm -f "$SRC/libpng-1.6.47.tar.xz"
    rm -rf "$BUILD/libpng-1.6.47"
else
    echo "-- libpng already installed"
fi

# --------------------------------------------------------------- SDL2 2.26.2
if [ ! -f "$PREFIX/lib/libSDL2-2.0.so.0.2600.2" ]; then
    echo "== building SDL2 2.26.2 =="
    fetch SDL2-2.26.2.tar.gz \
        https://github.com/libsdl-org/SDL/releases/download/release-2.26.2/SDL2-2.26.2.tar.gz \
        95d39bc3de037fbdfa722623737340648de4f180a601b0afad27645d150b99e0
    rm -rf "$BUILD/SDL2-2.26.2" "$BUILD/sdl2-build" "$BUILD/focal-headers" "$BUILD/sdl2-stublib"
    tar xzf "$SRC/SDL2-2.26.2.tar.gz" -C "$BUILD"

    # SDL2 2.26 dynamically loads X11, GLX and ALSA at runtime (dlopen).
    # Header files (arch-independent) are extracted from Ubuntu 20.04 focal
    # arm64 -dev debs for build time only; no X11/ALSA/GL libs are linked.
    mkdir -p "$BUILD/focal-debs" "$BUILD/focal-headers" "$BUILD/sdl2-stublib"
    fetch_focal() {
        local fn="$1" sha="$2"
        local dest="$BUILD/focal-debs/$fn"
        local url="http://ports.ubuntu.com/ubuntu-ports/$3"
        [ -f "$dest" ] || curl -fL --retry 3 -o "$dest" "$url"
        echo "$sha  $dest" | sha256sum -c - >/dev/null
        dpkg-deb -x "$dest" "$BUILD/focal-headers"
    }
    fetch_focal libasound2-dev_1.2.2-2.1_arm64.deb \
        149f0c782ad3be1a716cf2463f0bc9f8cc11bb0423381f73221d8bc5bbbb7ac6 \
        pool/main/a/alsa-lib/libasound2-dev_1.2.2-2.1_arm64.deb
    fetch_focal libgl-dev_1.3.1-1_arm64.deb \
        a6663cfb40ebb9ec76f3576640cf064d3681396ea75ecd622eb1519c7852f3dd \
        pool/main/libg/libglvnd/libgl-dev_1.3.1-1_arm64.deb
    fetch_focal libglx-dev_1.3.1-1_arm64.deb \
        8da0c32ab82309449b5386176236f2e20079f76b59c95ee00cf8a20836d81ad0 \
        pool/main/libg/libglvnd/libglx-dev_1.3.1-1_arm64.deb
    fetch_focal libx11-dev_1.6.9-2ubuntu1_arm64.deb \
        b79885f08812a13979d057e2612232c750ba451a92a7373c577863607762daa8 \
        pool/main/libx/libx11/libx11-dev_1.6.9-2ubuntu1_arm64.deb
    fetch_focal libxau-dev_1.0.9-0ubuntu1_arm64.deb \
        69c8db9a78e55302ba359b889c1be9d0c901d7bc13cef8776cb9119f5125b465 \
        pool/main/libx/libxau/libxau-dev_1.0.9-0ubuntu1_arm64.deb
    fetch_focal libxcursor-dev_1.2.0-2_arm64.deb \
        1b2a7dfdfe01172a08be289e6fe74f26b5bca28909b777d05e8d003444c23fdc \
        pool/main/libx/libxcursor/libxcursor-dev_1.2.0-2_arm64.deb
    fetch_focal libxdmcp-dev_1.1.3-0ubuntu1_arm64.deb \
        a9eac5abd4448b231934e8bf6a73336c708ffeabe71b18092c2629af870d4179 \
        pool/main/libx/libxdmcp/libxdmcp-dev_1.1.3-0ubuntu1_arm64.deb
    fetch_focal libxext-dev_1.3.4-0ubuntu1_arm64.deb \
        243aa15dff944f0cdec34d4afa316bd03521463adbdc4dbebb5ed2ef9fd94c1c \
        pool/main/libx/libxext/libxext-dev_1.3.4-0ubuntu1_arm64.deb
    fetch_focal libxfixes-dev_5.0.3-2_arm64.deb \
        72f06df3270571979bdf4ff4950c69ef2d28bea5300f086731cb070534048aeb \
        pool/main/libx/libxfixes/libxfixes-dev_5.0.3-2_arm64.deb
    fetch_focal libxi-dev_1.7.10-0ubuntu1_arm64.deb \
        bc8436087da23c32ec30e156fefb5964a68bb8c429c5cb15e1154ef30ba20997 \
        pool/main/libx/libxi/libxi-dev_1.7.10-0ubuntu1_arm64.deb
    fetch_focal libxinerama-dev_1.1.4-2_arm64.deb \
        81f6e67355ca2a9db2f34d400f196b5a14b8134ca06a8afc0a6d7308a5b01868 \
        pool/main/libx/libxinerama/libxinerama-dev_1.1.4-2_arm64.deb
    fetch_focal libxrandr-dev_1.5.2-0ubuntu1_arm64.deb \
        e4c31d7b28bf8936e1dfdfd54cff688f6d32bcd82ecdb35ce4d615409d6c7139 \
        pool/main/libx/libxrandr/libxrandr-dev_1.5.2-0ubuntu1_arm64.deb
    fetch_focal libxrender-dev_0.9.10-1_arm64.deb \
        c987f23fbe7ff13f1c7f41f9b63e2cb6345777f3da37c55e9edf181939904ae0 \
        pool/main/libx/libxrender/libxrender-dev_0.9.10-1_arm64.deb
    fetch_focal libxss-dev_1.2.3-1_arm64.deb \
        1073e908e420bdca05d2ffc887517028971f94e67d17cca47ef71f18c356eb4e \
        pool/main/libx/libxss/libxss-dev_1.2.3-1_arm64.deb
    fetch_focal mesa-common-dev_20.0.4-2ubuntu1_arm64.deb \
        65aeee78437580b4125cff39f7a87d1ec40e8f638ba589f5886be3b234582eb5 \
        pool/main/m/mesa/mesa-common-dev_20.0.4-2ubuntu1_arm64.deb
    fetch_focal x11proto-dev_2019.2-1ubuntu1_all.deb \
        4144072931cbfbb422b465ae4775ce906d01ea816d432ed820b301e08cfef975 \
        pool/main/x/xorgproto/x11proto-dev_2019.2-1ubuntu1_all.deb
    fetch_focal xtrans-dev_1.4.0-1_all.deb \
        45277c51d5d83db351b61859314b59595c9626ac372fbb2fc0d5542e169d9086 \
        pool/main/x/xtrans/xtrans-dev_1.4.0-1_all.deb

    # Link-test stubs only (never installed): configure/link checks need
    # -lX11 / -lasound, while the final SDL2 dlopens the real sonames.
    STUB="$BUILD/sdl2-stublib"
    cat > "$BUILD/sdl2-stub.c" <<'EOF'
void XrmInitialize(void) {}
int XkbKeycodeToKeysym(void) { return 0; }
int snd_ctl_open(void) { return 0; }
void *XcursorImageCreate(void) { return 0; }
void *XOpenDevice(void) { return 0; }
int XFixesCreatePointerBarrier(void) { return 0; }
int XRRQueryExtension(void) { return 0; }
int XScreenSaverSuspend(void) { return 0; }
EOF
    for so in libX11.so.6 libXext.so.6 libXcursor.so.1 libXi.so.6 \
              libXfixes.so.3 libXrandr.so.2 libXrender.so.1 libXss.so.1 \
              libXinerama.so.1 libasound.so.2; do
        "${CROSS}gcc" -shared -fPIC -Wl,-soname,"$so" \
            -o "$STUB/$so" "$BUILD/sdl2-stub.c"
    done
    for base in X11 Xext Xcursor Xi Xfixes Xrandr Xrender Xss Xinerama asound; do
        ln -sf "$(basename "$(ls "$STUB"/lib$base.so.* | head -1)")" "$STUB/lib$base.so"
    done

    mkdir -p "$BUILD/sdl2-build"
    (
        cd "$BUILD/sdl2-build"
        CC="${CROSS}gcc" CXX="${CROSS}g++" AR="${CROSS}ar" \
        RANLIB="${CROSS}ranlib" STRIP="${CROSS}strip" \
        CPPFLAGS="-I$BUILD/focal-headers/usr/include" \
        LDFLAGS="-L$STUB" \
            ../SDL2-2.26.2/configure \
            --host=aarch64-linux-gnu --build=x86_64-linux-gnu \
            --prefix="$PREFIX" --disable-static --enable-shared --disable-rpath \
            --enable-video-x11 --enable-x11-shared \
            --enable-alsa --enable-alsa-shared \
            --x-includes="$BUILD/focal-headers/usr/include" \
            --x-libraries="$STUB" \
            --disable-video-wayland --disable-video-vulkan \
            --disable-video-vivante --disable-pulseaudio \
            --disable-pipewire --disable-jack --disable-esd --disable-arts \
            --disable-nas --disable-sndio --disable-libsamplerate --disable-ime \
            --disable-ibus --disable-fcitx --disable-dbus --disable-libudev \
            --disable-hidapi --disable-oss
        make -j"$JOBS"
        make install
    )
    rm -f "$SRC/SDL2-2.26.2.tar.gz"
    rm -rf "$BUILD/SDL2-2.26.2" "$BUILD/sdl2-build" \
           "$BUILD/focal-headers" "$BUILD/focal-debs" \
           "$BUILD/sdl2-stublib" "$BUILD/sdl2-stub.c"
else
    echo "-- SDL2 already installed"
fi

# ---------------------------------------------------------------- GLEW 2.1.0
if [ ! -f "$PREFIX/lib/libGLEW.so.2.1.0" ]; then
    echo "== building GLEW 2.1.0 =="
    fetch glew-2.1.0.tgz \
        https://github.com/nigels-com/glew/releases/download/glew-2.1.0/glew-2.1.0.tgz \
        04de91e7e6763039bc11940095cd9c7f880baba82196a7765f727ac05a993c95
    rm -rf "$BUILD/glew-2.1.0" "$BUILD/x11-stub"
    tar xzf "$SRC/glew-2.1.0.tgz" -C "$BUILD"
    # GLEW's glew.c includes glxew.h which needs a few X11 types. These stubs
    # are compile-time only; no X11 headers/libs are installed or shipped.
    mkdir -p "$BUILD/x11-stub/X11"
    cat > "$BUILD/x11-stub/X11/Xlib.h" <<'EOF'
#ifndef _X11_STUB_XLIB_H
#define _X11_STUB_XLIB_H
typedef unsigned long XID;
typedef XID Window;
typedef XID Pixmap;
typedef XID Font;
typedef XID Colormap;
typedef unsigned char Bool;
typedef int Status;
typedef struct _XDisplay Display;
typedef struct { int dummy; } XVisualInfo;
#endif
EOF
    printf '#ifndef _X11_STUB_XUTIL_H\n#define _X11_STUB_XUTIL_H\n#include <X11/Xlib.h>\n#endif\n' \
        > "$BUILD/x11-stub/X11/Xutil.h"
    printf '#ifndef _X11_STUB_XMD_H\n#define _X11_STUB_XMD_H\n#include <X11/Xlib.h>\n#endif\n' \
        > "$BUILD/x11-stub/X11/Xmd.h"
    (
        cd "$BUILD/glew-2.1.0"
        "${CROSS}gcc" -O2 -fPIC -DGLEW_NO_GLU \
            -Iinclude -I"$BUILD/x11-stub" -c src/glew.c -o glew.o
        # Deliberately do not link -lGL: on device gl4es provides libGL.so.1
        # and resolves the remaining glX* symbols at runtime.
        "${CROSS}gcc" -shared -Wl,-soname,libGLEW.so.2.1 \
            -o libGLEW.so.2.1.0 glew.o -ldl
        "${CROSS}ar" rcs libGLEW.a glew.o
        "${CROSS}strip" --strip-unneeded libGLEW.so.2.1.0
        mkdir -p "$PREFIX/include/GL"
        cp include/GL/*.h "$PREFIX/include/GL/"
        cp libGLEW.so.2.1.0 libGLEW.a "$PREFIX/lib/"
        ln -sf libGLEW.so.2.1.0 "$PREFIX/lib/libGLEW.so.2.1"
        ln -sf libGLEW.so.2.1.0 "$PREFIX/lib/libGLEW.so"
    )
    rm -f "$SRC/glew-2.1.0.tgz"
    rm -rf "$BUILD/glew-2.1.0" "$BUILD/x11-stub"
else
    echo "-- GLEW already installed"
fi

# -------------------------------------------------------------- FFmpeg 8.1.2
if [ ! -f "$PREFIX/lib/libavcodec.so.62.28.102" ]; then
    echo "== building FFmpeg 8.1.2 =="
    fetch ffmpeg-8.1.2.tar.xz \
        https://ffmpeg.org/releases/ffmpeg-8.1.2.tar.xz \
        464beb5e7bf0c311e68b45ae2f04e9cc2af88851abb4082231742a74d97b524c
    rm -rf "$BUILD/ffmpeg-8.1.2"
    tar xJf "$SRC/ffmpeg-8.1.2.tar.xz" -C "$BUILD"
    (
        cd "$BUILD/ffmpeg-8.1.2"
        # Mirrors work/gengine/Libraries/ffmpeg/build.sh (Linux args), but
        # cross-compiled with the Bootlin glibc 2.31 sysroot.
        ./configure --prefix="$PREFIX" \
            --enable-cross-compile --arch=aarch64 --target-os=linux \
            --cross-prefix="$CROSS_BR" --sysroot="$SYSROOT" \
            --disable-static --enable-shared --enable-small \
            --disable-doc --disable-avdevice --disable-avfilter --disable-network \
            --disable-debug --disable-programs --disable-indevs --disable-outdevs \
            --disable-filters --disable-encoders --disable-muxers --disable-hwaccels \
            --disable-bsfs --disable-protocols --enable-protocol=file \
            --disable-demuxers --enable-demuxer=bink,avi,mpegps,mpegvideo,mp3 \
            --disable-decoders \
            --enable-decoder=bink,binkaudio_rdft,msrle,pcm_s16le,cinepak,mpeg1video,mpeg2video,mp1,mp2,mp3 \
            --disable-parsers --enable-parser=mpegvideo,mpegaudio,mpeg4video,pcm \
            --disable-autodetect --extra-cflags="-O2"
        make -j"$JOBS"
        make install
    )
    rm -f "$SRC/ffmpeg-8.1.2.tar.xz"
    rm -rf "$BUILD/ffmpeg-8.1.2"
else
    echo "-- FFmpeg already installed"
fi

# Post-processing: remove libtool archives, strip debug info, add glew.pc.
rm -f "$PREFIX/lib"/*.la
for f in "$PREFIX/lib/libz.so.1.3.1" \
         "$PREFIX/lib/libpng16.so.16.47.0" \
         "$PREFIX/lib/libSDL2-2.0.so.0.2600.2"; do
    [ -f "$f" ] && "${CROSS}strip" --strip-unneeded "$f"
done
mkdir -p "$PREFIX/lib/pkgconfig"
cat > "$PREFIX/lib/pkgconfig/glew.pc" <<EOF
prefix=$PREFIX
exec_prefix=\${prefix}
libdir=\${exec_prefix}/lib
includedir=\${prefix}/include

Name: glew
Description: The OpenGL Extension Wrangler library
Version: 2.1.0
Cflags: -I\${includedir}
Libs: -L\${libdir} -lGLEW
EOF

# Cleanup build tree and any leftover tarballs (disk is tight on the host).
rm -rf "$BUILD" "$SRC"

echo "Dependencies installed in $PREFIX"
echo "Run $HERE/verify_deps.sh to check ELF architecture and glibc symbols."
