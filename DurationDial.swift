import AppKit
import SwiftUI

struct DurationDial: View {
    @ObservedObject var timer: FocusTimer
    @State private var editing = false
    @State private var input = ""
    @State private var inputInvalid = false
    @FocusState private var inputFocused: Bool

    var body: some View {
        dial
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Duration dial")
            .accessibilityValue(FocusTimer.clockText(timer.focusSeconds))
            .accessibilityHint("Adjust in five-minute steps or open exact duration")
            .accessibilityAction(named: Text("Set exact duration")) { openEditor() }
            .accessibilityAdjustableAction(adjust)
            .help("Scroll for five-minute steps. Option-scroll for seconds. Click to enter an exact time.")
            .popover(isPresented: $editing, arrowEdge: .bottom) { editor }
    }

    private var dial: some View {
        HStack(spacing: 8) {
            Image(systemName: "chevron.up.chevron.down")
                .font(.system(size: 8, weight: .semibold))
                .foregroundStyle(.secondary)
            Text(FocusTimer.clockText(timer.focusSeconds))
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .monospacedDigit()
        }
        .padding(.horizontal, 10)
        .frame(height: 27)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 7))
        .overlay { RoundedRectangle(cornerRadius: 7).strokeBorder(.white.opacity(0.15)) }
        .overlay {
            DialGesture(step: { timer.stepDuration(direction: $0, precise: $1) },
                        edit: openEditor)
                .accessibilityHidden(true)
        }
    }

    private var editor: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Exact duration").font(.headline)
            HStack {
                TextField("m:ss", text: $input)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(.body, design: .monospaced))
                    .focused($inputFocused)
                    .onChange(of: input) { _, _ in inputInvalid = false }
                    .onSubmit { apply() }
                    .accessibilityLabel("Exact duration in minutes and seconds")
                Button("Set", action: apply)
                    .buttonStyle(.borderedProminent)
            }
            Text(inputInvalid ? "Enter 1:00 to 240:00." : "Use m:ss, for example 2:43.")
                .font(.caption)
                .foregroundStyle(inputInvalid ? Color.orange : Color.secondary)
        }
        .padding(14)
        .frame(width: 226)
        .onAppear { inputFocused = true }
    }

    private func adjust(_ direction: AccessibilityAdjustmentDirection) {
        switch direction {
        case .increment: timer.stepDuration(direction: 1, precise: false)
        case .decrement: timer.stepDuration(direction: -1, precise: false)
        @unknown default: break
        }
    }

    private func openEditor() {
        input = FocusTimer.clockText(timer.focusSeconds)
        inputInvalid = false
        editing = true
    }

    private func apply() {
        guard let seconds = Self.parse(input) else {
            inputInvalid = true
            return
        }
        timer.setDuration(seconds)
        editing = false
    }

    static func parse(_ input: String) -> Int? {
        let parts = input.trimmingCharacters(in: .whitespacesAndNewlines)
            .split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 1 || parts.count == 2,
              let minutes = Int(parts[0]), (0...240).contains(minutes) else { return nil }
        let seconds = parts.count == 2 ? Int(parts[1]) : 0
        guard let seconds, (0...59).contains(seconds) else { return nil }
        let duration = minutes * 60 + seconds
        return FocusTimer.durationRange.contains(duration) ? duration : nil
    }
}

private struct DialGesture: NSViewRepresentable {
    var step: (Int, Bool) -> Bool
    var edit: () -> Void

    func makeNSView(context: Context) -> ScrollView { ScrollView() }

    func updateNSView(_ view: ScrollView, context: Context) {
        view.step = step
        view.edit = edit
        view.toolTip = "Scroll for five-minute steps. Option-scroll for seconds. Click for exact time."
    }

    final class ScrollView: NSView {
        var step: ((Int, Bool) -> Bool)?
        var edit: (() -> Void)?
        private var accumulated: CGFloat = 0
        private var precise = false
        private var lastEvent: TimeInterval = 0
        private var lastTick: TimeInterval = 0

        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
        override func mouseDown(with event: NSEvent) {}

        override func mouseUp(with event: NSEvent) {
            if bounds.contains(convert(event.locationInWindow, from: nil)) {
                edit?()
            }
        }

        override func scrollWheel(with event: NSEvent) {
            guard event.momentumPhase.isEmpty else { return }
            let fine = event.modifierFlags.contains(.option)
            if fine != precise || event.phase.contains(.began) || event.timestamp - lastEvent > 0.3 {
                accumulated = 0
            }
            precise = fine
            lastEvent = event.timestamp
            let vertical = event.scrollingDeltaY
            let horizontal = event.scrollingDeltaX
            let delta = abs(vertical) >= abs(horizontal) ? vertical : horizontal
            guard delta != 0 else { return }
            let threshold: CGFloat = event.hasPreciseScrollingDeltas ? (fine ? 9 : 36) : 1
            accumulated += event.hasPreciseScrollingDeltas ? delta : (delta > 0 ? 1 : -1)
            while abs(accumulated) >= threshold {
                let direction = accumulated > 0 ? 1 : -1
                accumulated -= CGFloat(direction) * threshold
                guard step?(direction, fine) == true else {
                    accumulated = 0
                    return
                }
                if !fine && event.timestamp - lastTick > 0.05 {
                    NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
                    lastTick = event.timestamp
                }
            }
        }
    }
}
