#!/bin/bash
# Gabriel Knight 3 - G-Engine port launcher (TrimUI Smart Pro S / TG5050, NextOS)
#
# Installed on the SD card as:
#   Data/ports/gk3.sh          (this file)
#   Data/ports/gk3/            (engine binary, libs, GK3.ini, weston pack, gamedata)
#
# The engine is a native aarch64 SDL2/OpenGL executable. It runs inside a
# Weston/Xwayland session (weston_pkg.squashfs mounted at /tmp/wstn) using
# gl4es for OpenGL, exactly like the A New Beginning port.

XDG_DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}

# Locate PortMaster's control folder (TrimUI/NextOS puts it under Apps/PortMaster).
controlfolder=""
for cf in "/mnt/SDCARD/Apps/PortMaster/PortMaster" "/opt/system/Tools/PortMaster" \
          "/opt/tools/PortMaster" "$XDG_DATA_HOME/PortMaster" "/roms/ports/PortMaster"; do
  if [ -f "$cf/control.txt" ]; then controlfolder="$cf"; break; fi
done

if [ -n "$controlfolder" ]; then
  source "$controlfolder/control.txt"
  [ -f "${controlfolder}/mod_${CFW_NAME}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"
  # Make sure the TrimUI hook (HOME=/mnt/SDCARD/Data/home) is applied even if CFW_NAME differs.
  if [ "${CFW_NAME:-}" != "TrimUI" ] && [ -f "${controlfolder}/mod_TrimUI.txt" ]; then
    source "${controlfolder}/mod_TrimUI.txt"
  fi
  if declare -F get_controls >/dev/null 2>&1; then get_controls; fi
else
  echo "gk3.sh: PortMaster control folder not found; using built-in defaults"
  directory="mnt/SDCARD/Data"
fi

# Safe defaults when PortMaster helpers are unavailable (port still launches standalone).
: "${ESUDO:=}"
: "${ESUDOKILL:=-1}"
: "${GPTOKEYB2:=gptokeyb2}"
declare -F pm_show_error >/dev/null 2>&1 || pm_show_error() { echo "ERROR: $1"; }
declare -F pm_finish >/dev/null 2>&1 || pm_finish() { :; }
declare -F pm_platform_helper >/dev/null 2>&1 || pm_platform_helper() { :; }

# GAMEDIR: PortMaster's directory (mnt/SDCARD/Data) when available, else this script's folder.
SELF_DIR="$(cd -- "$(dirname -- "$0")" 2>/dev/null && pwd)"
if [ -n "${directory:-}" ]; then
  GAMEDIR="/${directory#/}/ports/gk3"
else
  GAMEDIR=""
fi
if [ -z "$GAMEDIR" ] || [ ! -d "$GAMEDIR" ]; then
  if [ -d "$SELF_DIR/gk3" ]; then GAMEDIR="$SELF_DIR/gk3"; else GAMEDIR="/mnt/SDCARD/Data/ports/gk3"; fi
fi

mkdir -p "$GAMEDIR" 2>/dev/null
cd "$GAMEDIR" || { echo "gk3.sh: cannot cd to $GAMEDIR"; exit 1; }

> "$GAMEDIR/log.txt" && exec > >(tee "$GAMEDIR/log.txt") 2>&1

echo "===== Gabriel Knight 3 launcher $(date '+%Y-%m-%d %H:%M:%S') ====="
echo "controlfolder=$controlfolder"
echo "GAMEDIR=$GAMEDIR directory=$directory CFW_NAME=$CFW_NAME DEVICE_ARCH=$DEVICE_ARCH"
echo "DISPLAY_WIDTH=${DISPLAY_WIDTH:-?} DISPLAY_HEIGHT=${DISPLAY_HEIGHT:-?}"
echo "HOME=$HOME GL4ES: $( [ -f "$GAMEDIR/libs.aarch64/libstdc++.so.6" ] && echo yes || echo no )"

# --- Sanity checks ---------------------------------------------------------
if [ ! -f "$GAMEDIR/gk3" ]; then
  pm_show_error "The G-Engine binary (gk3) is missing from ports/gk3. Copy the built port files (gk3, libs.aarch64, Data files) into ports/gk3 and launch again." --title "Port files missing"
  exit 1
fi

if [ ! -f "$GAMEDIR/weston_pkg.squashfs" ]; then
  pm_show_error "weston_pkg.squashfs is missing from ports/gk3. Copy it from the port package and launch again." --title "Weston pack missing"
  exit 1
fi

# Game data lives in ports/gk3/gamedata (GK3.ini sets "Data Directory = gamedata").
# If the user put the original Data folder next to the binary instead, that also works.
HAS_DATA=0
for D in "$GAMEDIR/gamedata" "$GAMEDIR/Data"; do
  if [ -f "$D/core.brn" ] || [ -f "$D/CORE.BRN" ] || [ -f "$D/Gk3demo.brn" ] || [ -f "$D/GK3DEMO.BRN" ]; then
    HAS_DATA=1
  fi
done
if [ "$HAS_DATA" -eq 0 ]; then
  pm_show_error "Copy the GK3 data files (all .brn, .bik and .avi files from the game's Data folder, including core.brn) into ports/gk3/gamedata, then launch again." --title "Game data missing"
  exit 1
fi

# --- Writable engine data (Prefs.ini, Save Games, Screenshots) -------------
# The engine writes to SDL_GetPrefPath("Sierra On-Line", "Gabriel Knight 3"),
# i.e. $XDG_DATA_HOME/Sierra On-Line/Gabriel Knight 3 (on ext4 HOME by default).
# Bind that directory to the SD card so saves and settings live with the port.
export XDG_DATA_HOME="$HOME/.local/share"
SAVEPATH="$XDG_DATA_HOME/Sierra On-Line/Gabriel Knight 3"
mkdir -p "$SAVEPATH" "$GAMEDIR/conf/save"
if command -v bind_directories >/dev/null 2>&1; then
  bind_directories "$SAVEPATH" "$GAMEDIR/conf/save"
  echo "bind_directories: $SAVEPATH -> $GAMEDIR/conf/save"
else
  echo "bind_directories not available; engine saves stay in $SAVEPATH"
fi

# Seed default settings (1280x720 fullscreen) on first launch only.
if [ ! -f "$SAVEPATH/Prefs.ini" ] && [ -f "$GAMEDIR/conf/Prefs.default.ini" ]; then
  cp "$GAMEDIR/conf/Prefs.default.ini" "$SAVEPATH/Prefs.ini"
  echo "Seeded default Prefs.ini (1280x720 fullscreen)"
fi

# --- Permissions -----------------------------------------------------------
$ESUDO chmod +x "$GAMEDIR/gk3" "$GAMEDIR/run_inner.sh" 2>/dev/null

# --- Mount the Weston pack (DRM display + Xwayland + gl4es) ----------------
WESTON="/tmp/wstn"
$ESUDO mkdir -p "$WESTON"
$ESUDO umount "$WESTON" 2>/dev/null
$ESUDO mount "$GAMEDIR/weston_pkg.squashfs" "$WESTON"
if [ ! -f "$WESTON/westonwrap.sh" ]; then
  pm_show_error "Could not mount weston_pkg.squashfs at $WESTON. Check the SD card and launch again." --title "Weston mount failed"
  exit 1
fi

export XDG_RUNTIME_DIR=/run/user/0
$ESUDO mkdir -p "$XDG_RUNTIME_DIR"
$ESUDO chmod 700 "$XDG_RUNTIME_DIR" 2>/dev/null

# --- Performance and memory tuning (same as the A New Beginning port) ------
for g in /sys/devices/system/cpu/cpu[0-9]*/cpufreq/scaling_governor; do
  echo performance | $ESUDO tee "$g" >/dev/null 2>&1
done
MAXF=$(cat /sys/devices/system/cpu/cpufreq/policy0/cpuinfo_max_freq 2>/dev/null)
[ -n "$MAXF" ] && echo "$MAXF" | $ESUDO tee /sys/devices/system/cpu/cpufreq/policy0/scaling_max_freq /sys/devices/system/cpu/cpufreq/policy0/scaling_min_freq >/dev/null 2>&1

$ESUDO sh -c 'echo 3 > /proc/sys/vm/drop_caches' 2>/dev/null
ZRAM_SWAP=""
if [ "$(awk '/SwapTotal/ {print int($2/1024)}' /proc/meminfo 2>/dev/null)" -lt 250 ]; then
  $ESUDO modprobe zram 2>/dev/null
  if [ -e /sys/block/zram0/disksize ]; then
    $ESUDO swapoff /dev/zram0 2>/dev/null
    echo 1 | $ESUDO tee /sys/block/zram0/reset >/dev/null 2>&1
    echo lz4 | $ESUDO tee /sys/block/zram0/comp_algorithm >/dev/null 2>&1
    echo 640M | $ESUDO tee /sys/block/zram0/disksize >/dev/null 2>&1
    $ESUDO mkswap /dev/zram0 >/dev/null 2>&1
    $ESUDO swapon -p 10 /dev/zram0 2>/dev/null && ZRAM_SWAP=1
  fi
fi

# --- Mode: PortMaster reference recipe for TG5050 --------------------------
# All working weston_pkg_0.2 ports on this device run:
#   westonwrap.sh headless noop kiosk crusty_glx_gl4es <cmd>
# (headless weston provides Wayland+Xwayland only; crusty's SDL2 backend owns the display;
# the `drm gl` backend made weston compete with crusty for DRM -> pageflip EBUSY, black screen.)
GLMODE=$(cat "$GAMEDIR/glmode.txt" 2>/dev/null | tr -d '\r\n')
[ -z "$GLMODE" ] && GLMODE=crusty_glx_gl4es
case "$GLMODE" in
  crusty_glx_gl4es|crusty_x11egl|gl4es|crusty_gbm_gl4es) ;;
  *) echo "GLMODE=$GLMODE unsupported on TG5050; using crusty_glx_gl4es"; GLMODE=crusty_glx_gl4es ;;
esac
WBACKEND=headless; WRENDERER=noop
if [ -f "$GAMEDIR/westonmode.txt" ]; then
  read -r WBACKEND WRENDERER < "$GAMEDIR/westonmode.txt" || true
  [ -n "$WBACKEND" ] || WBACKEND=headless
  [ -n "$WRENDERER" ] || WRENDERER=noop
fi
echo "GLMODE=$GLMODE WESTON_BACKEND=$WBACKEND WESTON_RENDERER=$WRENDERER"

# Display/headless geometry (must be set BEFORE westonwrap; the headless branch reads them)
export DISPLAY_WIDTH="${DISPLAY_WIDTH:-1280}"
export DISPLAY_HEIGHT="${DISPLAY_HEIGHT:-720}"
export WESTON_HEADLESS_WIDTH="${WESTON_HEADLESS_WIDTH:-$DISPLAY_WIDTH}"
export WESTON_HEADLESS_HEIGHT="${WESTON_HEADLESS_HEIGHT:-$DISPLAY_HEIGHT}"
export CRUSTY_RESOLUTION="${CRUSTY_RESOLUTION:-${DISPLAY_WIDTH}x${DISPLAY_HEIGHT}}"
# crusty uses the firmware SDL2 (KMSDRM). GK3's cursor is an X11 cursor (SDL_SetCursor) that is
# invisible under headless weston -> let crusty draw a cursor sprite. CRUSTY_BLOCK_INPUT stops
# crusty's controller hook from fighting gptokeyb2 (42/93 reference ports set it).
export CRUSTY_SHOW_CURSOR="${CRUSTY_SHOW_CURSOR:-1}"
export CRUSTY_BLOCK_INPUT="${CRUSTY_BLOCK_INPUT:-1}"
# Never leak X11/GL4ES knobs into westonwrap's environment (crusty/westonwrap/host SDL read them)
unset SDL_VIDEODRIVER LIBGL_FB LIBGL_ES LIBGL_GL

# --- Gamepad -> mouse/keyboard (gptokeyb2) ---------------------------------
# "gk3" is the process name gptokeyb2 watches; when it exits, gptokeyb exits.
if command -v gptokeyb2 >/dev/null 2>&1 || [ -x "$controlfolder/gptokeyb2" ]; then
  $GPTOKEYB2 "gk3" -c "$GAMEDIR/gk3.gptk" &
else
  echo "WARNING: gptokeyb2 not found; gamepad->mouse mapping disabled"
fi
pm_platform_helper "$GAMEDIR/gk3" >/dev/null 2>&1

# --- westonwrap looks for PortMaster's control.txt under /roms/ports; provide it if missing
if [ -n "$controlfolder" ] && [ -f "$controlfolder/control.txt" ] && [ ! -f /roms/ports/PortMaster/control.txt ]; then
  $ESUDO mkdir -p /roms/ports/PortMaster 2>/dev/null && \
    $ESUDO cp "$controlfolder/control.txt" /roms/ports/PortMaster/control.txt 2>/dev/null && \
    echo "copied control.txt to /roms/ports/PortMaster"
fi

# --- Clean stale state from an interrupted previous run --------------------
# (westonwrap waits forever on a leftover /tmp/.X0-lock; seatd socket/drmpipe/wayland lock too)
$ESUDO rm -f /tmp/.X0-lock /tmp/.X11-unix/X0 /tmp/weston_runtime/wayland-0.lock /run/seatd.sock /tmp/drmpipe 2>/dev/null
$ESUDO "$WESTON/westonwrap.sh" cleanup >/dev/null 2>&1

# --- Run the engine under westonwrap ---------------------------------------
# XDG_RUNTIME_DIR / WAYLAND_DISPLAY are passed as app-prefix args (reference-port style):
#  - WAYLAND_DISPLAY= (empty): crusty's firmware SDL2 must NOT become a Wayland client of the
#    headless weston (which has no renderer); it must pick KMSDRM directly.
#  - XDG_RUNTIME_DIR=/run/user/0: keeps ALSA/pulse sockets reachable (westonwrap moves it).
REAL_XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/0}"
$ESUDO env \
  GAMEDIR="$GAMEDIR" \
  HOME="$HOME" \
  XDG_DATA_HOME="$XDG_DATA_HOME" \
  "$WESTON/westonwrap.sh" "$WBACKEND" "$WRENDERER" kiosk "$GLMODE" \
    XDG_RUNTIME_DIR="$REAL_XDG_RUNTIME_DIR" WAYLAND_DISPLAY= \
    "$GAMEDIR/run_inner.sh" > "$GAMEDIR/weston.log" 2>&1
echo "westonwrap exited with code $?"

# --- Cleanup ---------------------------------------------------------------
$ESUDO "$WESTON/westonwrap.sh" cleanup >/dev/null 2>&1
$ESUDO umount "$WESTON" 2>/dev/null
PID=$(pidof gk3 | awk '{print $1}')
[ -n "$PID" ] && $ESUDO kill -9 "$PID" 2>/dev/null
PID=$(pidof gptokeyb2 | awk '{print $1}')
[ -n "$PID" ] && $ESUDO kill -9 "$PID" 2>/dev/null

if [ -n "$ZRAM_SWAP" ]; then
  $ESUDO swapoff /dev/zram0 2>/dev/null
  echo 1 | $ESUDO tee /sys/block/zram0/reset >/dev/null 2>&1
fi

pm_finish
