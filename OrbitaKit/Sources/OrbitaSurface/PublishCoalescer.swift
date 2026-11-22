/// Corre una pasada a la vez y junta los pedidos que llegan mientras corre
/// (coalescencia, PLAN §7.1, D-074). Lo usa `StatePublisher`.
///
/// Si llegan pedidos mientras una pasada corre, al terminar se hace **una**
/// pasada más con el motivo del último: diez pedidos seguidos dan dos
/// pasadas, no diez, y dos pasadas nunca se enciman, así que una vieja no
/// puede escribir encima de una nueva. Quien pide vuelve cuando ya se
/// publicó lo que había al pedir.
@MainActor
public final class PublishCoalescer<Reason: Sendable> {
    private let pass: @MainActor (Reason) async -> Void
    private var running: Task<Void, Never>?
    private var pendingReason: Reason?

    public init(pass: @escaping @MainActor (Reason) async -> Void) {
        self.pass = pass
    }

    public func publish(_ reason: Reason) async {
        if let running {
            pendingReason = reason
            await running.value
            return
        }
        let task = Task {
            var next: Reason? = reason
            while let current = next {
                pendingReason = nil
                await pass(current)
                next = pendingReason
            }
            // En el mismo paso que la última revisión: nadie queda esperando
            // una pasada que ya no se va a hacer.
            running = nil
        }
        running = task
        await task.value
    }
}
