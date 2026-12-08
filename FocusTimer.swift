import AppKit
import Combine
import Foundation

final class FocusTimer: ObservableObject {
    enum Phase: String, Codable {
        case ready, running, paused, finished
    }

    enum Session: String, Codable {
        case focus, rest
    }

    struct State: Codable {
        var title = ""
        var minutes = 25
        var durationSeconds: Int?
        var compact: Bool?
        var pinned = true
        var phase: Phase = .ready
        var session: Session = .focus
        var deadline: Date?
        var pausedSeconds: TimeInterval?
    }

    private let defaults: UserDefaults
    private let clock: () -> Date
    @Published private(set) var state: State
    @Published private(set) var now: Date
    var onFinish: (() -> Void)?

    init(defaults: UserDefaults = .standard, clock: @escaping () -> Date = Date.init) {
        self.defaults = defaults
        self.clock = clock
        now = clock()
        state = defaults.data(forKey: "timer-state")
            .flatMap { try? JSONDecoder().decode(State.self, from: $0) } ?? State()
        refresh()
    }

    var title: String { state.title }
    static let durationRange = 60...14_400

    var focusSeconds: Int { state.durationSeconds ?? state.minutes * 60 }
    var compact: Bool { state.compact ?? false }
    var pinned: Bool { state.pinned }
    var phase: Phase { state.phase }
    var session: Session { state.session }
    var totalSeconds: Int { session == .rest ? 300 : focusSeconds }

    var secondsRemaining: TimeInterval {
        switch phase {
        case .ready: return Double(totalSeconds)
        case .running: return min(Double(totalSeconds), max(0, (state.deadline ?? now).timeIntervalSince(now)))
        case .paused: return state.pausedSeconds ?? 0
        case .finished: return 0
        }
    }

    var displayTime: String {
        Self.clockText(Int(ceil(secondsRemaining)))
    }

    static func clockText(_ seconds: Int) -> String {
        String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    var elapsed: TimeInterval { Double(totalSeconds) - secondsRemaining }

    var minutesPerBlock: Int {
        switch totalSeconds {
        case ...300: return 1
        case ...2700: return 5
        case ...7200: return 10
        default: return 15
        }
    }

    var secondsPerBlock: Int { minutesPerBlock * 60 }

    var blockCount: Int {
        (totalSeconds + secondsPerBlock - 1) / secondsPerBlock
    }

    func fill(for index: Int) -> Double {
        let start = index * secondsPerBlock
        let length = min(secondsPerBlock, totalSeconds - start)
        guard length > 0 else { return 0 }
        let remaining = Double(start + length) - elapsed
        return min(1, max(0, remaining / Double(length)))
    }

    func setTitle(_ title: String) {
        save { $0.title = title }
    }

    func setMinutes(_ minutes: Int) {
        setDuration(min(240, max(1, minutes)) * 60)
    }

    func setDuration(_ seconds: Int) {
        guard phase == .ready else { return }
        let duration = min(Self.durationRange.upperBound, max(Self.durationRange.lowerBound, seconds))
        guard duration != focusSeconds else { return }
        save {
            $0.minutes = duration / 60
            $0.durationSeconds = duration
        }
    }

    @discardableResult
    func stepDuration(direction: Int, precise: Bool) -> Bool {
        let previous = focusSeconds
        if precise {
            setDuration(previous + direction)
        } else {
            let detent = 300
            let next = direction > 0
                ? (previous / detent + 1) * detent
                : ((previous - 1) / detent) * detent
            setDuration(next)
        }
        return focusSeconds != previous
    }

    func toggleCompact() {
        save { $0.compact = !($0.compact ?? false) }
    }

    func togglePin() {
        save { $0.pinned.toggle() }
    }

    func startFocus() {
        guard phase == .ready else { return }
        start(.focus)
    }

    func startBreak() {
        guard phase == .finished, session == .focus else { return }
        start(.rest)
    }

    func togglePause() {
        refresh()
        switch phase {
        case .running:
            let remaining = secondsRemaining
            save {
                $0.phase = .paused
                $0.pausedSeconds = remaining
                $0.deadline = nil
            }
        case .paused:
            now = clock()
            let deadline = now.addingTimeInterval(secondsRemaining)
            save {
                $0.phase = .running
                $0.deadline = deadline
                $0.pausedSeconds = nil
            }
        default: break
        }
    }

    func reset() {
        save {
            $0.phase = .ready
            $0.session = .focus
            $0.deadline = nil
            $0.pausedSeconds = nil
        }
    }

    func refresh() {
        let current = clock()
        if phase == .running {
            now = current
            if let deadline = state.deadline, current >= deadline {
                save {
                    $0.phase = .finished
                    $0.deadline = nil
                }
                onFinish?()
            }
        }
    }

    private func start(_ session: Session) {
        now = clock()
        let deadline = now.addingTimeInterval(Double(session == .rest ? 300 : focusSeconds))
        save {
            $0.phase = .running
            $0.session = session
            $0.deadline = deadline
            $0.pausedSeconds = nil
        }
    }

    private func save(_ change: (inout State) -> Void) {
        var updated = state
        change(&updated)
        state = updated
        if let data = try? JSONEncoder().encode(updated) {
            defaults.set(data, forKey: "timer-state")
        }
    }
}
