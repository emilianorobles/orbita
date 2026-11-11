import SwiftUI

// Dirección C · Arcade
// Juguetona y enérgica: tipografía redondeada pesada, colores vivos por pilar,
// botones "con cuerpo" (borde inferior), XP y racha siempre a la vista,
// mosaicos que se llenan como líquido.

extension DialSkin {
    static func arcade(_ p: Palette) -> DialSkin {
        DialSkin(
            trackWidth: 34, track: p.surfaceRaised,
            fastColors: [p.fast, p.fastGlow], window: nil,
            knob: .chunky, knobFill: p.surface, knobGlyph: p.fast,
            ticks: p.inkSecondary.opacity(0.6), minorTicks: false,
            labels: .quarters, labelColor: p.inkSecondary,
            labelFont: .system(size: 13, weight: .heavy, design: .rounded),
            glow: false, nowColor: p.ink
        )
    }
}

/// Tarjeta con "cuerpo": un borde inferior más oscuro da sensación de botón físico.
struct ChunkyCard<Content: View>: View {
    var fill: Color
    var edge: Color
    var radius: CGFloat = 24
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: radius).fill(edge).offset(y: 4)
                    RoundedRectangle(cornerRadius: radius).fill(fill)
                }
            )
            .padding(.bottom, 4)
    }
}

struct TodayArcade: View {
    private let p = Palette.arcade
    @State private var start = Sample.fastStart
    @State private var duration = Sample.fastDuration

    var body: some View {
        ZStack {
            p.background.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 18) {
                    header
                    xpBar
                    hero
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                        FillTile(icon: "drop.fill", title: "Agua", value: "1.4 L", detail: "de 2.5 L", fraction: Sample.waterLiters / Sample.waterGoal, color: p.water, p: p)
                        FillTile(icon: "figure.run", title: "Movimiento", value: "22 min", detail: "de 30 min", fraction: Double(Sample.moveMinutes) / Double(Sample.moveGoal), color: p.move, p: p)
                        FillTile(icon: "fork.knife", title: "Comida", value: "En ayuno", detail: "rango 1,800 a 2,200", fraction: 0, color: p.food, p: p)
                        FillTile(icon: "flame.fill", title: "Ayer", value: "−430", detail: "kcal en déficit", fraction: 1, color: p.good, p: p)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 24)
            }
        }
    }

    private var header: some View {
        HStack {
            Text("Hoy").font(.system(size: 40, weight: .black, design: .rounded)).foregroundStyle(p.ink)
            Spacer()
            HStack(spacing: 10) {
                Chip(icon: "flame.fill", text: "\(Sample.streak)", color: p.move, p: p)
                Chip(icon: "star.fill", text: "Nv \(Sample.level)", color: p.window, p: p)
            }
        }
        .padding(.top, 8)
    }

    private var xpBar: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("2,340 XP").font(.system(.subheadline, design: .rounded).weight(.heavy)).foregroundStyle(p.ink)
                Spacer()
                Text("660 para nivel 8").font(.system(.caption, design: .rounded).weight(.bold)).foregroundStyle(p.inkSecondary)
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(p.surfaceRaised)
                    Capsule().fill(p.window.gradient).frame(width: g.size.width * Double(Sample.xp) / Double(Sample.xpNext))
                    Capsule().fill(.white.opacity(0.35)).frame(width: g.size.width * Double(Sample.xp) / Double(Sample.xpNext) - 16, height: 4)
                        .offset(x: 8, y: -3)
                }
            }
            .frame(height: 16)
        }
    }

    private var hero: some View {
        ChunkyCard(fill: p.surface, edge: p.hairline) {
            VStack(spacing: 6) {
                DayDial(start: $start, duration: $duration, skin: .arcade(p), editable: false,
                        progress: Sample.fastFraction, now: Sample.now) {
                    VStack(spacing: 2) {
                        Text("13:41").font(.system(size: 52, weight: .black, design: .rounded).monospacedDigit()).foregroundStyle(p.ink)
                        Text("de 16 h").font(.system(.headline, design: .rounded).weight(.heavy)).foregroundStyle(p.fast)
                        Text("¡85%! ya casi").font(.system(.subheadline, design: .rounded).weight(.bold)).foregroundStyle(p.inkSecondary)
                    }
                }
                .padding(.horizontal, 28)
                .padding(.top, 18)
                HStack(spacing: 10) {
                    Image(systemName: "sparkles").foregroundStyle(p.window)
                    Text("+100 XP al llegar a 16 h").font(.system(.subheadline, design: .rounded).weight(.heavy)).foregroundStyle(p.ink)
                }
                .padding(.bottom, 16)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

struct Chip: View {
    var icon: String
    var text: String
    var color: Color
    var p: Palette
    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: icon).foregroundStyle(color)
            Text(text).font(.system(.headline, design: .rounded).weight(.heavy)).foregroundStyle(p.ink)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(
            ZStack {
                Capsule().fill(p.hairline).offset(y: 3)
                Capsule().fill(p.surface)
            }
        )
    }
}

/// Mosaico que se llena desde abajo, con una ola suave en la superficie.
struct FillTile: View {
    var icon: String
    var title: String
    var value: String
    var detail: String
    var fraction: Double
    var color: Color
    var p: Palette

    var body: some View {
        ChunkyCard(fill: p.surface, edge: p.hairline, radius: 22) {
            ZStack(alignment: .bottom) {
                GeometryReader { g in
                    VStack {
                        Spacer(minLength: 0)
                        Rectangle().fill(color.opacity(0.22)).frame(height: g.size.height * min(fraction, 1))
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Image(systemName: icon).font(.headline).foregroundStyle(color)
                        Text(title).font(.system(.subheadline, design: .rounded).weight(.heavy)).foregroundStyle(p.inkSecondary)
                        Spacer()
                    }
                    Spacer(minLength: 8)
                    Text(value).font(.system(size: 26, weight: .black, design: .rounded).monospacedDigit()).foregroundStyle(p.ink)
                        .minimumScaleFactor(0.7).lineLimit(1)
                    Text(detail).font(.system(.caption, design: .rounded).weight(.bold)).foregroundStyle(p.inkSecondary)
                }
                .padding(14)
            }
            .frame(height: 132)
            .clipShape(.rect(cornerRadius: 22))
        }
    }
}
