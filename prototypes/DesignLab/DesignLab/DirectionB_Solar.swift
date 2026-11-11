import SwiftUI

// Dirección B · Día solar
// El fondo es la hora del día: cielo de madrugada mientras ayunas, amanecer cálido
// cuando se acerca la ventana. El ayuno es "la noche" en el aro de 24 h y el sol
// marca la hora actual. Tarjetas en material estándar; vidrio solo en controles.

extension DialSkin {
    static func solar(_ p: Palette) -> DialSkin {
        DialSkin(
            trackWidth: 26, track: .white.opacity(0.14),
            fastColors: [Color(light: 0x2A2E86, dark: 0x5B5FE0), Color(light: 0x8C7CF5, dark: 0xC3B8FF)],
            window: Color(light: 0xFFC46B, dark: 0xFFC46B),
            knob: .disc, knobFill: .white, knobGlyph: Color(light: 0x2A2E86, dark: 0x2A2E86),
            ticks: .white.opacity(0.55), minorTicks: false,
            labels: .quarters, labelColor: .white.opacity(0.8),
            labelFont: .system(size: 12, weight: .semibold, design: .rounded),
            glow: true, nowColor: Color(light: 0xFFD27A, dark: 0xFFD27A)
        )
    }
}

/// Cielo animable: MeshGradient con colores según la fase del día.
struct SkyBackground: View {
    var dawn: Double  // 0 = noche profunda, 1 = mañana clara
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let night = scheme == .dark
            ? [Color(red: 0.03, green: 0.04, blue: 0.14), Color(red: 0.08, green: 0.07, blue: 0.25), Color(red: 0.16, green: 0.10, blue: 0.33)]
            : [Color(red: 0.16, green: 0.20, blue: 0.48), Color(red: 0.30, green: 0.30, blue: 0.66), Color(red: 0.50, green: 0.42, blue: 0.78)]
        let horizon = scheme == .dark
            ? [Color(red: 0.55, green: 0.30, blue: 0.45), Color(red: 0.95, green: 0.55, blue: 0.40), Color(red: 1.00, green: 0.72, blue: 0.45)]
            : [Color(red: 0.98, green: 0.62, blue: 0.55), Color(red: 1.00, green: 0.76, blue: 0.52), Color(red: 1.00, green: 0.88, blue: 0.66)]
        MeshGradient(
            width: 3, height: 3,
            points: [
                [0, 0], [0.5, 0], [1, 0],
                [0, 0.55], [0.6, 0.5], [1, 0.6],
                [0, 1], [0.5, 1], [1, 1],
            ],
            colors: [
                night[0], night[0], night[1],
                night[1], night[2], night[2],
                horizon[0].opacity(0.6 + 0.4 * dawn), horizon[1], horizon[2],
            ]
        )
        .ignoresSafeArea()
    }
}

struct TodaySolar: View {
    private let p = Palette.solar
    @State private var start = Sample.fastStart
    @State private var duration = Sample.fastDuration

    var body: some View {
        ZStack {
            SkyBackground(dawn: Sample.fastFraction)
            ScrollView {
                VStack(spacing: 20) {
                    header
                    DayDial(start: $start, duration: $duration, skin: .solar(p), editable: false,
                            progress: Sample.fastFraction, now: Sample.now) {
                        VStack(spacing: 6) {
                            Image(systemName: "moon.stars.fill")
                                .font(.title3).foregroundStyle(.white.opacity(0.85))
                                .symbolRenderingMode(.hierarchical)
                            HStack(alignment: .firstTextBaseline, spacing: 3) {
                                Text("2").font(.system(size: 46, weight: .semibold, design: .rounded))
                                Text("h").font(.system(size: 20, weight: .semibold, design: .rounded)).opacity(0.75)
                                Text("19").font(.system(size: 46, weight: .semibold, design: .rounded))
                                Text("min").font(.system(size: 20, weight: .semibold, design: .rounded)).opacity(0.75)
                            }
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            Text("para abrir\ntu ventana")
                                .multilineTextAlignment(.center)
                                .font(.subheadline).foregroundStyle(.white.opacity(0.8))
                        }
                    }
                    .padding(.horizontal, 12)

                    pillars
                    insights
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Buenos días").font(.largeTitle.bold()).foregroundStyle(.white)
                Text("Sábado 8 de noviembre · ayuno 16:8").font(.subheadline).foregroundStyle(.white.opacity(0.8))
            }
            Spacer()
            HStack(spacing: 6) {
                Image(systemName: "flame.fill").foregroundStyle(p.window)
                Text("\(Sample.streak)").font(.headline.monospacedDigit()).foregroundStyle(.white)
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            .glassEffect(.regular.interactive(), in: .capsule)
        }
        .padding(.top, 8)
    }

    private var pillars: some View {
        VStack(spacing: 14) {
            PillarBar(icon: "drop.fill", title: "Agua", detail: "1.4 de 2.5 L", fraction: Sample.waterLiters / Sample.waterGoal, color: p.water)
            PillarBar(icon: "figure.run", title: "Movimiento", detail: "22 de 30 min", fraction: Double(Sample.moveMinutes) / Double(Sample.moveGoal), color: p.move)
            PillarBar(icon: "fork.knife", title: "Comida", detail: "En ayuno", fraction: 0, color: p.food)
        }
        .padding(18)
        .background(.ultraThinMaterial, in: .rect(cornerRadius: 28))
    }

    private var insights: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Label("Ayer", systemImage: "chart.bar.fill").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                Text("−430 kcal").font(.title2.weight(.semibold).monospacedDigit())
                Text("en déficit").font(.footnote).foregroundStyle(p.good)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(.ultraThinMaterial, in: .rect(cornerRadius: 24))

            VStack(alignment: .leading, spacing: 6) {
                Label("Peso", systemImage: "scalemass.fill").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                Text("82.4 kg").font(.title2.weight(.semibold).monospacedDigit())
                Text("−0.6 kg/sem").font(.footnote).foregroundStyle(p.good)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(.ultraThinMaterial, in: .rect(cornerRadius: 24))
        }
    }
}

struct PillarBar: View {
    var icon: String
    var title: String
    var detail: String
    var fraction: Double
    var color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(title, systemImage: icon).font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Spacer()
                Text(detail).font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(.primary.opacity(0.08))
                    Capsule().fill(color.gradient).frame(width: max(fraction > 0 ? 10 : 0, g.size.width * fraction))
                }
            }
            .frame(height: 10)
        }
    }
}
