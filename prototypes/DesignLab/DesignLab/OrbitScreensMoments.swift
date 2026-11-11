import SwiftUI

// MARK: - Onboarding 1: bienvenida

struct OnboardingWelcome: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Sample.fastStart
    @State private var duration = Sample.fastDuration

    var body: some View {
        ZStack {
            OrbitSky(phase: .fasting(progress: 0.55))
            StreakStarfield(count: 20).ignoresSafeArea()
            VStack(spacing: 18) {
                Spacer()
                // El dial como marca: un arco y el sol orbitando.
                DayDial(start: $start, duration: $duration, skin: .orbit(Palette.orbit), editable: false,
                        progress: 1, now: Sample.now) { EmptyView() }
                    .frame(width: 220)
                    .opacity(0.95)
                Text("Órbita").font(.system(size: 48, weight: .semibold)).tracking(1).foregroundStyle(.white)
                Text("Tu día tiene una órbita.\nVamos a darle forma.")
                    .font(.title3).multilineTextAlignment(.center).foregroundStyle(.white.opacity(0.85))
                Spacer()
                VStack(spacing: 12) {
                    Button {} label: {
                        Text("Empezar").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(Color(light: 0x4B4FCF, dark: 0x5B5FE0))
                    Text("Toma 1 minuto. Solo el horario es obligatorio.").font(.footnote).foregroundStyle(.white.opacity(0.7))
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 30)
            }
        }
    }
}

// MARK: - Onboarding 2: tu horario (obligatorio)

struct OnboardingSchedule: View {
    @State private var start = Sample.fastStart
    @State private var duration = Sample.fastDuration

    var body: some View {
        ZStack {
            OrbitSky(phase: .fasting(progress: 0.2))
            VStack(spacing: 16) {
                HStack(spacing: 6) {
                    ForEach(0..<4, id: \.self) { i in
                        Capsule().fill(i <= 1 ? .white : .white.opacity(0.25)).frame(height: 4)
                    }
                }
                .padding(.top, 8)
                VStack(alignment: .leading, spacing: 6) {
                    Eyebrow(text: "Paso 2 de 4", onSky: true)
                    Text("¿Cuándo ayunas?").font(.largeTitle.weight(.semibold)).foregroundStyle(.white)
                    Text("Arrastra la luna para elegir cuándo empiezas y el sol para cuándo terminas. Arrastra el arco para moverlo completo.")
                        .font(.subheadline).foregroundStyle(.white.opacity(0.8))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                DayDial(start: $start, duration: $duration, skin: .orbit(Palette.orbit)) {
                    VStack(spacing: 4) {
                        Text(Fmt.duration(duration)).font(.system(size: 44, weight: .semibold).monospacedDigit()).foregroundStyle(.white)
                            .contentTransition(.numericText()).animation(.snappy, value: duration)
                        Text("de ayuno").font(.subheadline).foregroundStyle(.white.opacity(0.75))
                        Text("\(Fmt.clock(start)) → \(Fmt.clock(start + duration))").font(.footnote.weight(.semibold).monospacedDigit()).foregroundStyle(.white.opacity(0.75))
                    }
                }
                .padding(.horizontal, 8)
                Spacer(minLength: 0)
                Button {} label: {
                    Text("Siguiente").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .buttonStyle(.glassProminent)
                .tint(Color(light: 0xD9781A, dark: 0xD9781A))
                .padding(.bottom, 24)
            }
            .padding(.horizontal, 22)
        }
    }
}

// MARK: - Celebración: ayuno completo (amanecer)

struct CelebrationScreen: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var risen = LaunchConfig.snapshot
    @State private var xp = LaunchConfig.snapshot ? 100 : 0

    var body: some View {
        ZStack {
            OrbitSky(phase: .fasting(progress: risen ? 1 : 0.6))
            StreakStarfield(count: 13).ignoresSafeArea().opacity(risen ? 0.35 : 1)
            GeometryReader { g in
                let sunY = risen ? g.size.height * 0.40 : g.size.height * 0.62
                ZStack {
                    Circle()
                        .fill(RadialGradient(colors: [Color(red: 1, green: 0.95, blue: 0.8), Color(red: 1, green: 0.78, blue: 0.42), Color(red: 1, green: 0.6, blue: 0.35).opacity(0)], center: .center, startRadius: 10, endRadius: 170))
                        .frame(width: 340, height: 340)
                        .position(x: g.size.width / 2, y: sunY)
                        .blur(radius: 2)
                    Circle()
                        .fill(Color(red: 1, green: 0.9, blue: 0.68))
                        .frame(width: 96, height: 96)
                        .position(x: g.size.width / 2, y: sunY)
                        .shadow(color: Color(red: 1, green: 0.75, blue: 0.4), radius: 30)
                }
            }
            .ignoresSafeArea()

            VStack(spacing: 14) {
                Spacer()
                Text("¡Ayuno completo!").font(.largeTitle.weight(.semibold)).foregroundStyle(.white)
                Text("16 h 08 min").font(.title2.weight(.semibold).monospacedDigit()).foregroundStyle(.white.opacity(0.9))
                HStack(spacing: 22) {
                    VStack(spacing: 2) {
                        Text("+\(xp)").font(.system(size: 34, weight: .semibold).monospacedDigit()).foregroundStyle(.white)
                            .contentTransition(.numericText())
                        Eyebrow(text: "XP", onSky: true)
                    }
                    StreakChip(value: 13)
                }
                .padding(.vertical, 14).padding(.horizontal, 22)
                .glassEffect(.regular, in: .rect(cornerRadius: 24))
                Text("Sale el sol: tu ventana está abierta. La estrella 13 ya brilla en tu cielo.")
                    .font(.subheadline).multilineTextAlignment(.center).foregroundStyle(.white.opacity(0.85))
                    .padding(.horizontal, 30)
                Button {} label: {
                    Text("Seguir").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .buttonStyle(.glassProminent)
                .tint(Color(light: 0xD9781A, dark: 0xD9781A))
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 30)
            }
        }
        .sensoryFeedback(.success, trigger: risen)
        .task {
            guard !LaunchConfig.snapshot else { return }
            try? await Task.sleep(for: .milliseconds(300))
            withAnimation(reduceMotion ? .easeInOut(duration: 0.4) : .spring(duration: 2.2, bounce: 0.15)) { risen = true }
            try? await Task.sleep(for: .milliseconds(900))
            withAnimation(.snappy(duration: 1.0)) { xp = 100 }
        }
    }
}

// MARK: - Hoy: primer día (estado vacío)

struct TodayEmptyScreen: View {
    private let p = Palette.orbit
    @State private var start = Sample.fastStart
    @State private var duration = Sample.fastDuration

    var body: some View {
        OrbitPage(phase: .window(progress: 0.6), stars: false) {
            VStack(spacing: 8) {
                SkyHeader(eyebrow: "Sábado 8 nov · 16:8", title: "Tu primer día")
                DayDial(start: $start, duration: $duration, skin: .orbit(p), editable: false, now: 13 * 60 + 48) {
                    VStack(spacing: 4) {
                        Eyebrow(text: "Tu primer ayuno en", onSky: true)
                        Text("6:12").font(.system(size: 60, weight: .semibold).monospacedDigit()).foregroundStyle(.white)
                        Text("empieza a las 20:00").font(.footnote).foregroundStyle(.white.opacity(0.75))
                    }
                }
                .padding(.horizontal, 6)
            }
        } content: {
            VStack(alignment: .leading, spacing: 10) {
                Eyebrow(text: "Tu cielo está vacío… por ahora")
                Text("Cada noche que completes tu ayuno se encenderá una estrella. Esta noche puede ser la primera.")
                    .font(.subheadline).foregroundStyle(p.ink)
                WeekStarEmpty(p: p)
            }
            .padding(16)
            .orbitCard(p)

            VStack(spacing: 14) {
                GaugeRow(label: "Agua", value: "0", unit: "de 2.5 L", fraction: 0, color: p.water, p: p)
                GaugeRow(label: "Movimiento", value: "—", unit: "conecta Salud", fraction: 0, color: p.move, p: p)
                GaugeRow(label: "Comida", value: "0", unit: "kcal", fraction: 0, color: p.food, p: p)
            }
            .padding(16)
            .orbitCard(p)

            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "heart.text.square.fill").font(.title2).foregroundStyle(p.move)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Conecta Apple Salud").font(.subheadline.weight(.semibold)).foregroundStyle(p.ink)
                    Text("Para tus minutos de ejercicio, lo que gastas y tu peso de la báscula.").font(.caption).foregroundStyle(p.inkSecondary)
                    Button("Conectar") {}.font(.caption.weight(.semibold)).tint(p.fast).padding(.top, 2)
                }
                Spacer()
            }
            .padding(16)
            .orbitCard(p)
        }
    }
}

struct WeekStarEmpty: View {
    var p: Palette
    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(WeekSample.labels.enumerated()), id: \.offset) { i, l in
                VStack(spacing: 6) {
                    SparkleStar().stroke(p.inkSecondary.opacity(i == 5 ? 0.9 : 0.4), lineWidth: 1).frame(width: 24, height: 24)
                    Text(l).font(.caption2.weight(.semibold)).foregroundStyle(i == 5 ? p.ink : p.inkSecondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}

// MARK: - Superficies del sistema (maquetas, no extensiones reales)

/// Fondo de pantalla de bloqueo genérico.
struct LockWallpaper: View {
    var body: some View {
        LinearGradient(colors: [Color(red: 0.10, green: 0.10, blue: 0.16), Color(red: 0.22, green: 0.20, blue: 0.30), Color(red: 0.42, green: 0.32, blue: 0.36)], startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()
    }
}

struct LiveSurfacesScreen: View {
    var body: some View {
        ZStack {
            LockWallpaper()
            VStack(spacing: 0) {
                dynamicIsland.padding(.top, 2)
                Text("sábado, 8 de noviembre").font(.headline).foregroundStyle(.white.opacity(0.85)).padding(.top, 34)
                Text("11:31").font(.system(size: 96, weight: .semibold, design: .rounded).monospacedDigit()).foregroundStyle(.white.opacity(0.92))
                lockWidgets.padding(.top, 6)
                Spacer()
                liveActivity.padding(.horizontal, 12)
                Text("Maqueta de la Live Activity: aparece 30 min antes de que abra la ventana y se va 15 min después.")
                    .font(.caption2).foregroundStyle(.white.opacity(0.6)).multilineTextAlignment(.center)
                    .padding(.horizontal, 30).padding(.top, 10).padding(.bottom, 40)
            }
        }
    }

    private var dynamicIsland: some View {
        HStack(spacing: 0) {
            ZStack {
                Circle().stroke(.white.opacity(0.2), lineWidth: 3)
                Circle().trim(from: 0, to: 0.97).stroke(Color(red: 0.62, green: 0.6, blue: 1), style: StrokeStyle(lineWidth: 3, lineCap: .round)).rotationEffect(.degrees(-90))
            }
            .frame(width: 20, height: 20)
            Spacer()
            Text("28:41").font(.system(size: 15, weight: .semibold).monospacedDigit()).foregroundStyle(Color(red: 1, green: 0.8, blue: 0.45))
        }
        .padding(.horizontal, 14)
        .frame(width: 250, height: 37)
        .background(.black, in: .capsule)
    }

    private var lockWidgets: some View {
        HStack(spacing: 14) {
            // Circular: luna de la semana.
            ZStack {
                Circle().fill(.white.opacity(0.14))
                MoonLit(fraction: WeekSample.moonFraction).fill(.white).padding(10)
            }
            .frame(width: 58, height: 58)
            // Circular: tiempo restante.
            ZStack {
                Circle().stroke(.white.opacity(0.25), lineWidth: 4)
                Circle().trim(from: 0, to: 0.97).stroke(.white, style: StrokeStyle(lineWidth: 4, lineCap: .round)).rotationEffect(.degrees(-90))
                Text("0:29").font(.system(size: 14, weight: .semibold).monospacedDigit()).foregroundStyle(.white)
            }
            .frame(width: 58, height: 58)
            // Rectangular.
            VStack(alignment: .leading, spacing: 2) {
                Label("Ayuno 97%", systemImage: "moon.fill").font(.caption.weight(.semibold))
                Text("Ventana 12:00").font(.subheadline.weight(.semibold).monospacedDigit())
                Text("✦ 12 noches").font(.caption2)
            }
            .foregroundStyle(.white)
            .frame(width: 140, height: 58, alignment: .leading)
        }
    }

    private var liveActivity: some View {
        let lavender = Color(red: 0.62, green: 0.6, blue: 1)
        let amber = Color(red: 1, green: 0.8, blue: 0.45)
        return VStack(spacing: 12) {
            HStack(spacing: 14) {
                ZStack {
                    Circle().stroke(.white.opacity(0.15), lineWidth: 6)
                    Circle().trim(from: 0, to: 0.97).stroke(LinearGradient(colors: [lavender, amber], startPoint: .top, endPoint: .bottom), style: StrokeStyle(lineWidth: 6, lineCap: .round)).rotationEffect(.degrees(-90))
                    Image(systemName: "sun.horizon.fill").font(.headline).foregroundStyle(amber)
                }
                .frame(width: 52, height: 52)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Tu ventana abre en").font(.subheadline.weight(.semibold)).foregroundStyle(.white.opacity(0.8))
                    Text("28:41").font(.system(size: 34, weight: .semibold).monospacedDigit()).foregroundStyle(.white)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("12:00").font(.headline.monospacedDigit()).foregroundStyle(amber)
                    Text("✦ 12 → 13").font(.caption.weight(.semibold).monospacedDigit()).foregroundStyle(.white.opacity(0.8))
                }
            }
            TickedBar(fraction: 0.97, color: lavender, track: .white.opacity(0.15), ticks: 16, height: 5)
        }
        .padding(16)
        .background(.black.opacity(0.55), in: .rect(cornerRadius: 26))
    }
}

struct WidgetsScreen: View {
    private let p = Palette.orbit
    @State private var start = Sample.fastStart
    @State private var duration = Sample.fastDuration

    var body: some View {
        ZStack {
            LockWallpaper()
            VStack(spacing: 22) {
                Text("Widgets y watch (maquetas)").font(.headline).foregroundStyle(.white.opacity(0.85)).padding(.top, 20)
                HStack(spacing: 18) {
                    smallWidget
                    watchMock
                }
                mediumWidget
                Spacer()
            }
            .padding(.horizontal, 20)
        }
    }

    private var smallWidget: some View {
        ZStack {
            OrbitSky(phase: .fasting(progress: Sample.fastFraction))
            VStack(spacing: 2) {
                DayDial(start: $start, duration: $duration, skin: .orbitCompact(p), editable: false, progress: Sample.fastFraction, now: Sample.now) {
                    VStack(spacing: 0) {
                        Text("2:19").font(.system(size: 22, weight: .semibold).monospacedDigit()).foregroundStyle(.white)
                        Text("faltan").font(.system(size: 9, weight: .semibold)).foregroundStyle(.white.opacity(0.75))
                    }
                }
                .frame(width: 120)
            }
        }
        .frame(width: 160, height: 160)
        .clipShape(.rect(cornerRadius: 26))
    }

    private var watchMock: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 44).fill(.black)
            VStack(spacing: 6) {
                HStack {
                    Text("Órbita").font(.system(size: 12, weight: .semibold)).foregroundStyle(Color(red: 0.62, green: 0.6, blue: 1))
                    Spacer()
                    Text("9:41").font(.system(size: 12, weight: .semibold).monospacedDigit()).foregroundStyle(.white)
                }
                ZStack {
                    Circle().stroke(.white.opacity(0.15), lineWidth: 7)
                    Circle().trim(from: 0, to: Sample.fastFraction)
                        .stroke(LinearGradient(colors: [Color(red: 0.36, green: 0.37, blue: 0.88), Color(red: 0.76, green: 0.72, blue: 1)], startPoint: .top, endPoint: .bottom), style: StrokeStyle(lineWidth: 7, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 0) {
                        Text("2:19").font(.system(size: 26, weight: .semibold, design: .rounded).monospacedDigit()).foregroundStyle(.white)
                        Text("faltan").font(.system(size: 10)).foregroundStyle(.white.opacity(0.7))
                    }
                }
                .frame(width: 100, height: 100)
                HStack(spacing: 8) {
                    Label("1.4 L", systemImage: "drop.fill").foregroundStyle(Color(red: 0.42, green: 0.78, blue: 1))
                    Label("12", systemImage: "sparkle").foregroundStyle(Color(red: 1, green: 0.8, blue: 0.45))
                }
                .font(.system(size: 11, weight: .semibold).monospacedDigit())
            }
            .padding(14)
        }
        .frame(width: 150, height: 182)
        .overlay(RoundedRectangle(cornerRadius: 44).stroke(Color(white: 0.35), lineWidth: 6))
    }

    private var mediumWidget: some View {
        HStack(spacing: 14) {
            DayDial(start: $start, duration: $duration, skin: .orbitCompact(p), editable: false, progress: Sample.fastFraction, now: Sample.now) {
                Text("2:19").font(.system(size: 22, weight: .semibold).monospacedDigit()).foregroundStyle(.white)
            }
            .frame(width: 128)
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    StreakChip(value: Sample.streak)
                    Spacer()
                }
                miniBar("Agua", 0.56, Color(red: 0.42, green: 0.78, blue: 1))
                miniBar("Movimiento", 0.73, Color(red: 1, green: 0.54, blue: 0.4))
                Text("Ventana abre 12:00").font(.caption2.monospacedDigit()).foregroundStyle(.white.opacity(0.75))
            }
        }
        .padding(16)
        .frame(width: 340, height: 160)
        .background(OrbitSky(phase: .fasting(progress: Sample.fastFraction)))
        .clipShape(.rect(cornerRadius: 26))
    }

    private func miniBar(_ title: String, _ f: Double, _ c: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title.uppercased()).font(.system(size: 8, weight: .semibold)).tracking(1).foregroundStyle(.white.opacity(0.7))
            TickedBar(fraction: f, color: c, track: .white.opacity(0.18), ticks: 10, height: 5)
        }
    }
}
