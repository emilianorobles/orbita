import SwiftUI

// Respiración guiada 4-4-6 con la metáfora de Órbita.
// Un ciclo de 14 s: inhala 4 s, sostén 4 s, exhala 6 s.

enum BreathStyle: String, CaseIterable, Identifiable {
    case circle, moonOrbit, moonPhase, sunrise, orbitExpand
    var id: String { rawValue }
    var title: String {
        switch self {
        case .circle: "Círculo (original)"
        case .moonOrbit: "Luna en órbita"
        case .moonPhase: "Fases de la luna"
        case .sunrise: "Amanecer"
        case .orbitExpand: "Órbitas que se expanden"
        }
    }
}

struct BreathState {
    enum Phase: Int { case inhale, hold, exhale }
    var phase: Phase
    /// Avance dentro de la fase (0 a 1).
    var progress: Double
    /// "Pulmones llenos": 0 vacío, 1 lleno (con curva suave).
    var fill: Double
    /// Respiraciones completas desde el inicio.
    var count: Int

    var label: String {
        switch phase {
        case .inhale: "Inhala"
        case .hold: "Sostén"
        case .exhale: "Exhala"
        }
    }

    static let cycle = 14.0

    static func at(_ t: Double) -> BreathState {
        let c = t.truncatingRemainder(dividingBy: cycle)
        let n = Int(t / cycle)
        func ease(_ x: Double) -> Double { 0.5 - 0.5 * cos(.pi * x) }
        if c < 4 { return .init(phase: .inhale, progress: c / 4, fill: ease(c / 4), count: n) }
        if c < 8 { return .init(phase: .hold, progress: (c - 4) / 4, fill: 1, count: n) }
        let p = (c - 8) / 6
        return .init(phase: .exhale, progress: p, fill: 1 - ease(p), count: n)
    }
}

/// Reloj de respiración: en capturas se congela en un instante fijo.
struct BreathClock<Content: View>: View {
    var frozenAt: Double? = nil
    /// Recibe el estado de la respiración y el tiempo transcurrido (para giros continuos).
    @ViewBuilder var content: (BreathState, Double) -> Content
    @State private var start = Date()

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: frozenAt != nil)) { ctx in
            let t = frozenAt ?? ctx.date.timeIntervalSince(start)
            let s = BreathState.at(t)
            content(s, t)
                .sensoryFeedback(.impact(weight: .light), trigger: s.phase.rawValue)
        }
    }
}

// MARK: - 1 · Luna en órbita (una respiración = una vuelta)

struct BreathMoonOrbit: View {
    var s: BreathState
    var body: some View {
        let a: CGFloat = 125, b: CGFloat = 36, tilt = -14.0
        // Inhala: de atrás (arriba) al frente (abajo) por la derecha. Exhala: regresa por la izquierda.
        let theta: Double = switch s.phase {
        case .inhale: -Double.pi / 2 + Double.pi * s.fill
        case .hold: Double.pi / 2
        case .exhale: Double.pi / 2 + Double.pi * (1 - s.fill)
        }
        let depth = sin(theta)
        let moon = CGPoint(x: a * cos(theta), y: b * sin(theta))
        let moonSize = 20 + 12 * depth
        let gold = Color(red: 1, green: 0.86, blue: 0.6)
        ZStack {
            orbit(a: a, b: b, front: false).rotationEffect(.degrees(tilt))
            if depth <= 0 { moonView(size: moonSize, color: gold, glow: 0.3).offset(x: moon.x, y: moon.y).rotationEffect(.degrees(tilt)) }
            Circle()
                .fill(LinearGradient(colors: [Color(red: 0.62, green: 0.64, blue: 1), Color(red: 0.30, green: 0.28, blue: 0.75)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 104, height: 104)
                .shadow(color: Color(red: 0.6, green: 0.6, blue: 1).opacity(0.3 + 0.5 * s.fill), radius: 12 + 20 * s.fill)
                .overlay(Text(s.label).font(.headline).foregroundStyle(.white))
            orbit(a: a, b: b, front: true).rotationEffect(.degrees(tilt))
            if depth > 0 { moonView(size: moonSize, color: gold, glow: 0.4 + 0.6 * depth).offset(x: moon.x, y: moon.y).rotationEffect(.degrees(tilt)) }
        }
        .frame(width: 280, height: 220)
    }

    private func orbit(a: CGFloat, b: CGFloat, front: Bool) -> some View {
        Ellipse()
            .trim(from: front ? 0 : 0.5, to: front ? 0.5 : 1)
            .stroke(.white.opacity(front ? 0.55 : 0.22), lineWidth: 1.2)
            .frame(width: a * 2, height: b * 2)
    }

    private func moonView(size: CGFloat, color: Color, glow: Double) -> some View {
        Circle().fill(color.gradient).frame(width: size, height: size)
            .shadow(color: color.opacity(glow), radius: 10)
    }
}

// MARK: - 2 · Fases de la luna (se llena al inhalar, mengua al exhalar)

struct BreathMoonPhase: View {
    var s: BreathState
    var body: some View {
        let gold = Color(red: 1, green: 0.88, blue: 0.66)
        ZStack {
            Circle().fill(.white.opacity(0.06))
                .frame(width: 210, height: 210)
            // Como la luna real: crece iluminando la derecha y mengua apagándose
            // por la derecha (queda iluminado el lado izquierdo), por eso se refleja al exhalar.
            MoonLit(fraction: max(0.001, s.fill))
                .fill(LinearGradient(colors: [Color(red: 1, green: 0.95, blue: 0.82), gold], startPoint: .top, endPoint: .bottom))
                .scaleEffect(x: s.phase == .exhale ? -1 : 1)
            .frame(width: 200, height: 200)
            .shadow(color: gold.opacity(0.25 + 0.5 * s.fill), radius: 10 + 26 * s.fill)
            Text(s.label).font(.headline).foregroundStyle(.white)
                .shadow(color: .black.opacity(0.4), radius: 4)
                .offset(y: 132)
        }
        .frame(width: 280, height: 280)
    }
}

// MARK: - 3 · Amanecer (el sol sube al inhalar y se pone al exhalar)

struct BreathSunrise: View {
    var s: BreathState
    var body: some View {
        let sunY = 70 - 110 * s.fill
        ZStack {
            // Sol con halo, recortado por el horizonte.
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [Color(red: 1, green: 0.9, blue: 0.65).opacity(0.9), Color(red: 1, green: 0.65, blue: 0.4).opacity(0)], center: .center, startRadius: 30, endRadius: 150))
                    .frame(width: 300, height: 300)
                    .opacity(0.4 + 0.6 * s.fill)
                Circle().fill(Color(red: 1, green: 0.88, blue: 0.62))
                    .frame(width: 92, height: 92)
            }
            .offset(y: sunY)
            .mask(Rectangle().frame(width: 320, height: 240).offset(y: -50))
            // Horizonte.
            Capsule().fill(.white.opacity(0.7)).frame(width: 280, height: 2).offset(y: 70)
            Text(s.label).font(.headline).foregroundStyle(.white).offset(y: 100)
        }
        .frame(width: 300, height: 260)
    }
}

// MARK: - 4 · Órbitas que se expanden (como los pulmones)

struct BreathOrbitExpand: View {
    var s: BreathState
    var spin: Double
    var body: some View {
        let scale = 0.62 + 0.38 * s.fill
        ZStack {
            ForEach(0..<3, id: \.self) { i in
                let r = CGFloat(60 + i * 38) * scale
                let angle = spin * (1.0 - Double(i) * 0.25) + Double(i) * 2.1
                ZStack {
                    Circle().stroke(.white.opacity(0.18 + 0.1 * Double(2 - i)), style: StrokeStyle(lineWidth: 1, dash: i == 2 ? [2, 5] : []))
                        .frame(width: r * 2, height: r * 2)
                    Circle().fill(i == 1 ? Color(red: 1, green: 0.86, blue: 0.6) : Color(red: 0.72, green: 0.7, blue: 1))
                        .frame(width: CGFloat(12 - i * 2), height: CGFloat(12 - i * 2))
                        .shadow(color: .white.opacity(0.6), radius: 4)
                        .offset(x: r * cos(angle), y: r * sin(angle))
                }
            }
            Circle()
                .fill(RadialGradient(colors: [.white, Color(red: 1, green: 0.85, blue: 0.55), Color(red: 1, green: 0.7, blue: 0.4).opacity(0)], center: .center, startRadius: 2, endRadius: 46))
                .frame(width: 92, height: 92)
                .scaleEffect(0.85 + 0.25 * s.fill)
            Text(s.label).font(.headline).foregroundStyle(.white).offset(y: 150)
        }
        .frame(width: 300, height: 320)
    }
}

// MARK: - Contador de lunas: una estrella por respiración completa

struct BreathStars: View {
    var count: Int
    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<8, id: \.self) { i in
                let lit = i < count % 8 || (count > 0 && count % 8 == 0)
                SparkleStar()
                    .fill(lit ? AnyShapeStyle(Color(red: 1, green: 0.8, blue: 0.45).gradient) : AnyShapeStyle(.white.opacity(0.18)))
                    .frame(width: 14, height: 14)
                    .shadow(color: lit ? Color(red: 1, green: 0.8, blue: 0.45).opacity(0.7) : .clear, radius: 4)
            }
        }
        .accessibilityLabel("\(count) lunas completas")
    }
}

/// Vista de respiración según el estilo (la usa "Momento difícil").
struct BreathVisual: View {
    var style: BreathStyle
    var s: BreathState
    var spin: Double

    var body: some View {
        switch style {
        case .circle: BreathCircle(s: s)
        case .moonOrbit: BreathMoonOrbit(s: s)
        case .moonPhase: BreathMoonPhase(s: s)
        case .sunrise: BreathSunrise(s: s)
        case .orbitExpand: BreathOrbitExpand(s: s, spin: spin)
        }
    }
}

/// El círculo original, ahora manejado por el mismo reloj.
struct BreathCircle: View {
    var s: BreathState
    var body: some View {
        let lavender = Color(red: 0.78, green: 0.73, blue: 1)
        let scale = 0.72 + 0.28 * s.fill
        ZStack {
            ForEach(0..<3, id: \.self) { i in
                Circle().stroke(lavender.opacity(0.25 - Double(i) * 0.07), lineWidth: 1)
                    .scaleEffect(scale + CGFloat(i) * 0.14)
            }
            Circle()
                .fill(RadialGradient(colors: [lavender.opacity(0.9), Color(red: 0.36, green: 0.37, blue: 0.88).opacity(0.5)], center: .center, startRadius: 4, endRadius: 120))
                .scaleEffect(scale)
                .shadow(color: lavender.opacity(0.6), radius: 30)
            Text(s.label).font(.title3.weight(.semibold)).foregroundStyle(.white)
        }
        .frame(width: 210, height: 210)
    }
}
