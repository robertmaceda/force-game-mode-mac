// Force Game Mode: a menu bar app that forces macOS Game Mode on while a Sikarugir or CrossOver game is running.
import AppKit
import ServiceManagement

let toolPath = "/Applications/Xcode.app/Contents/Developer/usr/bin/gamepolicyctl"

/// Apps that have a game process running.
func runningWrappers() -> [String] {
    var pids = [pid_t](repeating: 0, count: 8192)
    let bytes = proc_listpids(UInt32(PROC_ALL_PIDS), 0, &pids,
                              Int32(pids.count * MemoryLayout<pid_t>.size))
    var names = Set<String>()
    var buffer = [CChar](repeating: 0, count: 4096)
    for pid in pids.prefix(max(0, Int(bytes)) / MemoryLayout<pid_t>.size) where pid > 0 {
        guard proc_pidpath(pid, &buffer, UInt32(buffer.count)) > 0 else { continue }
        if let name = wrapperName(String(cString: buffer)) {
            names.insert(name)
        }
    }
    return names.sorted()
}

@discardableResult
func setPolicy(_ policy: String) -> Bool {
    let task = Process()
    task.executableURL = URL(fileURLWithPath: toolPath)
    task.arguments = ["game-mode", "set", policy]
    task.standardOutput = FileHandle.nullDevice
    task.standardError = FileHandle.nullDevice
    do { try task.run() } catch { return false }
    task.waitUntilExit()
    return task.terminationStatus == 0
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private var choice = Choice.follow
    private var running: [String] = []
    private var applied: String?
    private var failed = false
    private var sent: String?
    private var sentAt = Date.distantPast
    private var badge: NSPanel?
    private var badgeTimer: Timer?
    private var signalSources: [DispatchSourceSignal] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        let menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false
        item.menu = menu

        // A crash or Force Quit skips applicationWillTerminate; this shell outlives the app.
        let watchdog = Process()
        watchdog.executableURL = URL(fileURLWithPath: "/bin/sh")
        watchdog.arguments = ["-c", watchdogScript, String(getpid()), toolPath,
                              ProcessInfo.processInfo.processName]
        do { try watchdog.run() } catch { NSLog("watchdog: %@", error.localizedDescription) }

        // Logout, shutdown and `kill` must not leave Game Mode forced.
        for number in [SIGTERM, SIGINT, SIGHUP] {
            signal(number, SIG_IGN)
            let source = DispatchSource.makeSignalSource(signal: number, queue: .main)
            source.setEventHandler { NSApp.terminate(nil) }
            source.resume()
            signalSources.append(source)
        }

        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(didWake), name: NSWorkspace.didWakeNotification, object: nil)

        let timer = Timer(timeInterval: 2, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(timer, forMode: .common)
        tick()
    }

    func applicationWillTerminate(_ notification: Notification) {
        setPolicy("auto")
        NSLog("quit: policy auto")
    }

    @objc private func didWake() {
        applied = nil
        tick()
    }

    private func tick() {
        let now = runningWrappers()
        choice = choiceAfter(choice, wasRunning: !running.isEmpty, isRunning: !now.isEmpty)
        running = now
        let wanted = wantedPolicy(choice, isRunning: !running.isEmpty)

        if shouldSend(wanted, applied: applied, lastSent: sent, failed: failed,
                      secondsSince: Date().timeIntervalSince(sentAt)) {
            let previous = applied
            failed = !setPolicy(wanted)
            sent = wanted
            sentAt = Date()
            // On failure, leave `applied` empty so it is tried again.
            applied = failed ? nil : wanted
            if failed || wanted != previous {
                NSLog("policy %@ %@ running=%@", wanted, failed ? "FAILED" : "ok",
                      running.joined(separator: ", "))
            }
            if !failed && wanted != previous {
                if wanted == "on" {
                    showBadge("Game Mode ON")
                } else if previous == "on" {
                    showBadge("Game Mode OFF")
                }
            }
        }
        updateIcon()
    }

    private func updateIcon() {
        guard let button = item.button else { return }
        let on = applied == "on"
        let symbol = failed ? "exclamationmark.triangle"
            : (on ? "gamecontroller.fill" : "gamecontroller")
        var image = NSImage(systemSymbolName: symbol, accessibilityDescription: "Game Mode")
        if on {
            image = image?.withSymbolConfiguration(.init(paletteColors: [.systemGreen]))
            image?.isTemplate = false
        }
        button.image = image
        button.appearsDisabled = !on && !failed
        button.toolTip = on ? "Game Mode is on" : "Game Mode is not forced on"
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        func add(_ title: String, _ action: Selector?, checked: Bool = false, key: String = "") {
            let entry = NSMenuItem(title: title, action: action, keyEquivalent: key)
            entry.target = self
            entry.state = checked ? .on : .off
            entry.isEnabled = action != nil
            menu.addItem(entry)
        }

        let state: String
        if failed {
            state = "Could not set Game Mode (check Xcode)"
        } else {
            switch applied {
            case "on": state = "Game Mode: ON"
            case "off": state = "Game Mode: OFF"
            default: state = "Game Mode: automatic"
            }
        }
        add(state, nil)
        add(running.isEmpty ? "No Sikarugir or CrossOver game running" : "Running: " + running.joined(separator: ", "), nil)
        menu.addItem(.separator())
        add("Follow Games", #selector(chooseFollow), checked: choice == .follow)
        add("Turn On", #selector(chooseOn), checked: choice == .on)
        add("Turn Off", #selector(chooseOff), checked: choice == .off)
        menu.addItem(.separator())
        add("Start at Login", #selector(toggleLogin), checked: SMAppService.mainApp.status == .enabled)
        add("Quit", #selector(quit), key: "q")
    }

    @objc private func chooseFollow() { choice = .follow; tick() }
    @objc private func chooseOn() { choice = .on; tick() }
    @objc private func chooseOff() { choice = .off; tick() }
    @objc private func quit() { NSApp.terminate(nil) }

    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            NSLog("login item: %@", error.localizedDescription)
        }
        // Turned off in System Settings: only the user can allow it again there.
        if SMAppService.mainApp.status == .requiresApproval {
            SMAppService.openSystemSettingsLoginItems()
        }
    }

    /// A short notice near the top of the screen, meant to show over full-screen games.
    private func showBadge(_ text: String) {
        badge?.orderOut(nil)
        badgeTimer?.invalidate()
        guard let screen = NSScreen.main else { return }

        let label = NSTextField(labelWithString: "🎮  " + text)
        label.font = .systemFont(ofSize: 15, weight: .semibold)
        label.textColor = .white
        label.sizeToFit()

        let size = NSSize(width: label.frame.width + 32, height: 36)
        let origin = NSPoint(x: screen.frame.midX - size.width / 2,
                             y: screen.frame.maxY - size.height - 48)
        let panel = NSPanel(contentRect: NSRect(origin: origin, size: size),
                            styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.isReleasedWhenClosed = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.level = .screenSaver
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]

        let view = NSView(frame: NSRect(origin: .zero, size: size))
        view.wantsLayer = true
        view.layer?.backgroundColor = NSColor.black.withAlphaComponent(0.75).cgColor
        view.layer?.cornerRadius = size.height / 2
        label.setFrameOrigin(NSPoint(x: 16, y: (size.height - label.frame.height) / 2))
        view.addSubview(label)
        panel.contentView = view
        panel.orderFrontRegardless()

        badge = panel
        badgeTimer = Timer.scheduledTimer(withTimeInterval: 3, repeats: false) { [weak self] _ in
            self?.badge?.orderOut(nil)
        }
    }
}

if CommandLine.arguments.contains("--scan") {
    print(runningWrappers().joined(separator: "\n"))
    exit(0)
}

if CommandLine.arguments.contains("--enable-login") {
    do {
        try SMAppService.mainApp.register()
    } catch {
        print("could not add login item: \(error.localizedDescription)")
    }
    print(SMAppService.mainApp.status == .enabled ? "start at login: on" : "start at login: not enabled")
    exit(0)
}

// Only one copy may control Game Mode.
if let id = Bundle.main.bundleIdentifier,
   NSRunningApplication.runningApplications(withBundleIdentifier: id)
       .contains(where: { $0.processIdentifier != getpid() }) {
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
