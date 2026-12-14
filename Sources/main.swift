import AppKit
import QuartzCore

// MARK: - Game view

final class GameView: NSView {
    let game = Game()
    private var held = Set<UInt16>()
    private var pressed = Set<UInt16>()
    private var timer: Timer?
    private var lastTime: CFTimeInterval = 0
    private var accumulator = 0.0
    private var observers: [NSObjectProtocol] = []

    // Developer hooks (driven by environment variables, harmless in normal play):
    // AEGIS_CAPTURE_PATH=/tmp/x.png + AEGIS_CAPTURE_DELAY=1.5 saves a snapshot of the live window,
    // and AEGIS_GUI_SCRIPT=play injects a short synthetic Enter / move / attack sequence.
    private let capturePath: String? = ProcessInfo.processInfo.environment["AEGIS_CAPTURE_PATH"]
    private let captureDelay: Double = Double(ProcessInfo.processInfo.environment["AEGIS_CAPTURE_DELAY"] ?? "") ?? 1.5
    private let guiScript: String? = ProcessInfo.processInfo.environment["AEGIS_GUI_SCRIPT"]
    private var captureAt: CFTimeInterval = .greatestFiniteMagnitude
    private var scriptStart: CFTimeInterval = 0
    private var scriptStep = 0

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        game.requestQuit = { NSApp.terminate(nil) }
        game.onSound = { effect in SoundEngine.shared.play(effect) }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    deinit {
        timer?.invalidate()
        observers.forEach { NotificationCenter.default.removeObserver($0) }
    }

    override var acceptsFirstResponder: Bool { true }
    override var isOpaque: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        observers.forEach { NotificationCenter.default.removeObserver($0) }
        observers.removeAll()
        guard let window = window else {
            timer?.invalidate()
            timer = nil
            return
        }
        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: NSWindow.didResignKeyNotification, object: window, queue: .main) { [weak self] _ in
            self?.clearKeys()
        })
        observers.append(center.addObserver(forName: NSApplication.didResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            self?.clearKeys()
        })
    }

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
    }

    func start() {
        guard timer == nil else { return }
        lastTime = CACurrentMediaTime()
        scriptStart = lastTime
        if capturePath != nil { captureAt = lastTime + captureDelay }
        let t = Timer(timeInterval: 1.0 / 120.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
        needsDisplay = true
    }

    private func clearKeys() {
        held.removeAll()
        pressed.removeAll()
    }

    private func postKey(_ code: UInt16, down: Bool) {
        guard let window = window else { return }
        let type: NSEvent.EventType = down ? .keyDown : .keyUp
        if let ev = NSEvent.keyEvent(with: type, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                     windowNumber: window.windowNumber, context: nil, characters: "", charactersIgnoringModifiers: "",
                                     isARepeat: false, keyCode: code) {
            window.sendEvent(ev)
        }
    }

    private func pumpScript(now: CFTimeInterval) {
        guard let script = guiScript else { return }
        let t = now - scriptStart
        if script == "play" {
            // Enter, run right for a moment, swing the sword, then capture mid-action.
            let steps: [(Double, UInt16, Bool)] = [
                (0.35, 36, true), (0.43, 36, false),
                (0.80, 2, true), (1.75, 2, false),
                (1.95, 38, true), (2.03, 38, false),
            ]
            while scriptStep < steps.count && t >= steps[scriptStep].0 {
                postKey(steps[scriptStep].1, down: steps[scriptStep].2)
                scriptStep += 1
            }
        }
    }

    private func captureLiveWindow(to path: String) {
        guard bounds.width > 0, bounds.height > 0, let rep = bitmapImageRepForCachingDisplay(in: bounds) else {
            NSLog("Aegis of Ash: capture buffer unavailable")
            return
        }
        cacheDisplay(in: bounds, to: rep)
        if let data = rep.representation(using: .png, properties: [:]) {
            do {
                try data.write(to: URL(fileURLWithPath: path))
                NSLog("Aegis of Ash: captured live window to %@ (%.0fx%.0f)", path, bounds.width, bounds.height)
            } catch {
                NSLog("Aegis of Ash: capture write failed: %@", error.localizedDescription)
            }
        }
    }

    private func tick() {
        guard let window = window else { return }
        let now = CACurrentMediaTime()
        var frameDt = now - lastTime
        lastTime = now
        if frameDt < 0 { frameDt = 1.0 / 60.0 }
        if frameDt > 0.1 { frameDt = 0.1 }

        pumpScript(now: now)

        // Window-level keys (not part of gameplay input).
        if pressed.contains(3) {
            pressed.remove(3)
            window.toggleFullScreen(nil)
        }
        if pressed.contains(46) {
            pressed.remove(46)
            SoundEngine.shared.toggleMute()
        }

        accumulator += frameDt
        let fixed = 1.0 / 60.0
        var steps = 0
        while accumulator >= fixed && steps < 5 {
            let input = InputState(held: held, pressed: pressed)
            pressed.removeAll()
            game.step(input: input, dt: fixed)
            accumulator -= fixed
            steps += 1
        }
        if steps == 5 { accumulator = 0 }
        if steps > 0 {
            game.render()
            needsDisplay = true
        }
        if let path = capturePath, now >= captureAt {
            captureAt = .greatestFiniteMagnitude
            needsDisplay = true
            displayIfNeeded()
            captureLiveWindow(to: path)
            NSApp.terminate(nil)
        }
    }

    override func keyDown(with event: NSEvent) {
        if event.modifierFlags.contains(.command) {
            super.keyDown(with: event)
            return
        }
        let code = event.keyCode
        if !event.isARepeat {
            if !held.contains(code) { pressed.insert(code) }
            held.insert(code)
        }
    }

    override func keyUp(with event: NSEvent) {
        held.remove(event.keyCode)
    }

    override func flagsChanged(with event: NSEvent) {
        // Treat either Shift key as the dodge modifier.
        if event.keyCode == 56 || event.keyCode == 60 {
            if event.modifierFlags.contains(.shift) {
                if !held.contains(60) { pressed.insert(60) }
                held.insert(60)
            } else {
                held.remove(60)
            }
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext, let image = game.fb.makeImage() else { return }
        let bounds = self.bounds
        ctx.interpolationQuality = .none
        ctx.setShouldAntialias(false)
        ctx.setFillColor(NSColor.black.cgColor)
        ctx.fill(bounds)
        let scale = min(bounds.width / 480.0, bounds.height / 270.0)
        let w = 480.0 * scale, h = 270.0 * scale
        let rect = CGRect(x: (bounds.width - w) * 0.5, y: (bounds.height - h) * 0.5, width: w, height: h)
        ctx.draw(image, in: rect)
    }
}

// MARK: - App delegate

final class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    var view: GameView!

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildMenu()
        let visible = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let scale = (visible.width >= 1466 && visible.height >= 856) ? 3 : 2
        let contentSize = NSSize(width: 480 * scale, height: 270 * scale)
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: contentSize),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable],
                              backing: .buffered, defer: false)
        window.title = "Aegis of Ash"
        window.contentAspectRatio = NSSize(width: 480, height: 270)
        window.contentMinSize = NSSize(width: 640, height: 360)
        window.backgroundColor = .black
        window.collectionBehavior = [.fullScreenPrimary]
        let view = GameView(frame: NSRect(origin: .zero, size: contentSize))
        window.contentView = view
        window.center()
        self.window = window
        self.view = view
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(view)
        NSApp.activate(ignoringOtherApps: true)
        view.start()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    private func buildMenu() {
        let main = NSMenu()

        let appItem = NSMenuItem()
        main.addItem(appItem)
        let appMenu = NSMenu()
        appItem.submenu = appMenu
        let appName = "Aegis of Ash"
        appMenu.addItem(withTitle: "About \(appName)", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Hide \(appName)", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        let hideOthers = appMenu.addItem(withTitle: "Hide Others", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        hideOthers.keyEquivalentModifierMask = [.command, .option]
        appMenu.addItem(withTitle: "Show All", action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit \(appName)", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")

        let gameItem = NSMenuItem()
        main.addItem(gameItem)
        let gameMenu = NSMenu(title: "Game")
        gameItem.submenu = gameMenu
        let fullScreen = gameMenu.addItem(withTitle: "Enter Full Screen", action: #selector(NSWindow.toggleFullScreen(_:)), keyEquivalent: "f")
        fullScreen.keyEquivalentModifierMask = [.command, .control]
        let mute = gameMenu.addItem(withTitle: "Mute / Unmute Sound (M in game)", action: #selector(toggleMuteFromMenu), keyEquivalent: "")
        mute.target = self
        gameMenu.addItem(.separator())
        gameMenu.addItem(withTitle: "Close Window", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")

        let windowItem = NSMenuItem()
        main.addItem(windowItem)
        let windowMenu = NSMenu(title: "Window")
        windowItem.submenu = windowMenu
        windowMenu.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(withTitle: "Zoom", action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")
        NSApp.windowsMenu = windowMenu

        NSApp.mainMenu = main
    }

    @objc private func toggleMuteFromMenu() {
        SoundEngine.shared.toggleMute()
    }
}

// MARK: - Entry point

let arguments = CommandLine.arguments
if let iconIndex = arguments.firstIndex(of: "--icon"), iconIndex + 1 < arguments.count {
    exit(generateAppIcon(to: arguments[iconIndex + 1]) ? 0 : 1)
}
if arguments.contains("--selftest") {
    exit(runSelfTests())
}
if arguments.contains("--bot") {
    exit(runTraversalBot(verbose: true) ? 0 : 1)
}
if arguments.contains("--bossbot") {
    exit(runBossFightBot(verbose: true) ? 0 : 1)
}
if let renderIndex = arguments.firstIndex(of: "--render"), renderIndex + 1 < arguments.count {
    let directory = arguments[renderIndex + 1]
    exit(runRenderScenarios(directory: directory))
}

let application = NSApplication.shared
let appDelegate = AppDelegate()
application.delegate = appDelegate
application.setActivationPolicy(.regular)
application.run()
