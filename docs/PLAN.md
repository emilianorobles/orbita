# Órbita · Plan de arquitectura y entrega

**Fase 4 del relanzamiento.** Fecha: 2026-11-09. Estado: **aprobado el 2026-11-10**.

Este documento dice **qué se construye y en qué orden**: arquitectura, modelo de datos, sincronización entre superficies, sistema de movimiento, fases de entrega y estrategia de pruebas. El **porqué** de cada decisión y las alternativas descartadas viven en `docs/DECISIONS.md` (se citan como `D-0xx`). La identidad visual vive en `docs/DESIGN_BRIEF.md`.

Etiquetas: **[Docs Apple]** confirmado en documentación oficial; **[HIG]** guía de diseño de Apple; **[Fuente externa]** artículo o blog; **[Por verificar]** se confirma en un spike de M0 o al construir la historia.

---

## 0. La idea en una frase

La app vieja falló porque siete lugares distintos decidían "¿estoy ayunando?", cada uno a su manera, y ninguna superficie (Live Activity, widget, watch) tenía una fuente de verdad. Órbita se construye alrededor de **una sola línea de tiempo calculada a partir de fechas** (`FastingTimeline`) y de **un solo publicador** (`StatePublisher`) que reparte el estado a todas las superficies después de cada cambio.

```
                     ┌──────────────────────────── OrbitaCore (lógica pura, con tests) ───┐
                     │ FastingTimeline · phase(at:) · ScoringEngine · TrendWeight · Deficit │
                     └──────────────────────────────────────────────────────────────────────┘
                                   ▲                         ▲
 Vistas, App Intents,              │                         │ misma función en cada superficie
 notificaciones, watch ──► Comandos (OrbitaData) ──► StatePublisher.publish()
                                   │                         │
                         SwiftData (App Group)               ├─► SurfaceSnapshot (archivo App Group) ─► Widgets
                                   ▲                         ├─► LiveActivityScheduler (programadas)
                                   │                         ├─► NotificationScheduler (ventana móvil)
                         OrbitaHealth (espejo con Salud)     └─► WatchBridge ─► watch ─► complicaciones
```

---

## 1. Estructura del proyecto

Repo nuevo con un proyecto de Xcode y un **paquete Swift local `OrbitaKit`** con varias librerías (D-020).

**Por qué un paquete y no solo carpetas:** cada librería es un módulo con fronteras que el compilador vigila. `OrbitaCore` no puede importar SwiftUI ni SwiftData aunque alguien quiera, así que la lógica crítica queda pura y testeable. Los tests del núcleo corren con `swift test` en segundos, sin simulador. Y las piezas compartidas entre app, widgets y watch se comparten como dependencia, no "marcando el archivo en dos targets" (el truco frágil de la app vieja).

| Librería / target | Plataformas | Contenido | Depende de |
|---|---|---|---|
| `OrbitaCore` | iOS 27.2, watchOS 26.0, macOS (solo para correr tests) | Tipos de dominio, `FastingTimeline`, `phase(at:)`, día de crédito, `ScoringEngine` (XP, niveles, rachas, logros), peso de tendencia, déficit, `DialGeometry`. **Nunca llama a `Date()`**: el "ahora" y el calendario se inyectan. | nada |
| `OrbitaSurface` | iOS, watchOS | `SurfaceSnapshot` (DTO versionado), atributos de la Live Activity, lectura y escritura del archivo compartido. | Core |
| `OrbitaData` | iOS | Modelos SwiftData (`VersionedSchema` V1), repositorios y **comandos** (casos de uso). | Core |
| `OrbitaHealth` | iOS (watch cuando haga falta) | Protocolo `HealthStoreClient`, implementación real con HealthKit y una falsa para tests; sincronización con anclas. | Core |
| `OrbitaAI` | iOS | Cliente de Claude por HTTP, Structured Outputs, `KeychainStore`. | Core |
| `OrbitaIntents` | iOS | App Intents compartidos por app, widgets, controles y Live Activity. | Core, Data, Surface |
| `OrbitaDesign` | iOS, watchOS | Tokens (color, tipografía, espacio, movimiento, háptica) y componentes (dial, cielo, luna, fila de pilar, constelación). | Core |
| `Orbita` (app) | iOS 27.2 | Pantallas, `StatePublisher`, schedulers, `WatchBridge`. | todas |
| `OrbitaWidgets` (extensión) | iOS 27.2 | Widgets, Live Activity, controles. | Surface, Design, Intents |
| `OrbitaWatch` (app) | watchOS 26.0 | Hoy, ajustes del día, agua, respiración. | Core, Surface, Design |
| `OrbitaWatchWidgets` (extensión) | watchOS 26.0 | Complicaciones. | Surface, Design |

**Configuración común** (D-021):
- Swift 6 en modo de lenguaje 6 y concurrencia estricta completa en todos los targets.
- Aislamiento por defecto en `MainActor` **solo en los targets de app y extensiones**; las librerías sin aislamiento por defecto (su lógica es `Sendable` y corre en cualquier hilo).
- Solo iPhone (`TARGETED_DEVICE_FAMILY = 1`), sin macOS ni visionOS en los targets de app.
- String Catalog con español e inglés desde el primer texto (D-016).
- Sin dependencias externas: todo con frameworks de Apple.
- Bundle IDs con prefijo `com.emilianorobles.orbita` y App Group `group.com.emilianorobles.orbita` (D-053). Ajustes comunes en `Config/Base.xcconfig`; el Team ID en `Config/Team.xcconfig.local`, fuera del repo.

---

## 2. Modelo de datos

SwiftData local, con **`VersionedSchema` V1 y `SchemaMigrationPlan` desde el día uno** (D-022). Así, cuando cambie un modelo, la migración queda escrita y probada en lugar de depender de migraciones automáticas que a veces fallan en silencio. El store vive en el **contenedor del App Group** (D-029) para que los App Intents puedan escribir aunque el sistema los corra sin abrir la app.

### 2.1 Principio: "el plan se calcula, la historia se asienta" (D-023)

Los horarios **no** generan filas por adelantado. `FastingTimeline` calcula las ocurrencias de cualquier día a partir de los horarios. Una ocurrencia se guarda como `FastRecord` solo cuando:
- la ajustas ("Empecé más tarde", "Terminé antes", "Hoy no ayuno", una nota), o
- está en curso y la app la ve (se **fija** con su zona horaria para que sobreviva a un viaje, D-059), o
- termina (se **asienta** al abrir la app, en un intent o en una tarea de fondo).

Asentar es **idempotente**: cada ocurrencia tiene una llave única (`slotKey`, por ejemplo `sched-<id>-2026-11-09`), así que asentar dos veces no duplica nada.

**Por qué:** si se generaran filas por adelantado, cambiar un horario obligaría a borrar y regenerar el futuro (fuente de errores). Calculando, un cambio de horario se ve al instante en todas partes.

### 2.2 Entidades

| Entidad | Campos | Reglas |
|---|---|---|
| `FastingSchedule` | `id: UUID`, `name: String`, `startMinuteOfDay: Int` (0 a 1439), `fastingMinutes: Int`, `weekdays: Int` (máscara de 7 bits), `isActive: Bool`, `createdAt: Date` | Hora **flotante** (D-024): "20:00" significa las 20:00 de donde estés. Un día de la semana tiene como máximo un horario activo; el editor avisa si se enciman y no deja guardar el conflicto. `fastingMinutes` entre 60 y 1435 (límite técnico, no de salud: D-012). |
| `OneOffFastPlan` | `id`, `start: Date` (instante), `durationMinutes: Int`, `note: String?` | Ayuno extendido de una vez. El modelo lo soporta desde V1; la pantalla está en el backlog (D-018). Las ocurrencias de horario que se enciman quedan suprimidas. |
| `FastRecord` | `id`, `slotKey: String` (`#Unique`), `originKind` (`schedule` / `oneOff`), `originID: UUID`, `plannedStart: Date`, `plannedEnd: Date`, `actualStart: Date?`, `actualEnd: Date?`, `status` (`active`, `completed`, `endedEarly`, `skipped`), `continuesPastPlan: Bool` ("Sigo ayunando", D-060), `creditDay: LocalDay`, `timeZoneID: String`, `note: String?` | Ver reglas del ayuno (sección 3). |
| `DrinkLog` | `id`, `date`, `kind` (agua, café, refresco, jugo, cerveza), `milliliters: Double`, `kcal: Double?`, `source` (`app` / `health(bundleID)`), `healthKitUUID: UUID?` (`#Unique`), `energySampleUUID: UUID?`, `creditDay` | Solo el agua llena el pilar de agua; lo demás suma kcal estimadas. |
| `MealLog` | `id`, `date`, `name`, `kcal: Double`, `protein/carbs/fat/fiber/sugar: Double?`, `method` (`repeat`, `text`, `voice`, `photo`, `manual`), `photoPath: String?` (ruta relativa), `aiModel: String?`, `confidence: String?`, `ingredients: [Ingredient]` (nombre + emoji), `userEdited: Bool`, `healthKitEnergyUUID: UUID?`, `creditDay` | "Repetir" y "Lo mismo que ayer" se derivan del historial agrupando por nombre normalizado (D-035). |
| `BodyMeasurement` | `id`, `date`, `kind: String` (`weight`, `bodyFat`, `waist`, `hip`, `chest`, `neck`, `height`; ampliable sin migración), `value: Double` en unidad canónica (kg, fracción 0 a 1, cm), `source`, `healthKitUUID: UUID?` (`#Unique`), `sessionID: UUID?` | Varios pesos el mismo día: se guardan todos; se muestra el primero de la mañana (D-010). |
| `MeasurementSession` | `id`, `date`, `photoPaths: [String]`, `note: String?` | Una sesión de cinta, con foto de progreso opcional. |
| `WorkoutRecord` | `id: UUID` (= UUID del `HKWorkout`), `start`, `end`, `activityType: Int`, `kcal: Double?`, `fitnessPlusCatalogID: String?`, `sourceBundle: String` (solo dato: el del watch cambia por aparato, D-063), `origin` (`health`; `gym` en el futuro) | Espejo local para que XP y logros no dependan de que Salud esté desbloqueado (D-037). |
| `DailyHealthSummary` | `day: LocalDay` (`#Unique`), `exerciseMinutes`, `activeKcal`, `basalKcal`, `updatedAt` | Caché de acumulados de Salud por día. |
| `GoalSet` | `id`, `effectiveFrom: LocalDay`, `targetWeightKg: Double?`, `targetDate: LocalDay?`, `kcalMin/kcalMax: Double?`, `waterMl: Double?`, `exerciseMinutes: Int?`, `proteinG: Double?`, `measurementTargets: [String: Double]` | **Versionado por fecha** (D-033): un día pasado se califica con las metas vigentes ese día; cambiar la meta hoy no reescribe tu historia. |
| `XPEvent` | `id`, `uniqueKey: String` (`#Unique`), `day: LocalDay`, `kind`, `amount: Int` (siempre mayor que 0), `sourceID: String` | Libro de XP reconciliable (D-034). |
| `StreakFreeze` | `id`, `earnedOn: LocalDay`, `usedOn: LocalDay?` | Comodines. |
| `AchievementUnlock` | `key: String` (`#Unique`), `unlockedAt: Date` | El catálogo de logros vive en código. |
| `HealthSyncState` | `typeKey: String` (`#Unique`), `anchor: Data`, `lastSync: Date` | Una ancla por tipo de Salud. |
| `ProcessedCommand` | `id: UUID` (`#Unique`), `receivedAt: Date` | Evita aplicar dos veces un comando del watch o de un intent. |
| `StoreMarker` | `key: String` (`#Unique`), `text: String?`, `date: Date?` | Datos sueltos de la base: última zona horaria vista y última vez que se asentó (D-059, D-065). |

**Cómo se guarda (D-065):** cada `LocalDay` como entero `20261109` (campos `...Key`) y cada estado o tipo como texto (`...Raw`), porque los filtros de SwiftData trabajan bien con números y textos. Implementado en `OrbitaData/Schema/OrbitaSchemaV1.swift`; los comandos del ayuno (asentar, fijar y ajustes del día) están en `FastingCommands`, un `@ModelActor`.

**`LocalDay`** es un valor `(año, mes, día)` y no un `Date` (D-025). Un `Date` es un instante: si guardas "medianoche del 9" y luego cambias de zona horaria, ese instante cae el 8 o el 10. Un `LocalDay` siempre es "el 9".

**Preferencias de interfaz** (háptica, minutos antes de la Live Activity, recordatorios) en `@AppStorage`. Las que necesitan widgets y watch viajan dentro del `SurfaceSnapshot`, no por `UserDefaults` compartidos.

---

## 3. Motor del ayuno (`OrbitaCore`)

```swift
struct FastingTimeline: Sendable {
    init(schedules: [ScheduleSpec], oneOffs: [OneOffSpec], records: [RecordSpec], calendar: Calendar)
    func occurrences(in interval: DateInterval) -> [FastOccurrence]
    func phase(at date: Date) -> Phase
    func transitions(after date: Date, limit: Int) -> [FastTransition]   // .fastStarts / .fastEnds
}

enum Phase: Sendable, Hashable {
    case noSchedule                                   // ningún ayuno por delante
    case fasting(FastOccurrence)                      // incluye inicio y fin efectivos (fin nil = "Sigo ayunando")
    case fastingExtended(FastOccurrence)              // plan de una vez de más de 24 h
    case window(until: Date, after: FastOccurrence?)  // after nil si aún no hubo ayuno
    case restDay(FastOccurrence)                      // "Hoy no ayuno"
}
```

Implementado en #12 (`OrbitaCore/Fasting/`). `ScheduleSpec`, `OneOffSpec` y `RecordSpec` son copias `Sendable` de los modelos, así el núcleo no conoce SwiftData. `FastOccurrence` trae `completion` (fracción del plan cumplida), `creditDay` y `pinnedAsActive()` para fijar el ayuno en curso (D-059). Los detalles que §3.1 no cubría están en D-060.

### 3.1 Reglas

| Regla | Detalle | Decisión |
|---|---|---|
| Arranque | Automático a la hora programada. No existe "empezar un ayuno desde cero". | D-004, D-005 |
| Empecé más tarde | Mueve el inicio a la hora real **y corre el fin** para conservar la duración. Ejemplo: plan 20:00 a 12:00; empiezas 21:00, el fin pasa a 13:00. | D-008 |
| Terminé antes | Fija `actualEnd`; crédito proporcional (14 de 16 h = 87.5%). | D-007 |
| Hoy no ayuno | `status = skipped`. Ni suma ni rompe la racha. | D-007, D-040 |
| Seguir después del plan | Si no tocas nada, el ayuno se da por completo al llegar al fin. Las horas extra se registran solo si las marcas ("Sigo ayunando"), para que el registro no invente ayunos que no hiciste. | D-041 |
| Ventana | **Una sola definición**: desde el fin efectivo del ayuno hasta el inicio de la siguiente ocurrencia. | D-026 |
| Día de crédito | El día local en que el ayuno **termina** (con su zona horaria de ese momento). | D-006 |
| Duración | Siempre segundos reales transcurridos (`end.timeIntervalSince(start)`), nunca horas de reloj. La noche del cambio de horario un 20:00 a 12:00 dura 15 o 17 h reales y así se cuenta. | D-006 |
| Zona horaria | El horario es flotante; al empezar, la ocurrencia se fija en instantes absolutos. Un ayuno en curso conserva su fin absoluto aunque viajes: la app lo fija como registro `active` al abrir, en el refresco de fondo y al cambiar de zona. | D-024, D-059 |
| Varios horarios | Uno por día de la semana como máximo; si el de hoy y el de mañana se enciman en el tiempo (por ejemplo 20:00 a 16:00 y el siguiente empieza 14:00), gana el que empezó y el siguiente se recorta al fin del anterior. | D-027 |

### 3.2 Todas las superficies usan esta función

Hoy, Ayuno, widgets, Live Activity, watch y complicaciones calculan la fase con `phase(at:)` a partir de las fechas que traen. **Ninguna superficie guarda "estado"** (D-026). Por eso un widget o el watch cambian de "ayuno" a "ventana" a la hora correcta aunque la app lleve horas cerrada.

---

## 4. Gamificación (`OrbitaCore`)

### 4.1 Principios (D-009, D-034)

- **Nunca castigar el registro.** No existen eventos de XP negativos. Lo que se pierde es un bono.
- **El XP se deriva de los hechos.** `ScoringEngine` es una función pura: recibe ayunos, comidas, agua, ejercicio, peso, medidas y las metas vigentes, y devuelve eventos con llave única. El libro (`XPEvent`) se **reconcilia** con ese resultado. Si corriges un dato (por ejemplo, un ayuno que en realidad fue de 14 h y no de 16), el XP de **ese hecho** se recalcula. No es un castigo: es que el registro sea honesto. (Aprobado en la revisión del plan.)
- **Pilares del día como indicadores lineales con marcas, nunca anillos** (D-011, regla de la HIG de Activity rings).

### 4.2 Tabla de XP (propuesta inicial; se calibra con escenarios dorados)

| Hecho | XP | Llave única | Tope |
|---|---|---|---|
| Ayuno del plan | 100 × fracción cumplida (100 al 100%) | `fast-<recordID>` | 1 por ocurrencia |
| Hora extra marcada | 10 por hora completa | `fast-extra-<recordID>` | 40 por ayuno |
| Comida registrada | 10 | `meal-<mealID>` | 30 por día (la comida pesa poco: D-013) |
| Calorías dentro del rango | 20 | `kcal-range-<día>` | 1 por día, al cerrar el día |
| Meta de agua | 20 | `water-goal-<día>` | 1 por día |
| Meta de minutos de ejercicio | 30 | `move-goal-<día>` | 1 por día |
| Entrenamiento | 1 por minuto | `workout-<uuid>` | 60 por día |
| Pesarte | 15 | `weigh-<día>` | 1 por día |
| Sesión de medidas | 40 | `measure-<sessionID>` | 1 por sesión |
| Respira con la luna completa | 10 | `breath-<día>-<n>` | 2 por día |
| Logro desbloqueado | según el logro | `ach-<key>` | 1 |

Un día típico completo ronda los 200 XP.

### 4.3 Niveles (luna en órbita)

XP acumulado necesario para llegar al nivel `n`: `T(n) = 250 × (n − 1) × n`. Nivel 2 = 500 XP (unos 3 días), nivel 5 = 5,000 (un mes), nivel 10 = 22,500 (unos 4 meses). Cada nivel = una vuelta completa de la luna. La curva vive en `OrbitaCore` con tests; se ajusta antes de M3 si los escenarios dorados lo piden.

### 4.4 Racha y comodines (D-040)

- **Racha principal = noches de ayuno cumplido** (100% del plan, o más). El indicador dice "12 NOCHES".
- "Hoy no ayuno" no suma ni rompe.
- Un ayuno cortado (menos del 100%) rompe la racha **salvo que haya un comodín**: se usa solo, y la app lo avisa ("Usaste un comodín: tu racha sigue intacta").
- Se gana **1 comodín por semana completa** (7 días seguidos sin romper), con un máximo de 2 guardados. Basado en lo que funciona en Duolingo: la racha "se dobla, no se rompe" [Fuente externa, ver brief III.2.3].
- Se guarda el récord. Los primeros 7 días se celebran más (es donde más se abandona).

### 4.5 Logros (catálogo inicial, en código)

Primer ayuno · 7 noches · 30 noches · 100 noches · primer ayuno de 18 h · primer ayuno de 20 h · semana perfecta (constelación completa) · 10 lunas completas ("Fases completas") · 30 días de agua · 10 entrenamientos · 10 entrenamientos de Fitness+ · primera sesión de medidas · 4 sesiones de medidas · primeros 5 kg (tendencia) · meta de peso alcanzada · 4 semanas en déficit.

---

## 5. Déficit y peso de tendencia (`OrbitaCore`)

### 5.1 Déficit calórico (D-014)

- **Gasto total del día** = `basalEnergyBurned` + `activeEnergyBurned` (ambos acumulativos [Docs Apple]).
- **Déficit** = gasto total − kcal consumidas (comidas + bebidas). Positivo = "En déficit: 420 kcal". Negativo = "Sin déficit: 150 kcal arriba" (color `move`, sin texto de juicio).
- **Hoy** se muestra como "hasta ahora" (el gasto basal sigue sumando todo el día); la calificación se hace con **ayer** y con la **semana** (lunes a domingo y últimos 7 días), que es lo que mueve el peso.
- Advertencia visible una vez en el onboarding de metas: ambos lados son estimaciones (la foto tiene error de ~40%; el gasto del watch también es estimado).

### 5.2 Peso de tendencia (D-042)

- **Peso del día** = el primer registro de la mañana (antes de las 12:00 locales); si no hay, el primero del día.
- **Tendencia** = promedio móvil exponencial: `T(hoy) = T(ant) + α × (peso − T(ant))`, con `α = 0.1` por día (valor de The Hacker's Diet [Fuente externa, **por verificar** antes de M6]). Si hay huecos de `Δ` días, se usa `α' = 1 − (1 − α)^Δ` para no sobrerreaccionar. La primera medición siembra la tendencia.
- **Ritmo** = pendiente de la tendencia en los últimos 14 días (kg por semana).
- **Proyección** = días hasta la meta al ritmo actual (solo si el ritmo va en la dirección de la meta).
- Con menos de 7 pesos se muestra "aún sin tendencia" (estado previsto en el brief).
- Relaciones: cintura/cadera y cintura/estatura. Estimación de % de grasa con la fórmula de la Marina de EE. UU. (cuello, cintura, cadera, estatura) como dato derivado y rotulado "estimado" [constantes **por verificar** en M6].

---

## 6. Espejo con Apple Salud (`OrbitaHealth`, D-030)

- **La base local es la fuente de verdad**; Salud es un espejo bidireccional.
- **Escribir:** al registrar, se guarda local y se escribe la muestra en Salud con metadatos propios; se guarda su UUID en el registro.
- **Leer:** una `HKAnchoredObjectQueryDescriptor` por tipo, con el ancla guardada en `HealthSyncState` [Docs Apple: iOS 15.4, watchOS 8.5]. La primera vez se lee en lotes desde ancla `nil`.
  - Alta de **otra fuente** → se importa (la llave única `healthKitUUID` impide duplicar).
  - Alta de **nuestra fuente** → se salta (ya existe local).
  - **Baja** → se borra el registro local ligado a ese UUID.
  - Ojo: el ejemplo oficial de lotes usa `&&` donde debería ir `||` para seguir leyendo; no copiarlo tal cual.
- **Cuándo corre:** al abrir, al volver a primer plano y **cada vez que Salud avisa** (S5, D-062). Una `HKObserverQuery` por tipo, creada al arrancar la app y solo con permiso, con `enableBackgroundDelivery` (entitlement `com.apple.developer.healthkit.background-delivery`, que la cuenta gratuita firma). El aviso solo dice "algo cambió": se lee por anclas ese tipo y, si hubo cambios, se publica (§7.1). Siempre se llama al `completion` de Salud.
  - Frecuencia propuesta: `.immediate` para agua, comida, peso, medidas y entrenamientos; `.hourly` para energía y minutos de ejercicio.
  - Con el iPhone bloqueado, el aviso llega al desbloquear. Salud despierta la app aunque la hayas cerrado a la fuerza.
- **Tipos:**

| Tipo | Lectura | Escritura | Uso |
|---|---|---|---|
| `dietaryWater` | sí | sí | Agua |
| `dietaryEnergyConsumed` | sí | sí | Comida y bebidas |
| `dietaryProtein` | sí | sí | Meta opcional de proteína |
| `bodyMass`, `bodyFatPercentage`, `waistCircumference`, `height` | sí | sí | Cuerpo |
| `activeEnergyBurned`, `basalEnergyBurned` | sí | no | Déficit |
| `appleExerciseTime` | sí | no | Pilar de Movimiento (minutos completos a intensidad de caminata rápida, los registra el watch [Docs Apple]) |
| `HKWorkoutType` | sí | no | Entrenamientos y Fitness+ |

- **Fitness+:** un entrenamiento es de Fitness+ si trae `HKMetadataKeyAppleFitnessPlusCatalogIdentifier` ("only exists if the workout was completed in Fitness+" [Docs Apple: iOS 18.2]). Confirmado con S6 (D-063): la clave es la única señal confiable; todos los entrenamientos vienen del watch con el mismo bundle (`com.apple.health.<UUID del aparato>`), sean de Fitness+ o manuales. Un `HKWorkout` es un entrenamiento aunque traiga muchas `workoutActivities` (los de fuerza traen una por serie).
- **Historial recortado (iOS 27, D-063):** la persona puede compartir solo los últimos 30 días. Tras pedir permiso, `earliestAuthorizedSampleDate(for:)` dice desde cuándo se lee cada tipo [Docs Apple]. Lo anterior es desconocido, no vacío: tendencias y logros trabajan con lo que se ve, y lo ya importado se queda (D-037).
- Cadera, pecho, cuello y ayunos no existen en Salud: viven solo en la app.

---

## 7. Sincronización entre superficies (D-026 a D-032)

### 7.1 Un solo camino para cada cambio

```
Vista / App Intent / acción de notificación / comando del watch
   └─► Comando (OrbitaData): valida, guarda, asienta lo pendiente
          └─► StatePublisher.publish(reason:)   (coalesce: varios cambios seguidos = una publicación)
                 ├─► SurfaceSnapshot → archivo en el App Group → WidgetCenter.reloadTimelines
                 ├─► LiveActivityScheduler.reconcile(snapshot)
                 ├─► NotificationScheduler.reconcile(snapshot)
                 └─► WatchBridge.send(snapshot)  (updateApplicationContext)
```

- **Ninguna vista publica directamente** ni llama a la Live Activity o al widget.
- Además de tras cada comando, se publica al abrir la app, al volver a primer plano, después de cada importación de Salud y en un `BGAppRefreshTask` cuando iOS lo corre (S4, D-061). Ese refresco es una oportunidad, no una cita: nada que tenga hora depende de él. Desde el refresco se pide el siguiente; al pasar a segundo plano, solo si no hay uno pendiente.

### 7.2 `SurfaceSnapshot` (D-028)

Un solo DTO (`nonisolated struct`, `Codable`, `Sendable`, con `version`) que reemplaza los tres DTOs copiados de la app vieja. Lleva:
- horarios, planes de una vez y ajustes de las ocurrencias cercanas, **para que cada superficie calcule `phase(at:)` sola**;
- pilares de hoy (agua, minutos de ejercicio, kcal), metas vigentes, déficit de ayer;
- racha, comodines, nivel, XP del nivel, constelación de la semana;
- unidades y textos ya localizados que el widget necesite;
- las próximas transiciones (para timelines de widgets y complicaciones).

Tests: ida y vuelta de `Codable`, lectura de versiones anteriores, y que el `ContentState` de la Live Activity (un subconjunto) no pase de 4 KB.

**Implementado en #22 (D-074):** `SurfaceSnapshot` y `SnapshotStore` en `OrbitaSurface` (archivo `surface-snapshot.json` del App Group, escrito de forma atómica) y `StatePublisher` en la app, una pasada a la vez. Por ahora lleva la parte del ayuno (horarios, planes, ayunos asentados cercanos y 16 cambios próximos); racha, nivel y pilares llegan como campos opcionales en M3 y M4. Los avisos se calculan desde el snapshot. Live Activity (#24) y watch (#50) quedan marcados dentro de la pasada. El refresco en segundo plano es `BackgroundRefresh`.

### 7.3 Live Activity programada (D-031)

Confirmado [Docs Apple]: `Activity.request(attributes:content:pushType:style:alertConfiguration:start:)` existe desde iOS 26.0, "the system starts the Live Activity at the specified date, even if the app is in the background", exige `alertConfiguration`, queda en estado `pending` mientras espera, y **las programadas cuentan para el límite de actividades simultáneas**.

Diseño:
- En cada `reconcile`, por cada transición de las próximas horas (inicio de ayuno y apertura de ventana): `request(... start: transición − 30 min)` (minutos configurables, P10.1).
- `staleDate = transición` (D-076; D-031 decía + 15 min); la vista muestra el estado posterior ("Tu ventana está abierta") cuando el sistema la marca desactualizada, sin depender de `Date()`.
- Contenido: cuenta regresiva (`Text(timerInterval:)`), fase y racha (P10.2).
- El aviso de inicio (`alertConfiguration`) **es** el recordatorio de los 30 minutos: no hay notificación duplicada de ese cambio (P14).
- `reconcile` termina las actividades que ya no correspondan (por un ajuste del día) y nunca programa más de las que permite el límite.
- **Resultado del spike S1 (D-031):** funciona con la cuenta gratuita aunque la app esté cerrada. El sistema **no** la cierra en `staleDate` y un `end` sobre una actividad `pending` la cancela, así que:
  - `reconcile` pide solo con la app en primer plano, una actividad por transición, **4 como máximo** entre `pending` y activas (el límite es 5).
  - La cuenta regresiva usa `Text(timerInterval:countsDown:)`, que se detiene en cero.
  - Al desactualizarse, la vista muestra el estado nuevo con un botón "Listo" (`LiveActivityIntent`) que la termina sin abrir la app; `reconcile` termina las desactualizadas, también desde el refresco en segundo plano, que llega cuando iOS quiere (S4, D-061).
- **Implementado en #24 (D-076):** `LiveActivityPlan` en `OrbitaCore` decide qué cambios llevan actividad y qué terminar, actualizar o pedir; `LiveActivityScheduler` en la app lo ejecuta dentro de la pasada de `StatePublisher` y entrega a los avisos los cambios que ya cubre (`liveActivityCovers`, por cambio). `staleDate` es la hora del cambio y la actividad se termina 15 min después. Las vistas (`FastActivityGlance`) viven en `OrbitaDesign`; "Listo" es `EndFastActivityIntent` en `OrbitaIntents`. La racha va vacía hasta #29.

### 7.4 Notificaciones locales (D-032)

- Ventana móvil de **7 días** con un tope propio de **48** pendientes (D-064). iOS acepta 64 por app, pero al pasarse se queda con los **últimos programados**, no con los más próximos, y no da error (S7).
- En cada `publish()`: `OrbitaCore` calcula el conjunto deseado con identificadores estables (tipo y fecha); el adaptador borra solo los nuestros que ya no van y programa los deseados encima (el mismo identificador reemplaza), del más lejano al más cercano y los que se repiten al final.
- Antes de programar se lee el permiso; sin `.authorized`, `.provisional` o `.ephemeral` no se intenta (`add` fallaría).
- **Implementado en #21 (D-072):** `FastReminderPlan` y `ReminderReconciler` en `OrbitaCore`; el adaptador `NotificationCenterScheduler` y el delegado en la app. Identificadores `orbita.fast.<tipo>.<slotKey>`. Un ayuno de horario sin asentar suena a la hora de reloj del lugar (`UNCalendarNotificationTrigger` sin zona); uno fijado o un plan de una vez, en su instante absoluto. Desde #22 reprograma `StatePublisher` en cada pasada (D-074).
- Mapa de avisos (P14):

| Aviso | Quién lo da |
|---|---|
| 30 min antes de empezar el ayuno ("Última llamada") | Live Activity (si está activa); si la desactivas, notificación local |
| 30 min antes de abrir la ventana | Live Activity; si no, notificación |
| Momento exacto de fin del ayuno ("¡Ayuno completo!") | Notificación local (es otro momento: no duplica) |
| Peso (mañana) | Notificación local diaria |
| Medidas (cada 2 semanas, día y hora fijos) | Notificación local |
| Agua (si vas atrasado a cierta hora) | Notificación programada en cada `publish()` y cancelada al alcanzar el ritmo |
| Racha en riesgo | Va dentro del aviso de "Última llamada" (no se manda aparte) |
| Logro desbloqueado | Solo dentro de la app |

- Las acciones de notificación llaman a los mismos comandos, sin abrir la app: "Empecé más tarde" en "Última llamada" y "Terminar ahora" en "Tu ventana abre pronto" (D-072).

### 7.5 App Intents (`OrbitaIntents`, D-029)

`EndFastNow`, `StartedLate(at:)`, `SkipToday`, `LogWater(ml:)`, `ShowFastLiveActivity` (`LiveActivityIntent`). Se usan desde widgets interactivos, controles del Centro de Control, la Live Activity, Atajos y Siri. Cada `perform()` llama a un comando y termina en `publish()`. **Por verificar al construir M2:** en qué proceso corre cada intent según desde dónde se dispare; por eso el store vive en el App Group (funciona en cualquiera de los dos).

**Implementado en #25 (D-077):** `EndFastNowIntent`, `StartedLateIntent`, `SkipTodayIntent` y `ShowFastLiveActivityIntent` en `OrbitaIntents`, todos `LiveActivityIntent` con `supportedModes = .background`, así corren en el proceso de la app [Docs Apple]. Llegan al publicador por `IntentHost`, que la app registra con `AppDependencyManager`. Deciden con `FastIntentPlan` (`OrbitaCore`, la misma regla que la pestaña Ayuno) y contestan con texto en los casos raros. "Mostrar" pide la actividad del siguiente cambio en lugar de la programada. App Shortcuts en la app (`OrbitaShortcuts`). `LogWater(ml:)` pasa a #35. La bitácora `intents.json` (pestaña Live Activity en Debug) anota proceso y modo de cada intent.

### 7.6 Watch (D-044)

- Recibe el `SurfaceSnapshot` por `updateApplicationContext`, lo guarda en un archivo y **calcula la fase localmente** con `OrbitaCore`. Nunca se queda en "En ayuno 0:00".
- **Comandos** con id único: `sendMessage` si el iPhone está alcanzable; si no, `transferUserInfo`, que "queued on the other device and delivered in the order in which they were sent" [Docs Apple]. El watch muestra el cambio de forma optimista mientras tanto.
- El iPhone aplica cada comando una sola vez (`ProcessedCommand`), **responde de inmediato sin esperar a Salud** y después publica.
- Las complicaciones leen el snapshot desde el App Group del watch. Probado con cuenta gratuita en el Ultra 1 (spike S2, D-044): la app pide `WidgetCenter.reloadTimelines(ofKind:)` al guardar y la carátula se actualiza al instante.
- `transferUserInfo` **no funciona en el simulador** [Docs Apple]: se prueba con tus dispositivos.

### 7.7 Concurrencia (D-021)

- DTOs compartidos y `Shape` declarados `nonisolated` (aprendizaje del prototipo: con aislamiento por defecto en `MainActor`, SwiftUI dibuja las figuras fuera del hilo principal).
- Delegados de WatchConnectivity y HealthKit `nonisolated`, que saltan al `MainActor` para tocar estado de interfaz.
- Nada de `@unchecked Sendable` sin un comentario que explique por qué es seguro.

---

## 8. Comida con IA (`OrbitaAI`, D-036)

- **Modelo por defecto: `claude-sonnet-5-5`** ($2 / $10 por millón de tokens de entrada / salida; ~1.2¢ por foto estimado). El modelo es un **ajuste** en la app, no una constante.
- En M4 se hace una prueba con unas 20 fotos tuyas de comidas conocidas, comparando Sonnet 5.5 contra `claude-haiku-5-5` ($0.10 / $0.50, unas 20 veces más barato). Si Haiku sale parecido, se cambia el valor por defecto. **Por verificar** con la API de modelos que Haiku 5.5 acepta imágenes.
- HTTP directo con `URLSession` (Swift no tiene SDK oficial de Anthropic). Structured Outputs con `output_config.format` (`json_schema`). Versión de API `2026-10-21` (no acepta `temperature`). Para respuestas rápidas en Sonnet 5.5, `thinking: {type: "between_tools"}`. Manejar `stop_reason: "refusal"` con un mensaje claro.
- Registro en **3 toques o menos** (D-035): repetir (1 a 2 toques), describir con texto o voz y "Estimar con IA", foto, a mano. Resultado editable (platillo, ingredientes, reanalizar).
- La API key vive solo en Keychain. Sin clave, todo lo demás funciona (registro manual y repetir).
- Errores con su estado diseñado: sin red, sin clave, negativa, foto ilegible.

---

## 9. Sistema de movimiento y háptica (`OrbitaDesign`, D-038)

### 9.1 Tokens de movimiento

Ninguna vista escribe números de animación sueltos: usa un token. Cada token define su versión con Reduce Motion. Los valores iniciales salen del brief (I.4) y se afinan en device.

| Token | Uso | Animación (inicial) | Con Reduce Motion |
|---|---|---|---|
| `tap` | Respuesta al presionar | `.snappy(duration: 0.25)` + escala 0.97 | Solo opacidad |
| `reveal` | Entrada de contenido | `.smooth(duration: 0.45)` | Fundido de 0.2 s |
| `stagger` | Escalonado entre elementos | 0.04 s por índice | 0 |
| `numeric` | Números que ruedan | `.snappy` + `contentTransition(.numericText())` | Cambio directo |
| `phase` | Cielo de noche a día | `.easeInOut(duration: 1.5)` | Fundido de 0.4 s |
| `dialPreset` | Presets del dial | `.spring(duration: 0.35, bounce: 0.1)` | Directo |
| `starBirth` | Estrella nueva | `.spring(duration: 0.6, bounce: 0.3)` escala 0 a 1 | Aparece sin escala |
| `levelUp` | Luna completa la órbita | Fotogramas clave (`KeyframeAnimator`), brillo 0.8 s | Fundido del número |
| `celebrate` | Amanecer al completar | `.spring(duration: 2.2, bounce: 0.15)`; XP rueda a los 0.9 s | Fundido de 0.4 s |
| `breath` | Respira con la luna | 4 s inhala, 4 s sostén, 6 s exhala; curvas con entrada y salida suaves | Luna llena fija + texto de la fase |

Reglas: nada lineal salvo un giro continuo; corto y cancelable; el movimiento nunca es el único canal de información [HIG]. Transiciones entre pantallas con zoom de navegación y `matchedGeometryEffect` donde haya continuidad.

### 9.2 Tokens de háptica

| Token | iPhone | Watch |
|---|---|---|
| `dialStep` | Selection (cada 5 min) | Click (por hora) |
| `logged` | Impact suave | Click |
| `goalReached` | Success | Up |
| `phaseStart` / `phaseEnd` | (aviso del sistema) | Start / Stop |
| `breathPhase` | Impact suave (Core Haptics en la respiración) | Up al inhalar, Down al exhalar |
| `levelUp` | Success | Success |
| `error` | Error | Failure |
| `retry` | | Retry (pendiente, #51) |

- En iPhone una sola API para la háptica general: `sensoryFeedback`. Core Haptics solo en la respiración. **No mezclar** generadores de UIKit con `sensoryFeedback` (en la app vieja eso apagó la háptica del dial).
- En el watch también `sensoryFeedback` (D-056): Click = `selection`, Up/Down = `increase`/`decrease`, Start/Stop = `start`/`stop`, Failure = `error`. `retry` se decide con la cola de comandos (#51). Probado en el Ultra 1: todos se distinguen y todos menos `selection` llevan sonido (D-056).
- Interruptor global en Ajustes.

### 9.3 Tokens de profundidad y luz (D-051)

`OrbitaDesign` incluye los tokens de la tabla "Profundidad y luz" del brief (I.2): `glow.arc`, `glow.sun`, `glow.star`, `glow.window`, `fill.gradient`, `glass.control`, `shadow.onSky` y `surface.flat`. El relieve vive en el cielo, el dial, los astros, el vidrio y los números grandes; las tarjetas de contenido no llevan sombras. Los avisos y errores usan el componente neutro "Aviso" (sin ámbar). Con Reduce Transparency el vidrio lo adapta el sistema; con Increase Contrast los resplandores bajan a la mitad, el borde de tarjetas pasa a `inkSecondary` y el texto secundario sobre el cielo sube a 90 % (D-055). En claro, los acentos (`window`, `water`, `move`, `good`) no se usan como texto.

### 9.4 Definición de terminado de toda historia de interfaz

Una historia con UI no se cierra sin:
1. Revisión en el **iPhone real** (y el watch si aplica).
2. Animaciones en cámara lenta (Xcode permite ralentizarlas).
3. Reduce Motion, Reduce Transparency e Increase Contrast.
4. Dynamic Type hasta tamaños AX.
5. VoiceOver (el dial y la cinta se ajustan con gestos).
6. Modo claro y oscuro, español e inglés.
7. Háptica sincronizada con el momento visual.
8. Tokens de profundidad y luz aplicados donde corresponde, comparados con las capturas del prototipo.

---

## 10. Privacidad y seguridad

- API key de Claude solo en Keychain (accesible tras el primer desbloqueo).
- Fotos de comida y de progreso en el contenedor de la app, con protección de archivos; nunca en el respaldo sin pedírtelo.
- Bloqueo con Face ID opcional (`LocalAuthentication`, requiere `NSFaceIDUsageDescription`).
- Pantalla de bloqueo, widgets y Live Activity: nada sensible (ni peso ni fotos) [HIG].

---

## 11. Fases de entrega

Cada hito termina con la app **usable**. Las historias de abajo son candidatas: en la Fase 5 se convierten en issues con criterios de aceptación.

### M0 · Fundaciones y spikes

Objetivo: resolver los riesgos técnicos **antes** de construir encima.
- Repo, proyecto, `OrbitaKit` con sus librerías, Swift 6, String Catalog, `scripts/test.sh`.
- Tokens de color, tipografía, espacio, movimiento y háptica (sin pantallas aún).
- **Spikes en device** (cada uno termina con una nota en `DECISIONS.md`):
  - S1 · Live Activity programada con `start:` en tu iPhone 17 con cuenta gratuita: duplicados, aviso, cierre a los 15 min sin abrir la app.
  - S2 · App Group del watch y una complicación mínima con cuenta gratuita.
  - S3 · Xcode 27.2 instalando y depurando en tu Ultra 1 con watchOS 26.6.
  - S4 · `BGTaskScheduler` (refresco de fondo) con cuenta gratuita.
  - S5 · Entrega en segundo plano de Salud (entitlement) con cuenta gratuita.
  - S6 · Leer un entrenamiento real de Fitness+ y ver sus metadatos.
  - S7 · Límite real de notificaciones locales pendientes.

### M1 · Ayuno núcleo

Puedes ayunar con tu horario todos los días.
- `FastingTimeline` + `phase(at:)` con todos sus tests.
- Onboarding: bienvenida, horario con el dial (obligatorio), permisos en contexto.
- Editor de horarios (varios, días de la semana, aviso de conflicto) con `DialGeometry` + vista del dial.
- Hoy: cielo por fase, dial con el sol, cuenta regresiva, encabezado (racha y nivel en cero por ahora).
- Tab Ayuno: ayuno en curso, ajustes del día, línea de "qué hace tu cuerpo", nota.
- "Respira con la luna" (pantalla completa, háptica).
- Historial de ayunos (semana a semana, detalle, gráfica de 7 y 30 días).
  - **Implementado en #20 (D-073):** `FastHistory` y `PastFastEdit` en `OrbitaCore`; `history`, `editLimits`, `editFast`, `markNotFasted` y `markFasted` en `FastingCommands`. Se empuja desde Ayuno en un `NavigationStack`. Sin XP, estrella, agua ni respiraciones hasta M3 y M4.
- Notificaciones locales del ayuno.

### M2 · Superficies del ayuno

Ves y ajustas el ayuno sin abrir la app.
- `StatePublisher` + `SurfaceSnapshot`.
  - **Implementado en #22 (D-074).**
- Widgets de inicio (pequeño, mediano) y de pantalla de bloqueo (circular, rectangular), modo teñido y "vibrant".
  - **Implementado en #23 (D-075):** `GlanceTimeline` en `OrbitaCore` (pantallas exactas más una cada 10 minutos) y las vistas `FastGlance` en `OrbitaDesign`, que reusarán las complicaciones. Racha, agua y movimiento del mediano llegan con M3 y M4.
- Live Activity programada (o el respaldo, según S1); isla dinámica compacta, mínima y expandida.
  - **Implementado en #24 (D-076):** programada con `start:`, desactualizada a la hora del cambio con "Listo", vistas de bloqueo, isla y watch en `OrbitaDesign`.
- App Intents y control del Centro de Control.
  - **Intents implementados en #25 (D-077).**
  - **Controles implementados en #26 (D-078):** "Ayuno" (fase y hora fija del siguiente cambio; abre la pestaña Ayuno), "Terminar el ayuno" y "Mostrar el ayuno". `StatePublisher` los recarga en cada pasada porque un control no tiene línea de tiempo.

### M2.5 · Revisión de diseño

Lo que ya existe queda pulido y fácil de probar antes de construir encima. Hito agregado el 2026-12-25, en este orden:
- Estados de prueba con un botón (#93): la pestaña Pruebas, solo en Debug.
  - **Implementado en #93 (D-079).**
- Revisión de diseño de las pantallas de M1 y M2 (#91).
- Volver después de una ausencia (#92): qué pasa con los ayunos que nadie confirmó. Va antes de #27 porque con M3 darían XP y racha.

### M3 · Gamificación del ayuno

Motivación diaria desde el primer pilar.
- `ScoringEngine` con escenarios dorados; libro de XP reconciliable.
- Nivel (luna en órbita) y celebración de subida de nivel.
- Racha con estrellas en el cielo, comodines, récord, detalle de racha.
- Constelación de la semana y luna de la semana.
- Logros y pantalla de logros.
- Celebración de ayuno completo (amanecer).

### M4 · Agua, comida y déficit

Registras lo que comes y bebes y ves tu déficit.
- Barra de registro rápido (`tabViewBottomAccessory`, iOS 26 [Docs Apple]).
- Agua y bebidas con presets, deshacer, historial; espejo con Salud.
- Metas (`GoalSet`) en onboarding y Ajustes.
- Comida: repetir, texto, voz, foto con Claude, a mano; resultado editable; historial con fotos; prueba Sonnet 5.5 contra Haiku 5.5.
- Déficit diario y semanal (Hoy y Comida).
- Pilares de Agua y rango de comida en Hoy; XP de agua y comida.

### M5 · Ejercicio

El tercer pilar completo.
- Pilar de Movimiento con `appleExerciseTime`.
- Entrenamientos (lista del día y la semana), insignia Fitness+, XP por entrenamiento.
- Punto de conexión del gym (sección 12).

### M6 · Cuerpo

Seguimiento corporal completo.
- Peso: registro rápido, espejo con Salud, tendencia, ritmo, proyección; estados con 1 dato y con menos de 7.
- Guía de medidas: mapa "Órbitas del cuerpo", acercamiento de línea por medida, cinta deslizable con teclado alterno.
- Foto de progreso y comparación lado a lado.
- Relaciones cintura/cadera y cintura/estatura; % de grasa estimado.
- Bloqueo con Face ID.

### M7 · Watch

La usas desde la muñeca, con o sin el iPhone cerca.
- App del watch: Hoy con fase local, ajustes del día, agua con presets, Respira con la luna.
- Cola de comandos e idempotencia.
- Complicaciones (circular, rectangular, esquina; modo teñido).

### M8 · Respaldo y pulido

Versión 1 cerrada.
- Exportar e importar JSON versionado (incluye horarios; fotos opcionales en un archivo comprimido).
- Ajustes completos.
- Auditoría de accesibilidad y de movimiento en todas las pantallas.

### Backlog

Pantalla de ayuno extendido · comida por voz en el watch · editor de presets de bebida · "otra cantidad" en el watch · anclar macros a USDA FoodData Central · módulo de gym · logros adicionales.

---

## 12. Punto de conexión del gym (D-039)

Del repo `emilianorobles/gym` (revisado solo para esto): es una PWA con el plan en JSON e `id` de ejercicio estables; el descanso y las series los corre el **Apple Watch con entrenamientos nativos**, que ya llegan a Salud como `HKWorkout`; su rumbo es un registro atómico `{ejercicioId, fecha, serie, peso, reps}` y ya exporta JSON.

Lo que Órbita deja listo, sin construir el módulo:
- `WorkoutRecord.origin` admite `gym`.
- Protocolo `ExerciseSource` en `OrbitaCore`: hoy lo implementa solo Salud.
- Hoy ya funciona: tus entrenamientos de fuerza del watch entran como entrenamientos y dan XP.
- Futuro: una entidad `StrengthSet` (ejercicio, serie, peso, reps) importada del JSON del gym y ligada al `WorkoutRecord` que se empalme en tiempo. Requiere una migración V1 a V2, que el plan de versiones ya contempla.

---

## 13. Estrategia de pruebas (D-043)

| Capa | Herramienta | Qué cubre |
|---|---|---|
| `OrbitaCore` | Swift Testing, `swift test` en macOS (segundos) | Toda la lógica de fechas, puntos y métricas |
| `OrbitaData` | Swift Testing con contenedor SwiftData en memoria | Comandos, asentar idempotente, migraciones |
| `OrbitaHealth` | `HealthStoreClient` falso | Deduplicación por UUID, salto de fuente propia, borrados, anclas |
| `OrbitaSurface` | Swift Testing | `Codable`, versiones, tamaño del `ContentState` |
| Schedulers | Programadores falsos | `reconcile` de Live Activity y notificaciones |
| UI | Previews con fixtures de cada estado; pocas pruebas de UI (onboarding, ajuste del día) | Estados vacíos, error, datos reales |
| Device | Checklist por historia, con los estados de la pestaña Pruebas (D-079) | Live Activity, watch, háptica, movimiento |

**Reglas:** el reloj, el calendario y la zona horaria siempre se inyectan; ningún test depende de la hora real.

**Casos obligatorios (tablas parametrizadas):**
- **Duraciones:** 12 h, 14 h, 16 h, 18 h, 20 h, 23 h 55 min; planes de una vez de 36 y 48 h.
- **Medianoche:** ayuno que cruza la medianoche; día de crédito = día en que termina; ventana que cruza la medianoche.
- **Zonas horarias:** viajar con un ayuno en curso (conserva su fin absoluto); horario flotante en otra zona.
- **Horario de verano:** America/New_York y Europe/Madrid, en el salto de primavera y el de otoño (tu zona America/Mexico_City ya no tiene horario de verano, pero viajes sí).
- **Ajustes del día:** empecé más tarde (corre el fin), terminé antes (crédito parcial), hoy no ayuno, sigo ayunando.
- **Horarios:** varios por semana, conflicto, recorte cuando se enciman.
- **Puntos y rachas:** escenarios dorados de 30 a 60 días (JSON) con XP, nivel, racha, comodines ganados y usados, logros; corrección de un dato pasado recalcula el XP y nunca deja eventos negativos.
- **Peso de tendencia:** siembra, huecos de días, varios pesos el mismo día (gana el primero de la mañana), menos de 7 datos.
- **Déficit:** día parcial, semana, faltan datos de Salud.

**Ejecución:** `scripts/test.sh` revisa que `OrbitaCore` solo importe Foundation, que no haya rayas largas, corre los tests del paquete y compila los 4 targets. GitHub Actions corre `scripts/test.sh --paquete` en cada PR, en la imagen `xcode-27` (D-054).

---

## 14. Pendientes por verificar

| Tema | Cuándo |
|---|---|
| ~~Live Activity programada en device, duplicados y cierre sin abrir la app~~ | Resuelto en S1 (D-031) |
| ~~App Group y complicaciones del watch con cuenta gratuita~~ | Resuelto en S2 (D-044) |
| ~~Xcode 27.2 depurando watchOS 26.6~~ | Resuelto en S3 (D-058) |
| ~~`BGTaskScheduler` con cuenta gratuita~~ | Resuelto en S4 (D-061) |
| ~~Entrega en segundo plano de Salud con cuenta gratuita~~ | Resuelto en S5 (D-062) |
| ~~Metadatos reales de Fitness+~~ | Resuelto en S6 (D-063) |
| ~~Límite de notificaciones locales pendientes~~ | Resuelto en S7 (D-064) |
| ~~Proceso en el que corre cada App Intent~~ | Resuelto en #25 (D-077) |
| ~~Nombre exacto de los tipos de controles de WidgetKit~~ | Resuelto en #26 (D-078) |
| Haiku 5.5 con imágenes (API de modelos) | M4 |
| Factor `α` del peso de tendencia | M6 |
| Constantes de la fórmula de la Marina; protocolo de cintura (ombligo u OMS) y de pecho | M6 |

---

## 15. Fuentes

- `Activity.request(...start:)`: https://developer.apple.com/documentation/activitykit/activity/request(attributes:content:pushtype:style:alertconfiguration:start:)
- `LiveActivityIntent`: https://developer.apple.com/documentation/appintents/liveactivityintent
- `ActivityContent`: https://developer.apple.com/documentation/activitykit/activitycontent
- HIG Live Activities: https://developer.apple.com/design/human-interface-guidelines/live-activities
- `HKAnchoredObjectQueryDescriptor`: https://developer.apple.com/documentation/healthkit/hkanchoredobjectquerydescriptor
- `basalEnergyBurned`: https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier/basalenergyburned
- `appleExerciseTime`: https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier/appleexercisetime
- `HKMetadataKeyAppleFitnessPlusCatalogIdentifier`: https://developer.apple.com/documentation/healthkit/hkmetadatakeyapplefitnesspluscatalogidentifier
- `enableBackgroundDelivery`: https://developer.apple.com/documentation/healthkit/hkhealthstore/enablebackgrounddelivery(for:frequency:withcompletion:)
- `transferUserInfo(_:)`: https://developer.apple.com/documentation/watchconnectivity/wcsession/transferuserinfo(_:)
- `#Unique`: https://developer.apple.com/documentation/swiftdata/unique(_:)
- `tabViewBottomAccessory(content:)`: https://developer.apple.com/documentation/swiftui/view/tabviewbottomaccessory(content:)
- WidgetKit (controles y complicaciones): https://developer.apple.com/documentation/widgetkit
- Repo de gym: https://github.com/emilianorobles/gym (`CONTEXTO.md`)
