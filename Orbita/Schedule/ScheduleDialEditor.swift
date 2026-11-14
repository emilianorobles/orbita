import OrbitaCore
import OrbitaDesign
import SwiftUI

/// El dial con su lectura en el centro y los presets debajo. Lo usan el
/// onboarding (#15) y el editor de horarios (#16). Va sobre el cielo.
struct ScheduleDialEditor: View {
    @Binding var selection: DialSelection
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Horas de ayuno de cada preset (brief I.8: de 14:10 a 20:4).
    static let presetHours = [14, 16, 18, 20]
    /// El horario con el que empieza el dial: 20:00 a 12:00.
    static let defaultSelection = DialSelection(startMinute: 20 * 60, durationMinutes: 16 * 60)

    var body: some View {
        VStack(spacing: OrbitaSpace.l) {
            ScheduleDial(selection: $selection) {
                readout
            }
            presets
        }
    }

    /// Solo se ve: VoiceOver ya lee las horas en la luna y el sol del dial.
    private var readout: some View {
        VStack(spacing: OrbitaSpace.xs) {
            Text(verbatim: DialFormat.readout(minutes: selection.durationMinutes))
                .font(.largeTitle.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .orbitaNumeric(value: Double(selection.durationMinutes))
                .onSkyPrimary()
            Text(verbatim: "\(DialFormat.time(minute: selection.startMinute)) → \(DialFormat.time(minute: selection.endMinute))")
                .orbitaText(.bodyEmphasized)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .onSkySecondary()
            Text("Ventana de \(DialFormat.readout(minutes: selection.windowMinutes))")
                .orbitaText(.footnote)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .onSkySecondary()
        }
        .accessibilityHidden(true)
    }

    private var presets: some View {
        HStack(spacing: OrbitaSpace.s) {
            ForEach(Self.presetHours, id: \.self) { hours in
                let isSelected = selection.durationMinutes == hours * 60
                Button {
                    withOrbitaAnimation(.dialPreset, reduceMotion: reduceMotion) {
                        selection = DialSelection(startMinute: selection.startMinute, durationMinutes: hours * 60)
                    }
                } label: {
                    Text(verbatim: "\(hours):\(24 - hours)")
                        .orbitaText(.bodyEmphasized)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: OrbitaSpace.minControl)
                        .overlay {
                            if isSelected {
                                RoundedRectangle(cornerRadius: OrbitaSpace.controlRadius, style: .continuous)
                                    .strokeBorder(.white, lineWidth: OrbitaSpace.selectedBorder)
                            }
                        }
                }
                .glassControl(onSky: true, in: RoundedRectangle(cornerRadius: OrbitaSpace.controlRadius, style: .continuous))
                .buttonStyle(.orbitaPress)
                .accessibilityLabel(Text("\(hours) horas de ayuno y \(24 - hours) de ventana"))
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }
}
