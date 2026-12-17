import AppKit

struct Chime {
    private let sound: NSSound?

    init(bundle: Bundle = .main) {
        sound = ["m4a", "wav", "aiff", "caf"].lazy
            .compactMap { bundle.url(forResource: "chime", withExtension: $0) }
            .compactMap { NSSound(contentsOf: $0, byReference: false) }
            .first
    }

    /// Returns false when no chime file was bundled or playback didn't start, so the caller can fall back to the notification sound.
    func play() -> Bool {
        sound?.play() ?? false
    }
}
