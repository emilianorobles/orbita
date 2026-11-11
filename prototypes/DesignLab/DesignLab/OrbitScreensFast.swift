import SwiftUI

// MARK: - Ayuno en curso

struct FastDetailScreen: View {
    private let p = Palette.orbit

    private struct Milestone: Identifiable {
        let id = UUID()
        let hour: Int
        let title: String
        let detail: String
    }

    private let milestones: [Milestone] = [
        .init(hour: 0, title: "Empieza tu ayuno", detail: "Última comida a las 20:00"),
        .init(hour: 4, title: "Termina la digestión", detail: "El cuerpo deja de procesar tu última comida"),
        .init(hour: 8, title: "Usas tus reservas", detail: "Bajan la insulina y el azúcar en sangre"),
        .init(hour: 12, title: "Más grasa como energía", detail: "Las reservas de glucógeno se agotan"),
        .init(hour: 16, title: "Meta de hoy", detail: "+100 XP y una estrella más en tu cielo"),
        .init(hour: 18, title: "Zona extra", detail: "Cada hora extra suma 10 XP"),
    ]

    var body: some View {
        OrbitPage {
            VStack(alignment: .leading, spacing: 14) {
                SkyHeader(eyebrow: "Ayuno 16:8 · en curso", title: "Llevas") {
                    StreakChip(value: Sample.streak)
                }
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("13:41").font(.system(size: 72, weight: .semibold).monospacedDigit()).foregroundStyle(.white)
                    Text("de 16 h").font(.title3.weight(.semibold)).foregroundStyle(.white.opacity(0.75))
                }
                TickedBar(fraction: Sample.fastFraction, color: Color(red: 0.78, green: 0.73, blue: 1), track: .white.opacity(0.18), ticks: 16, height: 8)
                HStack {
                    Text("20:00").font(.caption.monospacedDigit())
                    Spacer()
                    Text("faltan 2 h 19 min").font(.caption.weight(.semibold).monospacedDigit())
                    Spacer()
                    Text("12:00").font(.caption.monospacedDigit())
                }
                .foregroundStyle(.white.opacity(0.75))
            }
        } content: {
            hardMomentCard
            adjustments
            timeline
            note
        }
    }

    private var hardMomentCard: some View {
        HStack(spacing: 14) {
            Image(systemName: "moonphase.waxing.gibbous")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(p.fast.gradient, in: .circle)
            VStack(alignment: .leading, spacing: 2) {
                Text("¿Momento difícil?").font(.headline).foregroundStyle(p.ink)
                Text("Respira con la luna: en 10 minutos el antojo casi siempre mengua.").font(.caption).foregroundStyle(p.inkSecondary)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(p.inkSecondary.opacity(0.6))
        }
        .padding(16)
        .orbitCard(p)
    }

    private var adjustments: some View {
        VStack(alignment: .leading, spacing: 14) {
            Eyebrow(text: "Ajustar hoy")
            ActionRow(icon: "clock.arrow.circlepath", title: "Empecé más tarde", detail: "Mueve el inicio a tu último bocado real", tint: p.fast)
            Divider()
            ActionRow(icon: "stop.circle", title: "Terminar ahora", detail: "Recibes crédito por 13 h 41 min (85%)", tint: p.window)
            Divider()
            ActionRow(icon: "moon.zzz", title: "Hoy no ayuno", detail: "Día de descanso: tu racha no se rompe", tint: p.inkSecondary)
        }
        .padding(16)
        .orbitCard(p)
    }

    private var timeline: some View {
        VStack(alignment: .leading, spacing: 0) {
            Eyebrow(text: "Qué pasa en tu cuerpo · aproximado").padding(.bottom, 14)
            ForEach(Array(milestones.enumerated()), id: \.element.id) { index, m in
                let reached = Double(m.hour * 60) <= Double(Sample.elapsed)
                let isNext = !reached && (index == 0 || Double(milestones[index - 1].hour * 60) <= Double(Sample.elapsed))
                HStack(alignment: .top, spacing: 14) {
                    VStack(spacing: 0) {
                        ZStack {
                            Circle().fill(reached ? p.fast : p.surfaceRaised).frame(width: 14, height: 14)
                            if isNext { Circle().stroke(p.fast, lineWidth: 2).frame(width: 22, height: 22) }
                        }
                        .frame(width: 22, height: 22)
                        if index < milestones.count - 1 {
                            Rectangle().fill(reached ? p.fast.opacity(0.6) : p.hairline).frame(width: 2).frame(maxHeight: .infinity)
                        }
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text("\(m.hour) h").font(.caption.weight(.semibold).monospacedDigit()).foregroundStyle(reached || isNext ? p.fast : p.inkSecondary)
                            Text(m.title).font(.subheadline.weight(.semibold)).foregroundStyle(reached || isNext ? p.ink : p.inkSecondary)
                        }
                        Text(m.detail).font(.caption).foregroundStyle(p.inkSecondary)
                    }
                    .padding(.bottom, 16)
                    Spacer()
                }
            }
        }
        .padding(16)
        .orbitCard(p)
    }

    private var note: some View {
        HStack(spacing: 12) {
            Image(systemName: "square.and.pencil").foregroundStyle(p.inkSecondary)
            Text("Agregar una nota a este ayuno").font(.subheadline).foregroundStyle(p.inkSecondary)
            Spacer()
        }
        .padding(16)
        .orbitCard(p)
    }
}

// MARK: - Momento difícil (respirar con la luna)

struct HardMomentScreen: View {
    var style: BreathStyle = .moonPhase
    @State private var launch = Date()

    /// Instante congelado para capturas (el más representativo de cada estilo).
    private var frozen: Double? {
        guard LaunchConfig.snapshot else { return nil }
        if let t = LaunchConfig.breathT { return 5 * BreathState.cycle + t }
        let base: Double = switch style {
        case .circle: 3.0
        case .moonOrbit: 2.9
        case .moonPhase: 2.6
        case .sunrise: 3.2
        case .orbitExpand: 3.5
        }
        return 5 * BreathState.cycle + base
    }

    private var guide: String {
        switch style {
        case .circle: "Respira con el círculo."
        case .moonOrbit: "Una respiración, una vuelta de la luna."
        case .moonPhase: "Llena la luna al inhalar y déjala menguar al exhalar."
        case .sunrise: "Sube el sol al inhalar; deja que se ponga al exhalar."
        case .orbitExpand: "Abre las órbitas al inhalar; ciérralas al exhalar."
        }
    }

    var body: some View {
        BreathClock(frozenAt: frozen) { s, t in
            ZStack {
                OrbitSky(phase: .fasting(progress: style == .sunrise ? 0.2 + 0.8 * s.fill : Sample.fastFraction))
                StreakStarfield(count: Sample.streak).ignoresSafeArea()
                    .opacity(style == .sunrise ? 0.6 * (1 - s.fill) : 0.6)
                VStack(spacing: 18) {
                    VStack(spacing: 6) {
                        Eyebrow(text: "Momento difícil", onSky: true)
                        Text("Respira con la luna").font(.largeTitle.weight(.semibold)).foregroundStyle(.white)
                        Text("Un antojo tiene fases como la luna: crece, llega a su punto y mengua en unos 10 minutos. " + guide)
                            .font(.subheadline).multilineTextAlignment(.center).foregroundStyle(.white.opacity(0.8))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, 24)

                    Spacer(minLength: 0)
                    BreathVisual(style: style, s: s, spin: t * 0.45)
                    VStack(spacing: 6) {
                        BreathStars(count: s.count)
                        Text("\(s.count) lunas completas").font(.caption.monospacedDigit()).foregroundStyle(.white.opacity(0.7))
                    }
                    Spacer(minLength: 0)

                    TimelineView(.periodic(from: .now, by: 1)) { ctx in
                        let left = max(0, 10 * 60 - 138 - Int(ctx.date.timeIntervalSince(launch)))
                        VStack(spacing: 8) {
                            Text(String(format: "%d:%02d", left / 60, left % 60))
                                .font(.system(size: 34, weight: .semibold).monospacedDigit())
                                .foregroundStyle(.white)
                                .contentTransition(.numericText(countsDown: true))
                                .animation(.snappy, value: left)
                            TickedBar(fraction: 1 - Double(left) / 600, color: .white.opacity(0.9), track: .white.opacity(0.18), ticks: 10, height: 6)
                                .frame(width: 220)
                            Text("Llevas 13 h 41 min · faltan 2 h 19 min").font(.caption.monospacedDigit()).foregroundStyle(.white.opacity(0.75))
                        }
                    }

                    VStack(spacing: 10) {
                        HStack(spacing: 10) {
                            SkyGlassButton(icon: "drop.fill", title: "Tomar agua")
                            SkyGlassButton(icon: "checkmark", title: "Ya pasó")
                        }
                        Button {} label: {
                            Text("Romper el ayuno ahora").font(.footnote.weight(.semibold)).foregroundStyle(.white.opacity(0.75)).underline()
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 4)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 20)
            }
        }
    }
}

// MARK: - Comida: hoy

struct FoodDayScreen: View {
    private let p = Palette.orbit

    private struct Meal: Identifiable {
        let id = UUID()
        let time: String, emoji: String, name: String, kcal: Int
    }
    private let meals: [Meal] = [
        .init(time: "12:10", emoji: "🌮", name: "Tacos de pastor (3)", kcal: 620),
        .init(time: "13:40", emoji: "☕️", name: "Café con leche", kcal: 120),
        .init(time: "14:20", emoji: "🍎", name: "Manzana", kcal: 95),
        .init(time: "14:25", emoji: "🥤", name: "Refresco 355 ml", kcal: 145),
    ]

    var body: some View {
        OrbitPage(phase: .window(progress: 0.31), stars: false) {
            VStack(alignment: .leading, spacing: 14) {
                SkyHeader(eyebrow: "Comida · hoy", title: "Ventana abierta")
                HStack(alignment: .firstTextBaseline) {
                    BigNumber(value: "980", unit: "kcal")
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Eyebrow(text: "Tu rango", onSky: true)
                        Text("1,800 a 2,200").font(.subheadline.weight(.semibold).monospacedDigit()).foregroundStyle(.white)
                    }
                }
                TickedBar(fraction: 980.0 / 2200.0, color: Color(red: 1, green: 0.77, blue: 0.42), track: .white.opacity(0.2), ticks: 11, height: 8, range: (1800.0 / 2200.0, 1.0))
            }
        } content: {
            deficit
            macros
            mealList
        }
    }

    private var deficit: some View {
        let week: [(String, Double, Double)] = [("L", 1850, 2240), ("M", 2010, 2180), ("M", 2290, 2150), ("J", 1720, 2300), ("V", 1900, 2260), ("S", 1780, 2210), ("D", 980, 1540)]
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Eyebrow(text: "Déficit · esta semana")
                Spacer()
                Label("En déficit", systemImage: "checkmark.circle.fill").font(.caption.weight(.semibold)).foregroundStyle(p.good)
            }
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("−2,640").font(.system(size: 32, weight: .semibold).monospacedDigit()).foregroundStyle(p.ink)
                Text("kcal · ≈ 0.34 kg").font(.subheadline.monospacedDigit()).foregroundStyle(p.inkSecondary)
            }
            HStack(alignment: .bottom, spacing: 10) {
                ForEach(Array(week.enumerated()), id: \.offset) { i, d in
                    let maxV = 2400.0
                    VStack(spacing: 6) {
                        ZStack(alignment: .bottom) {
                            RoundedRectangle(cornerRadius: 4).fill(p.inkSecondary.opacity(0.28)).frame(height: 70 * d.2 / maxV)
                            RoundedRectangle(cornerRadius: 4).fill(d.1 > d.2 ? p.move : p.food).frame(height: 70 * d.1 / maxV)
                                .opacity(i == 6 ? 0.55 : 1)
                        }
                        .frame(height: 70, alignment: .bottom)
                        Text(d.0).font(.caption2.weight(.semibold)).foregroundStyle(i == 6 ? p.ink : p.inkSecondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            HStack(spacing: 14) {
                legend(color: p.food, text: "Comiste")
                legend(color: p.inkSecondary.opacity(0.28), text: "Gastaste")
                legend(color: p.move, text: "Sin déficit")
            }
            Text("Hoy hasta ahora: comiste 980, gastaste 1,540.").font(.caption.monospacedDigit()).foregroundStyle(p.inkSecondary)
        }
        .padding(16)
        .orbitCard(p)
    }

    private func legend(color: Color, text: String) -> some View {
        HStack(spacing: 5) {
            RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 10, height: 10)
            Text(text).font(.caption2).foregroundStyle(p.inkSecondary)
        }
    }

    private var macros: some View {
        VStack(spacing: 14) {
            GaugeRow(label: "Proteína", value: "52", unit: "g de 140", fraction: 52.0 / 140.0, color: p.fast, p: p)
            GaugeRow(label: "Carbohidratos", value: "96", unit: "g", fraction: 96.0 / 220.0, color: p.food, p: p)
            GaugeRow(label: "Grasa", value: "38", unit: "g", fraction: 38.0 / 70.0, color: p.move, p: p)
        }
        .padding(16)
        .orbitCard(p)
    }

    private var mealList: some View {
        VStack(alignment: .leading, spacing: 12) {
            Eyebrow(text: "Registrado hoy")
            ForEach(meals) { m in
                HStack(spacing: 12) {
                    Text(m.emoji).font(.title2).frame(width: 44, height: 44).background(p.surfaceRaised, in: .rect(cornerRadius: 12))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(m.name).font(.subheadline.weight(.semibold)).foregroundStyle(p.ink)
                        Text(m.time).font(.caption.monospacedDigit()).foregroundStyle(p.inkSecondary)
                    }
                    Spacer()
                    Text("~\(m.kcal)").font(.subheadline.weight(.semibold).monospacedDigit()).foregroundStyle(p.ink)
                    Text("kcal").font(.caption).foregroundStyle(p.inkSecondary)
                }
            }
        }
        .padding(16)
        .orbitCard(p)
    }
}

// MARK: - Registrar comida (3 toques o menos)

struct FoodLogScreen: View {
    var showError: Bool
    private let p = Palette.orbit
    @State private var text = "2 tacos de pastor y una coca"

    var body: some View {
        OrbitPage(phase: .window(progress: 0.31), stars: false) {
            SkyHeader(eyebrow: "Comida · 14:30", title: "¿Qué comiste?")
        } content: {
            if showError { errorBanner }
            repeatSection
            describeSection
            photoSection
        }
    }

    private var errorBanner: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "key.fill").foregroundStyle(p.window)
            VStack(alignment: .leading, spacing: 4) {
                Text("Falta tu clave de Claude").font(.subheadline.weight(.semibold)).foregroundStyle(p.ink)
                Text("Sin ella no puedo estimar desde texto o foto. Puedes registrar a mano o repetir una comida.").font(.caption).foregroundStyle(p.inkSecondary)
                Button("Configurar clave") {}.font(.caption.weight(.semibold)).tint(p.fast).padding(.top, 2)
            }
            Spacer()
        }
        .padding(16)
        .background(p.window.opacity(0.12), in: .rect(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(p.window.opacity(0.35), lineWidth: 1))
    }

    private var repeatSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Eyebrow(text: "Repetir · 1 toque")
                Spacer()
                Text("Frecuentes").font(.caption).foregroundStyle(p.inkSecondary)
            }
            let items: [(String, String, Int)] = [("🌮", "Tacos de pastor (3)", 620), ("☕️", "Café con leche", 120), ("🥗", "Ensalada de pollo", 430), ("🍳", "Huevos con jamón", 380)]
            ForEach(items, id: \.1) { it in
                HStack(spacing: 12) {
                    Text(it.0).font(.title3).frame(width: 40, height: 40).background(p.surfaceRaised, in: .rect(cornerRadius: 12))
                    Text(it.1).font(.subheadline.weight(.semibold)).foregroundStyle(p.ink)
                    Spacer()
                    Text("~\(it.2)").font(.subheadline.monospacedDigit()).foregroundStyle(p.inkSecondary)
                    Image(systemName: "plus.circle.fill").font(.title2).foregroundStyle(p.food)
                }
            }
            Divider()
            Label("Lo mismo que ayer en la comida", systemImage: "arrow.uturn.backward")
                .font(.subheadline.weight(.semibold)).foregroundStyle(p.fast)
        }
        .padding(16)
        .orbitCard(p)
    }

    private var describeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Eyebrow(text: "Describir · texto o voz")
            HStack(spacing: 10) {
                TextField("Ej. 2 tacos de pastor y una coca", text: $text, axis: .vertical)
                    .font(.subheadline)
                    .padding(12)
                    .background(p.surfaceRaised, in: .rect(cornerRadius: 14))
                Image(systemName: "mic.fill").font(.headline).foregroundStyle(.white)
                    .frame(width: 44, height: 44).background(p.fast.gradient, in: .circle)
            }
            Button {} label: {
                Label("Estimar con IA", systemImage: "sparkles").font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity).padding(.vertical, 4)
            }
            .buttonStyle(.glassProminent)
            .tint(p.fast)
            .disabled(showError)
        }
        .padding(16)
        .orbitCard(p)
    }

    private var photoSection: some View {
        HStack(spacing: 12) {
            photoButton(icon: "camera.fill", title: "Foto")
            photoButton(icon: "photo.on.rectangle", title: "Galería")
            photoButton(icon: "square.and.pencil", title: "A mano")
        }
    }

    private func photoButton(icon: String, title: String) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon).font(.title3).foregroundStyle(p.fast)
            Text(title).font(.caption.weight(.semibold)).foregroundStyle(p.ink)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .orbitCard(p)
    }
}
