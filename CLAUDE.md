# Cadence

## After every change to the app

Rebuild, reinstall and relaunch the installed app so the change can be tried right away:

```sh
./build.sh install && pkill -x Cadence; open /Applications/Cadence.app
```

Relaunching drops a timer that is running, so say so when you restart.
