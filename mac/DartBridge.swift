// Kleine Mac-App um DartBridge: startet das Python-Programm und zeigt ein Symbol in der Menüleiste.
// Nötig, weil macOS Bluetooth nur Apps erlaubt, die in ihrer Info.plist sagen, wofür.
import AppKit

let de = Locale.preferredLanguages.first?.hasPrefix("de") ?? false
func t(_ d: String, _ e: String) -> String { de ? d : e }
let web = URL(string: "http://localhost:3190")!
let home = FileManager.default.homeDirectoryForCurrentUser
let root = home.appendingPathComponent("Library/Application Support/DartBridge/app")
let agent = home.appendingPathComponent("Library/LaunchAgents/de.dartbridge.app.plist")

// DartBridge-Zeichen für die Menüleiste (Raster 64x64 wie logo.svg); als Vorlage färbt macOS es hell/dunkel ein
func logo() -> NSImage {
    let img = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { _ in
        let k = NSAffineTransform(); k.translateX(by: 1, yBy: 1); k.scale(by: 0.25); k.concat()
        NSColor.black.set()
        NSBezierPath(roundedRect: NSRect(x: 8, y: 8, width: 9, height: 48), xRadius: 1.5, yRadius: 1.5).fill()
        let b = NSBezierPath(); b.lineWidth = 9
        b.move(to: NSPoint(x: 23, y: 12.5)); b.line(to: NSPoint(x: 30, y: 12.5))
        b.appendArc(withCenter: NSPoint(x: 30, y: 32), radius: 19.5, startAngle: -90, endAngle: 90)
        b.line(to: NSPoint(x: 23, y: 51.5)); b.stroke()
        NSBezierPath(ovalIn: NSRect(x: 24.5, y: 26.5, width: 11, height: 11)).fill()
        return true
    }
    img.isTemplate = true; img.accessibilityDescription = "DartBridge"
    return img
}

final class App: NSObject, NSApplicationDelegate, NSMenuDelegate {
    var item: NSStatusItem!
    let status = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    let login = NSMenuItem(title: t("Bei der Anmeldung starten", "Start at login"), action: #selector(toggleLogin), keyEquivalent: "")
    var child: Process?
    var starts: [Date] = []
    var quitting = false

    func applicationDidFinishLaunching(_ n: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = logo()
        let m = NSMenu(); m.delegate = self
        m.addItem(status)
        m.addItem(.separator())
        m.addItem(NSMenuItem(title: t("Oberfläche öffnen", "Open web interface"), action: #selector(openWeb), keyEquivalent: "o"))
        m.addItem(NSMenuItem(title: t("Protokoll zeigen", "Show log"), action: #selector(openLog), keyEquivalent: ""))
        m.addItem(login)
        m.addItem(.separator())
        m.addItem(NSMenuItem(title: t("DartBridge beenden", "Quit DartBridge"), action: #selector(quit), keyEquivalent: "q"))
        for i in m.items where i.action != nil { i.target = self }
        item.menu = m
        setStatus(t("startet …", "starting …"))
        let background = CommandLine.arguments.contains("--background")
        reachable { up in
            if up { self.setStatus(t("läuft schon (anderes Programm)", "already running (other program)")); if !background { self.openWeb() } }
            else { self.start(); self.waitUntilUp(40, open: !background) }
        }
    }
    // Doppelklick auf die laufende App: Oberfläche öffnen
    func applicationShouldHandleReopen(_ s: NSApplication, hasVisibleWindows: Bool) -> Bool { openWeb(); return false }
    func menuWillOpen(_ m: NSMenu) { login.state = FileManager.default.fileExists(atPath: agent.path) ? .on : .off }
    func setStatus(_ s: String) { status.title = "DartBridge – " + s }

    func start() {
        let p = Process()
        p.executableURL = root.appendingPathComponent(".venv/bin/python")
        p.arguments = ["-m", "dartbridge", "--logfile", root.appendingPathComponent("dartbridge.log").path]
        p.currentDirectoryURL = root
        p.standardOutput = FileHandle.nullDevice; p.standardError = FileHandle.nullDevice
        p.terminationHandler = { _ in DispatchQueue.main.async { self.ended() } }
        do { try p.run(); child = p; starts.append(Date()) }
        catch { setStatus(t("Start fehlgeschlagen – bitte neu installieren", "start failed – please reinstall")) }
    }
    func ended() {
        child = nil
        if quitting { return }
        starts = starts.filter { $0.timeIntervalSinceNow > -120 }
        if starts.count >= 5 { setStatus(t("gestoppt – siehe Protokoll", "stopped – see log")); return }
        setStatus(t("startet neu …", "restarting …"))
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { if !self.quitting { self.start(); self.waitUntilUp(40, open: false) } }
    }
    func reachable(_ done: @escaping (Bool) -> Void) {
        var r = URLRequest(url: URL(string: "http://127.0.0.1:3190/api/status")!); r.timeoutInterval = 2
        URLSession.shared.dataTask(with: r) { _, a, _ in DispatchQueue.main.async { done((a as? HTTPURLResponse)?.statusCode == 200) } }.resume()
    }
    func waitUntilUp(_ n: Int, open: Bool) {
        reachable { up in
            if up { self.setStatus(t("läuft", "running")); if open { self.openWeb() } }
            else if n > 0 { DispatchQueue.main.asyncAfter(deadline: .now() + 1) { self.waitUntilUp(n - 1, open: open) } }
            else { self.setStatus(t("antwortet nicht – siehe Protokoll", "not responding – see log")) }
        }
    }
    @objc func openWeb() { NSWorkspace.shared.open(web) }
    @objc func openLog() { NSWorkspace.shared.open(root.appendingPathComponent("dartbridge.log")) }
    @objc func toggleLogin() {
        let fm = FileManager.default
        if fm.fileExists(atPath: agent.path) { try? fm.removeItem(at: agent); return }
        let d: [String: Any] = ["Label": "de.dartbridge.app", "RunAtLoad": true,
                                "ProgramArguments": ["/usr/bin/open", "-g", Bundle.main.bundlePath, "--args", "--background"]]
        try? fm.createDirectory(at: agent.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? PropertyListSerialization.data(fromPropertyList: d, format: .xml, options: 0).write(to: agent)
    }
    @objc func quit() { NSApp.terminate(nil) }
    func applicationWillTerminate(_ n: Notification) {
        quitting = true
        if let c = child, c.isRunning { c.terminate(); c.waitUntilExit() }
    }
}
signal(SIGTERM, SIG_IGN)                       // „kill“ wie „Beenden“ behandeln, damit das Python-Programm mit endet
let term = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
term.setEventHandler { NSApp.terminate(nil) }
term.resume()
let app = NSApplication.shared, delegate = App()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
