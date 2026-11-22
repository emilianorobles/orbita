import OrbitaCore
import OrbitaData
import OrbitaDesign
import SwiftUI
import UserNotifications

/// Primera vez que abres la app (brief I.8, D-004, D-067): bienvenida, tu
/// horario con el dial y el permiso de avisos. El horario es obligatorio; los
/// avisos no. El horario se guarda al final, con un solo comando.
struct OnboardingView: View {
    enum Step: Int, CaseIterable, Comparable {
        case welcome = 1, schedule, notifications

        static func < (a: Step, b: Step) -> Bool { a.rawValue < b.rawValue }
    }

    /// Se llama cuando el horario ya quedó guardado.
    let onFinish: () -> Void

    @State private var step: Step
    @State private var selection = ScheduleDialEditor.defaultSelection
    @State private var isSaving = false
    @State private var saveFailed = false
    /// En Debug, el error para verlo en el aviso.
    @State private var saveError: String?
    /// Un solo id para todo el onboarding: un doble toque crea un solo horario.
    @State private var commandID = UUID()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// El cielo de fondo: noche al empezar el ayuno.
    static let sky: SkyPhase = .fasting(progress: 0.15)
    /// El dial de la bienvenida mide esta parte del ancho.
    static let brandDialRatio: CGFloat = 0.72

    init(startStep: Step = .welcome, onFinish: @escaping () -> Void) {
        _step = State(initialValue: startStep)
        self.onFinish = onFinish
    }

    var body: some View {
        ZStack {
            SkyView(phase: Self.sky)
                .ignoresSafeArea()
            Group {
                switch step {
                case .welcome: welcome
                case .schedule: schedule
                case .notifications: notifications
                }
            }
            .id(step)
            .orbitaTransition(.reveal)
        }
    }

    // MARK: - Pasos

    private var welcome: some View {
        page(bottom: {
            PrimaryButton(Text("Empezar")) { go(to: .schedule) }
        }) {
            VStack(spacing: OrbitaSpace.l) {
                ScheduleDial(selection: .constant(ScheduleDialEditor.defaultSelection))
                    .containerRelativeFrame(.horizontal) { width, _ in width * Self.brandDialRatio }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                Text("Órbita")
                    .font(.largeTitle.weight(.semibold))
                    .onSkyPrimary()
                    .accessibilityAddTraits(.isHeader)
                Text("Tu día tiene una órbita. Vamos a darle forma.")
                    .orbitaText(.body)
                    .multilineTextAlignment(.center)
                    .onSkySecondary()
            }
            .frame(maxWidth: .infinity)
            .padding(.top, OrbitaSpace.xl)
        }
    }

    private var schedule: some View {
        page(bottom: {
            PrimaryButton(Text("Continuar")) { go(to: .notifications) }
        }) {
            VStack(alignment: .leading, spacing: OrbitaSpace.l) {
                header(
                    title: Text("¿Cuándo ayunas?"),
                    detail: Text("Arrastra la luna para elegir cuándo empiezas y el sol para cuándo terminas. Si arrastras el arco, se mueve completo.")
                )
                ScheduleDialEditor(selection: $selection)
                firstFast
                    .orbitaText(.footnote)
                    .onSkySecondary()
            }
        }
    }

    private var notifications: some View {
        page(bottom: {
            VStack(spacing: OrbitaSpace.s) {
                if saveFailed {
                    Notice(
                        Text("No se pudo guardar tu horario"),
                        detail: errorDetail
                    )
                }
                PrimaryButton(Text("Activar avisos")) { finish(askForNotifications: true) }
                SecondaryButtonOnSky(Text("Ahora no")) { finish(askForNotifications: false) }
            }
            .disabled(isSaving)
        }) {
            VStack(alignment: .leading, spacing: OrbitaSpace.l) {
                header(
                    title: Text("Te avisamos cuando cambie tu día"),
                    detail: Text("Un aviso cuando empieza tu ayuno y otro cuando abre tu ventana de comida. Los puedes cambiar en Ajustes.")
                )
                Image(systemName: "bell.badge")
                    .font(.system(size: OrbitaSpace.minControl * 2))
                    .symbolRenderingMode(.hierarchical)
                    .onSkyPrimary()
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, OrbitaSpace.xl)
                    .accessibilityHidden(true)
            }
        }
    }

    /// Cuándo es tu primer ayuno: hoy si su hora todavía no pasa, si no,
    /// mañana. El horario solo cuenta desde que lo guardas (D-067).
    private var firstFast: Text {
        let time = DialFormat.time(minute: selection.startMinute)
        let parts = Calendar.current.dateComponents([.hour, .minute], from: .now)
        let nowMinute = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        return nowMinute < selection.startMinute
            ? Text("Tu primer ayuno empieza hoy a las \(time). Aplica todos los días; después puedes poner horarios distintos por día en Horarios.")
            : Text("Tu primer ayuno empieza mañana a las \(time). Aplica todos los días; después puedes poner horarios distintos por día en Horarios.")
    }

    private var errorDetail: Text {
        #if DEBUG
        if let saveError { return Text(verbatim: saveError) }
        #endif
        return Text("Intenta de nuevo. Si sigue pasando, reinicia la app.")
    }

    // MARK: - Partes

    /// Contenido con scroll y los botones abajo, siempre a la vista. Con texto
    /// grande el contenido se desplaza y los botones no se tapan. `safeAreaBar`
    /// (iOS 26) [Docs Apple] hace que el contenido se desvanezca bajo las
    /// barras en vez de verse a través del vidrio de los botones.
    private func page(@ViewBuilder bottom: () -> some View, @ViewBuilder content: () -> some View) -> some View {
        ScrollView {
            content()
                .padding(.horizontal, OrbitaSpace.marginWide)
                .padding(.bottom, OrbitaSpace.l)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaBar(edge: .top) { topBar }
        .safeAreaBar(edge: .bottom) {
            bottom()
                .padding(.horizontal, OrbitaSpace.marginWide)
                .padding(.vertical, OrbitaSpace.m)
        }
    }

    /// "Atrás" y el número de paso. La bienvenida no lleva ninguno de los dos.
    @ViewBuilder
    private var topBar: some View {
        if let previous = Step(rawValue: step.rawValue - 1) {
            HStack(spacing: OrbitaSpace.m) {
                Button {
                    go(to: previous)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.body.weight(.semibold))
                        // Como el botón Atrás del sistema: no crece con el
                        // texto grande; al mantenerlo presionado se ve en
                        // grande (Large Content Viewer) [Docs Apple, iOS 15].
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                        .foregroundStyle(.white)
                        .frame(width: OrbitaSpace.minControl, height: OrbitaSpace.minControl)
                }
                .glassControl(onSky: true, in: Circle())
                .buttonStyle(.orbitaPress)
                .accessibilityLabel(Text("Atrás"))
                .accessibilityShowsLargeContentViewer()
                .disabled(isSaving)

                Text("Paso \(step.rawValue) de \(Step.allCases.count)")
                    .orbitaText(.eyebrow)
                    .onSkySecondary()
                Spacer()
            }
            .padding(.horizontal, OrbitaSpace.marginWide)
            .padding(.vertical, OrbitaSpace.s)
        }
    }

    private func header(title: Text, detail: Text) -> some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.s) {
            title
                .orbitaText(.title)
                .onSkyPrimary()
                .accessibilityAddTraits(.isHeader)
            detail
                .orbitaText(.body)
                .onSkySecondary()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Acciones

    private func go(to next: Step) {
        withOrbitaAnimation(.reveal, reduceMotion: reduceMotion) { step = next }
    }

    /// Pide el permiso (si toca) y guarda el horario. El permiso va primero:
    /// la alerta del sistema aparece sobre esta pantalla, que explica para
    /// qué es, y no sobre la siguiente.
    private func finish(askForNotifications: Bool) {
        guard !isSaving else { return }
        isSaving = true
        saveFailed = false
        Task {
            if askForNotifications {
                // [Docs Apple: `requestAuthorization(options:)`, iOS 10]. Si dices
                // que no o falla, el onboarding termina igual: los avisos son opcionales.
                _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
            }
            do {
                guard let commands = LocalStore.commands else { throw CocoaError(.fileReadUnknown) }
                try await commands.createSchedule(
                    name: String(localized: "Mi horario"),
                    selection: selection,
                    now: .current(),
                    commandID: commandID
                )
                // El primer horario: widgets y avisos ya tienen qué mostrar.
                Task { await StatePublisher.publish(.command) }
                onFinish()
            } catch {
                saveError = String(describing: error)
                saveFailed = true
            }
            isSaving = false
        }
    }
}

#Preview {
    OnboardingView {}
}
