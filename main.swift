import AppKit
import Combine
import SwiftUI

final class FocusPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

final class AppController: NSObject, NSApplicationDelegate {
    private let timer = FocusTimer()
    private var panel: FocusPanel!
    private var item: NSStatusItem!
    private var ticker: Timer?
    private var observation: AnyCancellable?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let size = TimerView.panelSize(compact: timer.compact, blocks: timer.blockCount)
        panel = FocusPanel(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        panel.title = "Focus Grid"
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        let hosting = NSHostingView(rootView: TimerView(timer: timer, hide: hide))
        hosting.sizingOptions = []
        panel.contentView = hosting
        panel.setContentSize(size)

        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let menu = NSMenu()
        menu.addItem(withTitle: "Show Timer", action: #selector(show), keyEquivalent: "")
        menu.addItem(withTitle: "Hide Timer", action: #selector(hide), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Pin Timer", action: #selector(togglePin), keyEquivalent: "")
        menu.addItem(withTitle: "Compact View", action: #selector(toggleCompact), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Focus Grid", action: #selector(quit), keyEquivalent: "q")
        for entry in menu.items { entry.target = self }
        item.menu = menu

        timer.onFinish = {
            if let sound = NSSound(named: "Glass") { sound.play() }
            else { NSSound.beep() }
        }
        observation = timer.objectWillChange.sink { [weak self] in
            DispatchQueue.main.async { self?.updatePresentation() }
        }
        let ticker = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in
            self?.timer.refresh()
        }
        RunLoop.main.add(ticker, forMode: .common)
        self.ticker = ticker

        updatePresentation()
        show()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        show()
        return false
    }

    private func updatePresentation() {
        let size = TimerView.panelSize(compact: timer.compact, blocks: timer.blockCount)
        if panel.frame.size != size {
            let oldFrame = panel.frame
            var origin = NSPoint(x: oldFrame.maxX - size.width, y: oldFrame.maxY - size.height)
            if let bounds = panel.screen?.visibleFrame {
                origin.x = min(max(origin.x, bounds.minX), bounds.maxX - size.width)
                origin.y = min(max(origin.y, bounds.minY), bounds.maxY - size.height)
            }
            panel.setFrame(NSRect(origin: origin, size: size), display: true)
        }
        let level: NSWindow.Level = timer.pinned ? .floating : .normal
        if panel.level != level { panel.level = level }
        let behavior: NSWindow.CollectionBehavior = timer.pinned
            ? [.canJoinAllSpaces, .fullScreenAuxiliary] : [.moveToActiveSpace]
        if panel.collectionBehavior != behavior { panel.collectionBehavior = behavior }
        item.menu?.items.first(where: { $0.action == #selector(togglePin) })?.title =
            timer.pinned ? "Unpin Timer" : "Pin Timer"
        item.menu?.items.first(where: { $0.action == #selector(toggleCompact) })?.title =
            timer.compact ? "Expand Timer" : "Compact View"

        guard let button = item.button else { return }
        let symbol = timer.phase == .finished ? "checkmark.circle" : "square.grid.2x2.fill"
        if button.image?.name() != NSImage.Name(symbol) {
            let image = NSImage(systemSymbolName: symbol, accessibilityDescription: "Focus Grid")
            image?.setName(NSImage.Name(symbol))
            image?.isTemplate = true
            button.image = image
        }
        let title = timer.phase == .running || timer.phase == .paused ? " " + timer.displayTime : ""
        if button.title != title {
            button.attributedTitle = NSAttributedString(
                string: title,
                attributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)]
            )
        }
        button.imagePosition = .imageLeft
        button.toolTip = timer.phase == .finished ? "Focus Grid · Session complete" : "Focus Grid"
    }

    @objc private func show() {
        if !panel.isVisible {
            let pointer = NSEvent.mouseLocation
            if let screen = NSScreen.screens.first(where: { $0.frame.contains(pointer) }) ?? NSScreen.main {
                let frame = screen.visibleFrame
                panel.setFrameTopLeftPoint(NSPoint(x: frame.maxX - panel.frame.width - 18, y: frame.maxY - 14))
            }
        }
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
    }

    @objc private func hide() { panel.orderOut(nil) }
    @objc private func togglePin() { timer.togglePin() }
    @objc private func toggleCompact() { timer.toggleCompact() }
    @objc private func quit() { NSApp.terminate(nil) }
}

let app = NSApplication.shared
let controller = AppController()
app.setActivationPolicy(.accessory)
app.delegate = controller
app.run()
