#!/bin/bash
# Runs INSIDE westonwrap (Xwayland + gl4es).
# westonwrap starts this script with DISPLAY=:0, WAYLAND_DISPLAY=wayland-5,
# LD_PRELOAD=<gl4es libEGL.so.1:libGL.so.1> and LD_LIBRARY_PATH=<gl4es>:...
#
# G-Engine needs:
#   - cwd = the directory that holds GK3.ini and gamedata/ (DataHelper scans the
#     current working directory and AssetManager resolves "GK3.ini" relative to it)
#   - Data files next to the binary in "Data" or at the path given by
#     "Data Directory" in GK3.ini (we set "Data Directory = gamedata")
#   - SDL2 video driver x11 (Xwayland) so SDL's GLX path uses gl4es' libGL

GAMEDIR="${GAMEDIR:-$(cd -- "$(dirname -- "$0")" && pwd)}"
LOG="$GAMEDIR/game.log"
exec > "$LOG" 2>&1

# NOTE: use bash's printf time builtin, never $(date): a command substitution forks a
# subshell that inherits LD_PRELOAD (gl4es), running a full extra gl4es init (~4 s, noisy log).
printf -v TS '%(%Y-%m-%d %H:%M:%S)T' -1
echo "===== gk3 run_inner $TS ====="
echo "GAMEDIR=$GAMEDIR"

# Defensive: never inherit SDL_VIDEODRIVER/LIBGL_* from the environment (test.env may override).
unset SDL_VIDEODRIVER LIBGL_FB LIBGL_ES LIBGL_GL

# Do NOT set SDL_VIDEODRIVER here: our bundled SDL2 (libs.aarch64) only has the X11 video
# driver (+dummy/offscreen), so it selects X11/Xwayland by itself from DISPLAY. Meanwhile the
# preloaded crusty lib (crusty_* modes) uses its own SDL/Wayland backend: forcing
# SDL_VIDEODRIVER=x11 (or unsetting WAYLAND_DISPLAY) makes crusty's SDL init fail with
# "x11 not available" and the backend init crash in gl4es (glGetString == NULL).
export XDG_SESSION_TYPE=x11

# Audio: ALSA on the device (override with SDL_AUDIODRIVER if needed).
export SDL_AUDIODRIVER="${SDL_AUDIODRIVER:-alsa}"

# Keep the gl4es LD_PRELOAD path that westonwrap set up; only add our bundled libs.
export LD_LIBRARY_PATH="$GAMEDIR/libs.aarch64:$LD_LIBRARY_PATH"

# HOME / XDG_DATA_HOME were exported by gk3.sh (Prefs.ini + Save Games go to
# ~/.local/share/Sierra On-Line/Gabriel Knight 3, bound to ports/gk3/conf/save).
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"

# Optional per-port overrides for testing (like PortMaster test.env overrides).
[ -f "$GAMEDIR/test.env" ] && . "$GAMEDIR/test.env"

echo "DISPLAY=$DISPLAY WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-<unset>} XDG_SESSION_TYPE=$XDG_SESSION_TYPE"
echo "SDL_VIDEODRIVER=$SDL_VIDEODRIVER SDL_AUDIODRIVER=$SDL_AUDIODRIVER"
echo "LIBGL_FB=${LIBGL_FB:-<unset>} LIBGL_ES=${LIBGL_ES:-<unset>} LIBGL_GLES=${LIBGL_GLES:-<unset>}"
echo "LD_LIBRARY_PATH=$LD_LIBRARY_PATH"
echo "LD_PRELOAD=${LD_PRELOAD:-<unset>}"
echo "GK3_TRACE_RENDER=${GK3_TRACE_RENDER:-<unset>} GK3_FLASH_TEST=${GK3_FLASH_TEST:-<unset>} CRUSTY_FPS=${CRUSTY_FPS:-<unset>}"

cd "$GAMEDIR" || { echo "cannot cd to $GAMEDIR"; exit 1; }

# Engine writes Errors.log and ResTrack.log to the current directory ($GAMEDIR).
"$GAMEDIR/gk3" "$@"
RC=$?
printf -v TS '%(%Y-%m-%d %H:%M:%S)T' -1
echo "gk3 exited with code $RC at $TS"
echo "===== end ====="
exit $RC
