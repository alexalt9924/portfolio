# Demo video

`make-demo.sh` records a captioned 1920×1080 product demo (about 77 s, no audio) of the Mac app and the
iPhone app in the iOS Simulator, signed in to a real server:

title card → macOS Home, Movies, TV shows, detail, 5 s of playback, Collections → iPhone Home, Movies,
detail, Settings, 5 s of playback → end card.

```sh
brew install ffmpeg
DEMO_PASSWORD=... ./demo/make-demo.sh          # writes demo/native-demo.mp4 (build files go to demo/out/, git-ignored)
```

The script builds the app from a checkout of the Native app repository, `../native-apple` next to this
repository by default; set `NATIVE_REPO` to point elsewhere. The finished video is committed here and shown
on the Artifact 5 card of the portfolio page.

Settings (environment): `DEMO_SERVER` (default `http://alpinehome-host:8096`), `DEMO_USER` (default `test`),
`DEMO_PASSWORD` (required, never stored here), `DEMO_MOVIE` (default `Spirited Away`), `DEMO_SIM`
(default `iPhone 18 Pro`), `SKIP_BUILD=1` to reuse the last build.

How it works:

- Every scene is a fresh launch in test mode (`--test-login`, `--test-open`; see the main README), so no
  UI scripting or Accessibility permission is needed.
- The Mac window is recorded with `screencapture -v` (the terminal needs Screen Recording permission), the
  simulator with `simctl io recordVideo`. While the Mac scenes run (about 2 minutes) the app window has to be
  visible: the script waits while another window covers it.
- Both apps reach the server through `tcp-relay.py` on 127.0.0.1. On this Mac the app's LAN connections
  timed out (macOS gates them behind the Local Network permission; loopback is exempt), and the app's
  URLSession does not apply DNS search domains, so a bare host name failed in the simulator.
- Test-mode sign-in gives up silently on a failed request, so each scene is checked before it is recorded
  (artwork on screen, or the player's `engine open` log line) and launched again if needed.
- Captions are PNGs drawn by `caption.swift` and overlaid by ffmpeg (Homebrew's ffmpeg has no `drawtext`).
  `window-bounds.swift` finds the Mac window's position.
- Playback scenes keep only 5 seconds of video and no audio.
