import OrbitaSurface
import SwiftUI

@main
struct OrbitaApp: App {
    /// Registra el delegado de los avisos al arrancar (#21, D-072)
    /// [Docs Apple: `UIApplicationDelegateAdaptor`, iOS 14].
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    /// En una `App`, la fase junta la de todas sus escenas [Docs Apple: `scenePhase`].
    @Environment(\.scenePhase) private var scenePhase
    /// La primera vez que la app queda activa publica como `launch`; las
    /// siguientes, como `foreground`.
    @State private var hasLaunched = false

    init() {
        // Los App Intents (#25) llegan al publicador a través de este host.
        // Va antes que nada: el sistema puede abrir la app solo para correr
        // un intent [Docs Apple: `AppDependencyManager`, `LiveActivityIntent`].
        AppIntentHost.register()
        #if DEBUG
        // Spike S5 (#9): la consulta que vigila Salud debe existir en cuanto
        // arranca la app, antes de que Salud entregue el dato [Docs Apple].
        HealthSpike.start()
        #endif
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        // El sistema llama esto al despertar la app para el refresco
        // (S4, D-061) [Docs Apple: `backgroundTask(_:action:)`, iOS 16].
        .backgroundTask(.appRefresh(BackgroundRefresh.taskIdentifier)) {
            await BackgroundRefresh.handle()
        }
        // Al abrir y al volver: se publica (PLAN §7.1). Al salir: se pide el
        // refresco si no hay uno pendiente.
        .onChange(of: scenePhase, initial: true) { _, phase in
            switch phase {
            case .active:
                let reason: PublishReason = hasLaunched ? .foreground : .launch
                #if DEBUG
                // `ORBITA_SCENARIO=<estado>`: la primera publicación ya es la del estado.
                if !hasLaunched, let scenario = ScenarioCenter.requested {
                    hasLaunched = true
                    Task { await ScenarioCenter.shared.apply(scenario) }
                    return
                }
                #endif
                hasLaunched = true
                Task { await StatePublisher.publish(reason) }
            case .background:
                Task { await BackgroundRefresh.scheduleIfNeeded() }
            default:
                break
            }
        }
    }
}
