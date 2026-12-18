import Foundation

/// How the clock reads the time remaining, which is negative in overtime.
public enum ClockText {
    /// Whole minutes, no seconds, always rounded up: 30s left reads "1", and the first minute of
    /// overtime reads "+1". So the clock steps 2 → 1 → +1 → +2 and never shows a bare 0.
    public static func minutes(_ s: TimeInterval) -> String {
        s > 0 ? "\(Int((s / 60).rounded(.up)))" : "+\(max(1, Int((-s / 60).rounded(.up))))"
    }

    /// Minutes (never rolled into hours) and two-digit seconds. Time left rounds down to the second
    /// and overtime rounds up, so the clock steps 0 01 → 0 00 → +0 01.
    public static func minutesAndSeconds(_ s: TimeInterval) -> (minutes: String, seconds: String) {
        let total = Int(s < 0 ? (-s).rounded(.up) : s.rounded(.down))
        return ((s < 0 ? "+" : "") + "\(total / 60)", String(format: "%02d", total % 60))
    }
}
