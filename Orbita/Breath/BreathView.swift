import OrbitaCore
import OrbitaDesign
import SwiftUI

/// "Respira con la luna" (#19, #98, brief I.4, I.8 y II.4, D-071 y D-083):
/// pantalla completa para dejar pasar un antojo. La luna crece al inhalar
/// (4 s), queda llena al sostener (4 s) y mengua al exhalar (6 s), y el mar
/// sube y baja con ella. Cada respiración enciende una estrella, y el mar se
/// calma conforme pasan los 10 minutos, lo que suele durar un antojo.
///
/// Los datos se dibujan en lugar de escribirse: solo quedan la fase y un
/// renglón que cambia según el momento. No tiene scroll con ningún tamaño de
/// letra; `BreathScene` reparte el alto.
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
    /// Cuándo tocaste "Tomar agua": el renglón lo comenta un momento.
    @State private var tookWaterAt: Date?
    @State private var confirmsBreak = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var typeSize
    @AppStorage(HapticsPreference.key) private var hapticsEnabled = HapticsPreference.defaultValue

    /// Solo Debug: abre la pantalla al iniciar (ver `onAppear`).
    static let demoKey = "ORBITA_BREATH"

    /// Lo que suele durar un antojo (brief I.8).
    static let duration: TimeInterval = 10 * 60

    var body: some View {
        GeometryReader { geo in
            let scene = BreathScene(
                size: CGSize(
                    width: geo.size.width,
                    height: geo.size.height + geo.safeAreaInsets.top + geo.safeAreaInsets.bottom
                ),
                safeTop: geo.safeAreaInsets.top,
                safeBottom: geo.safeAreaInsets.bottom,
                largeText: typeSize.isAccessibilitySize
            )
            timeline(scene: scene, safeTop: geo.safeAreaInsets.top)
        }
        .onAppear {
            startedAt = .now
            #if DEBUG
            // `ORBITA_BREATH=<segundos>` abre Respira ya avanzada, para revisar
            // cada fase en el simulador.
            if let seconds = ProcessInfo.processInfo.environment[Self.demoKey].flatMap(Double.init) {
                startedAt = .now.addingTimeInterval(-seconds)
            }
            // El botón de Pruebas que la abre cerca del minuto 10 (#98).
            if let seconds = ScenarioCenter.shared.takeBreathStart() {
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

    private func timeline(scene: BreathScene, safeTop: CGFloat) -> some View {
        // Cada cuadro mientras la luna se mueve; con Reduce Motion basta con
        // revisar el texto de la fase cuatro veces por segundo.
        TimelineView(.animation(minimumInterval: reduceMotion ? BreathMetrics.reducedInterval : nil, paused: false)) { context in
            let now = context.date
            let moment = BreathMoment(elapsed: now.timeIntervalSince(startedAt), duration: Self.duration)
            let elapsed = moment.elapsed
            let isDone = moment.isDone
            let state = model.timeline.map { TodayState.make(timeline: $0, now: now) }
            content(moment, scene: scene, safeTop: safeTop, state: state, now: now)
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
    }

    private func startCycle(_ cycle: Int) {
        guard cycle != lastCycle else { return }
        lastCycle = cycle
        if usesPlayer, hapticsEnabled, scenePhase == .active { player.playCycle() }
    }

    // MARK: - Pantalla

    private func content(_ moment: BreathMoment, scene: BreathScene, safeTop: CGFloat, state: TodayState?, now: Date) -> some View {
        let sky = SkyPhase.fasting(progress: state?.dial?.fastProgress ?? 0)
        // Con Reduce Motion el mar queda alto y quieto; solo se va calmando.
        let fullness = reduceMotion ? 1 : moment.fullness
        let time = reduceMotion ? 0 : moment.sinceStart
        return ZStack(alignment: .top) {
            Group {
                SkyView(phase: sky)
                BreathStarsView(
                    scene: scene,
                    lit: moment.cycles,
                    sinceLast: reduceMotion ? .infinity : moment.sinceLastCycle,
                    time: time
                )
                MoonSphere(angle: reduceMotion ? MoonSphere.full : moment.moonAngle)
                    .frame(width: BreathScene.moonDiameter)
                    .position(scene.moonCenter)
                BreathSeaView(scene: scene, fullness: fullness, progress: moment.progress, time: time)
            }
            .ignoresSafeArea()
            VStack(spacing: OrbitaSpace.m) {
                message(moment, now: now)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                controls(state: state)
            }
            .padding(.top, scene.textTop - safeTop)
            .padding(.horizontal, OrbitaSpace.marginWide)
            .padding(.bottom, OrbitaSpace.m)
        }
        .skyPhase(sky)
    }

    /// La fase y un solo renglón. Se encogen antes de salirse de su espacio.
    private func message(_ moment: BreathMoment, now: Date) -> some View {
        VStack(spacing: OrbitaSpace.xs) {
            Text(phaseText(moment))
                .orbitaText(.phase)
                .onSkyPrimary()
                // VoiceOver lo lee al pasar, sin anunciar cada cambio de fase.
                .accessibilityAddTraits(.updatesFrequently)
            let line = lineText(moment, now: now)
            Text(line)
                .orbitaText(.body)
                .onSkySecondary()
                .contentTransition(.opacity)
                .orbitaAnimation(.reveal, value: line)
        }
        .multilineTextAlignment(.center)
        .minimumScaleFactor(BreathMetrics.minimumTextScale)
        // El cielo dibujado no se lee: aquí van el nombre de la pantalla y lo
        // que dicen las estrellas.
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Respira con la luna"))
        .accessibilityValue(Text("\(moment.cycles) lunas completas"))
    }

    private func phaseText(_ moment: BreathMoment) -> LocalizedStringResource {
        if moment.isDone { return "Pasaron 10 minutos" }
        switch BreathCycle.phase(at: moment.elapsed).phase {
        case .inhale: return "Inhala"
        case .hold: return "Sostén"
        case .exhale: return "Exhala"
        }
    }

    /// Lo que importa en cada momento, siempre en el mismo lugar.
    private func lineText(_ moment: BreathMoment, now: Date) -> LocalizedStringResource {
        if let tookWaterAt, now.timeIntervalSince(tookWaterAt) < BreathMetrics.waterNote {
            return "Bien. Un vaso de agua ayuda a que el antojo pase."
        }
        if moment.isDone { return "El antojo suele haber menguado. ¿Cómo vas?" }
        if moment.cycles == 0 { return "Un antojo suele menguar en unos 10 minutos." }
        let minutes = Int(((Self.duration - moment.elapsed) / 60).rounded(.up))
        return "Faltan \(DialFormat.duration(minutes: minutes, width: .abbreviated))"
    }

    // MARK: - Botones

    /// Tres botones iguales en una fila. "Ya pasó" va al centro y en blanco.
    private func controls(state: TodayState?) -> some View {
        HStack(alignment: .top, spacing: 0) {
            BreathControl(icon: tookWaterAt == nil ? "drop" : "drop.fill", title: Text("Tomar agua")) {
                tookWaterAt = .now
            }
            .orbitaHaptic(.logged, trigger: tookWaterAt)
            BreathControl(icon: "checkmark", title: Text("Ya pasó"), isMain: true, action: onClose)
            if Self.fastKey(state) != nil { breakControl(state: state) }
        }
        // Primero los botones con su nombre completo; el texto se ajusta a lo que quede.
        .fixedSize(horizontal: false, vertical: true)
        .disabled(model.isWorking)
    }

    private func breakControl(state: TodayState?) -> some View {
        BreathControl(icon: "fork.knife", title: Text("Romper ayuno")) {
            confirmsBreak = true
        }
        // En el botón: así la burbuja sale junto a él y no al centro.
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
            // Sin `role: .cancel`: en la burbuja el sistema esconde el
            // botón de cancelar, y aquí queremos que se vea.
            Button {
                confirmsBreak = false
            } label: {
                Text("Seguir respirando")
            }
        } message: {
            Text("Está bien. Lo que ayunaste cuenta y nada resta puntos.")
        }
    }

    // MARK: - Reglas

    /// El ayuno que "Romper el ayuno ahora" terminaría: solo si estás ayunando.
    static func fastKey(_ state: TodayState?) -> String? {
        guard let state else { return nil }
        switch state.status {
        case .fasting, .extraHours: return state.occurrence?.slotKey
        default: return nil
        }
    }
}

/// Lo que se ve en un instante de la respiración: sale solo del tiempo que ha
/// pasado, así la luna, el mar y las estrellas no se desfasan.
struct BreathMoment {
    /// Desde que se abrió la pantalla, sin tope: mueve las olas.
    let sinceStart: TimeInterval
    /// Con tope en `duration`.
    let elapsed: TimeInterval
    let duration: TimeInterval

    init(elapsed: TimeInterval, duration: TimeInterval) {
        sinceStart = max(0, elapsed)
        self.elapsed = min(sinceStart, duration)
        self.duration = duration
    }

    var isDone: Bool { sinceStart >= duration }
    var progress: Double { elapsed / duration }
    var cycles: Int { BreathCycle.completedCycles(at: elapsed) }
    var sinceLastCycle: TimeInterval { sinceStart - Double(cycles) * BreathCycle.cycleDuration }

    /// Los 10 minutos caen a media exhalación. En lugar de saltar a luna
    /// llena, la luna termina su vuelta con una última inhalación.
    private var settling: Double {
        BreathTide.eased((sinceStart - duration) / BreathCycle.Phase.inhale.duration)
    }

    var moonAngle: Double {
        let angle = MoonSphere.angle(for: BreathCycle.phase(at: elapsed))
        return isDone ? angle + (MoonSphere.full + 2 * .pi - angle) * settling : angle
    }

    var fullness: Double {
        let fullness = BreathTide.fullness(for: BreathCycle.phase(at: elapsed))
        return isDone ? fullness + (1 - fullness) * settling : fullness
    }
}

/// Botón redondo de vidrio con su nombre debajo.
///
/// El nombre crece hasta el máximo sin accesibilidad, porque comparte la fila
/// con otros dos; de ahí en adelante, al dejarlo presionado sale en grande,
/// como en las barras de pestañas del sistema.
private struct BreathControl: View {
    let icon: String
    let title: Text
    var isMain = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: OrbitaSpace.s) {
                symbol
                title
                    .orbitaText(.footnote)
                    .onSkyPrimary()
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.orbitaPress)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityShowsLargeContentViewer {
            Label { title } icon: { Image(systemName: icon) }
        }
    }

    @ViewBuilder
    private var symbol: some View {
        let image = Image(systemName: icon)
            .font(.title2.weight(.semibold))
            .frame(width: BreathMetrics.control, height: BreathMetrics.control)
        if isMain {
            image
                .foregroundStyle(.orbita(.glassTint))
                .background(.white, in: Circle())
        } else {
            image
                .foregroundStyle(.white)
                .contentTransition(.symbolEffect(.replace))
                .glassControl(onSky: true, in: Circle())
        }
    }
}

enum BreathMetrics {
    /// Diámetro de los botones.
    static let control: CGFloat = 64
    /// Cuánto se puede encoger el texto con la letra más grande.
    static let minimumTextScale: CGFloat = 0.5
    /// Segundos que se queda el comentario del agua.
    static let waterNote: TimeInterval = 8
    /// Con Reduce Motion, cada cuánto se revisa la fase.
    static let reducedInterval: TimeInterval = 0.25
}
