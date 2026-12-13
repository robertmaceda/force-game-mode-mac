# Force Game Mode

A menu bar app for macOS. It turns Game Mode on while a Sikarugir or CrossOver game is running, because macOS often doesn't do that for Windows games run through Wine.

The controller icon is green when Game Mode is forced on. A short "Game Mode ON" notice appears when it switches.

## Supported apps

| App | Status |
|-----|--------|
| Sikarugir | Tested with a Steam wrapper |
| CrossOver | Should work, not tried on a real install |
| Kegworks or Wineskin wrappers | Should work if laid out like Sikarugir's, not tried |

The app can be in any folder. Other launchers, such as Whisky or Heroic, are not detected.

## Requirements

- Apple silicon Mac with macOS 26
- Xcode in `/Applications` (the app uses its `gamepolicyctl` tool)

## Install

```sh
sh build.sh
mkdir -p ~/Applications
cp -R "build/Force Game Mode.app" ~/Applications/
open ~/Applications/"Force Game Mode.app"
```

To start it at login, choose Start at Login in its menu.

To update, quit the app, delete the old copy, and run the steps again.

## Menu

- Follow Games: on while a game runs, automatic otherwise (default)
- Turn On: force Game Mode on
- Turn Off: force it off while a game runs

A manual choice goes back to Follow Games when your games quit.

## Limits

- With Steam in a wrapper, Game Mode stays on as long as Steam is open.
- While forcing a setting, the app sends it again every 30 seconds. This can undo a change made somewhere else.

## Test

```sh
sh test.sh
```

## Uninstall

Turn off Start at Login, choose Quit, then delete the app.
