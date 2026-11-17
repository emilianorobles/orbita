import OrbitaCore
import OrbitaDesign
import SwiftUI

/// "Respira con la luna" (#19, brief I.4, I.8 y II.4, D-071): pantalla
/// completa para dejar pasar un antojo. La luna crece al inhalar (4 s), queda
/// llena al sostener (4 s) y mengua al exhalar (6 s); cada ciclo enciende una
/// estrella. El temporizador cuenta 10 minutos, lo que suele durar un antojo.
///
/// La vibración la toca `BreathHapticPlayer` con Core Haptics. Si el iPhone
/// no puede, quedan los toques de `breathInhale` y `breathExhale`.
struct BreathView: View {
    let model: TodayModel
    let onClose: () -> Void

    @State private var startedAt = Date.now
    @State private var player = BreathHapticPlayer()
    @State private var usesPlayer = false
    @State private var lastCycle = -1
    @State private var tookWater = false
    @State private var confirmsBreak = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(HapticsPreference.key) private var hapticsEnabled = HapticsPreference.defaultValue

    /// Solo Debug: abre la pantalla al iniciar (ver `onAppear`).
    static let demoKey = "ORBITA_BREATH"

    /// Lo que suele durar un antojo (brief I.8).
    static let duration: TimeInterval = 10 * 60

    var body: some View {
        // Cada cuadro mientras la luna se mueve; con Reduce Motion basta con
        // revisar el texto de la fase cuatro veces por segundo.
        TimelineView(.animation(minimumInterval: reduceMotion ? BreathMetrics.reducedInterval : nil, paused: false)) { context in
            let now = context.date
            let elapsed = min(now.timeIntervalSince(startedAt), Self.duration)
            let isDone = elapsed >= Self.duration
            let state = model.timeline.map { TodayState.make(timeline: $0, now: now) }
            content(elapsed: elapsed, isDone: isDone, state: state, now: now)
                .onChange(of: isDone ? -1 : BreathCycle.completedCycles(at: elapsed)) { _, cycle in
                    guard cycle >= 0 else {
                        player.stop()
                        return
                    }
                    startCycle(cycle)
                }
                // Respaldo sin Core Haptics: un toque al entrar a inhalar y a exhalar.
                .orbitaHaptic(trigger: isDone || usesPlayer ? nil : BreathCycle.phase(at: elapsed).phase) { _, new in
                    switch new {
                    case .inhale?: .breathInhale
                    case .exhale?: .breathExhale
                    default: nil
                    }
                }
        }
        .onAppear {
            startedAt = .now
            #if DEBUG
            // `ORBITA_BREATH=<segundos>` abre Respira ya avanzada, para revisar
            // cada fase en el simulador.
            if let seconds = ProcessInfo.processInfo.environment[Self.demoKey].flatMap(Double.init) {
                startedAt = .now.addingTimeInterval(-seconds)
            }
            #endif
            if hapticsEnabled { player.prepare() }
            usesPlayer = player.isAvailable
            startCycle(0)
        }
        .onDisappear { player.stop() }
        .onChange(of: scenePhase) { _, phase in
            // En segundo plano no vibra; al volver, sigue en el siguiente ciclo.
            if phase != .active { player.stop() }
        }
        .onChange(of: hapticsEnabled) { _, enabled in
            if !enabled { player.stop() }
        }
    }

    private func startCycle(_ cycle: Int) {
        guard cycle != lastCycle else { return }
        lastCycle = cycle
        if usesPlayer, hapticsEnabled, scenePhase == .active { player.playCycle() }
    }

    // MARK: - Pantalla

    @ViewBuilder
    private func content(elapsed: TimeInterval, isDone: Bool, state: TodayState?, now: Date) -> some View {
        let breath = BreathCycle.phase(at: elapsed)
        let cycles = BreathCycle.completedCycles(at: elapsed)
        ZStack {
            SkyView(phase: .fasting(progress: state?.dial?.fastProgress ?? 0))
                .ignoresSafeArea()
            ScrollView {
                VStack(spacing: OrbitaSpace.l) {
                    header
                    BreathMoon(fraction: isDone || reduceMotion ? 1 : Self.moonFraction(breath), waxing: breath.phase == .inhale)
                        .frame(maxWidth: BreathMetrics.moonWidth)
                        .padding(.vertical, OrbitaSpace.m)
                    phaseLabel(isDone ? nil : breath.phase)
                    stars(cycles)
                    timer(elapsed: elapsed, isDone: isDone)
                    if let state { FastLine(state: state, now: now) }
                }
                .padding(.horizontal, OrbitaSpace.marginWide)
                .padding(.bottom, OrbitaSpace.l)
            }
            .scrollBounceBehavior(.basedOnSize)
            .safeAreaBar(edge: .bottom) { actions(state: state, now: now) }
        }
        .confirmationDialog(Text("¿Romper el ayuno ahora?"), isPresented: $confirmsBreak, titleVisibility: .visible) {
            if let key = Self.fastKey(state) {
                Button {
                    Task {
                        await model.endFast(key)
                        onClose()
                    }
                } label: {
                    Text("Romper el ayuno")
                }
            }
            Button(role: .cancel) {} label: {
                Text("Seguir respirando")
            }
        } message: {
            Text("Está bien. Lo que ayunaste cuenta y nada resta puntos.")
        }
    }

    private var header: some View {
        VStack(spacing: OrbitaSpace.s) {
            Text("Momento difícil")
                .orbitaText(.eyebrow)
                .onSkySecondary()
            Text("Respira con la luna")
                .orbitaText(.title)
                .onSkyPrimary()
                .accessibilityAddTraits(.isHeader)
            Text("Un antojo tiene fases como la luna: crece, llega a su punto y mengua en unos 10 minutos. Llena la luna al inhalar y déjala menguar al exhalar.")
                .orbitaText(.body)
                .onSkySecondary()
        }
        .multilineTextAlignment(.center)
        .padding(.top, OrbitaSpace.l)
    }

    private func phaseLabel(_ phase: BreathCycle.Phase?) -> some View {
        Group {
            switch phase {
            case .inhale?: Text("Inhala")
            case .hold?: Text("Sostén")
            case .exhale?: Text("Exhala")
            case nil: Text("Pasaron 10 minutos")
            }
        }
        .font(.title2.weight(.semibold))
        .onSkyPrimary()
        // VoiceOver lo lee al pasar, sin anunciar cada cambio de fase.
        .accessibilityAddTraits(.updatesFrequently)
    }

    /// Una estrella por ciclo, hasta `BreathMetrics.starSlots`; el número va abajo.
    private func stars(_ cycles: Int) -> some View {
        VStack(spacing: OrbitaSpace.xs) {
            HStack(spacing: OrbitaSpace.s) {
                ForEach(0..<BreathMetrics.starSlots, id: \.self) { index in
                    StarMarker(size: BreathMetrics.star, brightness: index < cycles ? 1 : 0)
                        .opacity(index < cycles ? 1 : BreathMetrics.pendingStarOpacity)
                }
            }
            .accessibilityHidden(true)
            Text("\(cycles) lunas completas")
                .orbitaText(.footnote)
                .monospacedDigit()
                .onSkySecondary()
        }
        .accessibilityElement(children: .combine)
    }

    private func timer(elapsed: TimeInterval, isDone: Bool) -> some View {
        let remaining = Self.duration - elapsed
        return VStack(spacing: OrbitaSpace.s) {
            Text(verbatim: Self.clock(remaining))
                .orbitaText(.display)
                .orbitaNumeric(value: remaining.rounded(.up))
                .onSkyPrimary()
            MinuteBar(progress: elapsed / Self.duration, minutes: Int(Self.duration / 60))
                .frame(maxWidth: BreathMetrics.moonWidth)
            if isDone {
                Text("El antojo suele haber menguado. ¿Cómo vas?")
                    .orbitaText(.footnote)
                    .multilineTextAlignment(.center)
                    .onSkySecondary()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Tiempo"))
        .accessibilityValue(isDone ? Text("Pasaron 10 minutos") : Text("Faltan \(DialFormat.duration(minutes: Int((remaining / 60).rounded(.up))))"))
    }

    @ViewBuilder
    private func actions(state: TodayState?, now: Date) -> some View {
        VStack(spacing: OrbitaSpace.s) {
            if tookWater {
                Text("Bien. Un vaso de agua ayuda a que el antojo pase.")
                    .orbitaText(.footnote)
                    .multilineTextAlignment(.center)
                    .onSkySecondary()
                    .orbitaTransition(.reveal)
            }
            HStack(spacing: OrbitaSpace.m) {
                SkyActionButton(icon: "drop.fill", title: Text("Tomar agua")) {
                    withOrbitaAnimation(.reveal, reduceMotion: reduceMotion) { tookWater = true }
                }
                .orbitaHaptic(.logged, trigger: tookWater)
                SkyActionButton(icon: "checkmark", title: Text("Ya pasó"), action: onClose)
            }
            if Self.fastKey(state) != nil {
                Button {
                    confirmsBreak = true
                } label: {
                    Text("Romper el ayuno ahora")
                        .orbitaText(.bodyEmphasized)
                        .underline()
                        .foregroundStyle(.white)
                        .frame(minHeight: OrbitaSpace.minControl)
                }
                .buttonStyle(.plain)
                .shadowOnSky()
            }
        }
        .padding(.horizontal, OrbitaSpace.marginWide)
        .padding(.vertical, OrbitaSpace.m)
        .disabled(model.isWorking)
    }

    // MARK: - Reglas

    /// Cuánto de la luna está iluminado: sube al inhalar, llena al sostener,
    /// baja al exhalar. Con entrada y salida suaves.
    static func moonFraction(_ breath: (phase: BreathCycle.Phase, progress: Double)) -> Double {
        let t = breath.progress
        let eased = t * t * (3 - 2 * t)
        switch breath.phase {
        case .inhale: return eased
        case .hold: return 1
        case .exhale: return 1 - eased
        }
    }

    /// El ayuno que "Romper el ayuno ahora" terminaría: solo si estás ayunando.
    static func fastKey(_ state: TodayState?) -> String? {
        guard let state else { return nil }
        switch state.status {
        case .fasting, .extraHours: return state.occurrence?.slotKey
        default: return nil
        }
    }

    /// "7:39": minutos y segundos, hacia arriba (llega a 0:00 justo a los 10 min).
    static func clock(_ remaining: TimeInterval) -> String {
        let total = max(0, Int(remaining.rounded(.up)))
        let seconds = total % 60
        return "\(total / 60):" + (seconds < 10 ? "0\(seconds)" : "\(seconds)")
    }
}

/// "Llevas 13 h 41 min · faltan 2 h 19 min", del ayuno en curso.
private struct FastLine: View {
    let state: TodayState
    let now: Date

    var body: some View {
        if let occurrence = state.occurrence, BreathView.fastKey(state) != nil {
            let elapsed = DialFormat.duration(minutes: Int(now.timeIntervalSince(occurrence.start) / 60), width: .abbreviated)
            let goal = occurrence.start.addingTimeInterval(occurrence.plannedDuration)
            let left = Int(goal.timeIntervalSince(now) / 60)
            Group {
                if left > 0 {
                    Text("Llevas \(elapsed) · faltan \(DialFormat.duration(minutes: left, width: .abbreviated))")
                } else {
                    Text("Llevas \(elapsed) · ya pasaste tu meta")
                }
            }
            .orbitaText(.footnote)
            .monospacedDigit()
            .multilineTextAlignment(.center)
            .onSkySecondary()
        }
    }
}

/// Barra de los 10 minutos con una marca por minuto. Solo se ve.
private struct MinuteBar: View {
    let progress: Double
    let minutes: Int

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(DialMetrics.trackOpacity))
                Capsule()
                    .fill(.white)
                    .frame(width: max(BreathMetrics.bar, geo.size.width * min(1, progress)))
                HStack(spacing: 0) {
                    ForEach(1..<minutes, id: \.self) { _ in
                        Spacer(minLength: 0)
                        Rectangle()
                            .fill(.white.opacity(BreathMetrics.markOpacity))
                            .frame(width: OrbitaSpace.hairline)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .frame(height: BreathMetrics.bar)
        .accessibilityHidden(true)
    }
}

/// Botón de vidrio sobre el cielo con ícono y texto ("Tomar agua", "Ya pasó").
private struct SkyActionButton: View {
    let icon: String
    let title: Text
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label {
                title
            } icon: {
                Image(systemName: icon)
            }
            .orbitaText(.bodyEmphasized)
            .foregroundStyle(.white)
            .lineLimit(2)
            .multilineTextAlignment(.center)
            .padding(.horizontal, OrbitaSpace.m)
            .padding(.vertical, OrbitaSpace.s)
            .frame(maxWidth: .infinity, minHeight: OrbitaSpace.minControl)
        }
        .glassControl(onSky: true, in: RoundedRectangle(cornerRadius: OrbitaSpace.controlRadius, style: .continuous))
        .buttonStyle(.orbitaPress)
    }
}

enum BreathMetrics {
    /// Ancho máximo de la luna y de la barra.
    static let moonWidth: CGFloat = 260
    static let star: CGFloat = 18
    /// Estrellas que se dibujan; el total va en el texto.
    static let starSlots = 8
    static let pendingStarOpacity: Double = 0.35
    static let bar: CGFloat = 8
    static let markOpacity: Double = 0.3
    /// Con Reduce Motion, cada cuánto se revisa la fase.
    static let reducedInterval: TimeInterval = 0.25
}
