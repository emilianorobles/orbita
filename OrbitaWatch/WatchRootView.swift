import SwiftUI

/// Pantalla temporal del watch. En Debug abre un menú con los spikes que se
/// prueban en el Ultra (S3 háptica, #7; S2 App Group, #6); Hoy con fase local
/// llega en #50.
struct WatchRootView: View {
    var body: some View {
        #if DEBUG
        NavigationStack {
            List {
                NavigationLink {
                    WatchAppGroupSpikeView()
                } label: {
                    Text(verbatim: "S2 · App Group")
                }
                NavigationLink {
                    WatchHapticsSpikeView()
                } label: {
                    Text(verbatim: "S3 · Háptica")
                }
            }
            .navigationTitle(Text(verbatim: "Spikes"))
        }
        #else
        Text("Órbita")
            .font(.title2)
        #endif
    }
}

#Preview {
    WatchRootView()
}
