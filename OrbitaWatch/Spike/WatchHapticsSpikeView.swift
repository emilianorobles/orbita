#if DEBUG
import SwiftUI
import OrbitaDesign

/// Spike S3 (#7): confirma que Xcode instala y depura la app en el Ultra 1
/// (watchOS 26.6) y prueba qué vibración da cada `SensoryFeedback` ahí
/// (D-056, "Por verificar"). Cada renglón vibra con el primer token que usa
/// ese patrón, por el mismo camino que la app (`orbitaHaptic`), así que el
/// interruptor de háptica también aplica.
/// Herramienta de desarrollo: textos con `verbatim`, sin traducir.
struct WatchHapticsSpikeView: View {
    @AppStorage(HapticsPreference.key) private var hapticsEnabled = HapticsPreference.defaultValue
    @State private var triggers: [HapticPattern: Int] = [:]
    @State private var taps = 0

    var body: some View {
        List {
            Section {
                Toggle(isOn: $hapticsEnabled) { Text(verbatim: "Háptica") }
            }
            Section {
                ForEach(Self.rows) { row in
                    Button { tap(row.pattern) } label: {
                        VStack(alignment: .leading, spacing: OrbitaSpace.xxs) {
                            Text(verbatim: row.pattern.rawValue)
                                .orbitaText(.bodyEmphasized)
                            Text(verbatim: row.tokens.map(\.rawValue).joined(separator: ", "))
                                .orbitaText(.footnote)
                                .foregroundStyle(.orbita(.inkSecondary))
                        }
                    }
                    .orbitaHaptic(row.tokens[0], trigger: triggers[row.pattern, default: 0])
                }
            } footer: {
                Text(verbatim: "Toques: \(taps)")
            }
        }
        .navigationTitle(Text(verbatim: "Spike S3"))
    }

    private func tap(_ pattern: HapticPattern) {
        // Breakpoint del spike S3: ponlo en la línea de abajo.
        taps += 1
        triggers[pattern, default: 0] += 1
    }

    /// Un renglón por patrón del watch, con los tokens que lo usan, en el
    /// orden de `HapticToken.allCases`. Los tokens sin vibración en el watch
    /// no aparecen.
    private struct Row: Identifiable {
        let pattern: HapticPattern
        var tokens: [HapticToken]
        var id: HapticPattern { pattern }
    }

    private static let rows: [Row] = HapticToken.allCases.reduce(into: []) { rows, token in
        guard let pattern = token.pattern(on: .watch) else { return }
        if let index = rows.firstIndex(where: { $0.pattern == pattern }) {
            rows[index].tokens.append(token)
        } else {
            rows.append(Row(pattern: pattern, tokens: [token]))
        }
    }
}

#Preview {
    NavigationStack { WatchHapticsSpikeView() }
}
#endif
