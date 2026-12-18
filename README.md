# Cadence

A small macOS focus timer built around a three-step cycle instead of a bare countdown:

**Focus (25) → Active Recall (5) → Restful Wakefulness (5)** ([why](#why-focus-review-and-rest))

The timer lives in a small, borderless, always-on-top window. Hover the clock to pause or resume.

<p align="center">
  <img src="docs/screenshots/start.png" width="200" alt="Start screen: the session purpose typed in, above a round play button">
  <img src="docs/screenshots/focus.png" width="200" alt="Focus phase with 14 minutes 37 seconds left">
  <img src="docs/screenshots/review.png" width="200" alt="Review phase with 2 minutes 48 seconds left">
  <img src="docs/screenshots/rest.png" width="200" alt="Rest phase with 3 minutes 54 seconds left">
</p>

## Why focus, review and rest

The cycle comes from [Learning How to Learn](https://www.coursera.org/learn/learning-how-to-learn), a course by Barbara Oakley and Terrence Sejnowski. Each step rests on well-studied findings about memory:

- **Focus** is a [pomodoro](https://en.wikipedia.org/wiki/Pomodoro_Technique): a fixed block of work on a single task.
- **Review** is *active recall*, also called retrieval practice. Put the material away and try to bring back what you just learned, for example by summarising it from memory. Pulling information out of memory strengthens it more than reading it again does. This is known as the [testing effect](https://en.wikipedia.org/wiki/Testing_effect) ([Roediger & Karpicke, 2006](https://doi.org/10.1111/j.1467-9280.2006.01693.x); [Karpicke & Blunt, 2011](https://doi.org/10.1126/science.1199327)).
- **Rest** is *restful wakefulness*, also called wakeful rest: a few minutes of doing nothing, with no phone and no reading, just sitting quietly. People remember new material better after a short quiet rest than after moving straight on to another task ([Dewar et al., 2012](https://doi.org/10.1177/0956797612441220)). During short breaks, the brain also replays what it has just practised ([NIH, 2021](https://www.nih.gov/news-events/news-releases/study-shows-how-taking-short-breaks-may-help-our-brains-learn-new-skills)).

## Install

Requires macOS 13+ and the Swift toolchain (Command Line Tools are enough; Xcode is not needed).

```sh
git clone git@github.com:abhishekpathak/cadence.git
cd cadence
./build.sh install   # builds Cadence.app and copies it to /Applications
```

The app is ad-hoc signed, not notarised, so on first launch macOS may block it. Right-click the app and choose **Open**.

## Use

The start screen asks what the session is for; type it and press Return (or click the play button) to start. Click **Done** to move on through each step.

When a phase's time is up, a bell chimes once. It follows the system volume and mute, but plays even when a Focus such as Do Not Disturb is on.

A pomodoro counts once you've focused for at least 10 minutes (paused time doesn't count); review and rest are encouraged but optional. Shorter focus sessions aren't recorded.

Click the 🍅 menu bar icon for **Settings…** (phase lengths in whole minutes, ring or disc timer, show seconds, start at login), **Show / Hide** and **Quit**.

The ring timer shows seconds beside the minutes. Turn **Show seconds** off to see whole minutes only.

<p align="center">
  <img src="docs/screenshots/settings.png" width="300" alt="Settings window: phase durations, timer style, show seconds, start at login and session history">
</p>

Finished sessions are appended, one JSON object per line, to `~/Library/Application Support/Cadence/sessions.jsonl`. History is never rewritten, so a crash or an unreadable line can't wipe it.

## Develop

```sh
swift build
.build/debug/Cadence --snapshot .snap   # render every UI state to PNGs, no screen-recording permission needed
CADENCE_SCALE=60 .build/debug/Cadence   # run 60x faster (a "minute" lasts one second)
```

`./screenshots.sh` regenerates the README screenshots in `docs/screenshots` from the snapshot renders (needs ImageMagick).

Tests (Swift Testing). With only the Command Line Tools installed, the testing macro plugin has to be passed explicitly:

```sh
swift test -Xswiftc -load-plugin-library -Xswiftc \
  /Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing/libTestingMacros.dylib
```

The timer logic lives in `Sources/CadenceCore` and is unit-tested; the app is in `Sources/Cadence`.

## Status

Personal project, early. Not built yet: a "gentle dislodge" nudge when focus ends (there is a no-op `DislodgeAction` hook for it) and screensaver-style review/rest overlays.

## License

[MIT](LICENSE)

The chime (`Resources/chime.m4a`) is [Tibetan ball](https://freesound.org/people/Daphne_in_Wonderland/sounds/127167/) by Daphne_in_Wonderland on Freesound, released under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). It is trimmed to 5 seconds with a fade-out.
