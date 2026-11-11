import SwiftUI

// Órbita (B + A)
// Arriba, el cielo de B: su color ES la fase (noche mientras ayunas, día con la
// ventana abierta) y un sol recorre la órbita de 24 h marcando la hora.
// Abajo, el "suelo" de A: un panel sólido con precisión de instrumento
// (cifras tabulares, versalitas, indicadores lineales con marcas).
// Vidrio solo en controles: tabs, botón "+" flotante y botón principal.

enum OrbitPhase {
    case fasting(progress: Double)
    case window(progress: Double)
}

extension DialSkin {
    static func orbit(_ p: Palette) -> DialSkin {
        DialSkin(
            trackWidth: 22, track: .white.opacity(0.13),
            fastColors: [Color(light: 0x5B5FE0, dark: 0x5B5FE0), Color(light: 0xC3B8FF, dark: 0xC3B8FF)],
            window: Color(light: 0xFFC46B, dark: 0xFFC46B),
            knob: .ring, knobFill: .white, knobGlyph: Color(light: 0x2A2E86, dark: 0x2A2E86),
            ticks: .white.opacity(0.55), minorTicks: true,
            labels: .everyHour, labelColor: .white.opacity(0.72),
            labelFont: .system(size: 11, weight: .medium).monospacedDigit(),
            glow: true, nowColor: Color(light: 0xFFD27A, dark: 0xFFD27A),
            sunMarker: true
        )
    }
}

extension DialSkin {
    /// Versión compacta para widgets y complicaciones: sin números ni marcas finas.
    static func orbitCompact(_ p: Palette) -> DialSkin {
        var s = DialSkin.orbit(p)
        s.trackWidth = 14
        s.labels = .none
        s.minorTicks = false
        s.ticks = .clear
        return s
    }
}

/// Cielo por fase. Noche índigo que se entibia hacia el amanecer conforme avanza
/// el ayuno; día azul con bruma cálida cuando la ventana está abierta.
struct OrbitSky: View {
    var phase: OrbitPhase
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        MeshGradient(
            width: 3, height: 3,
            points: [[0, 0], [0.5, 0], [1, 0], [0, 0.5], [0.55, 0.45], [1, 0.55], [0, 1], [0.5, 1], [1, 1]],
            colors: colors
        )
        .ignoresSafeArea()
    }

    private var colors: [Color] {
        let dark = scheme == .dark
        switch phase {
        case .fasting(let t):
            let top = dark ? [rgb(0x070A1E), rgb(0x0C1030), rgb(0x161A48)] : [rgb(0x1E2A6B), rgb(0x2B3384), rgb(0x3C3F9E)]
            let mid = dark ? [rgb(0x141A45), rgb(0x241F5E), rgb(0x2B2370)] : [rgb(0x3C3F9E), rgb(0x5A4CB8), rgb(0x6E5BC7)]
            let dawn = dark ? [rgb(0x5A3570), rgb(0xB8655E), rgb(0xE8A062)] : [rgb(0xC97FA0), rgb(0xF2A08A), rgb(0xFFC48A)]
            let bottom = zip(mid, dawn).map { blend($0, $1, t) }
            return top + mid + bottom
        case .window:
            let top = dark ? [rgb(0x0E2445), rgb(0x123058), rgb(0x1A3D6E)] : [rgb(0x1F6CC8), rgb(0x2C78D4), rgb(0x3A86DD)]
            let mid = dark ? [rgb(0x1D4E86), rgb(0x2A5F98), rgb(0x3A6FA6)] : [rgb(0x3F8FE0), rgb(0x4E9BE6), rgb(0x66AAEC)]
            let bottom = dark ? [rgb(0x6E6A7A), rgb(0xB5875A), rgb(0xD99A55)] : [rgb(0xD8E9F7), rgb(0xFFE3B0), rgb(0xFFD08A)]
            return top + mid + bottom
        }
    }

    private func rgb(_ hex: UInt32) -> Color { Color(uiColor: UIColor(hex: hex)) }

    private func blend(_ a: Color, _ b: Color, _ t: Double) -> Color {
        let ua = UIColor(a), ub = UIColor(b)
        var (r1, g1, b1, a1): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        var (r2, g2, b2, a2): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        ua.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        ub.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        let k = CGFloat(max(0, min(1, t)))
        return Color(red: r1 + (r2 - r1) * k, green: g1 + (g2 - g1) * k, blue: b1 + (b2 - b1) * k)
    }
}

struct TodayOrbit: View {
    var windowOpen: Bool
    private let p = Palette.orbit
    @State private var start = Sample.fastStart
    @State private var duration = Sample.fastDuration

    // Estado "ventana abierta": 14:30, ventana 12:00 a 20:00.
    private let windowNow = 14 * 60 + 30
    private var windowFraction: Double { Double(windowNow - 12 * 60) / Double(8 * 60) }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            OrbitSky(phase: windowOpen ? .window(progress: windowFraction) : .fasting(progress: Sample.fastFraction))
            // Las estrellas de la racha solo se ven de noche (mientras ayunas).
            StreakStarfield(count: Sample.streak)
                .ignoresSafeArea()
                .opacity(windowOpen ? 0 : 1)
            ScrollView {
                VStack(spacing: 0) {
                    Group {
                        header.padding(.horizontal, 20)
                        dial.padding(.horizontal, 24).padding(.top, 8).padding(.bottom, 28)
                    }
                    .shadow(color: .black.opacity(0.12), radius: 8, y: 1)
                    ground
                }
            }
            .scrollIndicators(.hidden)
        }
    }

    // MARK: Cielo

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Text("SÁBADO 8 NOV · 16:8").font(.caption.weight(.semibold)).tracking(1.5).foregroundStyle(.white.opacity(0.75))
                Text(windowOpen ? "Ventana abierta" : "Ayunando").font(.title2.weight(.semibold)).foregroundStyle(.white)
            }
            Spacer()
            HStack(spacing: 14) {
                StreakChip(value: Sample.streak)
                OrbitLevelBadge(level: Sample.level, fraction: Double(Sample.xp) / Double(Sample.xpNext), size: 52)
            }
        }
        .padding(.top, 8)
    }

    private var dial: some View {
        DayDial(start: $start, duration: $duration, skin: .orbit(p), editable: false,
                progress: windowOpen ? 1 : Sample.fastFraction,
                windowProgress: windowOpen ? windowFraction : nil,
                now: windowOpen ? windowNow : Sample.now) {
            VStack(spacing: 4) {
                Text(windowOpen ? "CIERRA EN" : "FALTAN")
                    .font(.caption2.weight(.semibold)).tracking(2)
                    .foregroundStyle(.white.opacity(0.75))
                LiveCountdown(startSeconds: (windowOpen ? 5 * 3600 + 30 * 60 : Sample.remaining * 60) + 14)
                Text(windowOpen ? "ayuno empieza 20:00" : "ventana abre 12:00")
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.75))
            }
        }
    }

    // MARK: Suelo

    private var ground: some View {
        VStack(spacing: 14) {
            xpRow
            if windowOpen { completedFast }
            pillars
            deficit
            weight
        }
        .padding(.horizontal, 16)
        .padding(.top, 22)
        .padding(.bottom, 120)
        .frame(maxWidth: .infinity)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 34, topTrailingRadius: 34)
                .fill(p.background)
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private var xpRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("NIVEL 7").font(.caption.weight(.semibold)).tracking(1.5).foregroundStyle(p.inkSecondary)
                Spacer()
                Text("2,340 / 3,000 XP").font(.caption.weight(.semibold).monospacedDigit()).foregroundStyle(p.inkSecondary)
            }
            TickedBar(fraction: Double(Sample.xp) / Double(Sample.xpNext), color: p.fast, track: p.surfaceRaised, ticks: 10, height: 6)
        }
        .padding(.horizontal, 6)
    }

    private var completedFast: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.seal.fill").font(.title2).foregroundStyle(p.fast)
            VStack(alignment: .leading, spacing: 2) {
                Text("Ayuno completo").font(.subheadline.weight(.semibold)).foregroundStyle(p.ink)
                Text("16 h 08 min · racha 12 días").font(.caption.monospacedDigit()).foregroundStyle(p.inkSecondary)
            }
            Spacer()
            Text("+100 XP").font(.subheadline.weight(.semibold).monospacedDigit()).foregroundStyle(p.fast)
        }
        .padding(16)
        .orbitCard(p)
    }

    private var pillars: some View {
        VStack(spacing: 16) {
            GaugeRow(label: "AGUA", value: windowOpen ? "2.1" : "1.4", unit: "de 2.5 L",
                     fraction: windowOpen ? 0.84 : Sample.waterLiters / Sample.waterGoal, color: p.water, p: p)
            GaugeRow(label: "MOVIMIENTO", value: windowOpen ? "34" : "22", unit: "de 30 min",
                     fraction: windowOpen ? 1 : Double(Sample.moveMinutes) / Double(Sample.moveGoal), color: p.move, p: p)
            GaugeRow(label: "COMIDA", value: windowOpen ? "980" : "En ayuno", unit: windowOpen ? "kcal · rango 1,800 a 2,200" : "",
                     fraction: windowOpen ? 980.0 / 2200.0 : 0, color: p.food, p: p, range: windowOpen ? (1800.0 / 2200.0, 1.0) : nil)
        }
        .padding(16)
        .orbitCard(p)
    }

    private var deficit: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("AYER").font(.caption2.weight(.semibold)).tracking(1.5).foregroundStyle(p.inkSecondary)
                Spacer()
                Label("En déficit", systemImage: "checkmark.circle.fill").font(.caption.weight(.semibold)).foregroundStyle(p.good)
            }
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("−\(Sample.deficitYesterday)").font(.system(size: 32, weight: .semibold).monospacedDigit()).foregroundStyle(p.ink)
                Text("kcal").font(.subheadline).foregroundStyle(p.inkSecondary)
                Spacer()
                Text("Semana −2,640").font(.caption.weight(.semibold).monospacedDigit()).foregroundStyle(p.good)
            }
            TickedBar(fraction: Double(Sample.caloriesInYesterday) / Double(Sample.caloriesOutYesterday), color: p.food, track: p.surfaceRaised, ticks: 0, height: 6)
            HStack {
                Text("Comiste 1,780").font(.caption.monospacedDigit())
                Spacer()
                Text("Gastaste 2,210").font(.caption.monospacedDigit())
            }
            .foregroundStyle(p.inkSecondary)
        }
        .padding(16)
        .orbitCard(p)
    }

    private var weight: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("PESO · TENDENCIA").font(.caption2.weight(.semibold)).tracking(1.5).foregroundStyle(p.inkSecondary)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("82.4").font(.system(size: 28, weight: .semibold).monospacedDigit()).foregroundStyle(p.ink)
                    Text("kg").font(.subheadline).foregroundStyle(p.inkSecondary)
                }
                Text("−0.6 kg/sem · meta 76").font(.caption.monospacedDigit()).foregroundStyle(p.good)
            }
            Spacer()
            Sparkline(values: Sample.weightSeries, color: p.fast).frame(width: 120, height: 44)
        }
        .padding(16)
        .orbitCard(p)
    }

    private var addButton: some View {
        Button {} label: {
            Image(systemName: "plus").font(.title2.weight(.semibold)).frame(width: 56, height: 56)
        }
        .buttonStyle(.glassProminent)
        .buttonBorderShape(.circle)
        .tint(p.fast)
        .padding(.trailing, 20)
        .padding(.bottom, 16)
        .accessibilityLabel("Registrar agua, comida o peso")
    }
}

/// Registro rápido nativo de iOS 26: vive sobre la barra de tabs en todas las pantallas.
struct QuickLogBar: View {
    var p: Palette
    var body: some View {
        HStack(spacing: 0) {
            quick("drop.fill", "+250 ml", p.water)
            Divider().frame(height: 22)
            quick("fork.knife", "Comida", p.food)
            Divider().frame(height: 22)
            quick("scalemass.fill", "Peso", p.fast)
        }
        .padding(.horizontal, 8)
    }

    private func quick(_ icon: String, _ title: String, _ color: Color) -> some View {
        Button {} label: {
            HStack(spacing: 6) {
                Image(systemName: icon).foregroundStyle(color)
                Text(title).font(.subheadline.weight(.semibold).monospacedDigit())
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Cuenta regresiva en vivo: H:MM grande y segundos pequeños; cada dígito rueda al cambiar.
struct LiveCountdown: View {
    var startSeconds: Int
    @State private var launch = Date()

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            let left = max(0, startSeconds - Int(ctx.date.timeIntervalSince(launch)))
            let h = left / 3600, m = (left % 3600) / 60, s = left % 60
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("\(h):" + String(format: "%02d", m))
                    .font(.system(size: 64, weight: .semibold).monospacedDigit())
                Text(":" + String(format: "%02d", s))
                    .font(.system(size: 22, weight: .semibold).monospacedDigit())
                    .opacity(0.7)
            }
            .foregroundStyle(.white)
            .contentTransition(.numericText(countsDown: true))
            .animation(.snappy, value: left)
        }
    }
}

struct SkyStat: View {
    var label: String
    var value: String
    var body: some View {
        VStack(alignment: .trailing, spacing: 0) {
            Text(label).font(.system(size: 9, weight: .semibold)).tracking(1.2).foregroundStyle(.white.opacity(0.7))
            Text(value).font(.system(size: 22, weight: .semibold).monospacedDigit()).foregroundStyle(.white)
        }
    }
}

/// Indicador lineal con marcas (no es un anillo: respeta la guía de Activity rings).
struct GaugeRow: View {
    var label: String
    var value: String
    var unit: String
    var fraction: Double
    var color: Color
    var p: Palette
    var range: (Double, Double)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(label.uppercased()).font(.caption2.weight(.semibold)).tracking(1.5).foregroundStyle(p.inkSecondary)
                    .lineLimit(1).minimumScaleFactor(0.75)
                    .frame(width: 112, alignment: .leading)
                Text(value).font(.system(.headline).monospacedDigit()).foregroundStyle(p.ink)
                Text(unit).font(.caption.monospacedDigit()).foregroundStyle(p.inkSecondary)
                Spacer()
                if fraction >= 1 {
                    Image(systemName: "checkmark.circle.fill").font(.subheadline).foregroundStyle(color)
                }
            }
            TickedBar(fraction: fraction, color: color, track: p.surfaceRaised, ticks: 10, height: 8, range: range)
        }
    }
}

struct TickedBar: View {
    var fraction: Double
    var color: Color
    var track: Color
    var ticks: Int
    var height: CGFloat
    var range: (Double, Double)? = nil

    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                if let range {
                    Capsule().fill(color.opacity(0.22))
                        .frame(width: w * (range.1 - range.0))
                        .offset(x: w * range.0)
                }
                Capsule().fill(color.gradient).frame(width: fraction > 0 ? max(height, w * min(fraction, 1)) : 0)
                if ticks > 0 {
                    ForEach(1..<ticks, id: \.self) { i in
                        Rectangle().fill(track.opacity(0.9)).frame(width: 1.5, height: height)
                            .offset(x: w * CGFloat(i) / CGFloat(ticks))
                    }
                }
            }
        }
        .frame(height: height)
    }
}

extension View {
    func orbitCard(_ p: Palette) -> some View {
        background(p.surface, in: .rect(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(p.hairline, lineWidth: 1))
    }
}
