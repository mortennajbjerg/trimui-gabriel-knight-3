# Technical notes

TrimUI Smart Pro S (TG5050): Allwinner A523 (aarch64), Mali GPU without desktop OpenGL, 1 GB RAM,
1280×720, NextOS with glibc 2.33 and an exFAT SD card. The port runs **G-Engine**, the open-source
C++17/SDL2/OpenGL rewrite of Gabriel Knight 3, natively on the device.

## What was changed in G-Engine

All source changes live in `patches/` (applied on top of upstream commit `cb71f5e`):

- **Audio (`patches/audio/`)** — FMOD is not available for aarch64 Linux, so G-Engine's audio output
  was moved to a small SDL2 software mixer with FFmpeg-based WAV/MP3 decoding (`-DUSE_SDL_AUDIO=ON`),
  voice channel handles with serials, and a silent fallback when no audio device is available.
- **Graphics (`patches/gl/`)** — gl4es (OpenGL → GLES2) only supports GL 2.1/GLSL 1.20. The shader
  path falls back to `#version 120` with `attribute/varying/texture2D/gl_FragColor` when gl4es is
  detected; shaders avoid `#elif`, `defined(...)` and uniform initializers (gl4es' GLSL preprocessor
  does not handle them); GL 3.3 → 2.1 context retry; ImGui GL loader guards.
- **Compatibility (`patches/compat/`)** — `d_type == DT_UNKNOWN` fallback for exFAT, unbuffered logs
  and a SIGSEGV backtrace handler (the device has no gdb), minor soundtrack typos in the original data.
- **Display / GL state (`patches/diag/`)** —
  - `GLState::InvalidateCache()` after every `SDL_GL_SwapWindow()`. The PortMaster runtime's
    `crusty` GLX layer draws a cursor sprite during swap (`CRUSTY_SHOW_CURSOR=1`) and leaves
    `glBindVertexArray(0)` + its own texture bound. G-Engine's cached VAO/texture bindings then went
    stale and every frame after the first was drawn with an empty VAO (invisible geometry, black
    screen). Invalidating the cache after swap fixes it.
  - Env-gated render diagnostics (`GK3_TRACE_RENDER=1`, `GK3_FLASH_TEST=1`) and `CRUSTY_FPS=1` support.

## Runtime

`port/gk3.sh` (PortMaster-style launcher, runs from `/mnt/SDCARD/Data/ports/gk3`):

1. Mounts `weston_pkg.squashfs` at `/tmp/wstn` (PortMaster `weston_pkg_0.2` runtime: Weston, Xwayland,
   `crusty` GLX/EGL loader, gl4es).
2. Runs `westonwrap.sh headless noop kiosk crusty_glx_gl4es … run_inner.sh`. Headless Weston only
   provides Wayland/Xwayland sockets; `crusty`'s SDL2 backend (firmware SDL2 / KMSDRM) owns the
   display, gl4es translates GL to GLES2 and `glXSwapBuffers` is routed through crusty.
   `WAYLAND_DISPLAY=` (empty) prevents the SDL2 backend from becoming a Wayland client of the
   headless compositor; `CRUSTY_SHOW_CURSOR=1` draws the mouse cursor (G-Engine's own cursor is an
   X11 cursor, invisible under headless Weston); `CRUSTY_BLOCK_INPUT=1` keeps crusty from fighting
   `gptokeyb2`.
3. `run_inner.sh` seeds `Prefs.ini` (1280×720 fullscreen), binds `conf/save/` to the engine's pref
   path, sets `SDL_AUDIODRIVER=alsa`, adds the bundled `libs.aarch64/`, and starts `gk3` with
   `cwd = Data/ports/gk3`. `GK3.ini` sets `Data Directory = gamedata`.
4. Gamepad → mouse/keyboard is mapped by `gptokeyb2` with `gk3.gptk`.

Supporting files: `port/gk3/Assets/` comes from G-Engine upstream (small text/shape assets plus the
patched `Uber.glsl`); `libs.aarch64/` contains the SDL2 2.26.2 (X11/ALSA), GLEW, FFmpeg, libpng, zlib
and C++ runtime shared objects as real files (exFAT has no symlinks).

## Device test history (summary)

1. No desktop GL: **gl4es** via the PortMaster runtime.
2. No aarch64 FMOD: **SDL2** software mixer.
3. gl4es' GLSL preprocessor rejects `#elif`/`defined(...)` and uniform initializers: GLSL 1.20-safe
   shaders.
4. Display: **`headless noop` + `crusty_glx_gl4es`** (the combination used by working PortMaster
   ports on this device; a `drm gl` Weston backend fights crusty for DRM → pageflip `EBUSY`).
5. `CRUSTY_SHOW_CURSOR=1` exposes a GL-state cache bug in G-Engine: fixed by invalidating the
   `GLState` cache after swap (see above).
