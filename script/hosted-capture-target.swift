// Test-only window host. It runs only in the GitHub-hosted acceptance job.
import AppKit

guard ProcessInfo.processInfo.environment["GITHUB_ACTIONS"] == "true",
      CommandLine.arguments.count == 2 else { exit(64) }
let control = URL(fileURLWithPath: CommandLine.arguments[1])
let status = control.appendingPathExtension("status")
let app = NSApplication.shared
app.setActivationPolicy(.regular)

final class TargetView: NSView {
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        NSColor.blue.setFill(); bounds.fill()
        NSColor.green.setFill(); NSRect(x: 0, y: 0, width: 100, height: 80).fill()
    }
    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .arrow)
        addCursorRect(NSRect(x: 0, y: 0, width: 100, height: 80), cursor: .iBeam)
        addCursorRect(NSRect(x: 200, y: 0, width: 200, height: 150), cursor: .pointingHand)
    }
}
final class TestWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}
let target = TestWindow(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: false)
target.title = "FrameCraft Hosted Capture Target"
target.isReleasedWhenClosed = false
target.contentView = TargetView()
target.hasShadow = false
let cover = TestWindow(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: false)
cover.title = "FrameCraft Hosted Capture Cover"
cover.backgroundColor = .red
cover.isReleasedWhenClosed = false
cover.hasShadow = false
var previous = -1
let timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
    guard let data = try? Data(contentsOf: control),
          let command = try? JSONSerialization.jsonObject(with: data) as? [String: Int],
          let revision = command["revision"], revision != previous else { return }
    previous = revision
    let x = command["x"] ?? 100, y = command["y"] ?? 100
    let height = NSScreen.screens.first?.frame.height ?? 768
    let frame = NSRect(x: CGFloat(x), y: height - CGFloat(y) - 300, width: 400, height: 300)
    target.setFrame(frame, display: true)
    target.makeKeyAndOrderFront(nil)
    if command["cover"] == 1 {
        cover.setFrame(frame, display: true)
        cover.makeKeyAndOrderFront(nil)
    } else { cover.orderOut(nil) }
    app.activate(ignoringOtherApps: true)
    let reply: [String: Int] = ["revision": revision, "window": target.windowNumber, "cover": cover.windowNumber]
    if let output = try? JSONSerialization.data(withJSONObject: reply) {
        try? output.write(to: status, options: .atomic)
    }
}
RunLoop.main.add(timer, forMode: .common)
app.run()
