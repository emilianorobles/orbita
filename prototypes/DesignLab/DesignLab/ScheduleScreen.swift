import SwiftUI

/// Editor de horario con el dial de 24 h, con la piel de cada dirección.
struct ScheduleScreen: View {
    var direction: Direction
    @State private var start = Sample.fastStart
    @State private var duration = Sample.fastDuration
    @State private var days: Set<Int> = [0, 1, 2, 3, 4]

    private var p: Palette { direction.palette }

    private var skin: DialSkin {
        switch direction {
        case .orbit: .orbit(p)
        case .a: .chrono(p)
        case .b: .solar(p)
        case .c: .arcade(p)
        }
    }

    var body: some View {
        ZStack {
            background
            ScrollView {
                VStack(spacing: 22) {
                    titleBlock
                    DayDial(start: $start, duration: $duration, skin: skin) {
                        centerReadout
                    }
                    .padding(.horizontal, direction == .c ? 12 : 4)
                    presets
                    dayPicker
                    saveButton
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
        }
    }

    @ViewBuilder private var background: some View {
        switch direction {
        case .orbit: OrbitSky(phase: .fasting(progress: 0.15))
        case .b: SkyBackground(dawn: 0.25)
        default: p.background.ignoresSafeArea()
        }
    }

    private var onSky: Bool { direction == .b || direction == .orbit }
    private var ink: Color { onSky ? .white : p.ink }
    private var ink2: Color { onSky ? .white.opacity(0.75) : p.inkSecondary }

    private var isPrecise: Bool { direction == .a || direction == .orbit }

    private var titleFont: Font {
        switch direction {
        case .a, .orbit: .title.weight(.semibold)
        case .b: .largeTitle.bold()
        case .c: .system(size: 34, weight: .black, design: .rounded)
        }
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(isPrecise ? "ENTRE SEMANA" : "Entre semana")
                .font(isPrecise ? .caption.weight(.semibold) : .subheadline.weight(.semibold))
                .tracking(isPrecise ? 1.5 : 0)
                .foregroundStyle(ink2)
            Text("Tu horario").font(titleFont).foregroundStyle(ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }

    private var centerReadout: some View {
        let numberFont: Font = switch direction {
        case .a, .orbit: .system(size: 46, weight: .semibold).monospacedDigit()
        case .b: .system(size: 44, weight: .semibold, design: .rounded).monospacedDigit()
        case .c: .system(size: 46, weight: .black, design: .rounded).monospacedDigit()
        }
        return VStack(spacing: 6) {
            Text(Fmt.duration(duration)).font(numberFont).foregroundStyle(ink)
                .contentTransition(.numericText())
                .animation(.snappy, value: duration)
            Text("de ayuno").font(.subheadline).foregroundStyle(ink2)
            HStack(spacing: 6) {
                Image(systemName: "moon.fill")
                Text(Fmt.clock(start)).monospacedDigit()
                Image(systemName: "arrow.right").font(.caption2)
                Image(systemName: "sun.max.fill")
                Text(Fmt.clock(start + duration)).monospacedDigit()
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(ink2)
            .padding(.top, 4)
            Text("ventana \(Fmt.duration(1440 - duration))")
                .font(.caption).foregroundStyle(ink2)
        }
    }

    private var presets: some View {
        HStack(spacing: 8) {
            ForEach([14, 16, 18, 20], id: \.self) { h in
                let selected = duration == h * 60
                Button {
                    withAnimation(.snappy) { duration = h * 60 }
                } label: {
                    Text("\(h):\(24 - h)")
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(PresetStyle(direction: direction, selected: selected))
            }
        }
    }

    private var dayPicker: some View {
        let names = ["L", "M", "M", "J", "V", "S", "D"]
        return HStack(spacing: 8) {
            ForEach(0..<7, id: \.self) { i in
                let on = days.contains(i)
                Button {
                    if on { days.remove(i) } else { days.insert(i) }
                } label: {
                    Text(names[i]).font(.subheadline.weight(.bold))
                        .frame(maxWidth: .infinity, minHeight: 40)
                }
                .buttonStyle(PresetStyle(direction: direction, selected: on))
            }
        }
    }

    @ViewBuilder private var saveButton: some View {
        switch direction {
        case .c:
            Button {} label: {
                Text("GUARDAR").font(.system(.headline, design: .rounded).weight(.black))
                    .frame(maxWidth: .infinity).padding(.vertical, 16)
                    .foregroundStyle(.white)
                    .background(
                        ZStack {
                            RoundedRectangle(cornerRadius: 18).fill(Color(light: 0x4B32D6, dark: 0x5A43E0)).offset(y: 5)
                            RoundedRectangle(cornerRadius: 18).fill(p.fast)
                        }
                    )
            }
            .padding(.bottom, 5)
        default:
            Button {} label: {
                Text("Guardar horario").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .buttonStyle(.glassProminent)
            .tint(direction == .a ? p.fast : Color(light: 0xD9781A, dark: 0xD9781A))
        }
    }
}

struct PresetStyle: ButtonStyle {
    var direction: Direction
    var selected: Bool

    func makeBody(configuration: Configuration) -> some View {
        let p = direction.palette
        let pressed = configuration.isPressed
        switch direction {
        case .a:
            configuration.label
                .foregroundStyle(selected ? p.background : p.ink)
                .background(selected ? p.ink : p.surface, in: .rect(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.hairline, lineWidth: selected ? 0 : 1))
                .scaleEffect(pressed ? 0.96 : 1)
        case .orbit:
            if selected {
                configuration.label
                    .foregroundStyle(Color(red: 0.10, green: 0.11, blue: 0.30))
                    .background(.white, in: .capsule)
                    .scaleEffect(pressed ? 0.96 : 1)
            } else {
                configuration.label
                    .foregroundStyle(.white)
                    .glassEffect(.regular.interactive(), in: .capsule)
            }
        case .b:
            configuration.label
                .foregroundStyle(selected ? Color(red: 0.12, green: 0.12, blue: 0.35) : .white)
                .background(selected ? AnyShapeStyle(.white) : AnyShapeStyle(.ultraThinMaterial), in: .capsule)
                .scaleEffect(pressed ? 0.96 : 1)
        case .c:
            configuration.label
                .font(.system(.subheadline, design: .rounded).weight(.heavy))
                .foregroundStyle(selected ? .white : p.ink)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 14).fill(selected ? Color(light: 0x4B32D6, dark: 0x5A43E0) : p.hairline).offset(y: pressed ? 1 : 3)
                        RoundedRectangle(cornerRadius: 14).fill(selected ? p.fast : p.surface).offset(y: pressed ? 2 : 0)
                    }
                )
                .padding(.bottom, 3)
        }
    }
}
