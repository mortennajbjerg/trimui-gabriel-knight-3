# Third-party components and credits

This project builds on the work of many people. Thank you.

## Engine and game

| Component | Author / source | License | Notes |
|---|---|---|---|
| **G-Engine** | Clark Kromenak (`kromenak`) — https://github.com/kromenak/gengine | GPL-3.0 | Upstream commit `cb71f5e21a7e3bced91b841f906ead6f9c6bad81`. Patched by this project (`patches/`). |
| **Gabriel Knight 3: Blood of the Sacred, Blood of the Damned** | © 1999 Sierra On-Line / Activision | Proprietary | **Not included.** You must own the game and copy its `Data` files yourself (`.brn`, `.bik`, `.avi`). |

The README banner includes an in-game Gabriel Knight 3 screenshot (© Sierra On-Line / Activision), used solely to illustrate the port.

Bundled inside G-Engine itself and used by this port:

| Component | Author | License |
|---|---|---|
| SDL2 | Sam Lantinga and contributors — https://www.libsdl.org/ | zlib |
| FFmpeg | FFmpeg team — https://ffmpeg.org/ | LGPL-2.1-or-later (built without `--enable-gpl`) |
| GLEW | Nigel Stewart and contributors — http://glew.sourceforge.net/ | Modified BSD / MIT |
| libpng | PNG Development Group — http://www.libpng.org/ | libpng license |
| zlib | Jean-loup Gailly, Mark Adler — https://zlib.net/ | zlib |
| Dear ImGui | Omar Cornut — https://github.com/ocornut/imgui | MIT |
| stb | Sean Barrett — https://github.com/nothings/stb | Public domain / MIT |
| minilzo | Markus F. X. J. Oberhumer — http://www.oberhumer.com/opensource/lzo/ | LZO license |
| utfcpp | Nemanja Trifunovic — https://github.com/nemtrif/utfcpp | Boost Software License 1.0 |
| Catch2 (unit tests only) | Catch2 authors | BSL-1.0 |

## Device runtime and graphics translation

| Component | Author / source | License |
|---|---|---|
| **PortMaster** | PortMaster team — https://portmaster.games/ | (PortMaster's own license; used, not bundled in source repo) |
| **weston_pkg runtime** (`weston_pkg_0.2.squashfs`: Weston, Xwayland, crusty, gl4es integration) | BinaryCounter / PortMaster — MIT (see `port/gk3/licenses/westonpack-LICENSE.txt`) | MIT, plus the licenses of its contents (Weston/Xwayland/Mesa: MIT; gl4es: MIT) |
| **gl4es** | ptitSeb — https://github.com/ptitSeb/gl4es | MIT |
| **Weston / Wayland** | Collabora, Intel, Samsung and contributors | MIT |
| **Xwayland / X.Org** | X.Org Foundation and contributors | MIT |
| **Mesa** (software fallback in weston pack) | Mesa contributors | MIT |
| **gptokeyb2** | PortMaster project | MIT/GPL as distributed with PortMaster |

## Build tooling

| Component | Author / source | License |
|---|---|---|
| Bootlin aarch64 toolchain (`aarch64--glibc--stable-2020.08-1`) | Bootlin — https://toolchains.bootlin.com/ | GPL-3.0 (toolchain components) with GCC Runtime Library Exception |
| CMake | Kitware — https://cmake.org/ | BSD-3-Clause |
| GCC / libstdc++ / libgcc_s | Free Software Foundation | GPL-3.0 with GCC Runtime Library Exception |
| innoextract (optional, for unpacking the GOG installer) | Daniel Scharrer — https://constexpr.org/innoextract/ | zlib |

## Port-specific credits

- Porting, cross-compilation setup, SDL2 audio backend, gl4es/GLSL compatibility patches, launcher,
  packaging and device testing: Morten Najbjerg (`mortennajbjerg`).
- This port reuses the same runtime approach as the PortMaster ports for this device
  (`weston_pkg` + `westonwrap.sh headless noop kiosk crusty_glx_gl4es`); thanks to the PortMaster
  contributors whose launchers served as reference.

## License of this repository

All original code, patches and scripts here are released under **GPL-3.0** (see `LICENSE`), which is
required by G-Engine's license. The game itself and its data files are not distributed here or in any
release; see the table above.
