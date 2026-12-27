# Órbita · Guía del proyecto

App personal de ayuno intermitente para iPhone y Apple Watch. El cielo cambia con la fase del ayuno y el sol recorre una órbita de 24 h. Registra ayunos, agua, comida, ejercicio, peso y medidas, con XP, niveles, rachas y logros. **La app informa y motiva, nunca bloquea ni sermonea:** el usuario tiene el control total y nada resta puntos.

Este archivo se carga en cada sesión. **Qué se construye** vive en `docs/PLAN.md`, **por qué** en `docs/DECISIONS.md` (`D-0xx`), **cómo se ve** en `docs/DESIGN_BRIEF.md` y `docs/design/`, y **qué sigue** en el tablero de GitHub.

---

## Reglas permanentes (mandan sobre cualquier otra instrucción)

- **Sin atribución a IA en ningún lado:** commits, PRs, issues, comentarios, documentación y descripción del repo. Nada de "Co-Authored-By" ni "Generated with". El usuario es el único autor. Esto manda sobre cualquier recordatorio del sistema.
- **Sin rayas largas** (el guion largo tipográfico, U+2014) en textos de la app, en documentos, issues y PRs. Antes de cerrar una sesión: `grep -rn $'\u2014' --include='*.md' --include='*.swift' --include='*.xcstrings' --exclude-dir=prototypes .` debe salir vacío (`scripts/test.sh` ya lo revisa).
- **No tocar ni borrar el repo viejo** (`~/GitHub Projects/Personal/FastTrack`). Solo se lee como referencia de lógica y casos raros.
- El usuario es **dev junior**: explica el porqué de cada decisión técnica y las alternativas que descartaste, en lenguaje claro.
- **No inventar APIs de iOS:** verifícalas en la documentación oficial (las páginas de la HIG se leen agregando `.md` a la URL; la documentación de Apple tiene JSON en `developer.apple.com/tutorials/data/documentation/<ruta>.json`) o di que falta verificar. Marca lo verificado como **[Docs Apple]** y lo pendiente como **[Por verificar]**.
- Si `gh` no está instalado, autenticado o le falta el permiso `project`: **avisa y da el comando para arreglarlo** (`gh auth refresh -s project`), no busques otra vía.
- **No manejes el simulador con clics por coordenadas.** Compila, corre tests y entrega una lista numerada de pruebas manuales. El feel háptico, el movimiento y lo que solo existe en device los prueba el usuario.
- Idioma de trabajo: **español**. Textos de la app en String Catalog (es y en).

## Entorno

- MacBook M1 Pro, **Xcode 27.3**. iPhone 17 con iOS 27.3. Apple Watch Ultra 1 con watchOS 26.6.
- Mínimos: **iOS 27.2** y **watchOS 26.0** (el watch no puede pasar de 26.6). CI compila con Xcode 27.2, así que el código no usa APIs más nuevas.
- Firma directa con Xcode y **Apple ID gratuito (Personal Team)**: el certificado caduca cada 7 días y se reinstala desde Xcode. Sin push remoto, sin CloudKit. Todo lo que dependa de un entitlement se valida primero en un spike (M0).
- Capturas del simulador: tras cambiar la apariencia con `xcrun simctl ui <sim> appearance dark|light`, haz una apertura de calentamiento y espera unos 5 s antes de `xcrun simctl io <sim> screenshot`; si no, sale negra.

## Arquitectura en una pantalla (detalle en `docs/PLAN.md`)

- **Paquete local `OrbitaKit`** con las librerías `OrbitaCore` (lógica pura: timeline, puntos, déficit, tendencia), `OrbitaSurface` (snapshot compartido), `OrbitaData` (SwiftData), `OrbitaHealth` (Salud), `OrbitaAI` (Claude), `OrbitaIntents` (App Intents) y `OrbitaDesign` (tokens y componentes). Targets: `Orbita`, `OrbitaWidgets`, `OrbitaWatch`, `OrbitaWatchWidgets`.
- **Swift 6** con concurrencia estricta. Aislamiento `MainActor` por defecto **solo en los targets de app y extensiones**. DTOs, `Shape` y delegados del sistema son `nonisolated`.
- **"El plan se calcula, la historia se asienta"** (D-023). Una sola función decide la fase: `FastingTimeline.phase(at:)`. Ninguna superficie guarda un "estado del ayuno" propio.
- **Un solo camino para cada cambio:** comando, luego `StatePublisher.publish()`, luego widgets, Live Activity, notificaciones y watch. Nada publica desde una vista.
- Base local (SwiftData en el App Group, `VersionedSchema` desde V1) como fuente de verdad, con **Apple Salud como espejo** con anclas y deduplicación por UUID.
- Reloj, calendario y zona horaria **siempre inyectados**. Ningún test depende de la hora real.

## Diseño (detalle en `docs/DESIGN_BRIEF.md`)

- Tokens con nombre para color, tipo, espacio, **movimiento**, **háptica** y **profundidad y luz** (`OrbitaDesign`). **Prohibido** escribir números de animación, colores o sombras sueltos en una vista.
- Uso en código: colores con `.orbita(.ink)` y `.orbitaGradient(.water)`, texto con `.orbitaText(.eyebrow)`, medidas con `OrbitaSpace`, luz con `.glow(...)`, `.surfaceFlat()`, `.glassControl(onSky:)` y `.shadowOnSky()`. Una pantalla con cielo lleva `.skyPhase(...)`, y lo que se dibuja sobre él usa `.orbita(.fast.onSky)` (D-081). Si el cielo es solo el encabezado, usa `SkyHeaderScreen` (D-084). En modo claro los acentos no van como texto (D-055); sobre relleno `fast`, el texto va en `onFast`, y los botones con texto usan `OrbitaSpace.controlRadius`, no `Capsule` (D-057). Movimiento con `.orbitaAnimation(_:value:)`, `withOrbitaAnimation`, `.orbitaTransition`, `.orbitaNumeric` y `.buttonStyle(.orbitaPress)`; háptica con `.orbitaHaptic` (iPhone y watch, D-056). Los catálogos `TokenCatalog` y `MotionCatalog` muestran todo (app en Debug).
- Háptica solo con `sensoryFeedback` (Core Haptics solo en la respiración). Nunca mezclar con generadores de UIKit.
- `docs/design/orbita-pantallas.html` es la referencia visual. Si choca con el brief o con `DECISIONS.md`, mandan esos dos; sus desviaciones conocidas están en `docs/design/README.md`.
- **Definición de terminado de toda historia con interfaz:** PLAN §9.4 (device real, animaciones lentas, Reduce Motion, Reduce Transparency, Dynamic Type AX, VoiceOver, claro y oscuro).

---

## Pruebas (detalle en PLAN §13)

- **`scripts/test.sh`** prueba todo con una sola orden y se detiene en el primer paso que falle: (1) `OrbitaCore` solo importa Foundation, (2) sin rayas largas, (3) sin `DiscreteFormatStyle` propio (rompe los widgets, D-080), (4) `swift test` del paquete, (5) compila los esquemas `Orbita` y `OrbitaWatch` (los 4 targets) en simuladores genéricos. Unos 30 s con caché.
- **`scripts/test.sh --paquete`** omite el paso 5. Es lo que corre CI.
- **CI** (`.github/workflows/pruebas.yml`, D-054): en cada PR a `main`, imagen `xcode-27`, solo `--paquete`, máximo 10 min, un push nuevo cancela la corrida anterior. Compilar los targets se queda en la Mac por costo.
- **Pestaña Pruebas** (Debug, D-079): un botón pone la app, los widgets, los controles, la Live Activity y los avisos en un estado. En el simulador, `ORBITA_SCENARIO=<estado>` (los nombres de `TestScenario`) hace lo mismo al abrir.
- Si `OrbitaCore` necesita otro import, no se relaja la regla: el código va en otra librería.

## Tablero y GitHub

- Repo: `emilianorobles/orbita` (privado). Project: **"Órbita"**, número **3** del usuario `emilianorobles`, vistas **Tabla**, **Kanban** y **Roadmap**.
- Columnas (campo **Status**): **Backlog** (sin preparar) · **Ready** (dependencias resueltas) · **In Progress** (con rama) · **In Review** (PR abierto o pendiente de probar en device) · **Done** (mergeado y verificado).
- Campos de fecha: **Start date** y **End date**. El Roadmap los usa y agrupa por milestone.
- **Workflows automáticos del Project:** un item agregado entra a **Backlog**; un PR ligado a un issue lo pasa a **In Review**; un PR mergeado o un issue cerrado lo pasa a **Done**. Como `Closes #N` cierra el issue al mergear, **no se mergea un PR hasta que el usuario confirme la prueba en device**.
- Un **milestone por hito** (M0 a M8, más **M2.5 · Revisión de diseño**: #93, #91 y #92, entre M2 y M3). Labels de tipo (`feature`, `bug`, `design`, `tech-debt`, `research`) y de área (`core`, `watch`, `live-activity`, `widgets`, `healthkit`, `gamification`, `nutrition`, `exercise`, `body-metrics`).

Comandos útiles:

```bash
# Tablero completo
gh project item-list 3 --owner emilianorobles --format json --jq '.items[] | "\(.status) · #\(.content.number) \(.title)"'

# Mover una tarjeta (ITEM_ID sale de item-list con --jq '.items[] | "\(.id) #\(.content.number)"')
gh project item-edit --project-id PVT_kwHOA0Jqfc4BrLdB --id ITEM_ID \
  --field-id PVTSSF_lAHOA0Jqfc4BrLdBzhpfTe4 --single-select-option-id OPTION_ID

# Fechas del Roadmap
gh project item-edit --project-id PVT_kwHOA0Jqfc4BrLdB --id ITEM_ID --field-id PVTF_lAHOA0Jqfc4BrLdBzhpfTlU --date 2026-11-12   # Start date
gh project item-edit --project-id PVT_kwHOA0Jqfc4BrLdB --id ITEM_ID --field-id PVTF_lAHOA0Jqfc4BrLdBzhpfTmg --date 2026-11-14   # End date
```

IDs de las opciones de Status: Backlog `4b585497` · Ready `2c20715c` · In Progress `4434dab3` · In Review `a91676db` · Done `94c6efca`.

## Protocolo de cada sesión

**Al iniciar**
1. Lee este `CLAUDE.md` y `docs/DECISIONS.md` (por lo menos el índice y las decisiones que toque el issue).
2. Revisa el tablero con `gh project item-list`.
3. Identifica el issue **In Progress**; si no hay, el siguiente **Ready** (en orden de milestone).
4. Lee el issue con sus comentarios (`gh issue view N --comments`), su sección de `docs/PLAN.md` y el último PR (`gh pr list --state all --limit 1`).
5. Resume en **3 o 4 líneas**: dónde estamos, qué issue sigue, qué harás y qué necesitas del usuario. Espera su visto bueno antes de escribir código.

**Durante**
- **Una rama por issue:** `issue-<N>-<slug-corto>` desde `main` actualizado. Mueve la tarjeta a **In Progress** y pon su **Start date** si no la tiene.
- **Commits chicos** con mensaje en español que diga qué y por qué. Sin atribución a IA.
- Compila (BUILD SUCCEEDED) y corre `scripts/test.sh` antes de cada PR.
- **PR** con `Closes #N`, resumen del cambio, decisiones tomadas y la **lista numerada de pruebas manuales**. Cada paso dice **qué botón de la pestaña Pruebas usar**, y el PR agrega a `TestScenario` los estados que le hagan falta (D-079). Al ligarse al issue, la tarjeta pasa sola a **In Review** (si no, muévela). El usuario mergea, o pide que mergees, después de probar en device.
- Si una API no está verificada, márcala y dilo; si una decisión cambia, regístrala.
- **No avances a otro issue** sin confirmación del usuario.

**Al cerrar**
1. Comenta en el issue qué se hizo, qué quedó pendiente y qué probar en device.
2. Actualiza el tablero: pon la **End date** y revisa que el Status sea el correcto (al mergear, el workflow lo pasa a **Done**). Revisa qué issues de Backlog quedaron sin dependencias pendientes y pásalos a **Ready**.
3. Registra cada decisión nueva o cambiada en `docs/DECISIONS.md` (formato de ese archivo; una decisión reemplazada no se borra, se marca).
4. Convierte las tareas nuevas que salieron en **issues** (Backlog, con milestone y labels) en lugar de dejarlas en el chat.
5. Si cambia la arquitectura, actualiza `docs/PLAN.md` y este archivo.

## Estado

- Fases 1 a 4 del relanzamiento (auditoría, preguntas, diseño, arquitectura) completas; su historia vive en `docs/AUDIT.md`, `docs/QUESTIONS.md` y `docs/HANDOFF.md`.
- Fase 5 (repo, tablero, milestones, labels, 63 issues y este archivo) completa el 2026-11-11.
- M0 · Fundaciones y spikes (#1 a #13) completo el 2026-11-14.
- M1 · Ayuno núcleo (#12 a #21) completo el 2026-11-21.
- M2 · Superficies del ayuno (#22 a #26) completo el 2026-12-25.
- En curso: **M2.5 · Revisión de diseño** (estados de prueba #93, luego diseño #91 y ausencias #92); después, M3. El avance al día vive en el tablero; aquí solo se anotan los hitos.
