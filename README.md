# Force Game Mode

A menu bar app for macOS. It turns Game Mode on while a Windows game is running through Wine, because macOS often doesn't do that on its own.

The controller icon is green when Game Mode is forced on. A short "Game Mode ON" notice appears when it switches.

## Supported apps

Any wrapper or bottle that runs on Wine, in any folder. The app watches for `wineserver`, which Wine runs while a Windows program is open.

| App | Status |
|-----|--------|
| Sikarugir | Tested |
| CrossOver | Not tried |
| Kegworks | Not tried |
| Wineskin | Not tried |
| Whisky | Not tried |
| Heroic (Windows games) | Not tried |
| Homebrew or other Wine builds | Not tried |

Native Mac games are left to macOS.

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

- Any Windows program counts, not only games. Game Mode stays on while Steam or another launcher is open in Wine.
- While forcing a setting, the app sends it again every 30 seconds. This can undo a change made somewhere else.

## Test

```sh
sh test.sh
```

## Uninstall

Turn off Start at Login, choose Quit, then delete the app.
