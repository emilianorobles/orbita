import SwiftUI

// MARK: - Geometría pura del dial (sin UI, testeable)

/// Un aro de 24 h: medianoche arriba, sentido horario.
struct DialGeometry {
    static let minutesPerDay = 1440

    /// Ángulo en radianes para un minuto del día (0 = arriba).
    static func angle(for minutes: Int) -> Double {
        Double(minutes) / Double(minutesPerDay) * 2 * .pi - .pi / 2
    }

    /// Minuto del día para un punto relativo al centro.
    static func minutes(at point: CGPoint, center: CGPoint) -> Int {
        var a = atan2(point.y - center.y, point.x - center.x) + .pi / 2
        if a < 0 { a += 2 * .pi }
        return Int((a / (2 * .pi) * Double(minutesPerDay)).rounded()) % minutesPerDay
    }

    static func position(for minutes: Int, radius: CGFloat, center: CGPoint) -> CGPoint {
        let a = angle(for: minutes)
        return CGPoint(x: center.x + radius * cos(a), y: center.y + radius * sin(a))
    }

    static func snap(_ minutes: Int, to step: Int) -> Int {
        let s = Int((Double(minutes) / Double(step)).rounded()) * step
        return ((s % minutesPerDay) + minutesPerDay) % minutesPerDay
    }

    /// Distancia en minutos, hacia adelante, de `from` a `to` (0..<1440).
    static func forward(from: Int, to: Int) -> Int {
        ((to - from) % minutesPerDay + minutesPerDay) % minutesPerDay
    }
}

// MARK: - Piel visual: cada dirección la define distinto

struct DialSkin {
    enum Labels { case quarters, everyHour, none }
    enum Knob { case disc, ring, chunky }

    var trackWidth: CGFloat
    var track: Color
    var fastColors: [Color]
    var window: Color?
    var knob: Knob
    var knobFill: Color
    var knobGlyph: Color
    var ticks: Color
    var minorTicks: Bool
    var labels: Labels
    var labelColor: Color
    var labelFont: Font
    var glow: Bool
    var nowColor: Color
    /// La hora actual como un "sol" con brillo que recorre la órbita.
    var sunMarker: Bool = false
}

// MARK: - Dial de 24 h (interactivo en modo edición)

struct DayDial<Center: View>: View {
    @Binding var start: Int
    @Binding var duration: Int
    var skin: DialSkin
    var editable: Bool = true
    /// Fracción completada del ayuno (para "Hoy"); nil en modo edición.
    var progress: Double? = nil
    /// Fracción transcurrida de la ventana de comida (cuando está abierta).
    var windowProgress: Double? = nil
    var now: Int? = nil
    @ViewBuilder var center: () -> Center

    private enum DragMode { case none, startKnob, endKnob, arc(offset: Int) }
    @State private var mode: DragMode = .none
    @State private var hapticTick = 0

    private let step = 5
    private let minDuration = 60
    private let maxDuration = 23 * 60

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let c = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let r = side / 2 - skin.trackWidth / 2 - 4
            ZStack {
                ticksLayer(radius: r, center: c)
                Circle()
                    .stroke(skin.track, lineWidth: skin.trackWidth)
                    .frame(width: r * 2, height: r * 2)
                    .position(c)
                if let window = skin.window {
                    let end = (start + duration) % 1440
                    if let wp = windowProgress {
                        arc(from: end, length: 1440 - duration, radius: r)
                            .stroke(window.opacity(0.25), style: StrokeStyle(lineWidth: skin.trackWidth, lineCap: .round))
                            .frame(width: r * 2, height: r * 2)
                            .position(c)
                        arc(from: end, length: Int(Double(1440 - duration) * wp), radius: r)
                            .stroke(window, style: StrokeStyle(lineWidth: skin.trackWidth, lineCap: .round))
                            .frame(width: r * 2, height: r * 2)
                            .position(c)
                            .shadow(color: window.opacity(skin.glow ? 0.6 : 0), radius: 10)
                    } else {
                        arc(from: end, length: 1440 - duration, radius: r)
                            .stroke(window.opacity(0.55), style: StrokeStyle(lineWidth: skin.trackWidth * 0.34, lineCap: .round))
                            .frame(width: r * 2, height: r * 2)
                            .position(c)
                    }
                }
                fastArc(radius: r, center: c)
                if let now { nowMarker(now, radius: r, center: c) }
                if editable {
                    knob(symbol: "moon.fill", at: start, radius: r, center: c)
                    knob(symbol: "sun.max.fill", at: (start + duration) % 1440, radius: r, center: c)
                }
                center()
                    .frame(width: r * (skin.labels == .quarters ? 1.12 : 1.35))
                    .position(c)
            }
            .contentShape(Rectangle())
            .gesture(editable ? drag(radius: r, center: c) : nil)
        }
        .aspectRatio(1, contentMode: .fit)
        .sensoryFeedback(.selection, trigger: hapticTick)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Ayuno de \(Fmt.clock(start)) a \(Fmt.clock(start + duration)), \(Fmt.duration(duration))")
        .accessibilityAdjustableAction { direction in
            guard editable else { return }
            switch direction {
            case .increment: start = DialGeometry.snap(start + 15, to: step)
            case .decrement: start = DialGeometry.snap(start - 15, to: step)
            @unknown default: break
            }
        }
    }

    // MARK: Capas

    private func arc(from: Int, length: Int, radius: CGFloat) -> some Shape {
        Circle()
            .trim(from: 0, to: CGFloat(length) / 1440)
            .rotation(.degrees(Double(from) / 1440 * 360 - 90))
    }

    @ViewBuilder
    private func fastArc(radius r: CGFloat, center c: CGPoint) -> some View {
        let frac = CGFloat(duration) / 1440
        let gradient = AngularGradient(
            colors: skin.fastColors,
            center: .center,
            startAngle: .degrees(0),
            endAngle: .degrees(360 * Double(frac))
        )
        let base = Circle()
            .trim(from: 0, to: frac)
            .stroke(gradient, style: StrokeStyle(lineWidth: skin.trackWidth, lineCap: .round))
            .frame(width: r * 2, height: r * 2)
            .rotationEffect(.degrees(Double(start) / 1440 * 360 - 90))
            .position(c)
        if let progress {
            ZStack {
                base.opacity(0.28)
                Circle()
                    .trim(from: 0, to: frac * CGFloat(progress))
                    .stroke(gradient, style: StrokeStyle(lineWidth: skin.trackWidth, lineCap: .round))
                    .frame(width: r * 2, height: r * 2)
                    .rotationEffect(.degrees(Double(start) / 1440 * 360 - 90))
                    .position(c)
                    .shadow(color: skin.glow ? (skin.fastColors.last ?? .clear).opacity(0.55) : .clear, radius: 10)
            }
        } else {
            base.shadow(color: skin.glow ? (skin.fastColors.last ?? .clear).opacity(0.45) : .clear, radius: 10)
        }
    }

    private func ticksLayer(radius r: CGFloat, center c: CGPoint) -> some View {
        let inner = r - skin.trackWidth / 2 - 8
        return Canvas { ctx, _ in
            let count = skin.minorTicks ? 96 : 24
            for i in 0..<count {
                let minutes = i * 1440 / count
                let isHour = minutes % 60 == 0
                let isQuarterDay = minutes % 360 == 0
                guard isHour || skin.minorTicks else { continue }
                let len: CGFloat = isQuarterDay ? 10 : (isHour ? 6 : 3)
                let a = DialGeometry.angle(for: minutes)
                let p1 = CGPoint(x: c.x + inner * cos(a), y: c.y + inner * sin(a))
                let p2 = CGPoint(x: c.x + (inner - len) * cos(a), y: c.y + (inner - len) * sin(a))
                var path = Path()
                path.move(to: p1)
                path.addLine(to: p2)
                ctx.stroke(path, with: .color(skin.ticks.opacity(isHour ? 1 : 0.5)), lineWidth: isQuarterDay ? 2 : 1)
            }
            guard skin.labels != .none else { return }
            let labelR = inner - 24
            let hours = skin.labels == .quarters ? [0, 6, 12, 18] : Array(stride(from: 0, to: 24, by: 3))
            for h in hours {
                let p = DialGeometry.position(for: h * 60, radius: labelR, center: c)
                let text = Text(String(format: "%02d", h)).font(skin.labelFont).foregroundStyle(skin.labelColor)
                ctx.draw(text, at: p)
            }
        }
    }

    private func nowMarker(_ minutes: Int, radius r: CGFloat, center c: CGPoint) -> some View {
        let p = DialGeometry.position(for: minutes, radius: r, center: c)
        let size = skin.trackWidth * (skin.sunMarker ? 0.78 : 0.42)
        return Circle()
            .fill(skin.nowColor.gradient)
            .frame(width: size, height: size)
            .overlay(Circle().stroke(skin.sunMarker ? .white.opacity(0.9) : skin.track, lineWidth: 2))
            .shadow(color: skin.sunMarker ? skin.nowColor.opacity(0.9) : .clear, radius: 9)
            .position(p)
    }

    @ViewBuilder
    private func knob(symbol: String, at minutes: Int, radius r: CGFloat, center c: CGPoint) -> some View {
        let p = DialGeometry.position(for: minutes, radius: r, center: c)
        let size = skin.trackWidth * (skin.knob == .chunky ? 1.18 : 0.92)
        Group {
            switch skin.knob {
            case .disc:
                Circle().fill(skin.knobFill)
                    .overlay(Image(systemName: symbol).font(.system(size: size * 0.42, weight: .semibold)).foregroundStyle(skin.knobGlyph))
            case .ring:
                Circle().fill(skin.knobFill)
                    .overlay(Circle().stroke(skin.knobGlyph.opacity(0.25), lineWidth: 1))
                    .overlay(Image(systemName: symbol).font(.system(size: size * 0.40, weight: .medium)).foregroundStyle(skin.knobGlyph))
            case .chunky:
                Circle().fill(skin.knobFill)
                    .overlay(Circle().stroke(skin.knobGlyph, lineWidth: 3))
                    .overlay(Image(systemName: symbol).font(.system(size: size * 0.42, weight: .black)).foregroundStyle(skin.knobGlyph))
                    .shadow(color: .black.opacity(0.18), radius: 0, x: 0, y: 3)
            }
        }
        .frame(width: size, height: size)
        .position(p)
    }

    // MARK: Interacción (mismo concepto que el dial viejo: extremos y arco)

    private func drag(radius r: CGFloat, center c: CGPoint) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let m = DialGeometry.minutes(at: value.location, center: c)
                if case .none = mode {
                    mode = pickMode(at: value.startLocation, minutes: DialGeometry.minutes(at: value.startLocation, center: c), radius: r, center: c)
                }
                let old = (start, duration)
                switch mode {
                case .startKnob:
                    let end = (start + duration) % 1440
                    let s = DialGeometry.snap(m, to: step)
                    let d = DialGeometry.forward(from: s, to: end)
                    if d >= minDuration && d <= maxDuration { start = s; duration = d }
                case .endKnob:
                    let e = DialGeometry.snap(m, to: step)
                    let d = DialGeometry.forward(from: start, to: e)
                    if d >= minDuration && d <= maxDuration { duration = d }
                case .arc(let offset):
                    start = DialGeometry.snap(m - offset, to: step)
                case .none:
                    break
                }
                if old != (start, duration) { hapticTick += 1 }
            }
            .onEnded { _ in mode = .none }
    }

    private func pickMode(at point: CGPoint, minutes: Int, radius r: CGFloat, center c: CGPoint) -> DragMode {
        let sp = DialGeometry.position(for: start, radius: r, center: c)
        let ep = DialGeometry.position(for: (start + duration) % 1440, radius: r, center: c)
        let ds = hypot(point.x - sp.x, point.y - sp.y)
        let de = hypot(point.x - ep.x, point.y - ep.y)
        let reach = max(30, skin.trackWidth)
        if ds < reach || de < reach { return ds <= de ? .startKnob : .endKnob }
        let distToCenter = hypot(point.x - c.x, point.y - c.y)
        let onTrack = abs(distToCenter - r) < skin.trackWidth
        if onTrack && DialGeometry.forward(from: start, to: minutes) <= duration {
            return .arc(offset: DialGeometry.forward(from: start, to: minutes))
        }
        return .none
    }
}
