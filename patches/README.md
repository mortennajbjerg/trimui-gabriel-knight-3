# Patches

Unified diffs against G-Engine upstream commit `cb71f5e21a7e3bced91b841f906ead6f9c6bad81`
(https://github.com/kromenak/gengine). Apply in this order (also done by `scripts/build_gk3.sh`):

| # | Patch | Purpose |
|---|---|---|
| 1 | `audio/audio.patch` | Replace FMOD with an SDL2 software mixer + FFmpeg WAV/MP3 decoding (`USE_SDL_AUDIO`); voice handles, silent mode fallback, null-safe shutdown |
| 2 | `gl/graphics.patch` | gl4es/GL 2.1 support: GLSL 1.20 path in `Assets/Uber.glsl`, GL 3.3→2.1 context retry, gl4es detection, uniform defaults applied after link, pre-load all shader variants, ImGui GL loader guards |
| 3 | `compat/diagnostics.patch` | Unbuffered `stdout`/`stderr`/`GK3.log` and SIGSEGV/SIGBUS/SIGABRT backtrace handler |
| 4 | `compat/filesystem-dtype.patch` | `d_type == DT_UNKNOWN` fallback for exFAT/FAT filesystems |
| 5 | `compat/soundtrack-wait-typos.patch` | Handle `MisWaitMS`/`MinDistWaitMS` typos in original soundtrack files |
| 6 | `diag/cache-invalidate-and-trace.patch` | `GLState::InvalidateCache()` after `SDL_GL_SwapWindow()` (crusty cursor sprite leaks VAO 0 + texture), cubemap texture-unit cache fix, `gAlphaTest` default, env-gated render diagnostics |
