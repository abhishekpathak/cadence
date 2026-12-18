import SwiftUI
import CadenceCore

extension Phase {
    var color: Color {
        switch self {
        case .focus: return Color(red: 0.92, green: 0.34, blue: 0.28)
        case .review: return Color(red: 0.25, green: 0.52, blue: 0.96)
        case .rest: return Color(red: 0.20, green: 0.70, blue: 0.45)
        }
    }
}

extension Font {
    static func rounded(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

/// Capsule button: tinted fill, solid when prominent. No hover state (the @State macro
/// isn't available in this toolchain), so feedback is the pressed state only.
struct PillButtonStyle: ButtonStyle {
    var tint: Color
    var prominent = false
    var wide = false
    var width: CGFloat?

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.rounded(15, .semibold))
            .lineLimit(1)
            .frame(width: width)
            .frame(maxWidth: wide ? .infinity : nil)
            .padding(.horizontal, wide ? 6 : 16).padding(.vertical, 9)
            .foregroundStyle(prominent ? Color.white : tint)
            .background(Capsule().fill(prominent ? tint : tint.opacity(0.12)))
            .opacity(configuration.isPressed ? 0.7 : 1)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

/// The start screen's button: a big solid disc with a play glyph, inviting a press.
struct PlayButtonStyle: ButtonStyle {
    var tint: Color
    var size: CGFloat = 72

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: size * 0.36, weight: .bold))
            .foregroundStyle(Color.white)
            .offset(x: size * 0.035) // a play triangle's visual centre sits right of its box centre
            .frame(width: size, height: size)
            .background(Circle().fill(tint))
            .shadow(color: tint.opacity(configuration.isPressed ? 0.2 : 0.35), radius: configuration.isPressed ? 4 : 10, y: configuration.isPressed ? 1 : 4)
            .contentShape(Circle())
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

/// A pie slice between two fractions of a turn, measured clockwise from 12 o'clock.
struct Wedge: Shape {
    var from: Double
    var to: Double
    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(from, to) }
        set { from = newValue.first; to = newValue.second }
    }

    func path(in rect: CGRect) -> Path {
        guard to > from else { return Path() }
        let c = CGPoint(x: rect.midX, y: rect.midY), r = min(rect.width, rect.height) / 2
        var p = Path()
        p.move(to: c)
        p.addArc(center: c, radius: r, startAngle: .degrees(-90 + from * 360), endAngle: .degrees(-90 + to * 360), clockwise: false)
        p.closeSubpath()
        return p
    }
}

/// Twelve ticks, one per five minutes; the quarter-hour ones longer.
struct Ticks: Shape {
    var inset: CGFloat
    var length: CGFloat
    var majorLength: CGFloat

    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY), r = min(rect.width, rect.height) / 2 - inset
        var p = Path()
        for i in 0..<12 {
            let a = Double(i) / 12 * 2 * .pi - .pi / 2
            let l = i % 3 == 0 ? majorLength : length
            p.move(to: CGPoint(x: c.x + cos(a) * r, y: c.y + sin(a) * r))
            p.addLine(to: CGPoint(x: c.x + cos(a) * (r - l), y: c.y + sin(a) * (r - l)))
        }
        return p
    }
}

/// A 60-minute dial in the style of a Time Timer: the wedge is the time left on an absolute
/// scale, so its size reads as minutes at a glance (a quarter of the face is 15 minutes).
struct Dial: View {
    enum Mode { case idle, running, paused }
    var remaining: TimeInterval
    /// The length of a full turn: an hour, divided by the engine's time scale.
    var turn: TimeInterval
    var color: Color
    var overColor: Color
    var mode: Mode

    private static let ink = Color(white: 0.12)

    var body: some View {
        let over = remaining < 0
        let left = min(max(remaining / turn, 0), 1)          // longer than an hour: a full disc
        let past = min(max(-remaining / turn, 0), 1)
        ZStack {
            Circle().fill(Color.white)
            ZStack {
                if over {
                    // Done: the face is empty; a thin orange wedge grows from 12 with the overtime.
                    Wedge(from: 0, to: past).fill(overColor.opacity(0.85))
                } else {
                    // Time left sits just counter-clockwise of 12 and shrinks back towards it.
                    Wedge(from: 1 - left, to: 1)
                        .fill(color.opacity(mode == .running ? 1 : mode == .paused ? 0.35 : 0.15))
                }
            }
            .padding(14)
            .animation(.linear(duration: 0.25), value: remaining)
            Ticks(inset: 4, length: 4, majorLength: 7)
                .stroke(Self.ink.opacity(0.3), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
            Circle().strokeBorder(over ? overColor : Self.ink.opacity(0.12), lineWidth: over ? 2 : 1.5)
            Circle().fill(Color.white).frame(width: 12, height: 12) // the knob
                .overlay(Circle().strokeBorder(Self.ink.opacity(0.15), lineWidth: 1))
                .shadow(color: .black.opacity(0.12), radius: 1.5, y: 0.5)
        }
    }
}

struct TimerView: View {
    @ObservedObject var model: Model
    @FocusState private var focused: Bool

    static let width: CGFloat = 280
    /// One size for every state, matching the running layout.
    static let height: CGFloat = 343
    private static let overflowColor = Color.orange
    private static let ink = Color(white: 0.12)
    private static let subtle = Color(white: 0.45)
    private static let radius: CGFloat = 22

    // Type scale: one body size, a small caps label a step down, and the clock.
    // Colour: ink for what you're doing, subtle for everything around it, phase colour for state.
    private static let body = Font.rounded(15)
    private static let bodyMedium = Font.rounded(15, .medium)
    private static let label = Font.rounded(13, .bold)

    var body: some View {
        VStack(spacing: 12) {
            if model.showingToday {
                todayList
            } else if let a = model.engine.active, let r = model.engine.remaining {
                running(a.phase, remaining: r)
            } else {
                idle
            }
        }
        .padding(20)
        .frame(width: Self.width, height: Self.height)
        .background(RoundedRectangle(cornerRadius: Self.radius).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: Self.radius).stroke(Color.black.opacity(0.08), lineWidth: 1))
        .environment(\.colorScheme, .light) // deliberately white in both system appearances
    }

    // MARK: States

    /// The start screen: the question and a big play button, together in the middle.
    /// Return or the button starts the timer straight away.
    private var idle: some View {
        VStack(spacing: 32) {
            Spacer(minLength: 0)
            TextField("", text: $model.purpose, prompt: Text("What’s the focus?").foregroundColor(Self.subtle.opacity(0.7)))
                .textFieldStyle(.plain)
                .font(.rounded(22, .medium)).foregroundStyle(Self.ink)
                .multilineTextAlignment(.center)
                .lineLimit(1)
                .focused($focused)
                .onSubmit { model.startFocus() }
                .onAppear { focused = true }
                .padding(.horizontal, 14).padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color.black.opacity(focused ? 0.05 : 0.035)))
                .overlay(RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(Phase.focus.color.opacity(focused ? 0.45 : 0), lineWidth: 1.5))
                .animation(.easeOut(duration: 0.15), value: focused)
                .contentShape(Rectangle())
                .onTapGesture { focused = true }
            Button(action: model.startFocus) { Image(systemName: "play.fill") }
                .buttonStyle(PlayButtonStyle(tint: Phase.focus.color, size: 96))
                .help("Start focusing")
            Spacer(minLength: 0)
        }
        // Pinned to the bottom without taking space from the centred pair.
        .overlay(alignment: .bottom) { infoLine(small: true) }
    }

    /// The ring + time. Hovering hides the time and shows a centred glyph.
    /// `remaining` and `phaseColor` feed the disc, which draws time on an absolute 60-minute scale.
    private func clock(progress: Double, accent: Color, timeColor: Color, time: TimeInterval, icon: String,
                       remaining: TimeInterval, phaseColor: Color,
                       dim: Bool = false, action: @escaping () -> Void) -> some View {
        ZStack {
            switch model.clockStyle {
            case .ring:
                Circle().stroke(Color.black.opacity(0.06), lineWidth: 9)
                Circle().trim(from: 0, to: progress)
                    .stroke(accent, style: StrokeStyle(lineWidth: 9, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 0.25), value: progress)
            case .disc:
                // No number on the face: the wedge is the reading.
                Dial(remaining: remaining, turn: 3600 / model.engine.scale, color: phaseColor,
                     overColor: Self.overflowColor,
                     mode: model.engine.active == nil ? .idle : model.engine.isPaused ? .paused : .running)
                    .opacity(model.hoveringClock ? 0.25 : 1) // steps back for the play/pause glyph
            }
            if model.clockStyle == .ring {
                VStack(spacing: 0) {
                    let t = ClockText.minutesAndSeconds(time)
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(model.showSeconds ? t.minutes : ClockText.minutes(time))
                            .font(.system(size: 48, weight: .light, design: .rounded).monospacedDigit())
                            .foregroundStyle(timeColor)
                        if model.showSeconds {
                            Text(t.seconds)
                                .font(.system(size: 48 * 0.4, weight: .thin, design: .rounded).monospacedDigit())
                                .foregroundStyle(Self.subtle)
                        }
                    }
                    if !model.showSeconds {
                        Text("min").font(Self.bodyMedium).foregroundStyle(Self.subtle)
                    }
                }
                .offset(y: model.showSeconds ? 0 : 4) // optically centres the number, not the number + unit
                .opacity(model.hoveringClock ? 0 : (dim ? 0.5 : 1))
            }
            // Hover: one big glyph, so it's plain that the whole clock is the button.
            if model.hoveringClock {
                Image(systemName: icon)
                    .font(.system(size: 44, weight: .medium))
                    .foregroundStyle(accent)
                    .transition(.opacity)
            }
        }
        .frame(width: 160, height: 160)
        .contentShape(Circle())
        .onHover { model.hoveringClock = $0 }
        .onTapGesture(perform: action)
        .animation(.easeOut(duration: 0.15), value: model.hoveringClock)
    }

    /// "N pomos today"; clicking it opens today's list. Above the main button while running;
    /// small and quiet at the foot of the start screen.
    private var infoLine: some View { infoLine(small: false) }

    private func infoLine(small: Bool) -> some View {
        let today = "\(model.todayCount) \(model.todayCount == 1 ? "pomo" : "pomos") today"
        return Button { model.showingToday = true } label: {
            Text(today)
                .font(small ? .rounded(12, .medium) : Self.bodyMedium)
                .foregroundStyle(Self.subtle.opacity(small ? 0.75 : 1))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Show today's pomos")
    }

    private static let timeFormat: DateFormatter = {
        let f = DateFormatter(); f.dateStyle = .none; f.timeStyle = .short; return f
    }()

    /// Today's pomos, swapped in place of the timer at the same window size.
    private var todayList: some View {
        VStack(spacing: 12) {
            ZStack {
                Text("TODAY").font(Self.label).tracking(1.8).foregroundStyle(Self.subtle)
                HStack {
                    Button { model.showingToday = false } label: {
                        Image(systemName: "chevron.left").font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Self.subtle).frame(width: 28, height: 22).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain).help("Back to the timer")
                    Spacer()
                }
            }
            if model.todaySessions.isEmpty {
                Text("No pomos yet today").font(Self.body).foregroundStyle(Self.subtle)
                    .frame(maxHeight: .infinity)
            } else {
                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: true) {
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(model.todaySessions) { s in
                                HStack(alignment: .firstTextBaseline, spacing: 12) {
                                    Text(Self.timeFormat.string(from: s.startedAt))
                                        .font(Self.body.monospacedDigit()).foregroundStyle(Self.subtle)
                                        .lineLimit(1).fixedSize()
                                        .frame(width: 76, alignment: .leading)
                                    Text(s.purpose).font(Self.body).foregroundStyle(Self.ink)
                                        .lineLimit(1).truncationMode(.tail)
                                    Spacer(minLength: 0)
                                }
                                .padding(.vertical, 7)
                                .help(s.purpose)
                                .id(s.id)
                            }
                        }
                    }
                    .onAppear { if let last = model.todaySessions.last { proxy.scrollTo(last.id, anchor: .bottom) } }
                }
                .frame(maxHeight: .infinity)
            }
            if let a = model.engine.active, let r = model.engine.remaining {
                liveStrip(a.phase, remaining: r)
            }
        }
    }

    /// A quiet reminder of the running timer while the list is open; tapping it goes back.
    private func liveStrip(_ phase: Phase, remaining r: TimeInterval) -> some View {
        let paused = model.engine.isPaused
        let color = paused ? Self.subtle : (r < 0 ? Self.overflowColor : phase.color)
        return Button { model.showingToday = false } label: {
            HStack(spacing: 8) {
                Circle().fill(color).frame(width: 8, height: 8)
                Text(phase.label + (paused ? " · paused" : ""))
                    .font(Self.bodyMedium).foregroundStyle(Self.subtle)
                Spacer()
                Text(ClockText.minutes(r) + " min").font(Self.bodyMedium.monospacedDigit()).foregroundStyle(color)
            }
            .padding(.horizontal, 14).padding(.vertical, 9)
            .background(Capsule().fill(Color.black.opacity(0.04)))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .help("Back to the timer")
    }

    private func running(_ phase: Phase, remaining r: TimeInterval) -> some View {
        let over = r < 0
        let accent = over ? Self.overflowColor : phase.color
        let paused = model.engine.isPaused
        let shown = paused ? Self.subtle : accent
        let total = model.engine.active?.duration ?? model.engine.duration(of: phase)
        let progress = min(max(1 - r / total, 0), 1)
        return VStack(spacing: 12) {
            Text(phase.label.uppercased() + (paused ? " · PAUSED" : over ? " · OVER" : ""))
                .font(Self.label).tracking(1.8).foregroundStyle(shown)
            clock(progress: progress, accent: shown, timeColor: Self.ink,
                  time: r, icon: paused ? "play.fill" : "pause.fill",
                  remaining: r, phaseColor: phase.color,
                  dim: paused, action: model.togglePause)
            // What this session is for, on its own line; a session always has one ("Untitled" if left blank).
            Text(model.engine.session?.purpose ?? " ")
                .font(Self.bodyMedium).foregroundStyle(Self.subtle) // same voice as the today line below
                .lineLimit(1).truncationMode(.tail)
                .help(model.engine.session?.purpose ?? "")
            infoLine
            // One button in every phase, at the bottom: it finishes this step and moves to the next
            // (focus → review → rest → end). It wears the phase's colour (orange in overtime), like the ring.
            primary("Done", accent) {
                switch phase {
                case .focus: model.startReview()
                case .review: model.startRest()
                default: model.end()
                }
            }
        }
    }


    private func pill(_ t: String, _ tint: Color, prominent: Bool = false, wide: Bool = false,
                      _ action: @escaping () -> Void) -> some View {
        Button(t, action: action).buttonStyle(PillButtonStyle(tint: tint, prominent: prominent, wide: wide))
    }

    /// The one main action per screen: same width everywhere, centred.
    private func primary(_ t: String, _ tint: Color, _ action: @escaping () -> Void) -> some View {
        Button(t, action: action).buttonStyle(PillButtonStyle(tint: tint, prominent: true, width: 150))
    }
}
