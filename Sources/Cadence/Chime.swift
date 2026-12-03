import AppKit

/// The bell played when a phase's time is up. It goes through the normal sound output, so system volume and mute apply.
struct Chime {
    /// Nil if the app has no readable `chime` file in its resources.
    private let sound: NSSound?

    init(bundle: Bundle = .main) {
        // Looked up by hand rather than through `Bundle.module`, which traps when its resource bundle is missing.
        sound = ["m4a", "wav", "aiff", "caf"].lazy
            .compactMap { bundle.url(forResource: "chime", withExtension: $0) }
            .compactMap { NSSound(contentsOf: $0, byReference: false) }
            .first
    }

    /// Returns false if nothing could be played, so the caller can fall back to another sound.
    func play() -> Bool {
        sound?.play() ?? false
    }
}
