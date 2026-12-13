func check(_ got: String, _ want: String, _ name: String) {
    precondition(got == want, "\(name): got \(got), want \(want)")
}
check(wantedPolicy(.follow, isRunning: false), "auto", "follow, no game")
check(wantedPolicy(.follow, isRunning: true), "on", "follow, game")
check(wantedPolicy(.on, isRunning: false), "on", "on, no game")
check(wantedPolicy(.on, isRunning: true), "on", "on, game")
check(wantedPolicy(.off, isRunning: false), "auto", "off, no game")
check(wantedPolicy(.off, isRunning: true), "off", "off, game")
precondition(choiceAfter(.off, wasRunning: true, isRunning: false) == .follow, "reset after quit")
precondition(choiceAfter(.off, wasRunning: false, isRunning: true) == .off, "kept at game start")
precondition(choiceAfter(.on, wasRunning: false, isRunning: false) == .on, "kept while idle")
precondition(choiceAfter(.on, wasRunning: true, isRunning: true) == .on, "kept during game")
let support = "/Users/me/Library/Application Support"
let wrapper = "/Volumes/Games/My Game.app/Contents"
precondition(wineApp(wrapper + "/SharedSupport/wine/bin/wineserver") == "My Game", "Sikarugir, Kegworks")
precondition(wineApp(wrapper + "/Frameworks/wswine.bundle/bin/wineserver") == "My Game", "Wineskin")
precondition(wineApp("/Applications/CrossOver.app/Contents/SharedSupport/CrossOver/CrossOver-Hosted Application/wineserver") == "CrossOver", "CrossOver")
precondition(wineApp(support + "/com.isaacmarovitz.Whisky/Libraries/Wine/bin/wineserver") == "Whisky", "Whisky")
precondition(wineApp(support + "/heroic/tools/wine/Wine-GE/bin/wineserver64") == "Heroic", "Heroic")
precondition(wineApp("/opt/homebrew/bin/wineserver") == "Wine", "plain Wine")
precondition(wineApp(wrapper + "/MacOS/Sikarugir") == nil, "launcher without Wine")
precondition(wineApp("/Applications/Other.app/Contents/MacOS/Other") == nil, "other program")
precondition(shouldSend("on", applied: nil, lastSent: nil, failed: false, secondsSince: 0), "first send")
precondition(!shouldSend("on", applied: "on", lastSent: "on", failed: false, secondsSince: 5), "unchanged")
precondition(shouldSend("on", applied: "on", lastSent: "on", failed: false, secondsSince: 30), "repeat forced")
precondition(!shouldSend("auto", applied: "auto", lastSent: "auto", failed: false, secondsSince: 99), "no repeat of auto")
precondition(!shouldSend("on", applied: nil, lastSent: "on", failed: true, secondsSince: 5), "wait after failure")
precondition(shouldSend("on", applied: nil, lastSent: "on", failed: true, secondsSince: 30), "retry")
precondition(shouldSend("auto", applied: nil, lastSent: "on", failed: true, secondsSince: 5), "new request")
// The crash reset, with echo standing in for the Game Mode tool.
func start(_ program: String, _ arguments: [String], output: Pipe? = nil) -> Process {
    let task = Process()
    task.executableURL = URL(fileURLWithPath: program)
    task.arguments = arguments
    if let output { task.standardOutput = output }
    try! task.run()
    return task
}
func watchdogOutput(newCopyName: String) -> String {
    let app = start("/bin/sleep", ["1"])
    let output = Pipe()
    let watchdog = start("/bin/sh", ["-c", watchdogScript, String(app.processIdentifier),
                                     "/bin/echo", newCopyName], output: output)
    app.waitUntilExit()
    watchdog.waitUntilExit()
    return String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
}
precondition(watchdogOutput(newCopyName: "NoSuchProgram") == "game-mode set auto\n", "reset after the app dies")
let newCopy = start("/bin/sleep", ["30"])
precondition(watchdogOutput(newCopyName: "sleep") == "", "no reset while a new copy runs")
newCopy.terminate()
print("all rule checks passed")
