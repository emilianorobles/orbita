import SwiftUI

/// Catálogo de movimiento y háptica para probar cada token en el iPhone
/// (PLAN §9.4): con animaciones lentas, con Reduce Motion y con la háptica
/// apagada. Herramienta de desarrollo: textos con `verbatim`, sin traducir.
public struct MotionCatalog: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(HapticsPreference.key) private var hapticsEnabled = HapticsPreference.defaultValue

    // Estado de cada muestra.
    @State private var tapCount = 0
    @State private var revealShown = false
    @State private var staggerShown = false
    @State private var number = 1_780.0
    @State private var isWindow = false
    @State private var presetHours = 16
    @State private var starShown = false
    @State private var levelUps = 0
    @State private var celebrating = false
    @State private var celebrationXP = 0.0
    @State private var breathPhase: BreathCycle.Phase?
    @State private var breathTask: Task<Void, Never>?
    @State private var hapticTriggers: [HapticToken: Int] = [:]

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: OrbitaSpace.cardGap) {
                status
                card("tap") { tap }
                card("reveal y stagger") { reveal }
                card("numeric") { numeric }
                card("phase") { phase }
                card("dialPreset") { dialPreset }
                card("starBirth") { starBirth }
                card("levelUp") { levelUp }
                card("celebrate") { celebrate }
                card("breath") { breath }
                card("Háptica") { haptics }
            }
            .padding(OrbitaSpace.margin)
        }
        .background(.orbita(.background))
        .onDisappear { breathTask?.cancel() }
    }

    // MARK: Estado de accesibilidad

    private var status: some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.s) {
            Text(verbatim: "Movimiento y háptica").orbitaText(.title)
            Text(verbatim: "Reduce Motion: \(reduceMotion ? "activado" : "desactivado")").orbitaText(.footnote)
            Toggle(isOn: $hapticsEnabled) {
                Text(verbatim: "Háptica (interruptor global)").orbitaText(.bodyEmphasized)
            }
            .tint(.orbita(.fast))
        }
        .foregroundStyle(.orbita(.ink))
    }

    // MARK: Muestras

    private var tap: some View {
        Button {
            tapCount += 1
        } label: {
            Text(verbatim: "Presióname (\(tapCount))")
                .orbitaText(.bodyEmphasized)
                .foregroundStyle(.orbita(.onFast))
                .padding(.horizontal, OrbitaSpace.l)
                .frame(minHeight: OrbitaSpace.minControl)
                .padding(.vertical, OrbitaSpace.s)
                .background(.orbitaGradient(.fast), in: RoundedRectangle(cornerRadius: OrbitaSpace.controlRadius, style: .continuous))
        }
        .buttonStyle(.orbitaPress)
        .orbitaHaptic(.logged, trigger: tapCount)
    }

    private var reveal: some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.m) {
            actionButton(revealShown ? "Ocultar" : "Mostrar") {
                withOrbitaAnimation(.reveal, reduceMotion: reduceMotion) { revealShown.toggle() }
                staggerShown.toggle()
            }
            if revealShown {
                Text(verbatim: "Contenido que entra con reveal")
                    .orbitaText(.body)
                    .padding(OrbitaSpace.cardPadding)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .surfaceFlat()
                    .orbitaTransition(.reveal)
            }
            HStack(spacing: OrbitaSpace.s) {
                ForEach(0..<6, id: \.self) { index in
                    Circle()
                        .fill(.orbitaGradient(.fast))
                        .frame(width: OrbitaSpace.l, height: OrbitaSpace.l)
                        .opacity(staggerShown ? 1 : 0)
                        .scaleEffect(staggerShown || reduceMotion ? 1 : 0.4)
                        .orbitaAnimation(.reveal, value: staggerShown, index: index)
                }
            }
            .accessibilityHidden(true)
        }
    }

    private var numeric: some View {
        HStack {
            BigNumber(Text(number, format: .number.precision(.fractionLength(0))), unit: Text(verbatim: "kcal"), size: .medium)
                .orbitaNumeric(value: number)
            Spacer()
            actionButton("+250") { number += 250 }
        }
    }

    private var phase: some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.m) {
            SkyView(phase: isWindow ? .window : .fasting(progress: 1))
                .frame(height: 96)
                .clipShape(RoundedRectangle(cornerRadius: OrbitaSpace.m, style: .continuous))
                .overlay {
                    Text(verbatim: isWindow ? "Ventana" : "Ayunando").orbitaText(.bodyEmphasized).onSkyPrimary()
                }
                .orbitaAnimation(.phase, value: isWindow)
            actionButton("Cambiar de fase") { isWindow.toggle() }
        }
    }

    private var dialPreset: some View {
        HStack(spacing: OrbitaSpace.l) {
            ZStack {
                Circle()
                    .stroke(.orbita(.fast).opacity(ArcMetrics.pendingOpacity), lineWidth: ArcMetrics.compactThickness)
                Circle()
                    .trim(from: 0, to: Double(presetHours) / 24)
                    .stroke(.orbita(.fast), style: StrokeStyle(lineWidth: ArcMetrics.compactThickness, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 88, height: 88)
            .orbitaAnimation(.dialPreset, value: presetHours)
            VStack(alignment: .leading, spacing: OrbitaSpace.s) {
                ForEach([12, 16, 18, 20], id: \.self) { hours in
                    actionButton("\(hours) h") { presetHours = hours }
                }
            }
        }
        .orbitaHaptic(.dialStep, trigger: presetHours)
    }

    private var starBirth: some View {
        HStack {
            ZStack {
                if starShown {
                    StarMarker(size: 32)
                        .orbitaTransition(.starBirth)
                }
            }
            .frame(width: 56, height: 56)
            // Se recorta el fondo mismo y no el contenedor: al insertar la
            // estrella con transición, el recorte del contenedor se perdía un
            // instante y asomaba el cielo cuadrado.
            .background {
                SkyView(phase: .fasting(progress: 0)).clipShape(.circle)
            }
            Spacer()
            actionButton(starShown ? "Apagar" : "Encender estrella") {
                withOrbitaAnimation(.starBirth, reduceMotion: reduceMotion) { starShown.toggle() }
            }
        }
    }

    private var levelUp: some View {
        HStack {
            KeyframeAnimator(initialValue: 0.0, trigger: levelUps) { glow in
                Circle()
                    .stroke(.orbita(.starDeep), lineWidth: OrbitaSpace.xs)
                    .frame(width: 56, height: 56)
                    .glow(GlowSpec(radius: Glow.sun.radius, opacity: glow), color: .orbita(.starDeep))
                    .opacity(reduceMotion ? 1 : 0.4 + 0.6 * glow)
            } keyframes: { _ in
                if reduceMotion {
                    MoveKeyframe(0.0)
                } else {
                    // Sube rápido al brillo máximo y se apaga con suavidad (0.8 s).
                    CubicKeyframe(1.0, duration: MotionMetrics.levelUpGlowDuration * MotionMetrics.levelUpGlowPeak)
                    SpringKeyframe(0.0, duration: MotionMetrics.levelUpGlowDuration * (1 - MotionMetrics.levelUpGlowPeak))
                }
            }
            .accessibilityHidden(true)
            Text(verbatim: "Nivel \(7 + levelUps)")
                .orbitaText(.title)
                .orbitaNumeric(value: Double(levelUps))
            Spacer()
            actionButton("Subir") { levelUps += 1 }
        }
        .orbitaHaptic(.levelUp, trigger: levelUps)
    }

    private var celebrate: some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.m) {
            ZStack(alignment: .bottom) {
                SkyView(phase: celebrating ? .window : .fasting(progress: 1))
                SunMarker(diameter: OrbitaSpace.xl)
                    .offset(y: celebrating ? -60 : OrbitaSpace.xl)
            }
            .frame(height: 120)
            .clipShape(RoundedRectangle(cornerRadius: OrbitaSpace.m, style: .continuous))
            HStack {
                BigNumber(Text(celebrationXP, format: .number.precision(.fractionLength(0))), unit: Text(verbatim: "XP"), size: .small)
                    .orbitaNumeric(value: celebrationXP)
                Spacer()
                actionButton(celebrating ? "Seguir" : "Completar ayuno") {
                    if celebrating {
                        withOrbitaAnimation(.reveal, reduceMotion: reduceMotion) { celebrating = false }
                        celebrationXP = 0
                    } else {
                        withOrbitaAnimation(.celebrate, reduceMotion: reduceMotion) { celebrating = true }
                        Task {
                            // El XP rueda desde 0 a los 0.9 s (sin espera con Reduce Motion).
                            if !reduceMotion { try? await Task.sleep(for: .seconds(MotionMetrics.celebrateXPDelay)) }
                            celebrationXP = 120
                        }
                    }
                }
            }
        }
        .orbitaHaptic(trigger: celebrating) { _, new in new ? .goalReached : nil }
    }

    private var breath: some View {
        HStack(spacing: OrbitaSpace.l) {
            Circle()
                .fill(.orbitaGradient(.starLight))
                .frame(width: 56, height: 56)
                .scaleEffect(moonScale)
                .glow(Glow.star(brightness: breathPhase == .hold ? 1 : 0.3), color: .orbita(.starDeep))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: OrbitaSpace.xs) {
                Text(verbatim: breathLabel).orbitaText(.bodyEmphasized)
                Text(verbatim: "4 s · 4 s · 6 s").orbitaText(.footnote).foregroundStyle(.orbita(.inkSecondary))
            }
            Spacer()
            actionButton(breathTask == nil ? "Un ciclo" : "Detener") { toggleBreath() }
        }
        // Vibra al entrar a inhalar o a exhalar; no al sostener ni al terminar.
        .orbitaHaptic(trigger: breathPhase) { _, new in
            switch new {
            case .inhale?: .breathInhale
            case .exhale?: .breathExhale
            default: nil
            }
        }
    }

    private var haptics: some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.s) {
            ForEach(HapticToken.allCases, id: \.self) { token in
                let pattern = token.pattern(on: .current)
                HStack {
                    VStack(alignment: .leading, spacing: OrbitaSpace.xxs) {
                        Text(verbatim: token.rawValue).orbitaText(.bodyEmphasized)
                        Text(verbatim: pattern?.rawValue ?? "sin vibración (aviso del sistema)")
                            .orbitaText(.footnote)
                            .foregroundStyle(.orbita(.inkSecondary))
                    }
                    Spacer()
                    actionButton("Probar") { hapticTriggers[token, default: 0] += 1 }
                        .disabled(pattern == nil)
                }
                .orbitaHaptic(token, trigger: hapticTriggers[token, default: 0])
            }
        }
    }

    // MARK: Respiración

    private var moonScale: Double {
        if reduceMotion { return 1 }
        switch breathPhase {
        case .inhale?, .hold?: return 1
        case .exhale?, nil: return 0.55
        }
    }

    private var breathLabel: String {
        switch breathPhase {
        case .inhale?: "Inhala"
        case .hold?: "Sostén"
        case .exhale?: "Exhala"
        case nil: "En reposo"
        }
    }

    private func toggleBreath() {
        if let task = breathTask {
            task.cancel()
            breathTask = nil
            breathPhase = nil
            return
        }
        breathTask = Task {
            for phase in BreathCycle.Phase.allCases {
                withAnimation(phase.curve(reduceMotion: reduceMotion).animation) { breathPhase = phase }
                try? await Task.sleep(for: .seconds(phase.duration))
                if Task.isCancelled { return }
            }
            breathPhase = nil
            breathTask = nil
        }
    }

    // MARK: Piezas

    private func card(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.m) {
            Text(verbatim: title)
                .orbitaText(.eyebrow)
                .foregroundStyle(.orbita(.inkSecondary))
                .accessibilityAddTraits(.isHeader)
            content()
        }
        .foregroundStyle(.orbita(.ink))
        .padding(OrbitaSpace.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .surfaceFlat()
    }

    private func actionButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(verbatim: title)
                .orbitaText(.bodyEmphasized)
                .foregroundStyle(.orbita(.fast))
                .padding(.horizontal, OrbitaSpace.cardPadding)
                .frame(minHeight: OrbitaSpace.minControl)
                .padding(.vertical, OrbitaSpace.s)
                .background(.orbita(.surfaceRaised), in: RoundedRectangle(cornerRadius: OrbitaSpace.controlRadius, style: .continuous))
        }
        .buttonStyle(.orbitaPress)
    }
}

/// Pestañas de los catálogos de diseño para la app en Debug.
public struct DesignCatalogs: View {
    public init() {}

    public var body: some View {
        TabView {
            Tab {
                TokenCatalog()
            } label: {
                Label { Text(verbatim: "Tokens") } icon: { Image(systemName: "paintpalette") }
            }
            Tab {
                MotionCatalog()
            } label: {
                Label { Text(verbatim: "Movimiento") } icon: { Image(systemName: "waveform.path") }
            }
        }
    }
}

#Preview("Movimiento") {
    MotionCatalog()
}
