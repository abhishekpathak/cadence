import Testing
@testable import CadenceCore

struct ClockTextTests {
    @Test(arguments: [
        (1500, "25 00"), (1499.5, "24 59"), (60, "1 00"), (59.9, "0 59"), (1, "0 01"),
        (0.5, "0 00"), (0, "0 00"), (-0.01, "+0 01"), (-1, "+0 01"), (-1.01, "+0 02"),
        (-60, "+1 00"), (14400, "240 00"),
    ])
    func minutesAndSeconds(remaining: Double, expected: String) {
        let t = ClockText.minutesAndSeconds(remaining)
        #expect("\(t.minutes) \(t.seconds)" == expected)
    }

    @Test(arguments: [
        (1500, "25"), (61, "2"), (60, "1"), (59, "1"), (0.5, "1"),
        (0, "+1"), (-30, "+1"), (-60, "+1"), (-61, "+2"),
    ])
    func minutesOnly(remaining: Double, expected: String) {
        #expect(ClockText.minutes(remaining) == expected)
    }
}
