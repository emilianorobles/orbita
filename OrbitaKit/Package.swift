// swift-tools-version: 6.2
import PackageDescription

// Mismas reglas de concurrencia que los targets de Xcode (D-021, D-052):
// modo Swift 6 (viene con swift-tools-version 6.x) y las dos funciones que
// en Xcode activa "Approachable Concurrency". Las librerías NO llevan
// aislamiento MainActor por defecto: su lógica es Sendable y corre en cualquier hilo.
let concurrency: [SwiftSetting] = [
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
]

let package = Package(
    name: "OrbitaKit",
    defaultLocalization: "es",
    platforms: [
        .iOS("27.2"),
        .watchOS("26.0"),
        // Solo para correr `swift test` en la Mac, sin simulador.
        .macOS("27.0"),
    ],
    products: [
        .library(name: "OrbitaCore", targets: ["OrbitaCore"]),
        .library(name: "OrbitaSurface", targets: ["OrbitaSurface"]),
        .library(name: "OrbitaData", targets: ["OrbitaData"]),
        .library(name: "OrbitaHealth", targets: ["OrbitaHealth"]),
        .library(name: "OrbitaAI", targets: ["OrbitaAI"]),
        .library(name: "OrbitaIntents", targets: ["OrbitaIntents"]),
        .library(name: "OrbitaDesign", targets: ["OrbitaDesign"]),
    ],
    // Dependencias según la tabla de PLAN §1.
    targets: [
        .target(name: "OrbitaCore", swiftSettings: concurrency),
        .target(name: "OrbitaSurface", dependencies: ["OrbitaCore"], swiftSettings: concurrency),
        .target(name: "OrbitaData", dependencies: ["OrbitaCore"], swiftSettings: concurrency),
        .target(name: "OrbitaHealth", dependencies: ["OrbitaCore"], swiftSettings: concurrency),
        .target(name: "OrbitaAI", dependencies: ["OrbitaCore"], swiftSettings: concurrency),
        .target(
            name: "OrbitaIntents",
            dependencies: ["OrbitaCore", "OrbitaData", "OrbitaSurface"],
            swiftSettings: concurrency
        ),
        .target(
            name: "OrbitaDesign",
            dependencies: ["OrbitaCore"],
            // Textos propios de los componentes (VoiceOver del dial), en es y en.
            resources: [.process("Resources")],
            swiftSettings: concurrency
        ),
        .testTarget(name: "OrbitaCoreTests", dependencies: ["OrbitaCore"], swiftSettings: concurrency),
        .testTarget(name: "OrbitaDesignTests", dependencies: ["OrbitaDesign", "OrbitaCore"], swiftSettings: concurrency),
        .testTarget(name: "OrbitaSurfaceTests", dependencies: ["OrbitaSurface", "OrbitaCore"], swiftSettings: concurrency),
        .testTarget(name: "OrbitaDataTests", dependencies: ["OrbitaData", "OrbitaCore"], swiftSettings: concurrency),
    ]
)
