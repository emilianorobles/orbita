#if DEBUG
import Foundation
import HealthKit
import OrbitaSurface
import UIKit

/// Spike S5 (#9): ¿Salud despierta a Órbita cuando hay datos nuevos, con la
/// app firmada por la cuenta gratuita?
///
/// Vigila el agua (`dietaryWater`) con una `HKObserverQuery` y pide la
/// entrega en segundo plano. Cada aviso se anota en la bitácora del App Group
/// (`SpikeLog.health`) con el estado de la app, la edad del proceso y la
/// última muestra, para revisarla después en la pantalla del spike.
/// Herramienta de desarrollo: solo existe en Debug.
enum HealthSpike {
    /// Un solo store por app, de vida larga [Docs Apple: Setting up HealthKit].
    /// `HKHealthStore` es `Sendable` [Docs Apple].
    nonisolated static let store = HKHealthStore()
    nonisolated static let water = HKQuantityType(.dietaryWater)

    /// Cuándo arrancó este proceso. Si Salud avisa unos segundos después de
    /// arrancar, iOS abrió la app solo para entregar el dato.
    nonisolated static let launchedAt = Date.now

    /// Se llama en `OrbitaApp.init`. Las consultas que vigilan deben existir
    /// en cuanto arranca la app: al despertarla, Salud las llama de inmediato
    /// [Docs Apple: `enableBackgroundDelivery(for:frequency:withCompletion:)`].
    static func start() {
        _ = launchedAt
        guard HKHealthStore.isHealthDataAvailable() else {
            log(.failed, "Salud no está disponible en este aparato")
            return
        }
        store.execute(makeObserver())
        Task {
            // Antes del permiso no tiene caso activarla: fallaría.
            let status = try? await store.statusForAuthorizationRequest(toShare: [], read: [water])
            if status == .unnecessary {
                await enableBackgroundDelivery(reason: "al arrancar")
            } else {
                log(.note, "al arrancar: falta pedir permiso")
            }
        }
    }

    /// Muestra la hoja de permisos de Salud (solo leer agua).
    static func requestAuthorization() async {
        do {
            try await store.requestAuthorization(toShare: [], read: [water])
            log(.note, "permiso pedido")
        } catch {
            log(.failed, "permiso: \(error)")
        }
    }

    /// Sin el entitlement `healthkit.background-delivery`, esto falla con
    /// `errorAuthorizationDenied` [Docs Apple]. Es la prueba de fondo del spike.
    static func enableBackgroundDelivery(reason: String) async {
        do {
            try await store.enableBackgroundDelivery(for: water, frequency: .immediate)
            log(.scheduled, "\(reason): entrega activada (inmediata)")
        } catch {
            log(.failed, "\(reason): no se activó: \(error)")
        }
    }

    static func requestStatus() async -> String {
        switch try? await store.statusForAuthorizationRequest(toShare: [], read: [water]) {
        case .shouldRequest: "falta pedirlo"
        case .unnecessary: "ya se pidió"
        case .unknown, nil: "desconocido"
        @unknown default: "desconocido"
        }
    }

    // MARK: - El aviso

    /// La consulta corre en una cola de fondo y llama al bloque cada vez que
    /// Salud guarda o borra agua. Hay que llamar a `completion` al terminar:
    /// si falla tres veces, Salud deja de avisar [Docs Apple].
    nonisolated private static func makeObserver() -> HKObserverQuery {
        HKObserverQuery(sampleType: water, predicate: nil) { _, completion, error in
            let done = Completion(completion)
            // El error no es `Sendable`: se pasa como texto a la tarea.
            let errorText = error.map { "\($0)" }
            Task {
                await handleUpdate(errorText: errorText)
                done.call()
            }
        }
    }

    @concurrent
    nonisolated private static func handleUpdate(errorText: String?) async {
        let now = Date.now
        let state = await MainActor.run { describe(UIApplication.shared.applicationState) }
        let context = "app \(state), proceso de \(age(since: launchedAt, now: now))"
        if let errorText {
            log(.failed, "aviso con error: \(errorText) · \(context)", now: now)
            return
        }
        do {
            log(.ran, "Salud avisó · \(context) · \(try await latestWater(now: now))", now: now)
        } catch let error as HKError where error.code == .errorDatabaseInaccessible {
            // Con el iPhone bloqueado, Salud está cifrada y no se puede leer [Docs Apple].
            log(.failed, "Salud avisó pero está cifrada (iPhone bloqueado) · \(context)", now: now)
        } catch {
            log(.failed, "Salud avisó; no se pudo leer: \(error) · \(context)", now: now)
        }
    }

    /// La muestra de agua más reciente: cuánto, cuándo y de qué app.
    nonisolated private static func latestWater(now: Date) async throws -> String {
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: water)],
            sortDescriptors: [SortDescriptor(\.endDate, order: .reverse)],
            limit: 1
        )
        guard let sample = try await descriptor.result(for: store).first else { return "sin muestras" }
        let milliliters = Int(sample.quantity.doubleValue(for: .literUnit(with: .milli)).rounded())
        return "última: \(milliliters) ml de \(sample.sourceRevision.source.name), hace \(age(since: sample.endDate, now: now))"
    }

    // MARK: - Bitácora

    nonisolated static func log(_ kind: SpikeLogEntry.Kind, _ detail: String, now: Date = .now) {
        guard let container = AppGroup.containerURL() else { return }
        try? SpikeLog.health.append(SpikeLogEntry(date: now, kind: kind, detail: detail), in: container)
    }

    nonisolated private static func describe(_ state: UIApplication.State) -> String {
        switch state {
        case .active: "en primer plano"
        case .inactive: "inactiva"
        case .background: "en segundo plano"
        @unknown default: "en estado desconocido"
        }
    }

    nonisolated private static func age(since start: Date, now: Date) -> String {
        let seconds = Int(now.timeIntervalSince(start))
        return seconds < 120 ? "\(seconds) s" : "\(seconds / 60) min"
    }
}

/// El `completion` de HealthKit no está marcado como `Sendable`, pero hay
/// que llamarlo al terminar la tarea asíncrona. HealthKit lo pasa justo para
/// llamarlo después y desde cualquier hilo, así que se envuelve.
nonisolated private struct Completion: @unchecked Sendable {
    let call: () -> Void
    init(_ call: @escaping () -> Void) { self.call = call }
}
#endif
