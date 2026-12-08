import AppKit
import ServiceManagement

/// One selectable caffeinate flag.
struct Flag {
    let key: String      // e.g. "d"
    let title: String
}

let flags: [Flag] = [
    Flag(key: "d", title: "-d  Bildschirm wach halten"),
    Flag(key: "i", title: "-i  Ruhezustand bei Inaktivität verhindern"),
    Flag(key: "m", title: "-m  Festplatte wach halten"),
    Flag(key: "s", title: "-s  System wach halten (nur Netzbetrieb)"),
    Flag(key: "u", title: "-u  Benutzeraktivität melden"),
]

/// Timeout options in seconds. 0 = unlimited.
let durations: [(title: String, seconds: Int)] = [
    ("Unbegrenzt", 0),
    ("15 Minuten", 15 * 60),
    ("30 Minuten", 30 * 60),
    ("1 Stunde", 60 * 60),
    ("2 Stunden", 2 * 60 * 60),
    ("4 Stunden", 4 * 60 * 60),
    ("8 Stunden", 8 * 60 * 60),
]

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let defaults = UserDefaults.standard
    private var process: Process?

    private var activeFlags: Set<String> {
        get { Set(defaults.stringArray(forKey: "flags") ?? ["d"]) }
        set { defaults.set(Array(newValue).sorted(), forKey: "flags") }
    }

    private var timeout: Int {
        get { defaults.integer(forKey: "timeout") }
        set { defaults.set(newValue, forKey: "timeout") }
    }

    private var isRunning: Bool { process?.isRunning ?? false }

    /// Arguments for caffeinate. "-w <pid>" ends caffeinate if this app dies.
    private var arguments: [String] {
        var args = flags.filter { activeFlags.contains($0.key) }.map { "-\($0.key)" }
        if timeout > 0 { args += ["-t", String(timeout)] }
        args += ["-w", String(ProcessInfo.processInfo.processIdentifier)]
        return args
    }

    private var commandLine: String {
        (["caffeinate"] + arguments.dropLast(2)).joined(separator: " ")
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
        if defaults.bool(forKey: "running") { start() }
        updateIcon()
    }

    func applicationWillTerminate(_ notification: Notification) {
        let wasRunning = isRunning
        stop()
        defaults.set(wasRunning, forKey: "running")
    }

    // MARK: - caffeinate control

    private func start() {
        stop()
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/caffeinate")
        p.arguments = arguments
        p.terminationHandler = { [weak self] ended in
            DispatchQueue.main.async {
                guard let self, self.process === ended else { return }
                self.process = nil
                self.updateIcon()
            }
        }
        do {
            try p.run()
            process = p
        } catch {
            NSLog("caffeinate start failed: \(error)")
        }
        updateIcon()
    }

    private func stop() {
        guard let p = process else { return }
        process = nil
        if p.isRunning { p.terminate() }
        updateIcon()
    }

    private func restartIfRunning() {
        if isRunning { start() }
    }

    private func updateIcon() {
        let name = isRunning ? "cup.and.saucer.fill" : "cup.and.saucer"
        let image = NSImage(systemSymbolName: name, accessibilityDescription: isRunning ? "caffeinate aktiv" : "caffeinate inaktiv")
        image?.isTemplate = true
        statusItem.button?.image = image
        statusItem.button?.toolTip = isRunning ? commandLine : "caffeinate inaktiv"
    }

    // MARK: - Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        let status = NSMenuItem(title: isRunning ? "Aktiv: \(commandLine)" : "Inaktiv", action: nil, keyEquivalent: "")
        status.isEnabled = false
        menu.addItem(status)

        let toggle = NSMenuItem(title: isRunning ? "Stoppen" : "Starten", action: #selector(toggle), keyEquivalent: "")
        toggle.target = self
        menu.addItem(toggle)

        menu.addItem(.separator())
        let header = NSMenuItem(title: "Parameter", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)
        for flag in flags {
            let item = NSMenuItem(title: flag.title, action: #selector(toggleFlag(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = flag.key
            item.state = activeFlags.contains(flag.key) ? .on : .off
            menu.addItem(item)
        }

        let durationItem = NSMenuItem(title: "Dauer (-t)", action: nil, keyEquivalent: "")
        let sub = NSMenu()
        for d in durations {
            let item = NSMenuItem(title: d.title, action: #selector(selectDuration(_:)), keyEquivalent: "")
            item.target = self
            item.tag = d.seconds
            item.state = timeout == d.seconds ? .on : .off
            sub.addItem(item)
        }
        durationItem.submenu = sub
        menu.addItem(durationItem)

        menu.addItem(.separator())
        let login = NSMenuItem(title: "Beim Anmelden starten", action: #selector(toggleLogin), keyEquivalent: "")
        login.target = self
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)
        menu.addItem(NSMenuItem(title: "Beenden", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    @objc private func toggle() {
        isRunning ? stop() : start()
    }

    @objc private func toggleLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
                if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
            }
        } catch {
            let alert = NSAlert(error: error)
            alert.messageText = "Anmeldeobjekt konnte nicht geändert werden"
            alert.runModal()
        }
    }

    @objc private func toggleFlag(_ sender: NSMenuItem) {
        guard let key = sender.representedObject as? String else { return }
        var current = activeFlags
        if current.contains(key) {
            guard current.count > 1 else { NSSound.beep(); return }  // keep at least one flag
            current.remove(key)
        } else {
            current.insert(key)
        }
        activeFlags = current
        restartIfRunning()
    }

    @objc private func selectDuration(_ sender: NSMenuItem) {
        timeout = sender.tag
        restartIfRunning()
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
