import OrbitaCore
import SwiftUI

/// El dial de un horario en chico, para una tarjeta: un aro con el arco del
/// ayuno en su lugar del día, con las 0:00 arriba, igual que el dial grande
/// (D-084). Va sobre `surface` y no sobre el cielo, así que usa los colores
/// normales y no lleva brillos. Es decorativo: las horas van en texto.
public struct ScheduleMiniDial: View {
    private let selection: DialSelection

    public init(selection: DialSelection) {
        self.selection = selection
    }

    public var body: some View {
        let style = StrokeStyle(lineWidth: DialMetrics.scheduleMiniThickness, lineCap: .round)
        let radius = (DialMetrics.scheduleMiniSize - DialMetrics.scheduleMiniThickness) / 2
        ZStack {
            Circle()
                .stroke(.orbita(.surfaceRaised), style: style)
                .frame(width: radius * 2, height: radius * 2)
            DialArc(
                fromMinute: Double(selection.startMinute),
                toMinute: Double(selection.startMinute + selection.durationMinutes),
                radius: radius
            )
            .stroke(.orbita(.fast), style: style)
        }
        .frame(width: DialMetrics.scheduleMiniSize, height: DialMetrics.scheduleMiniSize)
        .accessibilityHidden(true)
    }
}
