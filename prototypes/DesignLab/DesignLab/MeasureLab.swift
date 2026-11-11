import SwiftUI

// Exploración: 4 formas de enseñar "cómo medirte".
// A · Contorno de línea   B · Cinta 3D   C · Órbitas del cuerpo   D · Cinta como control

// MARK: - Silueta de contorno (vista frontal, sin rasgos)

/// Contorno frontal en una caja de 200×280. Puntos de referencia en `Landmark`.
nonisolated struct BodyOutline: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 200, sy = rect.height / 280
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy) }
        var p = Path()
        // Cabeza.
        p.addEllipse(in: CGRect(x: rect.minX + 78 * sx, y: rect.minY + 6 * sy, width: 44 * sx, height: 48 * sy))
        // Lado izquierdo y derecho (espejo).
        for side in [false, true] {
            func m(_ x: CGFloat) -> CGFloat { side ? 200 - x : x }
            p.move(to: pt(m(91), 52))
            p.addLine(to: pt(m(89), 66))
            p.addQuadCurve(to: pt(m(50), 80), control: pt(m(66), 66))
            p.addQuadCurve(to: pt(m(56), 112), control: pt(m(44), 92))
            p.addQuadCurve(to: pt(m(70), 172), control: pt(m(56), 148))
            p.addQuadCurve(to: pt(m(60), 220), control: pt(m(72), 196))
            p.addQuadCurve(to: pt(m(68), 278), control: pt(m(56), 250))
            // Pierna interior.
            p.move(to: pt(m(97), 236))
            p.addLine(to: pt(m(94), 278))
        }
        // Entrepierna.
        p.move(to: pt(97, 236))
        p.addQuadCurve(to: pt(103, 236), control: pt(100, 230))
        return p
    }
}

enum Landmark: String, CaseIterable, Identifiable {
    case neck = "Cuello", chest = "Pecho", waist = "Cintura", hip = "Cadera"
    var id: String { rawValue }
    /// Altura (y) y ancho del contorno en la caja de 200×280.
    var y: CGFloat { switch self { case .neck: 60; case .chest: 124; case .waist: 172; case .hip: 216 } }
    var width: CGFloat { switch self { case .neck: 22; case .chest: 90; case .waist: 62; case .hip: 82 } }
    var value: String { switch self { case .neck: "39.0"; case .chest: "102.0"; case .waist: "94.0"; case .hip: "104.5" } }
}

/// Cinta como elipse: mitad trasera punteada, mitad delantera sólida.
struct TapeEllipse: View {
    var width: CGFloat
    var color: Color
    var lineWidth: CGFloat = 3
    var progress: Double = 1
    var body: some View {
        ZStack {
            Ellipse().trim(from: 0.5, to: 1)
                .stroke(color.opacity(0.4), style: StrokeStyle(lineWidth: lineWidth * 0.7, lineCap: .round, dash: [3, 4]))
            Ellipse().trim(from: 0, to: 0.5 * progress)
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
        }
        .frame(width: width, height: width * 0.2)
    }
}

// MARK: - A · Contorno de línea

struct MeasureOptionA: View {
    var p: Palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { g in
            let scale = min(g.size.width / 200, g.size.height / 280)
            let w = 200 * scale, h = 280 * scale
            let ox = (g.size.width - w) / 2
            ZStack(alignment: .topLeading) {
                BodyOutline().stroke(p.inkSecondary.opacity(0.7), style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                    .frame(width: w, height: h)
                PhaseAnimator([0.0, 1.0], trigger: reduceMotion ? 0 : 1) { t in
                    TapeEllipse(width: (Landmark.waist.width + 18) * scale, color: p.window, progress: reduceMotion ? 1 : t)
                        .position(x: 100 * scale, y: Landmark.waist.y * scale)
                } animation: { _ in .easeInOut(duration: 1.6) }
                    .frame(width: w, height: h)
                // Punto de referencia con pulso.
                PhaseAnimator([1.0, 1.8], trigger: reduceMotion ? 0 : 1) { s in
                    ZStack {
                        Circle().fill(p.window.opacity(0.25)).frame(width: 10, height: 10).scaleEffect(s)
                        Circle().fill(p.window).frame(width: 6, height: 6)
                    }
                    .position(x: 100 * scale, y: (Landmark.waist.y + 4) * scale)
                } animation: { _ in .easeInOut(duration: 1) }
                    .frame(width: w, height: h)
                // Etiqueta con línea guía.
                Path { path in
                    path.move(to: CGPoint(x: 140 * scale, y: Landmark.waist.y * scale))
                    path.addLine(to: CGPoint(x: 182 * scale, y: Landmark.waist.y * scale))
                }
                .stroke(p.window, lineWidth: 1)
                .frame(width: w, height: h)
                Text("ombligo").font(.caption2.weight(.semibold)).foregroundStyle(p.window)
                    .position(x: 196 * scale, y: (Landmark.waist.y - 9) * scale)
            }
            .frame(width: w, height: h)
            .offset(x: ox)
        }
    }
}

// MARK: - B · Cinta 3D (torso como volumen)

struct MeasureOptionB: View {
    var p: Palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { ctx in
            let t = ctx.date.timeIntervalSince(start)
            Canvas { gc, size in
                let cx = size.width / 2
                let torso = CGRect(x: cx - 66, y: 10, width: 132, height: size.height - 20)
                // Volumen: degradado horizontal (claro al centro, oscuro a los lados).
                let shade = Gradient(colors: [p.surfaceRaised.opacity(0.6), p.surfaceRaised, p.surface, p.surfaceRaised, p.surfaceRaised.opacity(0.6)])
                gc.fill(Path(roundedRect: torso, cornerRadius: 56), with: .linearGradient(shade, startPoint: CGPoint(x: torso.minX, y: 0), endPoint: CGPoint(x: torso.maxX, y: 0)))
                // Cinta: banda elíptica con marcas que se desplazan (sensación de rodear).
                let cy = torso.midY + 10
                let a = torso.width / 2 + 6, b: CGFloat = 16
                var back = Path()
                back.addArc(center: .zero, radius: 1, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
                let ellipseBack = Path(ellipseIn: CGRect(x: cx - a, y: cy - b, width: 2 * a, height: 2 * b)).trimmedPath(from: 0.5, to: 1)
                gc.stroke(ellipseBack, with: .color(p.window.opacity(0.35)), style: StrokeStyle(lineWidth: 9, lineCap: .round))
                let ellipseFront = Path(ellipseIn: CGRect(x: cx - a, y: cy - b, width: 2 * a, height: 2 * b)).trimmedPath(from: 0, to: 0.5)
                gc.stroke(ellipseFront, with: .color(p.window), style: StrokeStyle(lineWidth: 11, lineCap: .round))
                // Marcas de centímetros sobre la mitad delantera.
                let shift = reduceMotion ? 0 : (t * 0.08).truncatingRemainder(dividingBy: 1.0 / 24)
                for i in 0..<24 {
                    let u = Double(i) / 24 + shift
                    guard u < 0.5 else { continue }
                    let theta = 2 * .pi * u
                    let x = cx + a * cos(theta), y = cy + b * sin(theta)
                    let depth = sin(theta)
                    var tick = Path()
                    tick.move(to: CGPoint(x: x, y: y - 4))
                    tick.addLine(to: CGPoint(x: x, y: y + (i % 4 == 0 ? 4 : 1)))
                    gc.stroke(tick, with: .color(Color.black.opacity(0.35 + 0.35 * depth)), lineWidth: 1)
                }
                // Lectura en el frente.
                let label = Text("94.0").font(.caption.weight(.bold).monospacedDigit()).foregroundStyle(Color.black.opacity(0.75))
                gc.draw(label, at: CGPoint(x: cx, y: cy + b + 1))
            }
        }
    }
}

// MARK: - C · Órbitas del cuerpo (todas las medidas en un mapa)

struct MeasureOptionC: View {
    var p: Palette
    var current: Landmark = .waist
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()

    private func status(_ l: Landmark) -> Int {
        let order = Landmark.allCases
        let i = order.firstIndex(of: l)!, c = order.firstIndex(of: current)!
        return i < c ? -1 : (i == c ? 0 : 1)
    }

    var body: some View {
        HStack(spacing: 8) {
            GeometryReader { g in
                let scale = min(g.size.width / 200, g.size.height / 280)
                let w = 200 * scale, h = 280 * scale
                ZStack(alignment: .topLeading) {
                    BodyOutline().stroke(p.inkSecondary.opacity(0.55), style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round))
                    ForEach(Landmark.allCases) { l in
                        let s = status(l)
                        let color: Color = s < 0 ? p.good : (s == 0 ? p.window : p.inkSecondary.opacity(0.5))
                        TapeEllipse(width: (l.width + 22) * scale, color: color, lineWidth: s == 0 ? 3.5 : 2)
                            .position(x: 100 * scale, y: l.y * scale)
                    }
                    // Luna que recorre la órbita de la medida actual.
                    TimelineView(.animation(paused: reduceMotion)) { ctx in
                        let theta = reduceMotion ? Double.pi / 2 : ctx.date.timeIntervalSince(start) * 1.4
                        let a = (current.width + 22) * scale / 2, b = a * 0.2
                        let front = sin(theta) > 0
                        Circle().fill(p.window)
                            .frame(width: 8, height: 8)
                            .shadow(color: p.window, radius: 4)
                            .opacity(front ? 1 : 0.35)
                            .position(x: 100 * scale + a * cos(theta), y: current.y * scale + b * sin(theta))
                    }
                }
                .frame(width: w, height: h)
                .frame(maxWidth: .infinity)
            }
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Landmark.allCases) { l in
                    let s = status(l)
                    HStack(spacing: 6) {
                        Image(systemName: s < 0 ? "checkmark.circle.fill" : (s == 0 ? "smallcircle.filled.circle" : "circle"))
                            .foregroundStyle(s < 0 ? p.good : (s == 0 ? p.window : p.inkSecondary.opacity(0.5)))
                        VStack(alignment: .leading, spacing: 0) {
                            Text(l.rawValue).font(.subheadline.weight(s == 0 ? .semibold : .regular)).foregroundStyle(s > 0 ? p.inkSecondary : p.ink)
                            Text(s < 0 ? "\(l.value) cm" : (s == 0 ? "ahora" : "sigue")).font(.caption.monospacedDigit()).foregroundStyle(p.inkSecondary)
                        }
                    }
                    .frame(maxHeight: .infinity, alignment: .leading)
                }
            }
            .frame(width: 104)
            .padding(.vertical, 16)
        }
    }
}

// MARK: - D · La cinta como control de captura

struct TapeRuler: View {
    @Binding var value: Double
    var p: Palette
    @State private var dragStart: Double?
    private let pxPerCm: CGFloat = 54

    var body: some View {
        VStack(spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(String(format: "%.1f", value)).font(.system(size: 44, weight: .semibold).monospacedDigit())
                    .contentTransition(.numericText()).animation(.snappy, value: value)
                Text("cm").font(.title3).foregroundStyle(p.inkSecondary)
            }
            .foregroundStyle(p.ink)
            GeometryReader { g in
                let w = g.size.width, h = g.size.height
                ZStack {
                    Canvas { gc, size in
                        // Cinta amarilla con marcas cada 1 mm (5 mm medianas, 1 cm largas).
                        gc.fill(Path(roundedRect: CGRect(x: 0, y: 0, width: size.width, height: size.height), cornerRadius: 10), with: .color(Color(red: 1, green: 0.84, blue: 0.4)))
                        let mmPx = pxPerCm / 10
                        let firstMM = Int(((value * 10) - Double(size.width / 2 / mmPx)).rounded(.down))
                        let lastMM = Int(((value * 10) + Double(size.width / 2 / mmPx)).rounded(.up))
                        for mm in firstMM...lastMM {
                            let x = size.width / 2 + CGFloat(Double(mm) - value * 10) * mmPx
                            let len: CGFloat = mm % 10 == 0 ? size.height * 0.5 : (mm % 5 == 0 ? size.height * 0.34 : size.height * 0.2)
                            var tick = Path()
                            tick.move(to: CGPoint(x: x, y: 0))
                            tick.addLine(to: CGPoint(x: x, y: len))
                            gc.stroke(tick, with: .color(.black.opacity(0.75)), lineWidth: mm % 10 == 0 ? 1.4 : 0.8)
                            if mm % 10 == 0 {
                                gc.draw(Text("\(mm / 10)").font(.system(size: 13, weight: .semibold).monospacedDigit()).foregroundStyle(.black.opacity(0.8)),
                                        at: CGPoint(x: x, y: size.height * 0.72))
                            }
                        }
                    }
                    // Indicador central.
                    Capsule().fill(p.fast).frame(width: 3, height: h + 14)
                }
                .frame(width: w, height: h)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture()
                        .onChanged { v in
                            if dragStart == nil { dragStart = value }
                            let raw = (dragStart ?? value) - Double(v.translation.width / pxPerCm)
                            value = (raw * 10).rounded() / 10
                        }
                        .onEnded { _ in dragStart = nil }
                )
            }
            .frame(height: 64)
            .sensoryFeedback(.selection, trigger: Int((value * 2).rounded()))
            Text("Desliza la cinta: un toque de vibración cada medio centímetro.").font(.caption).foregroundStyle(p.inkSecondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Medida, \(String(format: "%.1f", value)) centímetros")
        .accessibilityAdjustableAction { dir in
            value += dir == .increment ? 0.1 : -0.1
        }
    }
}

// MARK: - Pantalla de exploración

struct MeasureLabScreen: View {
    var page = 1
    private let p = Palette.orbit
    @State private var value = 94.0

    var body: some View {
        OrbitPage(phase: .fasting(progress: 0.3), stars: false) {
            SkyHeader(eyebrow: "Cómo medirte · opciones \(page == 1 ? "A y B" : "C y D")", title: "Guía de medidas")
        } content: {
            if page == 1 {
                option("A", "Contorno de línea", "Ilustración fina de una sola línea, estilo Salud de Apple. La cinta se dibuja y el punto de referencia late.") {
                    MeasureOptionA(p: p).frame(height: 230)
                }
                option("B", "Cinta en volumen", "El torso como volumen con sombra; la cinta tiene marcas de centímetros que se deslizan para mostrar que rodea el cuerpo.") {
                    MeasureOptionB(p: p).frame(height: 230)
                }
            } else {
                option("C", "Órbitas del cuerpo", "Todas las medidas como órbitas alrededor del cuerpo, con la marca de Órbita: verde = hecha, ámbar = ahora (una luna la recorre), gris = sigue.") {
                    MeasureOptionC(p: p).frame(height: 250)
                }
                option("D", "La cinta como control", "En vez de teclear, deslizas una cinta métrica real; vibra cada medio centímetro. Combina con A, B o C.") {
                    TapeRuler(value: $value, p: p)
                }
            }
        }
    }

    private func option<C: View>(_ letter: String, _ title: String, _ note: String, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text(letter).font(.caption.weight(.bold)).foregroundStyle(p.background)
                    .frame(width: 22, height: 22).background(p.ink, in: .circle)
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(p.ink)
            }
            content()
            Text(note).font(.footnote).foregroundStyle(p.inkSecondary).fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .orbitCard(p)
    }
}
