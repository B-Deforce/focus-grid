import AppKit
import SwiftUI

private let panelColor = Color(red: 0.055, green: 0.075, blue: 0.067)
private let surface = Color(red: 0.096, green: 0.123, blue: 0.109)
private let ink = Color(red: 0.91, green: 0.95, blue: 0.92)
private let muted = Color(red: 0.62, green: 0.70, blue: 0.65)
private let mint = Color(red: 0.53, green: 0.90, blue: 0.65)
private let stroke = Color.white.opacity(0.095)

struct TimerView: View {
    @ObservedObject var timer: FocusTimer
    var hide: () -> Void
    @FocusState private var field: Field?
    private enum Field { case title }

    static func panelSize(compact: Bool, blocks: Int) -> NSSize {
        guard compact else { return NSSize(width: 340, height: 344) }
        let columns = blocks > 8 ? (blocks + 1) / 2 : blocks
        return NSSize(width: 100 + columns * 20, height: 48)
    }

    var body: some View {
        let size = Self.panelSize(compact: timer.compact, blocks: timer.blockCount)
        Group {
            if timer.compact { compactPanel } else { expandedPanel }
        }
        .frame(width: size.width, height: size.height)
        .foregroundStyle(ink)
        .background {
            let shape = RoundedRectangle(cornerRadius: timer.compact ? 13 : 20)
            shape.fill(panelColor.gradient).overlay { shape.strokeBorder(stroke) }
        }
        .preferredColorScheme(.dark)
    }

    private var expandedPanel: some View {
        VStack(spacing: 0) {
            header
            titleField.padding(.top, 14)
            timerFace.padding(.top, 10)
            grid.padding(.top, 10)
            settings.padding(.top, 13)
            actions.padding(.top, 11)
            Spacer(minLength: 0)
        }
        .padding(16)
    }

    private var compactPanel: some View {
        HStack(spacing: 9) {
            HStack {
                blocks(compact: true)
                Spacer(minLength: 0)
            }
            .overlay { WindowDragRegion() }
            Button(action: timer.toggleCompact) {
                Text(timer.displayTime)
                    .font(.system(size: 15, weight: .semibold, design: .monospaced))
                    .foregroundStyle(timer.phase == .paused ? .orange : ink)
                    .padding(.horizontal, 7)
                    .frame(height: 30)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Expand timer")
            .accessibilityLabel("Expand timer")
            .accessibilityValue(timer.displayTime)
        }
        .padding(.horizontal, 12)
    }

    private var header: some View {
        HStack(spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: "square.grid.2x2.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(mint)
                    .frame(width: 26, height: 26)
                    .background(mint.opacity(0.12), in: RoundedRectangle(cornerRadius: 7))
                Text("Focus Grid")
                    .font(.system(size: 13, weight: .semibold))
                Spacer()
            }
            .overlay { WindowDragRegion() }
            icon(timer.pinned ? "pin.fill" : "pin",
                 label: timer.pinned ? "Unpin timer" : "Pin above other windows",
                 selected: timer.pinned, action: timer.togglePin)
            icon("minus", label: "Compact view") {
                field = nil
                timer.toggleCompact()
            }
            icon("xmark", label: "Hide timer", action: hide)
                .keyboardShortcut("w", modifiers: .command)
        }
        .frame(height: 28)
    }

    private var titleField: some View {
        HStack(spacing: 9) {
            Image(systemName: "pencil.line")
                .font(.system(size: 13))
                .foregroundStyle(muted)
                .accessibilityHidden(true)
            TextField("Name your task", text: Binding(get: { timer.title }, set: timer.setTitle),
                      prompt: Text("Name your task").foregroundStyle(muted))
                .textFieldStyle(.plain)
                .font(.system(size: 13, weight: .medium))
                .focused($field, equals: .title)
                .onSubmit { field = nil }
                .accessibilityLabel("Task title")
        }
        .padding(.horizontal, 10)
        .frame(height: 34)
        .background(surface, in: RoundedRectangle(cornerRadius: 9))
        .overlay { RoundedRectangle(cornerRadius: 9).strokeBorder(field == .title ? mint.opacity(0.55) : stroke) }
    }

    private var timerFace: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 5) {
                Circle().fill(timer.phase == .paused ? Color.orange : mint)
                    .frame(width: 5, height: 5)
                Text(status).font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .tracking(1.2)
            }
            .foregroundStyle(timer.phase == .paused ? Color.orange : mint)
            Text(timer.displayTime)
                .font(.system(size: 54, weight: .light, design: .monospaced))
                .tracking(-4)
                .lineLimit(1)
                .accessibilityLabel("Time remaining")
                .accessibilityValue(timer.displayTime)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 76)
    }

    private var grid: some View {
        VStack(alignment: .leading, spacing: 7) {
            blocks(compact: false)
                .frame(height: 32, alignment: .center)
            HStack {
                let finalBlock = timer.totalSeconds % timer.secondsPerBlock
                Text(finalBlock == 0
                     ? "\(timer.minutesPerBlock) min per square"
                     : "\(timer.minutesPerBlock) min per square · last \(durationLabel(finalBlock))")
                Spacer()
                if timer.totalSeconds % 60 == 0 {
                    Text("\(Int(timer.elapsed / 60)) / \(timer.totalSeconds / 60) min")
                        .monospacedDigit()
                } else {
                    Text("\(FocusTimer.clockText(Int(timer.elapsed))) / \(FocusTimer.clockText(timer.totalSeconds))")
                        .monospacedDigit()
                }
            }
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(muted)
        }
        .frame(height: 53, alignment: .top)
    }

    private func durationLabel(_ seconds: Int) -> String {
        if seconds % 60 == 0 { return "\(seconds / 60) min" }
        if seconds < 60 { return "\(seconds)s" }
        return FocusTimer.clockText(seconds)
    }

    private func blocks(compact: Bool) -> some View {
        let columns = timer.blockCount > 8 ? (timer.blockCount + 1) / 2 : timer.blockCount
        let rows = (timer.blockCount + columns - 1) / columns
        return VStack(alignment: .leading, spacing: compact ? 3 : 4) {
            ForEach(0..<rows, id: \.self) { row in
                HStack(spacing: compact ? 3 : 4) {
                    ForEach((row * columns)..<min((row + 1) * columns, timer.blockCount), id: \.self) { index in
                        block(timer.fill(for: index), index: index)
                            .frame(width: compact ? 17 : 23,
                                   height: rows > 1 ? (compact ? 10 : 14) : (compact ? 17 : 23))
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }

    private func block(_ fraction: Double, index: Int) -> some View {
        GeometryReader { geometry in
            let shape = RoundedRectangle(cornerRadius: 4)
            shape.fill(fraction > 0 && fraction < 1 ? mint.opacity(0.17) : surface)
                .overlay(alignment: .trailing) {
                    Rectangle()
                        .fill(blockColor(index))
                        .frame(width: geometry.size.width * fraction)
                }
                .clipShape(shape)
                .overlay { shape.strokeBorder(fraction > 0 && fraction < 1 ? mint.opacity(0.42) : stroke) }
        }
    }

    private func blockColor(_ index: Int) -> Color {
        let palette = [
            Color(red: 0.19, green: 0.59, blue: 0.34),
            Color(red: 0.30, green: 0.74, blue: 0.42),
            Color(red: 0.39, green: 0.82, blue: 0.48)
        ]
        return palette[index % palette.count]
    }

    private var settings: some View {
        Group {
            if timer.phase == .ready {
                HStack(spacing: 4) {
                    ForEach([15, 25, 45, 60], id: \.self) { minutes in
                        Button("\(minutes)m") {
                            field = nil
                            timer.setMinutes(minutes)
                        }
                        .buttonStyle(ChipStyle(selected: timer.focusSeconds == minutes * 60))
                        .accessibilityLabel("\(minutes) minutes")
                    }
                    Spacer(minLength: 4)
                    DurationDial(timer: timer)
                }
            } else {
                HStack(spacing: 7) {
                    Image(systemName: timer.phase == .finished ? "checkmark.circle" : "timer")
                    Text(sessionDescription)
                    Spacer()
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(muted)
            }
        }
        .frame(height: 27)
    }

    private var actions: some View {
        HStack(spacing: 8) {
            switch timer.phase {
            case .ready:
                primary("Start focus", symbol: "play.fill") {
                    field = nil
                    timer.startFocus()
                }
            case .running, .paused:
                primary(timer.phase == .running ? "Pause" : "Resume",
                        symbol: timer.phase == .running ? "pause.fill" : "play.fill") {
                    field = nil
                    timer.togglePause()
                }
                icon("arrow.counterclockwise", label: "Reset timer", width: 36, height: 36, action: timer.reset)
            case .finished:
                if timer.session == .focus {
                    primary("Start 5 min break", symbol: "cup.and.saucer.fill", action: timer.startBreak)
                    Button("New focus", action: timer.reset)
                        .buttonStyle(ChipStyle(selected: false, height: 36))
                } else {
                    primary("New focus", symbol: "arrow.counterclockwise", action: timer.reset)
                }
            }
        }
        .frame(height: 36)
    }

    private func primary(_ label: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(label, systemImage: symbol)
                .font(.system(size: 12, weight: .semibold))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .buttonStyle(PrimaryStyle())
    }

    private func icon(_ symbol: String, label: String, selected: Bool = false,
                      width: CGFloat = 28, height: CGFloat = 28, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .semibold))
                .frame(width: width, height: height)
        }
        .buttonStyle(ChipStyle(selected: selected, height: height, padding: 0))
        .accessibilityLabel(label)
        .help(label)
    }

    private var status: String {
        switch timer.phase {
        case .ready: return "READY TO FOCUS"
        case .running: return timer.session == .focus ? "FOCUSING" : "ON BREAK"
        case .paused: return "PAUSED"
        case .finished: return timer.session == .focus ? "FOCUS COMPLETE" : "BREAK COMPLETE"
        }
    }

    private var sessionDescription: String {
        if timer.phase == .finished { return timer.session == .focus ? "Time for a break?" : "Ready for another session?" }
        return timer.session == .focus ? "Focus session · \(durationLabel(timer.totalSeconds))" : "5-minute break"
    }
}

private struct ChipStyle: ButtonStyle {
    let selected: Bool
    var height: CGFloat = 27
    var padding: CGFloat = 8

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 11, weight: .semibold))
            .padding(.horizontal, padding)
            .frame(height: height)
            .foregroundStyle(selected ? mint : muted)
            .background(selected ? mint.opacity(0.14) : surface, in: RoundedRectangle(cornerRadius: 7))
            .overlay { RoundedRectangle(cornerRadius: 7).strokeBorder(selected ? mint.opacity(0.32) : stroke) }
            .opacity(configuration.isPressed ? 0.72 : 1)
    }
}

private struct PrimaryStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(panelColor)
            .background(mint.opacity(configuration.isPressed ? 0.78 : 1), in: RoundedRectangle(cornerRadius: 8))
    }
}

private struct WindowDragRegion: NSViewRepresentable {
    func makeNSView(context: Context) -> DragView { DragView() }
    func updateNSView(_ view: DragView, context: Context) {}

    final class DragView: NSView {
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
        override func mouseDown(with event: NSEvent) { window?.performDrag(with: event) }
    }
}
