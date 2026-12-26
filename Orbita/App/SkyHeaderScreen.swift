import OrbitaDesign
import SwiftUI

/// Encabezado sobre el cielo y un panel "suelo" que sube al hacer scroll:
/// Ayuno, Historial y el detalle (D-084). El cielo completo cabe en el
/// encabezado, así que siempre se ve el horizonte arriba del panel.
struct SkyHeaderScreen<Header: View, Panel: View>: View {
    let sky: SkyPhase
    @ViewBuilder let header: Header
    @ViewBuilder let panel: Panel

    @State private var headerHeight: CGFloat?
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                AnimatedSkyView(phase: sky, horizon: headerHeight.map { SkyHorizon(textBottom: geo.safeAreaInsets.top + $0) })
                    .ignoresSafeArea()
                // Con Reduce Transparency el scroll se desvanece arriba de la
                // barra de pestañas: sin este suelo, ahí se vería el amanecer.
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    Color.clear
                        .frame(height: OrbitaSpace.dawn)
                        .background(.orbita(.background), ignoresSafeAreaEdges: .bottom)
                }
                .accessibilityHidden(true)
                ScrollView {
                    VStack(spacing: OrbitaSpace.dawn) {
                        header
                            .padding(.horizontal, OrbitaSpace.marginWide)
                            // Solo el alto: no cambia con el scroll, así que
                            // el cielo no se vuelve a dibujar al moverte.
                            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { headerHeight = $0 }
                        panel
                            .padding(.horizontal, OrbitaSpace.margin)
                            .padding(.top, OrbitaSpace.l)
                            .padding(.bottom, OrbitaSpace.xl)
                            // Crece hasta el fondo antes de pintar el panel: así
                            // no se ve el cielo debajo cuando hay pocas tarjetas.
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                            .floorPanel()
                            .floorOverscroll()
                    }
                    .frame(minHeight: geo.size.height, alignment: .top)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
        }
        .skyPhase(sky)
        // El sistema aclara la hora y los botones según lo que hay detrás,
        // menos con Reduce Transparency: ahí se pide a mano.
        .toolbarColorScheme(reduceTransparency ? .dark : nil, for: .navigationBar)
    }
}
