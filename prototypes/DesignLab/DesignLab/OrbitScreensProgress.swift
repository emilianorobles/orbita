import SwiftUI
import Charts

// MARK: - Progreso (peso, medidas, ejercicio, año)

struct ProgressScreen: View {
    /// 1 = peso y medidas; 2 = ejercicio y año (para capturas sin desplazar).
    var page = 1
    private let p = Palette.orbit

    private struct WeightPoint: Identifiable {
        let id: Int
        let day: Int
        let value: Double
        let trend: Double
    }

    /// Peso diario con ruido y su tendencia (promedio exponencial, factor 0.1).
    private var weights: [WeightPoint] {
        var trend = 84.6
        var out: [WeightPoint] = []
        var seed: UInt64 = 7
        for d in 0..<42 {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            let noise = (Double(seed >> 33) / Double(UInt32.max >> 1) - 0.5) * 0.9
            let v = 84.6 - Double(d) * 0.086 + noise
            trend = trend + 0.1 * (v - trend)
            out.append(.init(id: d, day: d, value: v, trend: trend))
        }
        return out
    }

    var body: some View {
        OrbitPage(phase: .fasting(progress: 0.3)) {
            HStack(alignment: .center, spacing: 18) {
                OrbitLevelBadge(level: Sample.level, fraction: Double(Sample.xp) / Double(Sample.xpNext), size: 96)
                VStack(alignment: .leading, spacing: 4) {
                    Eyebrow(text: "Progreso", onSky: true)
                    Text("Nivel 7").font(.title2.weight(.semibold)).foregroundStyle(.white)
                    Text("660 XP para el nivel 8").font(.subheadline.monospacedDigit()).foregroundStyle(.white.opacity(0.8))
                    StreakChip(value: Sample.streak).padding(.top, 4)
                }
                Spacer()
            }
        } content: {
            if page == 1 {
                weightCard
                measuresCard
            }
            exerciseCard
            yearCard
        }
    }

    private var weightCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Eyebrow(text: "Peso · tendencia")
                Spacer()
                Text("6 semanas").font(.caption).foregroundStyle(p.inkSecondary)
            }
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("82.4").font(.system(size: 34, weight: .semibold).monospacedDigit()).foregroundStyle(p.ink)
                Text("kg").font(.subheadline).foregroundStyle(p.inkSecondary)
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("−0.6 kg/sem").font(.subheadline.weight(.semibold).monospacedDigit()).foregroundStyle(p.good)
                    Text("hoy 82.1 en la báscula").font(.caption.monospacedDigit()).foregroundStyle(p.inkSecondary)
                }
            }
            Chart {
                ForEach(weights) { w in
                    PointMark(x: .value("Día", w.day), y: .value("Peso", w.value))
                        .symbolSize(14)
                        .foregroundStyle(p.inkSecondary.opacity(0.45))
                }
                ForEach(weights) { w in
                    LineMark(x: .value("Día", w.day), y: .value("Tendencia", w.trend))
                        .interpolationMethod(.catmullRom)
                        .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
                        .foregroundStyle(p.fast)
                }
                RuleMark(y: .value("Meta", 80.0))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    .foregroundStyle(p.good)
                    .annotation(position: .top, alignment: .leading) {
                        Text("próxima meta 80").font(.caption2).foregroundStyle(p.good)
                    }
            }
            .chartYScale(domain: 79.5...85.5)
            .chartXAxis(.hidden)
            .chartYAxis {
                AxisMarks(position: .trailing, values: [80, 82, 84]) { _ in
                    AxisGridLine().foregroundStyle(p.hairline)
                    AxisValueLabel().font(.caption2.monospacedDigit()).foregroundStyle(p.inkSecondary)
                }
            }
            .frame(height: 150)
            Text("A este ritmo llegas a 76 kg alrededor del 14 de marzo.")
                .font(.caption).foregroundStyle(p.inkSecondary)
        }
        .padding(16)
        .orbitCard(p)
    }

    private var measuresCard: some View {
        let rows: [(String, String, String)] = [("Cintura", "94.0", "−3.0"), ("Cadera", "104.5", "−1.5"), ("Pecho", "102.0", "−1.0"), ("Cuello", "39.0", "−0.5")]
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Eyebrow(text: "Medidas · cm")
                Spacer()
                Label("Toca medirte en 3 días", systemImage: "calendar").font(.caption.weight(.semibold)).foregroundStyle(p.fast)
            }
            ForEach(rows, id: \.0) { r in
                HStack {
                    Text(r.0).font(.subheadline).foregroundStyle(p.ink)
                    Spacer()
                    Text(r.1).font(.subheadline.weight(.semibold).monospacedDigit()).foregroundStyle(p.ink)
                    Text(r.2).font(.caption.weight(.semibold).monospacedDigit()).foregroundStyle(p.good).frame(width: 44, alignment: .trailing)
                }
            }
            Divider()
            HStack {
                Text("Cintura / estatura").font(.caption).foregroundStyle(p.inkSecondary)
                Spacer()
                Text("0.53").font(.caption.weight(.semibold).monospacedDigit()).foregroundStyle(p.ink)
                Text("antes 0.55").font(.caption.monospacedDigit()).foregroundStyle(p.inkSecondary)
            }
        }
        .padding(16)
        .orbitCard(p)
    }

    private var exerciseCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Eyebrow(text: "Ejercicio · esta semana")
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("186").font(.system(size: 32, weight: .semibold).monospacedDigit()).foregroundStyle(p.ink)
                Text("min").font(.subheadline).foregroundStyle(p.inkSecondary)
                Spacer()
                Text("meta 150").font(.caption.monospacedDigit()).foregroundStyle(p.inkSecondary)
            }
            workout(icon: "figure.strengthtraining.functional", name: "Fuerza", detail: "Fitness+ · 30 min · 210 kcal", plus: true)
            workout(icon: "figure.walk", name: "Caminata", detail: "52 min · 240 kcal", plus: false)
            workout(icon: "figure.yoga", name: "Yoga", detail: "Fitness+ · 20 min · 80 kcal", plus: true)
        }
        .padding(16)
        .orbitCard(p)
    }

    private func workout(icon: String, name: String, detail: String, plus: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundStyle(p.move).frame(width: 36, height: 36).background(p.move.opacity(0.14), in: .rect(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(name).font(.subheadline.weight(.semibold)).foregroundStyle(p.ink)
                    if plus {
                        Text("Fitness+").font(.caption2.weight(.bold)).foregroundStyle(p.move)
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(p.move.opacity(0.14), in: .capsule)
                    }
                }
                Text(detail).font(.caption.monospacedDigit()).foregroundStyle(p.inkSecondary)
            }
            Spacer()
            Text("+\(plus ? 40 : 30) XP").font(.caption.weight(.semibold).monospacedDigit()).foregroundStyle(p.fast)
        }
    }

    private var yearCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Eyebrow(text: "Tu año en estrellas")
                Spacer()
                Text("23 días perfectos").font(.caption.weight(.semibold).monospacedDigit()).foregroundStyle(p.window)
            }
            YearStarMap(p: p).frame(height: 96)
            WeekStarStrip(ink: p.ink, dim: p.inkSecondary)
        }
        .padding(16)
        .orbitCard(p)
    }
}

// MARK: - Cómo medirte

struct MeasureGuideScreen: View {
    private let p = Palette.orbit
    @State private var value = "94.0"

    var body: some View {
        OrbitPage(phase: .fasting(progress: 0.3), stars: false) {
            VStack(alignment: .leading, spacing: 12) {
                SkyHeader(eyebrow: "Medidas · 1 de 5", title: "Cintura")
                HStack(spacing: 6) {
                    ForEach(0..<5, id: \.self) { i in
                        Capsule().fill(i == 0 ? .white : .white.opacity(0.25)).frame(height: 4)
                    }
                }
            }
        } content: {
            VStack(spacing: 16) {
                TapeFigure(p: p).frame(height: 250)
                VStack(alignment: .leading, spacing: 12) {
                    step(1, "De pie, relajado, con el abdomen descubierto.")
                    step(2, "Rodea la cintura a la altura del ombligo, cinta paralela al piso.")
                    step(3, "Exhala normal y lee la medida sin apretar la piel.")
                }
            }
            .padding(16)
            .orbitCard(p)

            VStack(alignment: .leading, spacing: 10) {
                Eyebrow(text: "Tu medida")
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    TextField("0.0", text: $value)
                        .font(.system(size: 44, weight: .semibold).monospacedDigit())
                        .keyboardType(.decimalPad)
                        .fixedSize()
                    Text("cm").font(.title3).foregroundStyle(p.inkSecondary)
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Anterior 94.5").font(.caption.monospacedDigit()).foregroundStyle(p.inkSecondary)
                        Text("Inicio 97.0").font(.caption.monospacedDigit()).foregroundStyle(p.inkSecondary)
                    }
                }
                .foregroundStyle(p.ink)
                Text("Consejo: mide siempre en el mismo punto y a la misma hora. La app te lo recuerda con esta guía.")
                    .font(.caption).foregroundStyle(p.inkSecondary)
            }
            .padding(16)
            .orbitCard(p)

            Button {} label: {
                Text("Siguiente: cadera").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .buttonStyle(.glassProminent)
            .tint(p.fast)
        }
    }

    private func step(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(n)").font(.caption.weight(.bold).monospacedDigit()).foregroundStyle(p.background)
                .frame(width: 20, height: 20).background(p.fast, in: .circle)
            Text(text).font(.subheadline).foregroundStyle(p.ink)
        }
    }
}

/// Silueta sencilla con una cinta que rodea la cintura (animada).
struct TapeFigure: View {
    var p: Palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            let cx = w / 2
            let body = p.surfaceRaised
            ZStack {
                // Cabeza, cuello, torso, brazos (formas geométricas, sin rasgos).
                Circle().fill(body).frame(width: 46, height: 46).position(x: cx, y: 30)
                Capsule().fill(body).frame(width: 20, height: 22).position(x: cx, y: 60)
                UnevenRoundedRectangle(topLeadingRadius: 34, bottomLeadingRadius: 22, bottomTrailingRadius: 22, topTrailingRadius: 34)
                    .fill(body).frame(width: 124, height: 170).position(x: cx, y: 150)
                Capsule().fill(body).frame(width: 26, height: 150).rotationEffect(.degrees(10)).position(x: cx - 82, y: 140)
                Capsule().fill(body).frame(width: 26, height: 150).rotationEffect(.degrees(-10)).position(x: cx + 82, y: 140)
                // Punto de referencia: ombligo.
                Circle().fill(p.inkSecondary.opacity(0.5)).frame(width: 5, height: 5).position(x: cx, y: 172)
                // Cinta: elipse con parte trasera tenue y delantera animada.
                PhaseAnimator([0.0, 1.0], trigger: reduceMotion ? 0 : 1) { t in
                    ZStack {
                        Ellipse().trim(from: 0.5, to: 1)
                            .stroke(p.window.opacity(0.35), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                        Ellipse().trim(from: 0, to: reduceMotion ? 0.5 : 0.5 * t)
                            .stroke(p.window, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    }
                    .frame(width: 150, height: 26)
                    .position(x: cx, y: 172)
                } animation: { _ in .easeInOut(duration: 1.6) }
                // Etiqueta.
                HStack(spacing: 6) {
                    Image(systemName: "arrow.left").font(.caption2.weight(.bold))
                    Text("ombligo").font(.caption2.weight(.semibold))
                }
                .foregroundStyle(p.window)
                .position(x: cx + 118, y: 172)
            }
            .frame(width: w, height: h)
        }
        .accessibilityLabel("Ilustración: la cinta rodea la cintura a la altura del ombligo")
    }
}

// MARK: - Logros

struct AchievementsScreen: View {
    private let p = Palette.orbit

    private struct Badge: Identifiable {
        let id = UUID()
        let icon: String, title: String, detail: String
        let unlocked: Bool
        let progress: Double
        let tint: Color
    }

    private var badges: [Badge] {
        [
            .init(icon: "sparkle", title: "Primera noche", detail: "Tu primer ayuno", unlocked: true, progress: 1, tint: p.window),
            .init(icon: "moonphase.full.moon", title: "Luna llena", detail: "Semana perfecta", unlocked: true, progress: 1, tint: Color(red: 1, green: 0.86, blue: 0.6)),
            .init(icon: "flame.fill", title: "18 horas", detail: "Ayuno de 18 h", unlocked: true, progress: 1, tint: p.move),
            .init(icon: "moonphase.waning.crescent", title: "Fases completas", detail: "5 momentos difíciles", unlocked: true, progress: 1, tint: Color(red: 0.72, green: 0.7, blue: 1)),
            .init(icon: "star.circle", title: "Constelación", detail: "30 noches seguidas", unlocked: false, progress: 12.0 / 30.0, tint: p.window),
            .init(icon: "ruler", title: "Constante", detail: "Mídete 6 veces", unlocked: false, progress: 4.0 / 6.0, tint: p.good),
            .init(icon: "figure.run", title: "En movimiento", detail: "10 entrenamientos", unlocked: false, progress: 0.7, tint: p.move),
            .init(icon: "globe.americas.fill", title: "Órbita completa", detail: "365 días", unlocked: false, progress: 0.18, tint: p.fast),
            .init(icon: "drop.fill", title: "Hidratado", detail: "Agua 14 días", unlocked: false, progress: 0.5, tint: p.water),
        ]
    }

    var body: some View {
        OrbitPage(phase: .fasting(progress: 0.3)) {
            VStack(spacing: 12) {
                OrbitLevelBadge(level: Sample.level, fraction: Double(Sample.xp) / Double(Sample.xpNext), size: 150)
                    .padding(.top, 8)
                Text("Nivel 7 · 2,340 XP").font(.title3.weight(.semibold).monospacedDigit()).foregroundStyle(.white)
                Text("La luna completa una vuelta en cada nivel").font(.footnote).foregroundStyle(.white.opacity(0.75))
            }
            .frame(maxWidth: .infinity)
        } content: {
            HStack {
                Eyebrow(text: "Logros · 4 de 9")
                Spacer()
            }
            .padding(.horizontal, 6)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                ForEach(badges) { b in badgeCell(b) }
            }
        }
    }

    private func badgeCell(_ b: Badge) -> some View {
        VStack(spacing: 8) {
            ZStack {
                if b.unlocked {
                    Circle().fill(b.tint.opacity(0.18))
                    Circle().stroke(b.tint.opacity(0.6), lineWidth: 1.5)
                    Image(systemName: b.icon).font(.title2.weight(.semibold)).foregroundStyle(b.tint.gradient)
                        .shadow(color: b.tint.opacity(0.6), radius: 6)
                } else {
                    Circle().fill(p.surfaceRaised)
                    Circle().trim(from: 0, to: b.progress).stroke(p.inkSecondary.opacity(0.7), style: StrokeStyle(lineWidth: 2, lineCap: .round)).rotationEffect(.degrees(-90))
                    Image(systemName: b.icon).font(.title2.weight(.semibold)).foregroundStyle(p.inkSecondary.opacity(0.6))
                }
            }
            .frame(width: 64, height: 64)
            Text(b.title).font(.caption.weight(.semibold)).foregroundStyle(b.unlocked ? p.ink : p.inkSecondary).lineLimit(1)
            Text(b.unlocked ? b.detail : "\(Int(b.progress * 100))%").font(.caption2.monospacedDigit()).foregroundStyle(p.inkSecondary).lineLimit(1)
        }
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity)
        .orbitCard(p)
    }
}
