# Gabriel Knight 3 — TrimUI Smart Pro S (G-Engine port)

![Gabriel Knight 3 running on a TrimUI Smart Pro S](docs/banner.png)

A native aarch64 port of *Gabriel Knight 3: Blood of the Sacred, Blood of the Damned* for the
**TrimUI Smart Pro S** (Allwinner A523, NextOS), powered by the open-source
[G-Engine](https://github.com/kromenak/gengine) rewrite and packaged as a PortMaster-style port.

- Native aarch64 engine — no emulation, no Wine.
- 1280×720 fullscreen, SDL2 audio (no FMOD), OpenGL via gl4es + the PortMaster `weston_pkg` runtime.
- Gamepad mapped to mouse/keyboard with `gptokeyb2`; menu entry: **Ports → Gabriel Knight 3**.
- **No game data is included** — you must own Gabriel Knight 3 (GOG or Steam) and copy its data files yourself.

> **Vibecoded — use at your own risk.** This port was built largely by AI coding agents with human
> direction and testing. It works on the tested device, but it comes as-is with no warranty or
> support: back up your SD card and save files before trying it.
>
## Requirements

- TrimUI Smart Pro S (TG5050) running NextOS — the only device tested. (glibc 2.33, aarch64, 1280×720)
- [PortMaster](https://portmaster.games/) installed at `/mnt/SDCARD/Apps/PortMaster/PortMaster`.
- Your own legal copy of Gabriel Knight 3 (GOG or Steam).
- SD card (exFAT or FAT32) with ~1.5 GB free for the game data.
- For the GOG offline installer: [innoextract](https://constexpr.org/innoextract/) on your PC.

## Install

1. Download the latest release zip (`gk3-trimui-vX.Y.Z.zip`) from the **Releases** page.
2. Extract it to the **root of the SD card**, so these paths exist:
   ```
   Data/ports/gk3.sh
   Data/ports/gk3/
   Ports/portmaster-gk3/
   ```
3. Copy **your own** Gabriel Knight 3 data files into `Data/ports/gk3/gamedata/`:
   - **GOG offline installer** (`setup_gabriel_knight3_*.exe`):
     ```
     innoextract -d gk3 setup_gabriel_knight3_2.0.0.11.exe
     cp gk3/app/Data/*.brn gk3/app/Data/*.bik gk3/app/Data/*.avi \
        /run/media/<you>/<SDCARD>/Data/ports/gk3/gamedata/
     ```
     (Depending on the installer/version the files may land in `gk3/Data/` instead of `gk3/app/Data/`.)
   - **Steam / installed PC copy**: copy all `.brn`, `.bik` and `.avi` files from the game's `Data/`
     folder into `Data/ports/gk3/gamedata/`.
   - That is **48 files**: 8 `.brn`, 26 `.bik`, 14 `.avi` (~1.4 GB). `core.brn` must be present.
4. Put the SD card back in the device and launch **Ports → Gabriel Knight 3**.
   Saves and settings are stored in `Data/ports/gk3/conf/save/`.

## Controls

| Button | Action |
|---|---|
| D-pad / left stick | Move cursor |
| A | Left click |
| B | Right click |
| X | Slow cursor |
| Y | Space |
| L1 / R1 | Mouse wheel up / down |
| Start / Back | Esc |

Remap in `Data/ports/gk3/gk3.gptk` if you like.

## What's in the release zip

The built engine (`gk3`), runtime libraries, the port launcher/config, G-Engine's small `Assets/`
support files, and the unmodified PortMaster `weston_pkg` runtime. The launcher mounts the weston pack
and runs the engine through `westonwrap.sh headless noop kiosk crusty_glx_gl4es` (Xwayland + gl4es),
with the gamepad mapped via `gptokeyb2`. Technical notes: [docs/TECHNICAL.md](docs/TECHNICAL.md).

## Build from source

See [docs/BUILD.md](docs/BUILD.md): fetch G-Engine at commit `cb71f5e`, apply the patches in
`patches/`, cross-compile with Bootlin aarch64 glibc 2.31 + the dependency script in `deps/`, then run
`scripts/assemble_port.sh`.

## Troubleshooting

- Logs: `Data/ports/gk3/log.txt`, `game.log`, `GK3.log`, `weston.log`.
- **"Game data missing"** → copy the 48 data files into `Data/ports/gk3/gamedata/` (must include `core.brn`).
- **Ports tab is empty** → the device uses `trimui-port-mode = ports`; for `roms` mode use the
  `Roms/PORTS/gk3.sh` launcher (also in the zip).
- PortMaster should be installed: its `control.txt`, `gptokeyb2` and helpers are used by the launcher
  (it also has a built-in fallback).

## Credits

- **[G-Engine](https://github.com/kromenak/gengine)** by Clark Kromenak (`kromenak`) and contributors —
  the engine that makes this possible (GPL-3.0).
- **PortMaster** team and **BinaryCounter** — PortMaster and the `weston_pkg` runtime
  (Weston, Xwayland, crusty GLX/EGL loader) used to run desktop GL/GLX apps on this device.
- **ptitSeb** — [gl4es](https://github.com/ptitSeb/gl4es), the OpenGL-to-GLES translation layer.
- **SDL2** (Sam Lantinga / contributors), **FFmpeg**, **GLEW**, **libpng**, **zlib**, **Dear ImGui**
  (Omar Cornut), **stb** (Sean Barrett), **minilzo**, **utfcpp** — see
  [THIRD_PARTY.md](THIRD_PARTY.md) for the full list and licenses.
- **Bootlin** cross-toolchain (Buildroot 2020.08-1), **CMake**, **GCC**, **innoextract** (Daniel Scharrer).
- Porting, patches and packaging for the TrimUI Smart Pro S: Morten Najbjerg (`mortennajbjerg`).

*Gabriel Knight 3: Blood of the Sacred, Blood of the Damned* © 1999 Sierra On-Line / Activision.
Game data is **not** included in this repository or its releases.

## License

The port code, patches and scripts in this repository are licensed under **GPL-3.0**, matching
G-Engine. See [LICENSE](LICENSE) and [THIRD_PARTY.md](THIRD_PARTY.md).
