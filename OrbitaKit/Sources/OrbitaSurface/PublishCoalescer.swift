/// Corre una pasada a la vez y junta los pedidos que llegan mientras corre
/// (coalescencia, PLAN §7.1, D-074). Lo usa `StatePublisher`.
///
/// Si llegan pedidos mientras una pasada corre, al terminar se hace **una**
/// pasada más con el motivo del último: diez pedidos seguidos dan dos
/// pasadas, no diez, y dos pasadas nunca se enciman, así que una vieja no
/// puede escribir encima de una nueva. Quien pide vuelve cuando ya se
/// publicó lo que había al pedir.
///
/// Con `merge`, los pedidos que esperan se juntan en vez de quedarse solo
/// con el último: así un pedido con algo extra ("mostrar la Live Activity",
/// #25) no se pierde si después llega otro sin eso.
@MainActor
public final class PublishCoalescer<Reason: Sendable> {
    private let pass: @MainActor (Reason) async -> Void
    private let merge: @MainActor (_ waiting: Reason, _ new: Reason) -> Reason
    private var running: Task<Void, Never>?
    private var pendingReason: Reason?

    /// - `merge`: cómo se juntan el pedido que espera y uno nuevo. Por
    ///   omisión gana el nuevo.
    public init(
        merge: @escaping @MainActor (_ waiting: Reason, _ new: Reason) -> Reason = { _, new in new },
        pass: @escaping @MainActor (Reason) async -> Void
    ) {
        self.merge = merge
        self.pass = pass
    }

    public func publish(_ reason: Reason) async {
        if let running {
            pendingReason = pendingReason.map { merge($0, reason) } ?? reason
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
