# Órbita

App personal de ayuno intermitente para iPhone y Apple Watch. El cielo cambia con la fase del ayuno y el sol recorre una órbita de 24 horas. Registra ayunos, agua, comida, ejercicio, peso y medidas, con puntos, niveles y rachas.

- **Plataformas:** iOS 27.2 (iPhone) y watchOS 26.0.
- **Stack:** SwiftUI, SwiftData, HealthKit, ActivityKit, WidgetKit, App Intents, WatchConnectivity, Swift 6.
- **Distribución:** firma directa con Xcode y cuenta gratuita (Personal Team).

## Abrir y compilar

1. Abre `Orbita.xcodeproj` con Xcode 27.2.
2. Para instalar en tus dispositivos, crea `Config/Team.xcconfig.local` con una línea `DEVELOPMENT_TEAM = TU_TEAM_ID` (Xcode › Settings › Accounts). Git lo ignora. No elijas el equipo en la pestaña Signing: eso lo escribe en el proyecto.
3. Esquemas: `Orbita` (iPhone, incluye el watch y los widgets) y `OrbitaWatch`.
4. Probar todo antes de un PR: `scripts/test.sh` (o `scripts/test.sh --paquete` para solo el paquete, sin compilar los targets).

## Documentos

| Archivo | Para qué |
|---|---|
| `CLAUDE.md` | Reglas del proyecto y protocolo de cada sesión de trabajo |
| `docs/PLAN.md` | Arquitectura, modelo de datos, hitos M0 a M8 y pruebas |
| `docs/DECISIONS.md` | Cada decisión con su porqué y alternativas descartadas |
| `docs/DESIGN_BRIEF.md` | Identidad visual, tokens, componentes, movimiento y háptica |
| `docs/design/` | Pantallas exportadas de Claude Design (referencia visual) |
| `docs/AUDIT.md`, `docs/QUESTIONS.md`, `docs/HANDOFF.md` | Historia de las fases 1 a 4 |
| `prototypes/DesignLab` | Prototipo SwiftUI del diseño (solo referencia) |

El trabajo se organiza en el GitHub Project "Órbita" (tablero Kanban y Roadmap), con un issue por historia y un milestone por hito.
