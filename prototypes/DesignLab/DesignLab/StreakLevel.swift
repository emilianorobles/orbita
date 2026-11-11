import SwiftUI

// Conceptos para racha y nivel en Órbita.
// Racha = el cielo nocturno se llena de estrellas (una por día cumplido).
// Nivel  = una luna que recorre su órbita; una vuelta completa = subir de nivel.

// MARK: - Datos de la semana (racha 12, hoy sábado en curso)

enum DayMark { case done, freeze, today(Double), future }

enum WeekSample {
    static let labels = ["L", "M", "M", "J", "V", "S", "D"]
    static let marks: [DayMark] = [.done, .done, .freeze, .done, .done, .today(Sample.fastFraction), .future]
    /// Fracción de la "luna de la semana": días cumplidos (o protegidos) / 7.
    static var moonFraction: Double { 4.0 / 7.0 + Sample.fastFraction / 7.0 }
}

// MARK: - Formas

/// Estrella de 4 puntas (destello), más fina que una estrella clásica.
nonisolated struct SparkleStar: Shape {
    var pinch: CGFloat = 0.22
    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        let k = r * pinch
        var p = Path()
        p.move(to: CGPoint(x: c.x, y: c.y - r))
        p.addQuadCurve(to: CGPoint(x: c.x + r, y: c.y), control: CGPoint(x: c.x + k, y: c.y - k))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y + r), control: CGPoint(x: c.x + k, y: c.y + k))
        p.addQuadCurve(to: CGPoint(x: c.x - r, y: c.y), control: CGPoint(x: c.x - k, y: c.y + k))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y - r), control: CGPoint(x: c.x - k, y: c.y - k))
        p.closeSubpath()
        return p
    }
}

/// Luna creciente con la fracción iluminada exacta (0 = nueva, 1 = llena).
nonisolated struct MoonLit: Shape {
    var fraction: Double
    func path(in rect: CGRect) -> Path {
        let r = min(rect.width, rect.height) / 2
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let disk = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
        let rightHalf = disk.intersection(Path(CGRect(x: c.x, y: c.y - r, width: r, height: 2 * r)))
        let f = max(0, min(1, fraction))
        let w = r * abs(1 - 2 * f)
        let terminator = Path(ellipseIn: CGRect(x: c.x - w, y: c.y - r, width: 2 * w, height: 2 * r))
        return f <= 0.5 ? rightHalf.subtracting(terminator) : rightHalf.union(terminator)
    }
}

// MARK: - Cielo con estrellas de la racha

/// Una estrella por día de racha, en posiciones fijas (semilla), las recientes más brillantes.
struct StreakStarfield: View {
    var count: Int
    var body: some View {
        Canvas { ctx, size in
            var seed: UInt64 = 0x9E3779B97F4A7C15
            func rnd() -> CGFloat {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                return CGFloat(seed >> 33) / CGFloat(UInt32.max >> 1)
            }
            // Estrellas de fondo, tenues (ambiente).
            for _ in 0..<70 {
                let p = CGPoint(x: rnd() * size.width, y: rnd() * size.height * 0.62)
                let s = 0.6 + rnd() * 1.2
                ctx.fill(Path(ellipseIn: CGRect(x: p.x, y: p.y, width: s, height: s)), with: .color(.white.opacity(0.18 + rnd() * 0.2)))
            }
            // Estrellas de la racha: destellos más grandes.
            // El dial ocupa el centro superior: las estrellas de la racha lo rodean sin taparlo.
            let dialCenter = CGPoint(x: size.width / 2, y: size.height * 0.36)
            let dialRadius = size.width * 0.47
            for i in 0..<count {
                var p = CGPoint.zero
                for _ in 0..<40 {
                    p = CGPoint(x: 14 + rnd() * (size.width - 28), y: 60 + rnd() * size.height * 0.52)
                    if hypot(p.x - dialCenter.x, p.y - dialCenter.y) > dialRadius { break }
                }
                let recent = Double(i) / Double(max(count - 1, 1))
                let s = 5 + rnd() * 4 + recent * 4
                let rect = CGRect(x: p.x - s / 2, y: p.y - s / 2, width: s, height: s)
                // Cada estrella en su propia capa: addFilter es acumulativo en el contexto.
                ctx.drawLayer { layer in
                    layer.addFilter(.shadow(color: .white.opacity(0.6), radius: 3))
                    layer.fill(SparkleStar().path(in: rect), with: .color(Color(red: 1, green: 0.93, blue: 0.78).opacity(0.45 + 0.55 * recent)))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Indicadores compactos para el encabezado

struct StreakChip: View {
    var value: Int
    var body: some View {
        HStack(spacing: 6) {
            SparkleStar().fill(Color(red: 1, green: 0.85, blue: 0.55).gradient)
                .frame(width: 18, height: 18)
                .shadow(color: Color(red: 1, green: 0.8, blue: 0.4).opacity(0.8), radius: 6)
            VStack(alignment: .leading, spacing: -2) {
                Text("\(value)").font(.system(size: 22, weight: .semibold).monospacedDigit()).foregroundStyle(.white)
                    .contentTransition(.numericText())
                Text("NOCHES").font(.system(size: 8, weight: .semibold)).tracking(1.2).foregroundStyle(.white.opacity(0.7))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Racha de \(value) días")
    }
}

/// Planeta con el nivel y una luna que recorre su órbita según el XP.
struct OrbitLevelBadge: View {
    var level: Int
    var fraction: Double
    var size: CGFloat = 52
    var planet: [Color] = [Color(red: 0.55, green: 0.58, blue: 1.0), Color(red: 0.30, green: 0.28, blue: 0.75)]
    var orbitColor: Color = .white
    var numberColor: Color = .white
    var tilt: Double = -18

    var body: some View {
        let a = size / 2, b = size * 0.2
        let theta = -Double.pi / 2 + 2 * .pi * fraction
        let moon = CGPoint(x: a * cos(theta), y: b * sin(theta))
        let moonInFront = sin(theta) > 0
        ZStack {
            orbitLayer(a: a, b: b, front: false, moon: moonInFront ? nil : moon)
            Circle()
                .fill(LinearGradient(colors: planet, startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(Circle().stroke(.white.opacity(0.35), lineWidth: 0.8))
                .frame(width: size * 0.52, height: size * 0.52)
                .overlay(
                    Text("\(level)").font(.system(size: size * 0.24, weight: .semibold).monospacedDigit())
                        .foregroundStyle(numberColor)
                        .contentTransition(.numericText())
                )
            orbitLayer(a: a, b: b, front: true, moon: moonInFront ? moon : nil)
        }
        .frame(width: size, height: size * 0.75)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Nivel \(level), \(Int(fraction * 100)) por ciento hacia el siguiente")
    }

    private func orbitLayer(a: CGFloat, b: CGFloat, front: Bool, moon: CGPoint?) -> some View {
        ZStack {
            Ellipse()
                .trim(from: front ? 0 : 0.5, to: front ? 0.5 : 1)
                .stroke(orbitColor.opacity(front ? 0.55 : 0.28), lineWidth: 1)
                .frame(width: a * 2, height: b * 2)
            if let moon {
                Circle().fill(Color(red: 1, green: 0.86, blue: 0.6))
                    .frame(width: size * 0.13, height: size * 0.13)
                    .shadow(color: Color(red: 1, green: 0.8, blue: 0.45), radius: 4)
                    .offset(x: moon.x, y: moon.y)
            }
        }
        .rotationEffect(.degrees(tilt))
    }
}

// MARK: - Tiras de la semana

struct WeekStarStrip: View {
    var ink: Color
    var dim: Color
    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { i in
                VStack(spacing: 6) {
                    mark(WeekSample.marks[i]).frame(width: 26, height: 26)
                    Text(WeekSample.labels[i]).font(.caption2.weight(.semibold)).foregroundStyle(dim)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    @ViewBuilder private func mark(_ m: DayMark) -> some View {
        let gold = Color(red: 1, green: 0.78, blue: 0.38)
        switch m {
        case .done:
            SparkleStar().fill(gold.gradient).shadow(color: gold.opacity(0.7), radius: 5)
        case .freeze:
            Image(systemName: "moon.fill").font(.system(size: 15)).foregroundStyle(Color(red: 0.62, green: 0.65, blue: 1))
        case .today(let f):
            ZStack {
                SparkleStar().stroke(gold.opacity(0.5), lineWidth: 1.2)
                SparkleStar().fill(gold).scaleEffect(f)
            }
        case .future:
            SparkleStar().stroke(dim.opacity(0.6), lineWidth: 1)
        }
    }
}

// MARK: - Pantalla de exploración

struct StreakLevelLab: View {
    /// 1 = encabezado + conceptos 1 y 2; 2 = conceptos 3 a 5 (para capturas sin desplazar).
    var page = 1
    private let p = Palette.orbit

    var body: some View {
        ZStack {
            OrbitSky(phase: .fasting(progress: 0.35))
            StreakStarfield(count: Sample.streak).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("RACHA Y NIVEL · CONCEPTOS").font(.caption.weight(.semibold)).tracking(1.5).foregroundStyle(.white.opacity(0.75))
                        HStack(alignment: .center) {
                            Text("Encabezado").font(.title2.weight(.semibold)).foregroundStyle(.white)
                            Spacer()
                            StreakChip(value: Sample.streak)
                            OrbitLevelBadge(level: Sample.level, fraction: Double(Sample.xp) / Double(Sample.xpNext), size: 56)
                        }
                        Text("Cada noche cumplida enciende una estrella en tu cielo. La luna da una vuelta por nivel.")
                            .font(.subheadline).foregroundStyle(.white.opacity(0.8))
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, page == 1 ? 150 : 0)
                    .frame(height: page == 1 ? nil : 0)
                    .clipped()
                    .opacity(page == 1 ? 1 : 0)

                    VStack(spacing: 14) {
                        if page == 1 {
                        conceptCard(n: 1, title: "Constelación de la semana", note: "Estrella dorada = ayuno cumplido; luna = comodín usado; la de hoy se llena con el ayuno en curso. 7 estrellas completan la constelación.") {
                            WeekStarStrip(ink: p.ink, dim: p.inkSecondary)
                        }
                        conceptCard(n: 2, title: "Luna de la semana", note: "Una sola luna que crece con cada ayuno de la semana. Luna llena = semana perfecta. Se reinicia el lunes.") {
                            HStack(spacing: 18) {
                                ZStack {
                                    Circle().fill(p.surfaceRaised)
                                    MoonLit(fraction: WeekSample.moonFraction)
                                        .fill(LinearGradient(colors: [Color(red: 1, green: 0.92, blue: 0.75), Color(red: 1, green: 0.8, blue: 0.5)], startPoint: .top, endPoint: .bottom))
                                }
                                .frame(width: 64, height: 64)
                                .shadow(color: Color(red: 1, green: 0.8, blue: 0.45).opacity(0.35), radius: 10)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Creciente gibosa").font(.headline).foregroundStyle(p.ink)
                                    Text("4 de 7 noches · hoy en curso").font(.subheadline.monospacedDigit()).foregroundStyle(p.inkSecondary)
                                }
                                Spacer()
                            }
                        }
                        }
                        if page == 2 {
                        conceptCard(n: 3, title: "Nivel: luna en órbita", note: "El número del nivel vive en el planeta; la luna avanza por la órbita con el XP. Al completar la vuelta, la órbita se ilumina y subes de nivel.") {
                            HStack(spacing: 20) {
                                OrbitLevelBadge(level: Sample.level, fraction: Double(Sample.xp) / Double(Sample.xpNext), size: 110,
                                                orbitColor: p.ink, numberColor: .white)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Nivel 7").font(.headline).foregroundStyle(p.ink)
                                    Text("78% de la órbita").font(.subheadline.monospacedDigit()).foregroundStyle(p.inkSecondary)
                                    Text("660 XP para el nivel 8").font(.caption.monospacedDigit()).foregroundStyle(p.fast)
                                }
                                Spacer()
                            }
                        }
                        conceptCard(n: 4, title: "XP como amanecer", note: "Alternativa para la barra de XP: el sol sube por el arco del horizonte. Subir de nivel = el sol llega arriba.") {
                            HorizonXP(fraction: Double(Sample.xp) / Double(Sample.xpNext), p: p)
                                .frame(height: 90)
                        }
                        conceptCard(n: 5, title: "Mapa estelar del año", note: "Para Progreso: cada día es un punto; más brillante cuanto más completo. Las estrellas son días perfectos.") {
                            YearStarMap(p: p).frame(height: 96)
                        }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 22)
                    .padding(.bottom, 120)
                    .background(
                        UnevenRoundedRectangle(topLeadingRadius: 34, topTrailingRadius: 34)
                            .fill(p.background)
                            .ignoresSafeArea(edges: .bottom)
                    )
                }
            }
            .scrollIndicators(.hidden)
        }
    }

    private func conceptCard<C: View>(n: Int, title: String, note: String, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Text("\(n)").font(.caption.weight(.bold).monospacedDigit()).foregroundStyle(p.background)
                    .frame(width: 20, height: 20).background(p.ink, in: .circle)
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(p.ink)
            }
            content()
            Text(note).font(.footnote).foregroundStyle(p.inkSecondary).fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .orbitCard(p)
    }
}

struct HorizonXP: View {
    var fraction: Double
    var p: Palette
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            let r = min(w / 2 - 12, h - 14)
            let c = CGPoint(x: w / 2, y: h - 6)
            let angle = Double.pi * (1 - fraction)
            let sun = CGPoint(x: c.x + r * cos(angle), y: c.y - r * sin(angle))
            ZStack {
                Path { $0.addArc(center: c, radius: r, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false) }
                    .stroke(p.surfaceRaised, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                Path { $0.addArc(center: c, radius: r, startAngle: .degrees(180), endAngle: .radians(-angle), clockwise: false) }
                    .stroke(LinearGradient(colors: [p.fast, p.window], startPoint: .leading, endPoint: .trailing), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                Path { $0.move(to: CGPoint(x: 0, y: c.y)); $0.addLine(to: CGPoint(x: w, y: c.y)) }
                    .stroke(p.hairline, lineWidth: 1)
                Circle().fill(p.window.gradient).frame(width: 18, height: 18)
                    .shadow(color: p.window.opacity(0.8), radius: 8)
                    .position(sun)
                VStack(spacing: 0) {
                    Text("2,340").font(.system(.title3).weight(.semibold).monospacedDigit()).foregroundStyle(p.ink)
                    Text("de 3,000 XP").font(.caption2.monospacedDigit()).foregroundStyle(p.inkSecondary)
                }
                .position(x: c.x, y: c.y - r * 0.38)
            }
        }
    }
}

struct YearStarMap: View {
    var p: Palette
    var body: some View {
        Canvas { ctx, size in
            let cols = 26, rows = 7
            let cell = min(size.width / CGFloat(cols), size.height / CGFloat(rows))
            var seed: UInt64 = 42
            func rnd() -> Double {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                return Double(seed >> 33) / Double(UInt32.max >> 1)
            }
            for col in 0..<cols {
                for row in 0..<rows {
                    let day = col * rows + row
                    let filled = day < 166
                    let v = filled ? min(1, 0.25 + rnd() * 0.95) : 0
                    let x = CGFloat(col) * cell + cell / 2, y = CGFloat(row) * cell + cell / 2
                    if v > 0.92 {
                        let s = cell * 0.9
                        ctx.fill(SparkleStar().path(in: CGRect(x: x - s / 2, y: y - s / 2, width: s, height: s)), with: .color(p.window))
                    } else {
                        let s = cell * (filled ? 0.32 + 0.22 * v : 0.22)
                        ctx.fill(Path(ellipseIn: CGRect(x: x - s / 2, y: y - s / 2, width: s, height: s)),
                                 with: .color(filled ? p.fast.opacity(0.3 + 0.7 * v) : p.hairline))
                    }
                }
            }
        }
    }
}
