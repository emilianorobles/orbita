import SwiftUI

// Dirección A · Cronógrafo
// Instrumento de precisión: lienzo grafito o papel, un solo acento "ignición",
// marcas de reloj, cifras tabulares, subcarátulas tipo cronógrafo.

extension DialSkin {
    static func chrono(_ p: Palette) -> DialSkin {
        DialSkin(
            trackWidth: 22, track: p.surfaceRaised,
            fastColors: [p.fast, p.fastGlow], window: nil,
            knob: .ring, knobFill: p.surface, knobGlyph: p.ink,
            ticks: p.inkSecondary, minorTicks: true,
            labels: .everyHour, labelColor: p.inkSecondary,
            labelFont: .system(size: 11, weight: .medium, design: .default).monospacedDigit(),
            glow: true, nowColor: p.ink
        )
    }
}

struct TodayChrono: View {
    private let p = Palette.chrono
    @State private var start = Sample.fastStart
    @State private var duration = Sample.fastDuration

    var body: some View {
        ZStack {
            p.background.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 22) {
                    header
                    DayDial(start: $start, duration: $duration, skin: .chrono(p), editable: false,
                            progress: Sample.fastFraction, now: Sample.now) {
                        VStack(spacing: 4) {
                            Text("FALTAN")
                                .font(.caption2.weight(.semibold)).tracking(2)
                                .foregroundStyle(p.inkSecondary)
                            Text("2:19")
                                .font(.system(size: 64, weight: .semibold).monospacedDigit())
                                .foregroundStyle(p.ink)
                            Text("ventana abre 12:00")
                                .font(.footnote.monospacedDigit())
                                .foregroundStyle(p.inkSecondary)
                        }
                    }
                    .padding(.horizontal, 8)

                    HStack(spacing: 12) {
                        SubDial(title: "AGUA", value: "1.4", unit: "L", fraction: Sample.waterLiters / Sample.waterGoal, color: p.water, p: p)
                        SubDial(title: "MOVIMIENTO", value: "22", unit: "min", fraction: Double(Sample.moveMinutes) / Double(Sample.moveGoal), color: p.move, p: p)
                        SubDial(title: "COMIDA", value: "0", unit: "kcal", fraction: 0, color: p.food, p: p)
                    }

                    deficitRow
                    weightRow
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text("SÁBADO 8 NOV").font(.caption.weight(.semibold)).tracking(1.5).foregroundStyle(p.inkSecondary)
                Text("Ayuno 16:8").font(.title2.weight(.semibold)).foregroundStyle(p.ink)
            }
            Spacer()
            HStack(spacing: 14) {
                Stat(label: "RACHA", value: "\(Sample.streak)", p: p, tint: p.fast)
                Stat(label: "NIVEL", value: "\(Sample.level)", p: p, tint: p.ink)
            }
        }
        .padding(.top, 8)
    }

    private var deficitRow: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("AYER").font(.caption2.weight(.semibold)).tracking(1.5).foregroundStyle(p.inkSecondary)
                Spacer()
                Label("En déficit", systemImage: "checkmark.circle.fill")
                    .font(.caption.weight(.semibold)).foregroundStyle(p.good)
            }
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("−\(Sample.deficitYesterday)").font(.system(size: 34, weight: .semibold).monospacedDigit()).foregroundStyle(p.ink)
                Text("kcal").font(.subheadline).foregroundStyle(p.inkSecondary)
            }
            GeometryReader { g in
                let w = g.size.width
                let inFrac = Double(Sample.caloriesInYesterday) / Double(Sample.caloriesOutYesterday)
                ZStack(alignment: .leading) {
                    Capsule().fill(p.surfaceRaised)
                    Capsule().fill(p.ink.opacity(0.85)).frame(width: w * inFrac)
                }
            }
            .frame(height: 6)
            HStack {
                Text("Comiste 1,780").font(.caption.monospacedDigit())
                Spacer()
                Text("Gastaste 2,210").font(.caption.monospacedDigit())
            }
            .foregroundStyle(p.inkSecondary)
        }
        .padding(16)
        .background(p.surface, in: .rect(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(p.hairline, lineWidth: 1))
    }

    private var weightRow: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text("PESO · TENDENCIA").font(.caption2.weight(.semibold)).tracking(1.5).foregroundStyle(p.inkSecondary)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("82.4").font(.system(size: 28, weight: .semibold).monospacedDigit()).foregroundStyle(p.ink)
                    Text("kg").font(.subheadline).foregroundStyle(p.inkSecondary)
                }
                Text("−0.6 kg/sem · meta 76").font(.caption.monospacedDigit()).foregroundStyle(p.good)
            }
            Spacer()
            Sparkline(values: Sample.weightSeries, color: p.ink)
                .frame(width: 120, height: 44)
        }
        .padding(16)
        .background(p.surface, in: .rect(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(p.hairline, lineWidth: 1))
    }
}

/// Subcarátula de cronógrafo: aguja sobre un arco abierto de 270°.
/// No es un anillo concéntrico, para no imitar los anillos de Actividad.
struct SubDial: View {
    var title: String
    var value: String
    var unit: String
    var fraction: Double
    var color: Color
    var p: Palette

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Canvas { ctx, size in
                    let c = CGPoint(x: size.width / 2, y: size.height / 2)
                    let r = min(size.width, size.height) / 2 - 2
                    for i in 0...27 {
                        let t = Double(i) / 27
                        let a = (135 + 270 * t) * .pi / 180
                        let major = i % 9 == 0
                        let len: CGFloat = major ? 7 : 4
                        var path = Path()
                        path.move(to: CGPoint(x: c.x + r * cos(a), y: c.y + r * sin(a)))
                        path.addLine(to: CGPoint(x: c.x + (r - len) * cos(a), y: c.y + (r - len) * sin(a)))
                        let lit = t <= fraction && fraction > 0
                        ctx.stroke(path, with: .color(lit ? color : p.inkSecondary.opacity(0.45)), lineWidth: major ? 2 : 1.2)
                    }
                    let a = (135 + 270 * min(fraction, 1)) * .pi / 180
                    var needle = Path()
                    needle.move(to: c)
                    needle.addLine(to: CGPoint(x: c.x + (r - 10) * cos(a), y: c.y + (r - 10) * sin(a)))
                    ctx.stroke(needle, with: .color(color), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    ctx.fill(Path(ellipseIn: CGRect(x: c.x - 3, y: c.y - 3, width: 6, height: 6)), with: .color(p.ink))
                }
                VStack(spacing: 0) {
                    Spacer()
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text(value).font(.system(size: 17, weight: .semibold).monospacedDigit())
                        Text(unit).font(.caption2)
                    }
                    .foregroundStyle(p.ink)
                }
                .padding(.bottom, 2)
            }
            .frame(height: 78)
            Text(title).font(.system(size: 9, weight: .semibold)).tracking(1.2).foregroundStyle(p.inkSecondary)
        }
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(p.surface, in: .rect(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(p.hairline, lineWidth: 1))
    }
}

struct Stat: View {
    var label: String
    var value: String
    var p: Palette
    var tint: Color
    var body: some View {
        VStack(alignment: .trailing, spacing: 0) {
            Text(label).font(.system(size: 9, weight: .semibold)).tracking(1.2).foregroundStyle(p.inkSecondary)
            Text(value).font(.system(size: 22, weight: .semibold).monospacedDigit()).foregroundStyle(tint)
        }
    }
}

struct Sparkline: View {
    var values: [Double]
    var color: Color
    var body: some View {
        GeometryReader { g in
            let lo = (values.min() ?? 0) - 0.2, hi = (values.max() ?? 1) + 0.2
            let pts = values.enumerated().map { i, v in
                CGPoint(x: g.size.width * CGFloat(i) / CGFloat(max(values.count - 1, 1)),
                        y: g.size.height * (1 - CGFloat((v - lo) / (hi - lo))))
            }
            Path { path in
                guard let first = pts.first else { return }
                path.move(to: first)
                for pt in pts.dropFirst() { path.addLine(to: pt) }
            }
            .stroke(color, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            if let last = pts.last {
                Circle().fill(color).frame(width: 6, height: 6).position(last)
            }
        }
    }
}
