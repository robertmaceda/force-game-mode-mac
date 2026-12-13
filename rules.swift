// Which processes count as a game, and when Game Mode should be on. Checked by test.sh.
import Foundation

enum Choice { case follow, on, off }

/// A manual choice lasts until the games it was made for have quit.
func choiceAfter(_ choice: Choice, wasRunning: Bool, isRunning: Bool) -> Choice {
    wasRunning && !isRunning ? .follow : choice
}

/// The policy to give gamepolicyctl.
func wantedPolicy(_ choice: Choice, isRunning: Bool) -> String {
    switch choice {
    case .on: return "on"
    // With no game open, "off" would block Game Mode for every other game too.
    case .off: return isRunning ? "off" : "auto"
    case .follow: return isRunning ? "on" : "auto"
    }
}

/// The app a game process belongs to, or nil if it is not part of a game.
/// Matches the Wine engine inside the app, so the app can be in any folder.
func wrapperName(_ path: String) -> String? {
    // Sikarugir wrappers.
    var end = path.range(of: ".app/Contents/SharedSupport/wine/")
    // CrossOver: only wineserver, which runs while a Windows program does.
    if end == nil && path.hasSuffix("/wineserver") {
        end = path.range(of: ".app/Contents/SharedSupport/CrossOver/")
    }
    guard let found = end else { return nil }
    return (String(path[..<found.lowerBound]) as NSString).lastPathComponent
}

/// Whether to call gamepolicyctl now.
func shouldSend(_ wanted: String, applied: String?, lastSent: String?, failed: Bool,
                secondsSince: Double) -> Bool {
    // After a failure, a new request goes at once and the same one waits.
    if failed { return wanted != lastSent || secondsSince >= 30 }
    // Something else can change Game Mode, so a forced setting is repeated.
    return wanted != applied || (wanted != "auto" && secondsSince >= 30)
}

/// Shell script, arguments: app's process ID, Game Mode tool, app's process name.
/// Waits for the app to disappear, then resets Game Mode unless a new copy is running.
let watchdogScript = #"""
while kill -0 "$0" 2>/dev/null; do sleep 2; done
/usr/bin/pgrep -x "$2" >/dev/null || exec "$1" game-mode set auto
"""#
