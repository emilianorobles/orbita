#if DEBUG
import OrbitaCore
import OrbitaDesign
import SwiftUI

/// Pantalla de prueba del dial (#14): arrastrar, presets, háptica y VoiceOver
/// en el iPhone. El editor de horarios de verdad llega en #16; no guarda nada.
/// Herramienta de desarrollo: textos con `verbatim`, sin traducir.
struct DialDebugView: View {
    @State private var selection = DialSelection(startMinute: 20 * 60, durationMinutes: 16 * 60)
    @State private var windowSky = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            SkyView(phase: windowSky ? .window : .fasting(progress: 0.15))
                .ignoresSafeArea()
            ScrollView {
                VStack(spacing: OrbitaSpace.l) {
                    Text(verbatim: "Dial del horario")
                        .orbitaText(.title)
                        .onSkyPrimary()
                        .frame(maxWidth: .infinity, alignment: .leading)

                    ScheduleDial(selection: $selection) {
                        readout
                    }

                    presets
                    Toggle(isOn: $windowSky) {
                        Text(verbatim: "Cielo de ventana")
                    }
                    .onSkyPrimary()
                    Text(verbatim: "Arrastra el arco para moverlo o la luna y el sol para cambiar la duración. El centro deja hacer scroll.")
                        .orbitaText(.footnote)
                        .onSkySecondary()
                }
                .padding(.horizontal, OrbitaSpace.marginWide)
                .padding(.bottom, OrbitaSpace.xl)
            }
        }
    }

    private var readout: some View {
        VStack(spacing: OrbitaSpace.xs) {
            Text(verbatim: DialFormat.duration(minutes: selection.durationMinutes, width: .abbreviated))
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
            Text(verbatim: "ventana \(DialFormat.duration(minutes: selection.windowMinutes, width: .abbreviated))")
                .orbitaText(.footnote)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .onSkySecondary()
        }
        .accessibilityHidden(true)
    }

    private var presets: some View {
        HStack(spacing: OrbitaSpace.s) {
            ForEach([14, 16, 18, 20], id: \.self) { hours in
                Button {
                    withOrbitaAnimation(.dialPreset, reduceMotion: reduceMotion) {
                        selection = DialSelection(startMinute: selection.startMinute, durationMinutes: hours * 60)
                    }
                } label: {
                    Text(verbatim: "\(hours):\(24 - hours)")
                        .orbitaText(.bodyEmphasized)
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: OrbitaSpace.minControl)
                }
                .glassControl(onSky: true, in: RoundedRectangle(cornerRadius: OrbitaSpace.controlRadius))
                .buttonStyle(.orbitaPress)
            }
        }
    }
}
#endif
