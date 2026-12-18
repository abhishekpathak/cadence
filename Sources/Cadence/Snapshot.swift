import AppKit
import SwiftUI
import CadenceCore

/// `Cadence --snapshot <dir>` renders the UI states to PNGs with a fake clock, then exits.
/// Needs no screen-recording permission, so it works for quick visual checks.
enum Snapshot {
    static func run(into dir: String) {
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        var t = Date(timeIntervalSince1970: 1_000_000)
        let engine = CadenceEngine(now: { t })
        // Scratch history, so snapshots never touch the real sessions file. Dated today, so the list shows them.
        let history = URL(fileURLWithPath: dir).appendingPathComponent("sessions.jsonl")
        try? FileManager.default.removeItem(at: history)
        let store = Store(url: history)
        let today = Calendar.current.startOfDay(for: Date())
        for (h, purpose) in [(9.0, "Inbox zero"), (9.75, "Write chapter 2 outline"), (11.0, "Review the pull request for the new sessions log format"),
                             (13.5, "Reading: spaced repetition paper"), (14.25, "Refactor engine"), (15.0, "Plan next week"),
                             (16.0, "Email follow-ups"), (17.0, "Sketch onboarding")] {
            let start = today.addingTimeInterval(h * 3600)
            var s = Session(purpose: purpose, phases: [PhaseRecord(phase: .focus, start: start, end: start.addingTimeInterval(1500))])
            s.completed = true
            try? store.append(s)
        }
        let model = Model(engine: engine, store: store)
        model.tick = t

        /// Renders at 2x, like a Retina screen, whatever screen (if any) this runs on.
        func render(_ host: NSView, to path: String) {
            host.frame = NSRect(origin: .zero, size: host.fittingSize)
            host.layoutSubtreeIfNeeded()
            let size = host.bounds.size
            guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2), pixelsHigh: Int(size.height * 2),
                                             bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                             colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return }
            rep.size = size
            host.cacheDisplay(in: host.bounds, to: rep)
            try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
        }
        func shot(_ name: String) {
            for scheme in [ColorScheme.light] {
                model.tick = t
                let root = ZStack {
                    (scheme == .dark ? Color(white: 0.16) : Color(white: 0.82))
                    TimerView(model: model).padding(20)
                }
                .environment(\.colorScheme, scheme)
                let host = NSHostingView(rootView: root)
                host.appearance = NSAppearance(named: scheme == .dark ? .darkAqua : .aqua)
                render(host, to: "\(dir)/\(name)-\(scheme == .dark ? "dark" : "light").png")
            }
        }
        func shotSettings() {
            render(NSHostingView(rootView: SettingsView(model: model)), to: "\(dir)/8-settings.png")
        }
        func advance(_ m: Double) { t = t.addingTimeInterval(m * 60) }
        let savedStyle = model.clockStyle
        func discShot(_ name: String) {
            model.clockStyle = .disc; shot(name); model.clockStyle = .ring
        }
        let savedSeconds = model.showSeconds
        defer { model.clockStyle = savedStyle; model.showSeconds = savedSeconds }
        model.showSeconds = true
        model.clockStyle = .ring

        shot("1-idle")
        discShot("d1-idle")
        model.purpose = "Write chapter 3"
        shot("2-prompt")
        model.startFocus(); advance(10.38) // part-minutes, so the shots don't all read 00 seconds
        shot("3-focus")
        discShot("d3-focus")
        model.hoveringClock = true; shot("3b-focus-hover"); discShot("d3b-focus-hover")
        engine.pause(); shot("3c-paused-hover"); discShot("d3c-paused-hover")
        model.hoveringClock = false; shot("3d-paused")
        discShot("d3d-paused")
        engine.resume()
        model.showingToday = true; shot("3e-today-live"); model.showingToday = false
        advance(18)
        shot("4-focus-over")
        discShot("d4-focus-over")
        engine.startReview(); advance(2.2)
        shot("5-review")
        discShot("d5-review")
        engine.startRest(); advance(1.1)
        shot("6-rest")
        discShot("d6-rest")
        shotSettings()
    }
}
