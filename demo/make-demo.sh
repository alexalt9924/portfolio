#!/usr/bin/env bash
# Records a captioned ~77 s product demo of Native Platform Player on macOS and the iOS Simulator.
#
# Each scene is a fresh launch in test mode (README "Test mode"): the app signs in with --test-login and
# navigates with --test-open, so no UI scripting or Accessibility permission is needed. The macOS window is
# recorded with `screencapture -v` (the terminal needs Screen Recording permission); the simulator with
# `simctl io recordVideo`. Clips are fitted onto a 1920x1080 canvas, captioned and joined with ffmpeg.
# Playback scenes record only a few seconds of video, with no audio.
#
# Both apps reach the server through tcp-relay.py on 127.0.0.1: macOS gates a Mac app's LAN connections
# behind the Local Network permission (loopback is exempt), and the relay resolves the host name with the
# system resolver, so a bare name such as alpinehome-host works (the app's URLSession does not apply DNS
# search domains).
#
# Requirements: Xcode, ffmpeg (brew install ffmpeg), python3, Screen Recording permission for the terminal.
#
# Usage:
#   DEMO_PASSWORD=... ./demo/make-demo.sh            # -> demo/native-demo.mp4 (shown on the portfolio page)
# Environment:
#   NATIVE_REPO    checkout of the Native app repository (default ../native-apple next to this repo)
#   DEMO_SERVER    server URL, http only    (default http://alpinehome-host:8096)
#   DEMO_RELAY_PORT  local relay port       (default 18096)
#   DEMO_USER      user name                (default test)
#   DEMO_PASSWORD  password                 (required; not stored in the repository)
#   DEMO_MOVIE     title used for the detail and playback scenes (default "Spirited Away")
#   DEMO_SIM       simulator name           (default "iPhone 18 Pro")
#   SKIP_BUILD=1   reuse the apps already built in demo/out/build
set -euo pipefail

DEMO="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "${NATIVE_REPO:-$DEMO/../../native-apple}" && pwd)"
OUT="$DEMO/out"
WORK="$OUT/work"
SERVER="${DEMO_SERVER:-http://alpinehome-host:8096}"
RELAY_PORT="${DEMO_RELAY_PORT:-18096}"
USER_NAME="${DEMO_USER:-test}"
PASSWORD="${DEMO_PASSWORD:?set DEMO_PASSWORD to the password of the demo user}"
MOVIE="${DEMO_MOVIE:-Spirited Away}"
SIM="${DEMO_SIM:-iPhone 18 Pro}"
BUNDLE_ID="win.cout.nativeplatformplayer"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

command -v ffmpeg >/dev/null || { echo "ffmpeg not found (brew install ffmpeg)" >&2; exit 1; }
mkdir -p "$WORK"
rm -f "$WORK"/*.mov "$WORK"/*.mp4 "$WORK"/*.png "$WORK"/list.txt
log() { printf '\033[1m[demo]\033[0m %s\n' "$*"; }

# ---------------------------------------------------------------- tools and builds
log "Compiling helpers"
swiftc -O -o "$WORK/caption" "$DEMO/caption.swift"
swiftc -O -o "$WORK/window-bounds" "$DEMO/window-bounds.swift"

DD="$OUT/build"
if [[ "${SKIP_BUILD:-}" != 1 ]]; then
  log "Building macOS app"
  xcodebuild -project "$ROOT/Native.xcodeproj" -scheme Native -destination 'platform=macOS' \
    -derivedDataPath "$DD" build -quiet >/dev/null
  log "Building iOS Simulator app"
  xcodebuild -project "$ROOT/Native.xcodeproj" -scheme Native -destination 'generic/platform=iOS Simulator' \
    -derivedDataPath "$DD" build -quiet >/dev/null
fi
MAC_APP="$DD/Build/Products/Debug/Native.app"
IOS_APP="$DD/Build/Products/Debug-iphonesimulator/Native.app"

# ---------------------------------------------------------------- relay and cleanup
# Instances of this demo build left by an interrupted run would cover the new window, so quit them first.
pkill -f "$MAC_APP/Contents/MacOS/Native" 2>/dev/null || true
HOSTPORT="${SERVER#http://}"; HOSTPORT="${HOSTPORT%%/*}"
SERVER_HOST="${HOSTPORT%:*}"; SERVER_PORT="${HOSTPORT##*:}"
[[ "$SERVER_PORT" == "$HOSTPORT" ]] && SERVER_PORT=80
python3 -I "$DEMO/tcp-relay.py" "$RELAY_PORT" "$SERVER_HOST" "$SERVER_PORT" &
RELAY_PID=$!
cleanup() {
  pkill -f "$MAC_APP/Contents/MacOS/Native" 2>/dev/null || true
  xcrun simctl terminate "$SIM" "$BUNDLE_ID" 2>/dev/null || true
  xcrun simctl status_bar "$SIM" clear 2>/dev/null || true
  kill "$RELAY_PID" 2>/dev/null || true
}
trap cleanup EXIT
sleep 1
curl -sf -m 10 -o /dev/null "http://127.0.0.1:$RELAY_PORT/System/Info/Public" ||
  { echo "cannot reach $SERVER through the relay" >&2; exit 1; }

LAUNCH=(--test-mode --server-url "http://127.0.0.1:$RELAY_PORT" --test-login "$USER_NAME:$PASSWORD")
SEQ=0
next() { SEQ=$((SEQ + 1)); N=$(printf '%02d' "$SEQ"); }  # sets N; not called in a subshell

# ---------------------------------------------------------------- compositing
# fit <in> <out.mp4> <duration> <caption png> [trim start]: fits the clip into the frame above the caption
# bar on a dark background, holds the last frame if the recording is short, overlays the caption.
fit() {
  local in="$1" out="$2" dur="$3" cap="$4" start="${5:-0}"
  local fo; fo=$(echo "$dur - 0.35" | bc)
  ffmpeg -loglevel error -y -ss "$start" -i "$in" -loop 1 -i "$cap" -filter_complex "
    color=c=0x0d1117:s=1920x1080:r=30:d=$dur[bg];
    [0:v]fps=30,scale=1800:880:force_original_aspect_ratio=decrease:flags=lanczos,
         tpad=stop_mode=clone:stop_duration=$dur,setsar=1[v];
    [bg][v]overlay=(W-w)/2:40:shortest=0[b];
    [b][1:v]overlay=0:0,trim=duration=$dur,fade=t=in:d=0.35,fade=t=out:st=$fo:d=0.35,format=yuv420p[o]" \
    -map '[o]' -an -c:v libx264 -preset medium -crf 18 -r 30 "$out"
  echo "file '$out'" >> "$WORK/list.txt"
}

card() { # card <duration> <title> <subtitle>
  local n fo; next; n=$N; fo=$(echo "$1 - 0.5" | bc)
  "$WORK/caption" "$WORK/$n.png" --card "$2" "$3"
  ffmpeg -loglevel error -y -loop 1 -i "$WORK/$n.png" -vf "fps=30,fade=t=in:d=0.5,fade=t=out:st=$fo:d=0.5,format=yuv420p" \
    -t "$1" -c:v libx264 -crf 18 "$WORK/$n.mp4"
  echo "file '$WORK/$n.mp4'" >> "$WORK/list.txt"
}

# ---------------------------------------------------------------- sign-in check
# The test-mode sign-in gives up silently when a request fails, leaving the app on "Connect to a server".
# So every scene is checked before it is recorded, and launched again after a pause if it is not showing
# the screen it should:
#   play:...   the player log line "engine open" (the first frames may be black)
#   settings   no failed request in the log (the screen has almost no colour)
#   otherwise  a screenshot with artwork in it: mean saturation above 1 (the Connect screen is about 0.2,
#              screens with posters 5 or more)
ATTEMPTS=8; RETRY_PAUSE=15
failed() { grep -q "request GET .* failed" "$1" 2>/dev/null; }
saturation() { ffmpeg -i "$1" -vf signalstats,metadata=print:key=lavfi.signalstats.SATAVG -f null - 2>&1 |
  grep -o 'SATAVG=[0-9.]*' | head -1 | cut -d= -f2; }
signed_in() { # signed_in <steps> <screenshot> <log>
  case "$1" in
    play:*)   grep -q "engine open" "$3" ;;
    settings) ! failed "$3" ;;
    *)        local sat; sat=$(saturation "$2"); [[ -n "$sat" && $(echo "$sat > 1" | bc) == 1 ]] ;;
  esac
}
# Long enough that the 8 s server-info timeout would already show.
settle_time() { (( $1 > 9 )) && echo "$1" || echo 9; }

# ---------------------------------------------------------------- macOS
MAC_PID=""
mac_quit() { [[ -n "$MAC_PID" ]] && kill "$MAC_PID" 2>/dev/null || true; MAC_PID=""; sleep 1; }

mac_launch() { # mac_launch <steps> <log> <settle> <args...>: sets MAC_PID; returns 1 unless signed in
  local steps="$1" logf="$2" settle="$3"; shift 3
  mac_quit
  JELLYFIN_NATIVE_DEBUG=1 "$MAC_APP/Contents/MacOS/Native" "$@" >"$logf" 2>&1 &
  MAC_PID=$!; disown "$MAC_PID"
  # A fresh launch can come up with no window (SwiftUI restores "no windows" and the app has no New Window
  # command); a reopen event, as from a Dock click, makes SwiftUI open one and brings it to the front.
  local rect=""
  for _ in $(seq 1 40); do
    sleep 0.5
    rect=$("$WORK/window-bounds" "$MAC_PID" || true)
    [[ -n "$rect" ]] && break
    open "$MAC_APP"
  done
  [[ -n "$rect" ]] || { echo "no macOS window appeared" >&2; exit 1; }
  sleep "$(settle_time "$settle")"
  mac_front
  screencapture -x -R "$MAC_RECT" "$WORK/check.png"
  signed_in "$steps" "$WORK/check.png" "$logf"
}

# Brings the app's window to the front and sets MAC_RECT. Recording captures a screen region, so the window
# must be visible: if another window covers it or another Space is showing, wait for the screen to be free.
mac_front() {
  MAC_RECT=""
  for i in $(seq 1 120); do
    open "$MAC_APP"; sleep 0.5
    MAC_RECT=$("$WORK/window-bounds" "$MAC_PID" --front || true)
    [[ -n "$MAC_RECT" ]] && return
    (( i == 4 )) && log "  waiting for the app window to be frontmost (leave the screen alone while recording)"
  done
  echo "the macOS window never came to the front" >&2; exit 1
}

mac_scene() { # mac_scene <test-open steps> <settle seconds> <duration> <caption>
  local steps="$1" settle="$2" dur="$3" caption="$4" n; next; n=$N
  log "macOS: ${steps:-home}"
  local args=("${LAUNCH[@]}"); [[ -n "$steps" ]] && args+=(--test-open "$steps")
  for attempt in $(seq 1 "$ATTEMPTS"); do
    mac_launch "$steps" "$WORK/$n.log" "$settle" "${args[@]}" && break
    (( attempt == ATTEMPTS )) && { echo "macOS scene ${steps:-home}: the app could not reach the server" >&2; exit 1; }
    log "  not signed in (attempt $attempt), launching again"; mac_quit; sleep "$RETRY_PAUSE"
  done
  mac_front
  screencapture -x -v -V "$dur" -R "$MAC_RECT" "$WORK/$n.mov"
  "$WORK/caption" "$WORK/$n.png" "macOS" "$caption"
  fit "$WORK/$n.mov" "$WORK/$n.mp4" "$dur" "$WORK/$n.png" 0.3
}

# ---------------------------------------------------------------- iOS Simulator
sim_launch() { # sim_launch <steps> <log> <settle> <args...>: returns 1 unless signed in
  local steps="$1" logf="$2" settle="$3"; shift 3
  xcrun simctl terminate "$SIM" "$BUNDLE_ID" 2>/dev/null || true
  SIMCTL_CHILD_JELLYFIN_NATIVE_DEBUG=1 xcrun simctl launch --console-pty "$SIM" "$BUNDLE_ID" "$@" >"$logf" 2>&1 &
  disown $!
  sleep "$(settle_time "$settle")"
  xcrun simctl io "$SIM" screenshot "$WORK/check.png" >/dev/null 2>&1
  signed_in "$steps" "$WORK/check.png" "$logf"
}

sim_scene() { # sim_scene <test-open steps> <settle seconds> <duration> <caption>
  local steps="$1" settle="$2" dur="$3" caption="$4" n; next; n=$N
  log "iOS: ${steps:-home}"
  local args=("${LAUNCH[@]}"); [[ -n "$steps" ]] && args+=(--test-open "$steps")
  for attempt in $(seq 1 "$ATTEMPTS"); do
    sim_launch "$steps" "$WORK/$n.log" "$settle" "${args[@]}" && break
    (( attempt == ATTEMPTS )) && { echo "iOS scene ${steps:-home}: the app could not reach the server" >&2; exit 1; }
    log "  not signed in (attempt $attempt), launching again"; sleep "$RETRY_PAUSE"
  done
  # simctl writes a frame only when the screen changes, so a still screen gives a very short file; fit()
  # holds its last frame for the scene's length.
  xcrun simctl io "$SIM" recordVideo --codec=h264 --force "$WORK/$n.mov" >/dev/null 2>&1 &
  local rec=$!
  sleep "$(echo "$dur + 0.5" | bc)"
  kill -INT "$rec"; wait "$rec" || true
  "$WORK/caption" "$WORK/$n.png" "iOS · Simulator" "$caption"
  fit "$WORK/$n.mov" "$WORK/$n.mp4" "$dur" "$WORK/$n.png" 0
}

# ---------------------------------------------------------------- script
card 4 "Native Platform Player" "A native Jellyfin and Emby player for Mac, iPhone and iPad"

mac_scene ""                  7 8 "Signed in to a home server: Home shows Continue Watching, your libraries and the latest additions"
mac_scene "library:Movies"    6 7 "The Mac app uses a sidebar; each library opens as a poster grid"
mac_scene "library:TV shows"  6 6 "TV shows use the same poster grid, with unwatched-episode counts"
mac_scene "detail:$MOVIE"     6 7 "The detail page shows artwork, overview, cast and media info, with one-click Play"
mac_scene "play:$MOVIE"      10 5 "Playback uses AVFoundation; the server remuxes or transcodes when needed (only a few seconds shown)"
mac_scene "library:Collections" 6 5 "Collections group related movies together"
mac_quit

log "Booting $SIM"
xcrun simctl boot "$SIM" 2>/dev/null || true
xcrun simctl bootstatus "$SIM" >/dev/null
xcrun simctl status_bar "$SIM" override --time 9:41 --batteryState charged --batteryLevel 100 \
  --cellularBars 4 --wifiBars 3 2>/dev/null || true
xcrun simctl install "$SIM" "$IOS_APP"

sim_scene ""                  8 7 "On iPhone, the same SwiftUI code base uses a tab bar"
sim_scene "library:Movies"    6 6 "Libraries as a touch-friendly poster grid"
sim_scene "detail:$MOVIE"     6 7 "The detail page, adapted for a phone screen"
sim_scene "settings"          5 6 "Settings: account and server, streaming quality, autoplay, audio and subtitles"
sim_scene "play:$MOVIE"      22 5 "The same player on iPhone (only a few seconds shown)"
xcrun simctl terminate "$SIM" "$BUNDLE_ID" 2>/dev/null || true
xcrun simctl status_bar "$SIM" clear 2>/dev/null || true

card 4 "Native Platform Player" "SwiftUI · AVFoundation · no third-party dependencies"

# ---------------------------------------------------------------- join
log "Joining"
ffmpeg -loglevel error -y -f concat -safe 0 -i "$WORK/list.txt" -c copy -movflags +faststart "$DEMO/native-demo.mp4"
LEN=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$DEMO/native-demo.mp4")
log "Wrote $DEMO/native-demo.mp4 (${LEN%.*} s)"
