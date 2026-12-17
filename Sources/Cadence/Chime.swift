import AppKit

struct Chime {
    private let sound: NSSound?

    init(bundle: Bundle = .main) {
        sound = ["m4a", "wav", "aiff", "caf"].lazy
            .compactMap { bundle.url(forResource: "chime", withExtension: $0) }
            .compactMap { NSSound(contentsOf: $0, byReference: false) }
            .first
    }

    func play() -> Bool {
        sound?.play() ?? false
    }
}
