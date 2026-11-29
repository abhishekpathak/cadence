# Cadence

## After every change to the app

Rebuild, reinstall and relaunch the installed app so the change can be tried right away:

```sh
./build.sh install && pkill -x Cadence; open /Applications/Cadence.app
```

Relaunching drops a timer that is running, so say so when you restart.

## Keep the README accurate

The README shows screenshots of the start screen, the focus, review and rest phases, and Settings, and describes how to use the app. When a change alters any of these (layout, labels, colours, options, behaviour):

- Regenerate the screenshots with `./screenshots.sh` and look at them before finishing. It renders them from `Cadence --snapshot`, so a new state or a renamed snapshot needs a matching change in `screenshots.sh`.
- Update the README text and image alt text that the change makes wrong.
