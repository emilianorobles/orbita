#if DEBUG
import Foundation
import OrbitaCore

extension FastingCommands {
    /// Solo Debug: vacía la base y corre `steps` con los comandos de
    /// siempre, cada uno a su hora (#93, D-079).
    ///
    /// Es un solo método del actor y no varios: como no espera nada a la
    /// mitad, ningún otro comando ni otra pasada ve la base a medio armar.
    /// Falta asentar con la hora real: eso lo hace la publicación normal.
    public func replaceAll(with steps: [TestScenario.Step], timeZone: TimeZone) throws {
        try OrbitaStore.deleteAll(in: modelContainer)
        for step in steps {
            let moment = Moment(date: step.date, timeZone: timeZone)
            switch step.action {
            case .createSchedule(let id, let selection, let name, let weekdays):
                try createSchedule(id: id, name: name, selection: selection, weekdays: weekdays, now: moment)
            case .endFast(let slotKey):
                try endFast(slotKey: slotKey, at: step.date, now: moment)
            case .continuePastPlan(let slotKey):
                try continuePastPlan(slotKey: slotKey, now: moment)
            case .skip(let slotKey):
                try skip(slotKey: slotKey, now: moment)
            }
        }
    }
}
#endif
