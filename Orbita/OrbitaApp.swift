import SwiftUI

@main
struct OrbitaApp: App {
    /// Registra el delegado de los avisos al arrancar (#21, D-072)
    /// [Docs Apple: `UIApplicationDelegateAdaptor`, iOS 14].
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    #if DEBUG
    @Environment(\.scenePhase) private var scenePhase

    init() {
        // Spike S5 (#9): la consulta que vigila Salud debe existir en cuanto
        // arranca la app, antes de que Salud entregue el dato [Docs Apple].
        HealthSpike.start()
    }
    #endif

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        #if DEBUG
        // Spike S4 (#8): el sistema llama esto al despertar la app para el
        // refresco [Docs Apple: `backgroundTask(_:action:)`, iOS 16].
        .backgroundTask(.appRefresh(RefreshSpike.taskIdentifier)) {
            await RefreshSpike.handle()
        }
        // Se pide cada vez que la app pasa a segundo plano, para que siempre
        // haya uno pendiente.
        .onChange(of: scenePhase) { _, phase in
            if phase == .background {
                Task { await RefreshSpike.schedule(reason: "al salir de la app") }
            }
        }
        #endif
    }
}
