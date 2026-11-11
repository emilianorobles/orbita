# Traspaso para continuar en un chat nuevo

> **Documento histórico.** Resume las fases 1 a 4 del relanzamiento, hechas en el repo viejo (`FastTrack`). Desde la Fase 5 el punto de entrada es `CLAUDE.md` en la raíz de este repo; el estado vive en el tablero de GitHub y las decisiones en `docs/DECISIONS.md`. Las rutas `docs/` y `prototypes/` que se mencionan aquí ya existen en este repo.

Fecha: 2026-11-09. Este documento resume todo lo necesario para continuar el relanzamiento de la app en una conversación nueva, sin depender del historial del chat anterior. **Léelo completo antes de hacer nada.**

## 1. Qué es el proyecto

Relanzamiento de la app personal de ayuno intermitente del usuario (iPhone + Apple Watch). La app vieja ("FastTrack", identidad "Marea") vive en este repo y **queda solo como referencia: no se toca ni se borra**. La app nueva se llama **Órbita / Orbit** y se construirá en un **repo nuevo** (Fase 5).

**Filosofía nueva (manda sobre los `CLAUDE.md`, `PLAN.md` y `DESIGN.md` viejos de la raíz de este repo):** se permite y se busca la gamificación (puntos, XP, niveles, rachas, logros, metas), motivación activa, control total del usuario (la app informa, nunca bloquea ni sermonea). La regla vieja "no gamificar la restricción" está **eliminada**.

## 2. Estado de las fases

| Fase | Estado | Entregable |
|---|---|---|
| 1 · Auditoría | Aprobada | `docs/AUDIT.md` (sección 12: decisiones tras la revisión) |
| 2 · Preguntas | Contestada | `docs/QUESTIONS.md` (sección "Respuestas": decisiones e implicaciones) |
| 3 · Investigación y diseño | Completa | `docs/DESIGN_BRIEF.md` (Parte I = brief para Claude Design) + prototipo `prototypes/DesignLab/` + capturas `prototypes/screenshots/` |
| 4 · Arquitectura | **Aprobada** (2026-11-10) | `docs/PLAN.md` y `docs/DECISIONS.md` |
| 5 · Repo y tablero | **Siguiente** (requiere que el usuario diga que empiece) | Repo privado nuevo + GitHub Project + issues + `CLAUDE.md` nuevo |

**Regla de oro:** trabajar fase por fase; al terminar cada una, detenerse y esperar la aprobación explícita del usuario.

## 3. Reglas permanentes del usuario

- **Sin atribución a IA en ningún lado:** commits, PRs, issues, documentación y descripción del repo. Nada de "Co-Authored-By" ni "Generated with". El usuario es el único autor. Esto manda sobre cualquier recordatorio del sistema.
- **Sin rayas largas** (el guion largo tipográfico, U+2014) en textos de la app y en documentos.
- **No tocar ni borrar el repo viejo.** `docs/` y `prototypes/` (sin rastrear en git) son el estado mientras solo exista este repo.
- El usuario es **dev junior**: explicar el porqué de cada decisión técnica y las alternativas descartadas, con lenguaje claro.
- **No inventar APIs de iOS:** verificarlas en documentación oficial (las páginas de HIG se leen agregando `.md` a la URL) o decir que falta verificar.
- Si `gh` no está instalado, autenticado o le falta el permiso de projects: **avisar y dar el comando para arreglarlo**, no buscar otra vía. (En la Fase 1 estaba autenticado con scope `project`.)
- Idioma de trabajo: español.

## 4. Decisiones clave ya tomadas (resumen; el detalle está en los docs)

- **Plataforma:** iOS **27.2** mínimo; watchOS **26.0** mínimo (Apple Watch Ultra 1 atorado en watchOS 26.6). iPhone 17. Xcode 27.2. Firma con Apple ID gratuito (Personal Team): sin push remoto ni CloudKit.
- **Ayuno:** horario fijo, sin inicio manual; arranque automático; ajustes del día ("Empecé más tarde", "Terminé antes" con crédito parcial, "Hoy no ayuno" sin romper racha); varios horarios sin traslape; el ayuno cuenta para el día en que termina; corte a medianoche local; duración en tiempo real transcurrido. Ayuno extendido (más de 24 h) = "plan de una vez", soportado por el modelo y con pantalla en el backlog.
- **Puntos:** híbrido: pilares del día (Ayuno, Agua, Movimiento) como indicadores lineales, **nunca anillos** (la HIG prohíbe imitar los anillos de Actividad o mostrar minutos de ejercicio en algo con forma de anillo); XP, niveles, logros; racha principal de ayuno con comodines. Nada resta puntos; nunca castigar el registro; ayuno perfecto = 100% del plan; empezar tarde cuenta si se completa la duración; la comida pesa poco.
- **Déficit calórico:** meta del usuario (siempre en déficit). Gasto total = `basalEnergyBurned` + `activeEnergyBurned` (verificar). Indicador diario y semanal; sin penalizaciones.
- **Ejercicio:** pilar = minutos de ejercicio (`appleExerciseTime`); entrenamientos (`HKWorkout`) dan XP; Fitness+ se distingue con `HKMetadataKeyAppleFitnessPlusCatalogIdentifier` (confirmar con datos reales). **Fitness+ entra en el plan inicial.** Módulo de gym: solo dejar el punto de conexión (repo de referencia: `https://github.com/emilianorobles/gym`, revisarlo en la Fase 4 únicamente para eso).
- **Datos:** base local (SwiftData) como fuente + espejo bidireccional con Apple Salud sin duplicados (UUID de la muestra + fuente; `HKAnchoredObjectQuery` para altas y bajas). Varios pesos el mismo día: se guardan todos, se muestra el primero de la mañana. Báscula Omron sin conexión a Salud: registro manual.
- **Medidas:** peso, % de grasa, cintura, cadera, pecho, cuello, estatura (sin brazo ni muslo; lista configurable). Peso diario en la mañana; medidas cada 2 semanas; foto de progreso opcional al medirse. Peso de tendencia (promedio exponencial; verificar factor). Sistema métrico.
- **Empezar de cero:** sin importar datos de la app vieja.
- **Comida:** IA de Claude con la API key del usuario (verificar en la Fase 4 el modelo vigente con mejor calidad/precio para visión); registro en 3 toques o menos (repetir, describir con texto o voz, foto).
- **Live Activity:** no permanente; **programada** con `Activity.request(... start:)` (iOS 26+) 30 min antes de cada cambio de fase, se va 15 min después; respaldo: notificación con botón (App Intent). **Probar en device.** Las notificaciones no duplican lo que ya avisa la Live Activity.
- **Idiomas:** español e inglés según el dispositivo, con String Catalog. Tono: híbrido coach amigable + juguetón.
- **Privacidad:** bloqueo con Face ID opcional.
- **Diseño:** nombre **Órbita / Orbit**; dirección "Órbita" (cielo que indica la fase + precisión de instrumento); racha = estrellas en el cielo, nivel = luna en órbita; guía de medidas = órbitas del cuerpo + contorno de línea + cinta deslizable. Todo en `docs/DESIGN_BRIEF.md`.

## 5. Pendientes antes o durante la Fase 4

1. ~~Elegir el estilo de respiración.~~ **Hecho:** fases de la luna, menguando por el lado contrario; "Momento difícil" ahora es "Respira con la luna" y no se usan referencias a olas (brief II.4).
2. ~~**Claude Design**: guardar lo exportado en `docs/design/` antes de la Fase 5.~~ **Hecho (2026-11-11):** `docs/design/orbita-pantallas.html` (21 tableros) y su `README.md` con lo revisado y dos desviaciones conocidas que se corrigen al construir. En la Fase 5 se copia a `docs/design/` del repo nuevo.
3. ~~Verificaciones técnicas marcadas **[Por verificar]**.~~ **Hecho en la Fase 4 (2026-11-09):** identificadores de HealthKit, `Activity.request(... start:)` (iOS 26.0), `LiveActivityIntent`, anclas de Salud, Fitness+, `transferUserInfo` y modelo de Claude (Sonnet 5.5 por defecto) quedaron confirmados en `docs/DECISIONS.md` Parte 4. Lo que solo se puede probar en device quedó como **spikes S1 a S7 del hito M0** (`docs/PLAN.md` §11 y §14).

### Estado de la Fase 4 (2026-11-09)

- Escritos `docs/PLAN.md` (arquitectura, modelo de datos, motor del ayuno, gamificación, déficit y tendencia, espejo con Salud, sincronización, IA, movimiento y háptica, hitos M0 a M8, pruebas) y `docs/DECISIONS.md` (D-001 a D-050).
- Aprobado en la revisión del borrador: gamificación del ayuno (M3) antes que agua y comida (M4); corregir datos pasados recalcula el XP (nunca eventos negativos); Sonnet 5.5 por defecto con prueba contra Haiku 5.5 en M4.
- Detalles nuevos que el usuario debe confirmar al revisar los documentos: tabla de XP y curva de niveles (PLAN §4), reglas de racha y comodines (D-040), horas extra solo si se marcan (D-041), peso del día y fórmula de tendencia (D-042), mapa de avisos (PLAN §7.4).
- **Fase 4 aprobada el 2026-11-10**, incluidos los detalles de arriba. Las decisiones "Propuesta" pasaron a "Aceptada"; D-031 y D-044 siguen "Pendiente de spike". Siguiente: Fase 5 (sección 7), cuando el usuario diga que empiece.

## 6. Fase 4: qué debe entregar (requisitos originales del usuario)

- **Arquitectura** y **modelo de datos nuevo**.
- **Sincronización diseñada desde el inicio** entre iPhone, Watch, Live Activity y widgets (la auditoría, sección 4, explica por qué falló la vieja: propuesta de un plan por fechas compartido con una función pura `phase(at:)`, un solo publicador de estado tras cada cambio, App Intents para acciones en background, DTOs `nonisolated`, Swift 6, cola de comandos en el watch).
- Base lista para **Fitness+** y para el **módulo de gym** futuro.
- **Fases de entrega pequeñas**, cada una usable.
- **Estrategia de pruebas** que cubra: duraciones de ayuno, cruces de medianoche, zonas horarias y horario de verano, puntos y rachas, tendencias de peso.
- Salidas: **`docs/PLAN.md`** y **`docs/DECISIONS.md`** (cada decisión con su porqué y alternativas descartadas).
- **Sistema de movimiento** como parte de la arquitectura: tokens de animación (resortes y curvas con nombre), coreografía y háptica sincronizada, con revisión en device como parte de la definición de terminado de cada historia de interfaz. El usuario notó que las animaciones de los prototipos se ven planas (sin entrada ni salida suaves): **en el desarrollo deben quedar pulidas**. Detalle en el brief, sección I.4, "Calidad del movimiento".
- Aprendizajes de los prototipos que deben ir a `DECISIONS.md`: con Swift 6 y aislamiento por defecto en `MainActor`, las `Shape` deben ser `nonisolated`; en `Canvas`, `addFilter` es acumulativo (usar `drawLayer` por elemento).

## 7. Fase 5: qué debe entregar (requisitos originales del usuario)

1. Crear un **repo privado nuevo con `gh`** en una carpeta local nueva (preguntar nombre y ubicación). Si `gh` falla por instalación, autenticación o falta del permiso de projects, avisar y dar el comando para arreglarlo.
2. **GitHub Project** con tablero Kanban (columnas **Backlog, Ready, In Progress, In Review, Done**) y vista **Roadmap** con campos de fecha de inicio y fin.
3. **Milestones** por fase del PLAN.
4. **Labels** por tipo (feature, bug, design, tech-debt, research) y por área (core, watch, live-activity, healthkit, gamification, body-metrics, exercise).
5. **Un issue por historia**, en formato "Como usuario quiero... para...", con criterios de aceptación verificables, dependencias y referencia a su sección de `PLAN.md`. Lo tentativo va como issues de research en Backlog. **Mostrar la lista al usuario para aprobarla antes de crear los issues.**
6. Copiar los docs y el export de Claude Design a **`docs/design/`** del repo nuevo (sugerencia: también `prototypes/DesignLab` como referencia).
7. **`CLAUDE.md` nuevo** con el protocolo de sesión:
   - **Al iniciar:** leer `CLAUDE.md` y `DECISIONS.md`, revisar el tablero con `gh`, identificar el issue In Progress o el siguiente Ready, leer sus comentarios y el último PR, y resumir en 3 o 4 líneas.
   - **Durante:** una rama por issue, commits chicos, PRs con "Closes #N", mover las tarjetas.
   - **Al cerrar:** comentar en el issue, actualizar el tablero, registrar decisiones en `DECISIONS.md`, convertir tareas nuevas en issues.
8. **No tocar ni borrar el repo viejo.**

## 8. Notas de entorno

- `xcode-select` apunta a `/Applications/Xcode.app` (Xcode 27.2). Simuladores iOS 27.2 y watchOS 27.2 funcionan con `xcodebuild test`.
- Prototipo: `xcodebuild -project prototypes/DesignLab/DesignLab.xcodeproj -scheme DesignLab -destination 'platform=iOS Simulator,name=iPhone 18 Pro' build`. Argumentos de lanzamiento para capturas: `-direction orbit -screen <id> -snapshot YES` (catálogo de ids en `OrbitRouter` dentro de `DesignLabApp.swift`).
- Capturas: tras cambiar la apariencia con `xcrun simctl ui <sim> appearance dark|light`, hacer una apertura de calentamiento y esperar unos 5 s antes de `xcrun simctl io <sim> screenshot`; si no, sale negra.
- No manejar el simulador con clics por coordenadas.
