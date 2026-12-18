import Foundation
import Testing
import CadenceCore
@testable import Cadence

/// Serialized: the tests share one `UserDefaults` key (in the test runner's domain, not the app's).
@Suite(.serialized)
struct ShowSecondsTests {
    private let key = "showSeconds"
    private let now = Date(timeIntervalSince1970: 1_000_000)

    init() { UserDefaults.standard.removeObject(forKey: key) }

    /// A model with a frozen clock and a scratch history file.
    private func makeModel() -> Model {
        let now = self.now
        let history = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).jsonl")
        return Model(engine: CadenceEngine(now: { now }), store: Store(url: history))
    }

    @Test func onByDefault() {
        #expect(makeModel().showSeconds)
    }

    @Test func choiceIsRemembered() {
        makeModel().showSeconds = false
        #expect(!makeModel().showSeconds)
        makeModel().showSeconds = true
        #expect(makeModel().showSeconds)
    }

    @Test(arguments: [false, true])
    func flippingKeepsTheSession(paused: Bool) throws {
        let model = makeModel()
        model.purpose = "Write"
        model.startFocus()
        if paused { model.togglePause() }
        let session = model.engine.session
        let id = try #require(model.engine.active).id
        let remaining = model.engine.remaining

        for on in [false, true] {
            model.showSeconds = on
            #expect(model.engine.session == session)
            #expect(model.engine.active?.id == id)
            #expect(model.engine.remaining == remaining)
            #expect(model.engine.isPaused == paused)
        }
    }
}
