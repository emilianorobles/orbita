# Auditoría de FastTrack ("Marea")

Fecha: 2026-11-08. Alcance: repo completo en `main` (`61bfa92`), sin modificar código.
Este documento es el entregable de la **Fase 1** del relanzamiento. Las reglas de la filosofía anterior ("no gamificar", "sin metas", "sin juicio") que aparecen en `CLAUDE.md`, `PLAN.md` y `DESIGN.md` **ya no rigen**; aquí se documentan solo como dependencias a retirar.

## Leyenda de evidencia

| Etiqueta | Significado |
|---|---|
| **[Compilado]** | Lo confirmé compilando con `xcodebuild` |
| **[Corrido]** | Lo observé corriendo la app en el simulador |
| **[Leído]** | Lo confirmé leyendo el código, docs o `git log` (con archivo:línea) |
| **[Docs Apple]** | Lo confirmé en la documentación oficial de Apple |
| **[Deducido]** | Razonamiento sobre código o comportamiento de iOS que **no** ejecuté |

Todas las rutas son relativas a la raíz del repo. `FastTrack/...` es el target iOS, `MareaWidgets/...` la extensión, `MareaWatch Watch App/...` el watch.

---

## 1. Resumen ejecutivo

- **Compila** sin errores el app iOS, la extensión de widgets/Live Activity, el app del watch y los bundles de test. **[Compilado]** 6 warnings únicos, todos menores (sección 7).
- **Corre** en el simulador iOS 26.5 y abre en la tab "Hoy". **[Corrido]** Los tests no se pudieron ejecutar por un problema de entorno de Xcode (sección 7.1), pero sí compilan.
- La app es **amplia y bastante pulida en iPhone** (ayuno con programación/backdate, dial circular, agua con HealthKit, comidas con IA, dashboard, widgets, watch), ~14.4k líneas de Swift sin dependencias externas.
- **Las Live Activities fallan por diseño, no por un bug aislado**: se piden una sola vez, nunca se recrean, no sobreviven el límite de 8 h de iOS, no cambian de "ayuno" a "ventana" sin abrir la app, y los inicios desde background (watch, acción de notificación) fallan en silencio. **[Leído + Docs Apple]**
- **El watch es un espejo pasivo**: dibuja el último estado que mandó el iPhone y no se re-evalúa con la hora; toda acción exige el iPhone alcanzable. **[Leído]**
- **No hay una fuente de verdad del estado del ayuno**: al menos 7 lugares derivan "ayunando / ventana / idle", con dos significados distintos de "ventana de comida". **[Leído]**
- **Lo nuevo que pides no existe**: no hay ejercicio (solo se lee `activeEnergyBurned`), ni peso, ni medidas, ni gamificación, ni App Intents. **[Leído]**
- **Tests casi nulos**: solo el backup JSON tiene 7 tests reales; la lógica de fechas, programación y ventana no tiene ninguno. **[Leído]**
- **Recomendación: repo nuevo**, portando a mano 4 piezas concretas (dial circular, cliente de Claude, wrappers de HealthKit, lógica pura de programación) y un importador del backup JSON v4. Detalle y criterios en la sección 11.

---

## 2. Metodología

1. Lectura completa del código de los 5 targets, los `Info.plist`, entitlements, `project.pbxproj`, los 4 `.md` y el historial de git (52 commits). Usé 3 subagentes de lectura en paralelo (app iOS; Live Activity/widgets/watch; salud del proyecto) y verifiqué a mano los hallazgos críticos.
2. Compilación con Xcode 27.2 (`DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`, porque `xcode-select` apunta a Command Line Tools):
   - `xcodebuild -scheme FastTrack -destination 'generic/platform=iOS Simulator' build` → **BUILD SUCCEEDED**
   - `xcodebuild -scheme "MareaWatch Watch App" -destination 'generic/platform=watchOS Simulator' build` → **BUILD SUCCEEDED**
   - `xcodebuild ... build-for-testing` → **TEST BUILD SUCCEEDED**
3. Ejecución con `xcrun simctl` (boot, install, launch) en iPhone 17 Pro, iOS 26.5, y captura con `xcrun simctl io ... screenshot`. No manejé la UI con clics.
4. Inspección de **solo lectura** de una copia del store de SwiftData que ya existía en ese simulador (de junio) para confirmar el esquema real en SQLite.
5. Verificación de comportamiento de plataforma (ActivityKit, WatchConnectivity) en la documentación oficial de Apple.

---

## 3. Inventario de funcionalidades y estado

Estados: **Funciona** · **Parcial** (funciona con fallas conocidas) · **Rota** · **Sin usar** (código muerto) · **A medio** (empezado o solo planeado).

### 3.1 Estructura general

| Elemento | Detalle | Estado | Evidencia |
|---|---|---|---|
| Tabs | Hoy → Ayuno → Comida → Agua, Hoy por defecto | Funciona | `FastTrack/Views/RootTabView.swift:52-72` **[Leído]**, captura en simulador **[Corrido]** |
| Tinte de tab bar | Cálido en ventana, por tipo de bebida en Agua | Funciona | `RootTabView.swift:37-49` **[Leído]** |
| Arranque | Registra defaults, siembra protocolos, activa WatchConnectivity, delegate de notificaciones | Funciona | `FastTrack/FastTrackApp.swift:22-24` **[Leído]** |
| Al volver a foreground | Auto-confirma ayunos programados, refresca widget, Live Activity y watch | Parcial (ver RC3: el refresco corre antes de crear la sesión) | `RootTabView.swift:83-99` **[Leído]** |

### 3.2 Hoy (dashboard)

| Funcionalidad | Estado | Evidencia |
|---|---|---|
| Card "Resumen": Dentro (kcal consumidas HK), Fuera (energía activa HK), Agua (max local/HK) | Funciona | `Views/Today/TodayView.swift:277-321` **[Leído]** |
| Estado vacío "Conecta Apple Salud…" | Parcial: aparece aunque haya registros locales si HK no da datos | `TodayView.swift:278-285` **[Leído]**, visto en simulador **[Corrido]** |
| Card Ayuno (activo con anillo / ventana / idle) | Parcial: "ventana" usa una definición distinta al resto de la app | `TodayView.swift:95-102, 147-158` **[Leído]** |
| Card Comida (nº comidas y ~kcal de hoy) | Funciona | `TodayView.swift:87` **[Leído]** |
| Card Agua (total del día) | Funciona | `TodayView.swift:241` **[Leído]** |

### 3.3 Ayuno: sesión, programación y backdate

| Funcionalidad | Estado | Evidencia |
|---|---|---|
| Protocolos 16:8, 18:6, 20:4, Custom (sembrados) | Funciona | `Persistence/PersistenceController.swift:82-96` **[Leído]**; 4 filas en el store **[Leído]** |
| Protocolo custom (stepper 1-23 h) | Funciona | `Views/Fasting/CustomProtocolEditorView.swift` **[Leído]** |
| Inicio manual (drawer arrastrable con lista de protocolos) | Funciona; efecto lateral: cambia el protocolo default global | `Views/Fasting/ManualStartDrawer.swift:15-176`, `FastingIdleView.swift:217-221` **[Leído]** |
| Vista activa: anillo, cuenta regresiva, %, chip de estado, hora de cierre de ventana | Funciona | `Views/Fasting/FastingActiveView.swift:114, 143` **[Leído]** |
| Terminar ayuno (con confirmación) | Funciona | `FastingView.swift:62` → `FastingScheduleService.endActiveFast` **[Leído]** |
| Corregir hora de inicio / tiempos | Parcial: pierde los minutos extra del horario y no refresca Live Activity ni widget | `Services/FastingSessionEditing.swift:93-95` **[Leído]** |
| Horarios recurrentes (`FastingSchedule`: hora, duración en minutos, días, rango de fechas, pausa, saltar días) | Funciona | `Models/FastingSchedule.swift:22-62`, `Views/Fasting/ScheduleEditorView.swift` **[Leído]** |
| Gestor de horarios (sheet desde Ajustes) | Funciona (bug de congelamiento ya resuelto con sheet) | `ScheduleManagerView.swift`, `SettingsView.swift:88-99`; commits `ee99396`, `2b4f4b7` **[Leído]** |
| Banner "programado hoy": upcoming / reconcile ("Iniciar desde las X") / alreadyEnded ("Registrarlo como completado") / "Saltar hoy" | Funciona | `Views/Fasting/ScheduledTodayBanner.swift:46-114` **[Leído]** |
| **Backdate**: crear la sesión con inicio en la hora programada aunque se confirme después | Funciona | `FastingScheduleService.createSession` `:232-281` **[Leído]** |
| Auto-inicio de ayunos programados (toggle) | Funciona al abrir la app; no publica a Live Activity/widget | `FastingScheduleService.autoConfirmIfNeeded :398`, `RootTabView.swift:83,93` **[Leído]** |
| Hitos corporales ("qué hace tu cuerpo", 0/3/8/12/16/18/24 h) | Funciona | `Models/BodyMilestone.swift`, `Views/Fasting/BodyMilestonesView.swift` **[Leído]** |
| Historial de ayunos (lista, detalle, nota, borrar) | Funciona; borrar no refresca widget | `Views/Fasting/FastingHistoryView.swift:49-194` **[Leído]** |
| Dos idle views (sin programa / programado hoy) | Funciona | `FastingIdleView.swift:111-213` **[Leído]** |

### 3.4 Editor circular (`FastingWindowDial`)

Funciona. Detalle completo en la sección 9. `Views/Components/FastingWindowDial.swift` (428 líneas). **[Leído]**

### 3.5 Notificaciones locales

| Funcionalidad | Estado | Evidencia |
|---|---|---|
| Aviso de fin de ayuno (`fast-end-<uuid>`) | Funciona | `Services/NotificationManager.swift:16-46` **[Leído]** |
| Recordatorio de ayuno programado con acción "Iniciar ayuno" (categoría `SCHEDULED_FAST`) | Parcial: se programan solo los **próximos 14 días** y solo al guardar o pausar un horario; nada los reprograma al abrir la app | `NotificationManager.swift:78-126`; llamadas en `ScheduleEditorView.swift:242`, `ScheduleManagerView.swift:155` **[Leído]** |
| Acción "Iniciar ayuno" desde la notificación sin abrir la app | Parcial: crea la sesión en background, pero no puede iniciar Live Activity (ver RC3) | `NotificationManager.swift:88-92` (`options: []`), `FastingScheduleService.startFromReminder :416` **[Leído]** |

### 3.6 Agua y bebidas

| Funcionalidad | Estado | Evidencia |
|---|---|---|
| Tab Agua con marea que sube, sin meta | Funciona | `Views/Water/WaterView.swift:100-103` **[Leído]** |
| Presets por tipo con íconos dibujados a mano | Funciona | `Models/DrinkKind.swift`, `Views/Water/DrinkContainerIcon.swift` (11 glyphs) **[Leído]** |
| Tipos: agua, café, refresco, jugo, cerveza; kcal estimadas por ml | Funciona | `DrinkKind.swift` **[Leído]** |
| "Otra cantidad" (alert con TextField) y "Deshacer" | Funciona | `WaterView.swift:141-148, 288` **[Leído]** |
| Escritura a HealthKit (`dietaryWater` o `dietaryEnergyConsumed`) | Funciona | `Services/WaterService.swift:39-73` **[Leído]** |
| Reconciliación con agua externa (`max(local, HK)` + `HKObserverQuery` en foreground) | Funciona en la tab Agua y Hoy; Live Activity, widget y watch usan solo local | `WaterView.swift:63-71, 157-166`, `WaterService.localTotalMilliliters :169` **[Leído]** |
| Historial por día y detalle editable | Parcial: **abrir y cerrar** un registro no-agua lo reescribe en HealthKit (redondeo de kcal) | `WaterHistoryView.swift:233, 248-275` + `WaterService.update :105-153` **[Leído]** |
| Editor de presets | A medio (solo planeado) | `PLAN.md:305-306` **[Leído]** |

### 3.7 Comida (IA)

| Funcionalidad | Estado | Evidencia |
|---|---|---|
| Captura con cámara (`UIImagePickerController`) o galería (`PhotosPicker`) | Funciona (cámara solo en device) | `Views/Components/CameraPicker.swift`, `Views/Food/FoodView.swift:107-158` **[Leído]** |
| Análisis con Claude (`claude-sonnet-4-6`, visión, Structured Outputs) | Funciona | `Services/ClaudeMealScanner.swift:129-143, 352-401` **[Leído]** |
| Estimación solo-texto ("Estimar con IA") | Funciona | `ClaudeMealScanner.estimate :179`, `MealEditorView.swift:165-185` **[Leído]** |
| Ajustar platillo, editar ingredientes (agregar/excluir) y reanalizar | Funciona | `FoodView.swift:326-361` **[Leído]** |
| Tarjeta de resultado: anillo de macros, barra de nivel nutricional con nombres, chips de ingredientes con emoji, insights | Funciona | `MealNutritionView.swift`, `IngredientsView.swift` **[Leído]** |
| Entrada manual sin foto | Funciona | `MealEditorView.swift`, `Models/MealDraft.swift` **[Leído]** |
| Guardar (foto a disco, kcal a HealthKit) | Funciona | `Services/MealService.swift:46-93` **[Leído]**; 1 comida y carpeta `Meals/` en el store del simulador **[Leído]** |
| Historial de comidas y detalle (editar, borrar) | Funciona | `Views/Food/MealHistoryView.swift` **[Leído]** |
| API key en Keychain | Funciona | `Services/KeychainStore.swift`, `Views/Settings/APIKeyEditorView.swift` **[Leído]** |
| Anclar macros a USDA FoodData Central | A medio (solo idea) | `PLAN.md:354-355` **[Leído]** |

### 3.8 Energía y ejercicio

| Funcionalidad | Estado | Evidencia |
|---|---|---|
| Energía activa quemada (`activeEnergyBurned`, solo lectura) en "Fuera" | Funciona | `Services/HealthKitService.swift:238-260`, `TodayView.swift:140` **[Leído]** |
| Registro de ejercicio / entrenamientos (`HKWorkout`) | **No existe** | búsqueda sin resultados **[Leído]** |
| Fitness+ | **No existe** | búsqueda sin resultados **[Leído]** |

### 3.9 Antojo y respiración

| Funcionalidad | Estado | Evidencia |
|---|---|---|
| "Tengo ganas de comer": antojo vs hambre, frases, opción de terminar | Funciona | `Views/Fasting/CravingSupportView.swift`, `Models/CravingSupport.swift` **[Leído]** |
| Respiración guiada 4-4-6 con Core Haptics | Funciona | `BreathingExerciseView.swift`, `Services/BreathingHaptics.swift` **[Leído]** |

### 3.10 Onboarding y Ajustes

| Funcionalidad | Estado | Evidencia |
|---|---|---|
| Onboarding: 3 páginas, permisos de notificaciones y HealthKit, programar primer ayuno | Funciona | `Views/Onboarding/OnboardingView.swift` **[Leído]**; en el simulador no apareció porque `onboardingCompleted = true` en datos previos **[Corrido]** |
| Ajustes: backup, aviso de fin, Conectar con Salud, clave de Claude, protocolo default, horarios, auto-inicio, Live Activity on/off, referencia kcal, unidad de agua, ver intro, versión | Funciona | `Views/Settings/SettingsView.swift`, `Services/AppPreferences.swift:82-127` **[Leído]** |
| "Conectada" con Salud | Parcial: solo indica que se mostró el prompt, no que hay permiso | `AppPreferences.healthKitAuthorizationRequested` **[Leído]** |
| Borrar todos los datos | No existe | **[Leído]** |

### 3.11 Backup JSON

| Funcionalidad | Estado | Evidencia |
|---|---|---|
| Exportar/importar (share sheet), formato v4, upsert por `id` | Funciona; 7 tests | `Services/BackupService.swift:26, 47-148`, `FastTrackTests/BackupServiceTests.swift` **[Leído]** |
| Incluye horarios (`FastingSchedule`) | **No** | `BackupService.swift:248-255` **[Leído]** |
| Incluye fotos de comidas | **No** (solo la ruta relativa) | **[Leído]** |
| Tras importar, refresca HealthKit/widget | **No** | **[Leído]** |

### 3.12 Live Activity, widgets y watch

| Funcionalidad | Estado | Evidencia |
|---|---|---|
| Live Activity (Lock Screen + Dynamic Island, 3 anillos, countdown, marea) | **Rota en uso real** (ver sección 4) | `MareaWidgets/FastingLiveActivity.swift`, `FastTrack/Services/LiveActivityManager.swift` **[Leído]** |
| Widget de inicio/Lock Screen (`systemSmall`, `systemMedium`, `accessoryCircular`, `accessoryRectangular`) vía App Group | Parcial: la ventana "nunca termina"; datos tan frescos como el último foreground | `MareaWidgets/FastingStatusWidget.swift:44-72`, `Models/WidgetSnapshot.swift` **[Leído]** |
| Watch: glance de "Hoy" (estado + Dentro/Fuera/Agua) | Parcial: no se re-evalúa con la hora | `MareaWatch Watch App/WatchTodayView.swift:87, 151` **[Leído]** |
| Watch: iniciar/terminar ayuno | Parcial: requiere iPhone alcanzable; inicio no crea Live Activity | `WatchConnectivityProvider.swift:41-44`, `WatchConnectivityManager.swift:103-140` **[Leído]** |
| Watch: registrar bebidas con presets y deshacer | Parcial: requiere iPhone alcanzable | `WatchDrinkView.swift` **[Leído]** |
| Watch: antojo + respiración con haptics de WatchKit | Funciona (local) | `WatchCravingView.swift` **[Leído]** |
| Complicaciones de carátula (4.2e) | A medio (solo planeado) | `PLAN.md:479-480` **[Leído]** |
| Comida por voz en el watch (4.2f) | A medio (solo planeado) | `PLAN.md:481-482` **[Leído]** |

### 3.13 Lo que no existe o solo estaba planeado

**No existe en el código** **[Leído]**:
- App Intents, Shortcuts o Siri.
- URL schemes o deep links (`widgetURL`, `onOpenURL`).
- Tareas en background (`BGTask`).
- Localización: el texto está escrito directo en español, sin String Catalog.
- Peso, medidas corporales, metas, rachas, puntos o logros.

**Solo planeado**:
- 4.2e: complicaciones.
- 4.2f: comida por voz en el watch.
- 4.4: alarmas con AlarmKit.
- "Momentos" (`PLAN.md:496-506`).
- Editor de presets de bebidas.
- "Otra cantidad" en el watch.
- Robustez de la Fase 3: reintentos, límite de costo y modo offline.
- Pulido del modo claro (`DESIGN.md:14`).

---

## 4. Live Activities y Watch: causas raíz y cómo se resolvería bien

### 4.1 Hechos de plataforma confirmados **[Docs Apple]**

- Una Live Activity "can be active for up to eight hours" y después puede quedarse en Lock Screen "for up to four additional hours" (máximo 12 h). Fuente: *Displaying live data with Live Activities* (ActivityKit).
- `Activity.request` se usa con la app en foreground; en background no se puede "unless you adopt AppIntents and start the Live Activity using a LiveActivityIntent". Fuente: `request(attributes:content:pushType:)`.
- Con `pushType: nil` la actividad "only receives updates from the app with the update(_:) function". Fuente: misma página.
- `staleDate`: al llegar, el sistema la considera desactualizada y el `ActivityState` cambia a `stale`. Fuente: `ActivityContent.staleDate`.
- `ContentState` no puede exceder 4 KB.
- `WCSession.sendMessage` desde el watch "wakes up the corresponding iOS app in the background"; desde iOS **no** despierta al watch. Fuente: `sendMessage(_:replyHandler:errorHandler:)`.
- `updateApplicationContext` reemplaza el diccionario anterior y se entrega "when the opportunity arises", sin garantía de tiempo. Fuente: `updateApplicationContext(_:)`.
- **No confirmé** en las páginas leídas: "push-to-start" por nombre, la versión de iOS desde la que aplica `LiveActivityIntent` en background, ni presupuestos de actualización vía BackgroundTasks. Se verificará en la Fase 4 antes de diseñar sobre ellos.

### 4.2 Causas raíz de la Live Activity

| # | Causa | Evidencia | Tipo |
|---|---|---|---|
| RC1 | **No sobrevive el ciclo completo.** Un 16:8 dura 24 h (16 de ayuno + 8 de ventana) y la actividad muere a las 8 h (12 en Lock Screen). Se pide una sola vez, sin `staleDate`. `activity(for:)` no revisa `activityState`, así que "actualiza" una actividad ya terminada; y `refreshIfActive()` sale si la lista está vacía, por lo que **nunca la recrea** al volver a la app. | `LiveActivityManager.swift:26-44, 49-61, 78-80` | [Leído] + [Docs Apple] |
| RC2 | **El cambio ayuno → ventana no ocurre sin abrir la app.** Las vistas deciden con `let now = Date()` al renderizar; sin push ni `staleDate`, la actividad se queda en "En ayuno" con el contador en 0:00. | `MareaWidgets/FastingLiveActivity.swift:30-31, 109-112`; el header lo admite (`:8-9`) | [Leído] |
| RC3 | **Inicios desde background fallan en silencio, y varias rutas ni lo intentan.** Iniciar desde el watch llama `Activity.request` con la app en background (no permitido) y el `catch` está vacío. `createSession` (usado por auto-inicio, banner de reconciliación y acción de notificación) nunca toca Live Activity, widget ni watch. En `RootTabView` el refresco corre **antes** de que la tarea async cree la sesión. | `WatchConnectivityManager.swift:116`, `FastingScheduleService.swift:232-281, 351`, `LiveActivityManager.swift:40-42`, `RootTabView.swift:90-99` | [Leído] + [Docs Apple] |
| RC4 | **El flujo de firma personal hace que parezca aleatorio.** Reinstalar desde Xcode (cada ≤7 días o en cada Run) puede terminar actividades vivas; con el debugger conectado la app no se suspende, así que el comportamiento en background difiere del uso normal. | `CLAUDE.md:24-25` | [Deducido] |
| RC5 | **Huérfanas y duplicados.** `startOrUpdate` no termina actividades de otras sesiones; la limpieza (`endAll`) solo corre al abrir la tab Ayuno sin ayuno activo. `startManual` y `FastingActiveView.task` llaman `startOrUpdate` seguidos. | `LiveActivityManager.swift:26-44`, `FastingView.swift:53`, `FastingActiveView.swift:85` | [Leído] |
| RC6 | **Las ediciones no llegan a ninguna superficie.** `applyEdit` no llama a Live Activity, widget ni watch. | `FastingSessionEditing.swift:83-111` | [Leído] |
| RC7 | **Warnings de aislamiento**: la conformidad de `FastingActivityAttributes` es `@MainActor` en el app (aislamiento por defecto) y se usa en contexto concurrente al llamar `update`/`end`. Hoy es warning; en Swift 6 es error. | `LiveActivityManager.swift:32, 66, 72` | [Compilado] |

**Cómo se resuelve bien** (propuesta a detallar en la Fase 4):
1. Un modelo de estado del ayuno **basado en fechas**, compartido por todos los targets (`FastPlan`: inicio, fin planeado, fin de ventana), con una función pura `phase(at:)` → `idle / fasting / window / windowExpired`. Ninguna superficie guarda "estado"; todas lo calculan de las fechas.
2. Vistas de la Live Activity que **no dependan de `Date()`**: `Text(timerInterval:)` hacia `plannedEnd`, y `staleDate = plannedEnd` con una vista alterna cuando `context.isStale`. Así el cambio a ventana se ve aunque la app no corra.
3. Un único **"publicador"** (`StatePublisher`) que se llama después de **cada** mutación (crear, terminar, editar, borrar, importar) y actualiza Live Activity, widget (`reloadTimelines`) y watch. Nada de llamadas sueltas en vistas.
4. **Reconciliar en cada foreground**: terminar actividades que no correspondan a la sesión activa, recrear si la vigente terminó por el límite de 8 h.
5. **Iniciar desde background vía `LiveActivityIntent`** (App Intents) para la acción de notificación y para el watch. Verificar en docs y en device con la cuenta gratuita.
6. Asumir el límite: la Live Activity cubre el tramo "caliente" (por ejemplo, las últimas horas del ayuno y la ventana); el **widget** es la superficie siempre presente.
7. DTOs compartidos `nonisolated` y modo Swift 6 desde el día uno.

### 4.3 Causas raíz del Watch

| # | Causa | Evidencia | Tipo |
|---|---|---|---|
| RW1 | **No cambia de estado solo.** `WatchTodayView` pinta `snap.state` tal cual llegó; después de `plannedEndDate` sigue en "En ayuno" con 0:00 y el botón de antojo hasta que el iPhone vuelva a empujar. El helper `isWindowOpen(at:)` existe pero no se usa. El widget sí lo hace bien con `effectiveState(at:)`. | `WatchTodayView.swift:87, 151`; `WidgetSnapshot.swift:60-64` | [Leído] |
| RW2 | **Todo depende del iPhone y no hay cola.** `send` se niega si `!isReachable`; no hay `transferUserInfo`, no hay manejo de `sessionReachabilityDidChange`, el error no se limpia al llegar un contexto nuevo. Sin HealthKit ni datos propios en el watch. | `WatchConnectivityProvider.swift:41-44, 67-87` | [Leído] |
| RW3 | **Delegate de WCSession en iOS implícitamente `@MainActor`** (aislamiento por defecto del target) y llamado por WatchConnectivity fuera del main. Hoy funciona porque cada método salta a `Task { @MainActor }`; en Swift 6 sería un crash/errores. | `WatchConnectivityManager.swift:26, 84, 111`; pbxproj `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` | [Leído] + [Deducido] |
| RW4 | **La respuesta a cada comando espera una query de HealthKit** (`activeEnergyTotal`) con el iPhone posiblemente bloqueado: puede tardar o devolver 0, y el watch mostrar error aunque el comando sí se aplicó. | `WatchConnectivityManager.swift:54, 134` | [Deducido] |
| RW5 | **Sin complicaciones**, que es donde un watch realmente se usa. | `PLAN.md:479-480` | [Leído] |

**Cómo se resuelve bien**:
1. El watch recibe el **plan** (fechas), no el estado, y calcula la fase con la misma función compartida `phase(at:)`.
2. Persistir el último plan en el watch y servirlo a **complicaciones** (extensión WidgetKit del watch) con timelines por fecha, igual que el widget del iPhone.
3. Comandos con **`sendMessage` si está alcanzable y `transferUserInfo` como cola** si no; reconciliación con IDs idempotentes en el iPhone.
4. Evaluar que el watch escriba **agua directamente en HealthKit** (fuente de verdad compartida) para funcionar sin iPhone; requiere permiso de HealthKit en el watch y deduplicación por UUID de sample.
5. Delegates `nonisolated`, respuestas rápidas (sin esperar HealthKit) y un `push` posterior con datos completos.

---

## 5. Contradicciones y fuentes de verdad duplicadas

| Dato | Lugares que lo calculan | Problema | Evidencia **[Leído]** |
|---|---|---|---|
| **¿Ayunando / ventana / idle?** | `FastMetrics` (FastingActiveView), `TodayFastMetrics` (TodayView), `TodayView.eatingWindowEnd`, `RootTabView.isEatingWindow`, `LiveActivityManager.makeState` + vistas, `WidgetSnapshotManager` + `effectiveState`, `WatchSnapshot` | 7 derivaciones. **Dos significados de "ventana"**: en Hoy es *sesión terminada + `eatingHours` del protocolo default*; en el resto es *sesión activa pasada su `plannedEndDate`* con ventana `24 − fastingHours`. Tras "Terminar ayuno", Hoy puede decir "ventana abierta" mientras la tab Ayuno dice idle. | `FastingActiveView.swift:21-37, 271-275`, `TodayView.swift:95-102, 413-430`, `RootTabView.swift:37-39`, `LiveActivityManager.swift:85-86`, `WidgetSnapshotManager.swift:57-59` |
| **Duración de la ventana** | Mismos lugares | Se usa `24 − fastingHours` en horas enteras; la sesión programada sí incluye minutos en `plannedEndDate`; el campo `eatingHours` del protocolo se ignora salvo en Hoy. | idem |
| **La ventana nunca termina** | Widget, Live Activity, watch | Una sesión solo termina a mano; el estado es `.window` para siempre y el widget cae a una sola entrada `.never` con "hasta HH:MM" ya pasada. | `WidgetSnapshotManager.swift:59`, `FastingStatusWidget.swift:44, 56` |
| **Agua de hoy** | `TodayView` y `WaterView` (max local/HK), `WaterService.localTotalMilliliters` (Live Activity, widget, watch), `WaterService.todayTotalMilliliters` (sin usar), `WaterHistoryView` (suma por día) | 5 fórmulas; las superficies externas no ven agua de otras apps. | `TodayView.swift:67-78`, `WaterView.swift:63-71`, `WaterService.swift:157, 169`, `WaterHistoryView.swift:71` |
| **Calorías de hoy** | `LiveActivityManager.todayCalories` y `WidgetSnapshotManager.todayCalories` (copiados), "Dentro" desde HK, card Comida suma local, footer de historial | Dos fuentes (local vs HK) mostradas lado a lado. | `LiveActivityManager.swift:101-109`, `WidgetSnapshotManager.swift:106-114`, `TodayView.swift:87, 141` |
| **Protocolo default** | `first(isDefault) ?? first` repetido 6 veces | Lógica copiada. El drawer de inicio manual lo cambia como efecto lateral. | `TodayView:91`, `FastingIdleView:61, 217-221`, `ScheduleManagerView:29`, `OnboardingView:41`, `SettingsView:59`, `FastingScheduleService:321-324` |
| **Estado del día programado** | Dos overloads de `todayStatus` con la misma lógica | Duplicado (uno para evitar un deadlock con `@Query`). | `FastingScheduleService.swift:135, 182` |
| **"Último ayuno"** | `FastingIdleView` (duración real) vs `WidgetSnapshotManager.lastFastHours` (horas planeadas) | Widget/watch dicen "16h" aunque hayas terminado a las 12. | `FastingIdleView.swift:70-82`, `WidgetSnapshotManager.swift:94-101` |
| **Referencias visuales** (2000 kcal, 2500 ml) | 7 lugares | Constantes repetidas. | `WidgetSnapshot.swift:140-142`, `WatchSnapshot.swift:108-109`, `LiveActivityManager.swift:95`, `WidgetSnapshotManager.swift:69, 86`, `WaterView.swift:101`, `WatchTodayView.swift:326` |
| **Flags que mienten** | `claudeAPIKeyConfigured` vs Keychain; `healthKitAuthorizationRequested` vs permiso real | Pueden desincronizarse. | `AppPreferences.swift`, `KeychainStore.exists` (sin usar) |
| **Fracción de progreso** | Copiada en `FastingActivityAttributes`, `WidgetSnapshot`, `WatchSnapshot` | Tres implementaciones. | archivos en `FastTrack/Models/` |
| **Escrituras locales y HealthKit sin transacción** | `WaterService`, `MealService` | Se guarda local y luego HK en una `Task`; si falla HK queda el local sin sample (aceptable, pero no hay reintento). | `WaterService.swift:39-73`, `MealService.swift:46-93` [Deducido] |

---

## 6. Modelo de datos (SwiftData) y migración

### 6.1 Entidades **[Leído]**, confirmadas en el SQLite del simulador **[Leído]**

| Entidad | Campos | Notas |
|---|---|---|
| `FastingSession` | `id`, `startDate`, `plannedEndDate`, `actualEndDate?`, `protocolName`, `fastingHours: Int`, `note?`, `endedEarly` | Duración en **horas enteras**; minutos solo implícitos en las fechas. No guarda qué horario la originó. |
| `FastingProtocol` | `name`, `fastingHours`, `eatingHours`, `isDefault` | Identificada por nombre; "Custom" reservado. |
| `FastingSchedule` | `id`, `startDate`, `endDate` (`.distantFuture` = sin fin), `dailyStartHour`, `dailyStartMinute`, `fastingHours`, `fastingMinutes`, `weekdays: [Int]`, `isActive`, `skippedDates: [Date]` | `skippedDates` crece sin límite. |
| `ScannedMeal` | `id`, `date`, `imageLocalPath?`, `dishName`, `ingredients`, `ingredientIcons`, kcal y 5 macros opcionales, `nutritionScore?`, `insights`, `portionAssumption?`, `confidence?`, `userEdited`, `energySampleID?` | Foto en `Application Support/Meals/<uuid>.jpg`. |
| `WaterLog` | `id`, `date`, `milliliters`, `drinkType`, `healthKitSampleID?`, `calories?`, `energySampleID?` | Espejo local de lo escrito en HK. |

- **Sin relaciones** entre entidades, **sin `#Unique`**, **sin `VersionedSchema` ni `SchemaMigrationPlan`**: todas las migraciones han sido ligeras automáticas por defaults. **[Leído]**
- Store real en el simulador: tablas `ZFASTINGSESSION` (0 filas), `ZFASTINGPROTOCOL` (4), `ZFASTINGSCHEDULE` (0), `ZSCANNEDMEAL` (1), `ZWATERLOG` (20). Son datos de prueba de junio, no tus datos reales. **[Leído]**

### 6.2 Viabilidad de migrar tus datos

- **Vía recomendada: backup JSON v4** (Ajustes → Backup manual → share sheet). Ya incluye ayunos, protocolos, comidas (sin foto) y agua, con `id` estables, fechas ISO8601 y 7 tests que lo respaldan. Un **importador en la app nueva** que lea el v4 y lo mapee al modelo nuevo es trabajo chico (estimado: una historia). **[Leído]** + **[Deducido]**
- **Horarios**: no están en el backup; son pocos, se recrean a mano con el dial.
- **Fotos de comidas**: no viajan. Se podría agregar exportación de fotos en un zip, pero solo vale la pena si te importan.
- **HealthKit**: el agua y las kcal que la app vieja escribió **siguen en Salud** (borrar una app no borra sus samples) con origen `Emiliano-Robles.FastTrack`. La app nueva puede leerlos como datos de otra fuente; si importa también los `WaterLog` del backup, hay que **deduplicar por UUID de sample** (`healthKitSampleID`) para no contar doble. **[Deducido]**
- **Copiar el store de SwiftData** tal cual (mismo bundle ID) es posible pero no lo recomiendo: arrastra el esquema viejo sin plan de versiones.
- **Veredicto**: migrar es **barato y opcional**. Si quieres empezar de cero, no se pierde nada estructural.

---

## 7. Salud del código

### 7.1 Entorno y compilación

| Punto | Resultado | Tipo |
|---|---|---|
| Xcode / macOS | Xcode 27.2 (27B52), macOS 27.2 | [Compilado] |
| `xcode-select` | Apunta a `/Library/Developer/CommandLineTools`, por eso `xcrun simctl` no existe sin `DEVELOPER_DIR` | [Leído] |
| **CoreSimulator desactualizado** | Xcode reporta "CoreSimulator is out of date. Current version (1051.55.0) is older than build version (1174.21.0)" y desactiva simuladores **dentro de `xcodebuild`**; también falla cargar `DVTCoreDeviceCore`. Por eso `xcodebuild test` no tiene destino. `simctl` sí funciona y hay runtimes iOS 26.5 / watchOS 26.5. | [Compilado] |
| App iOS + widget | BUILD SUCCEEDED | [Compilado] |
| App watch | BUILD SUCCEEDED | [Compilado] |
| Tests | TEST BUILD SUCCEEDED; **no ejecutados** por lo anterior | [Compilado] |
| Corrida | Instaló y lanzó en iPhone 17 Pro (iOS 26.5); abre en "Hoy" con las 4 cards y la tab bar | [Corrido] |

Arreglo sugerido del entorno (requiere tu contraseña; lo corres tú):

```bash
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
```

```bash
xcodebuild -runFirstLaunch
```

Si después de eso CoreSimulator sigue viejo, la causa probable es que Xcode 27.2 espera componentes del sistema más nuevos (actualizar macOS o reinstalar los componentes de Xcode). **[Deducido]**

### 7.2 Warnings (6 únicos) **[Compilado]**

| Warning | Ubicación | Gravedad |
|---|---|---|
| Conformidad `@MainActor` de `FastingActivityAttributes` usada en contexto `@concurrent` (error en Swift 6) | `LiveActivityManager.swift:32, 66, 72` | Media: confirma el problema de aislamiento de los DTOs compartidos |
| `Text + Text` deprecado en iOS 26 | `MealNutritionView.swift:248, 249` | Baja |
| `await` sin operación async | `RootTabView.swift:89` | Baja |
| AppIntents metadata extraction skipped | build | Informativo |

### 7.3 Configuración del proyecto **[Leído]**

| Target | Bundle ID | Deployment | Swift | Aislamiento por defecto |
|---|---|---|---|---|
| FastTrack | `Emiliano-Robles.FastTrack` | iOS 26.5 | 5.0 | MainActor |
| MareaWidgetsExtension | `….FastTrack.MareaWidgets` | iOS 26.5 | 5.0 | **ninguno** |
| MareaWatch Watch App | `….FastTrack.watchkitapp` | watchOS 26.5 | 5.0 | MainActor |
| FastTrackTests / UITests | | iOS 26.5 | 5.0 | ninguno |

Observaciones:
- **Swift 5.0** con concurrencia "approachable": los errores de Swift 6 quedan como warnings.
- La inconsistencia de aislamiento entre targets causa RC7 y RW3.
- **Restos de plantilla**:
  - `SUPPORTED_PLATFORMS` incluye macOS y visionOS.
  - `TARGETED_DEVICE_FAMILY = 1,2,7`: iPhone, iPad y Vision.
  - Settings solo de macOS: `ENABLE_APP_SANDBOX`, `ENABLE_HARDENED_RUNTIME`.
- **Assets incompletos**:
  - Íconos del watch y del widget vacíos.
  - Variantes dark/tinted del ícono del app sin imagen.
- **Schemes**: no hay un scheme compartido del watch en `xcshareddata`, aunque `xcodebuild -list` lo muestra. Seguramente es autogenerado. **[Deducido]**
- **Sin dependencias externas** (SPM, CocoaPods). Claude se llama con `URLSession`.
- **Entitlements**:
  - iOS: HealthKit + App Group `group.Emiliano-Robles.FastTrack`.
  - Widget: el mismo App Group.
  - Watch: ninguno.
- **Sin `UIBackgroundModes`.**

### 7.4 Tests **[Leído]**

- `FastTrackTests/BackupServiceTests.swift`: 7 tests reales del backup (round-trip, sin duplicados, JSON corrupto, versión futura).
- `FastTrackTests.swift` y `FastTrackUITests`: plantillas vacías.
- **Cero tests** de fechas, programación, backdate, ventana, medianoche, zona horaria, HealthKit, Live Activity o watch.

### 7.5 Código muerto y comentarios obsoletos **[Leído]**

- **Sin usar**:
  - `PlaceholderScreen`
  - `AppIconView` (solo referencia)
  - `MareaWatch Watch App/ContentView.swift` (solo preview)
  - `Theme.Motion.breathing`, `Theme.Radius.pill`
  - `WaterService.addWater` y `todayTotalMilliliters`
  - `HealthKitService.shouldPrompt`
  - `KeychainStore.exists`
  - `MealService.save(_ analysis:)`
- **Comentarios obsoletos**:
  - Mencionan CloudKit o AltStore: `FastingSession.swift:5-6`, `Info.plist:6`, `PersistenceController.swift:6`, `MealService.swift:13`.
  - Describen stubs ya implementados: `FoodView.swift:7-8`, `ClaudeMealScanner.swift:17-18`.
  - Describen vistas que cambiaron: `FastingIdleView.swift:5-7`, `ScheduleManagerView.swift:5-8`, `OnboardingView.swift:5-7`, `IngredientsView.swift:9`.
- **Sin** `TODO`/`FIXME`, `print` o `#if`.
- `fatalError` aparece solo al crear el `ModelContainer` (`PersistenceController.swift:43, 57`).

### 7.6 Tamaño **[Leído]**

- 83 archivos Swift, 14,409 líneas: app 12,417 · widgets 692 · watch 844 · tests 265 · scripts 191.
- Archivos más grandes: `ClaudeMealScanner` (528), `FoodView` (515), `TodayView` (441), `FastingScheduleService` (439), `FastingWindowDial` (428).

### 7.7 Accesibilidad **[Leído]**

- **Bien cubierto** en anillo, dial, marea, resumen de Hoy y nutrición.
  - Reduce Motion se respeta en 11 archivos.
  - El dial tiene `accessibilityRepresentation` ajustable.
  - Las fuentes usan text styles, así que hay Dynamic Type.
- **Huecos**:
  - 23 usos de `.font(.system(size:))` fijos.
  - Formularios, listas y **todas las vistas del watch** sin modificadores de accesibilidad.

### 7.8 Historial de git **[Leído]**

- 52 commits, todos tuyos, en una sola rama `main`.
- Fechas: del 2026-06-07 al 06-17, luego uno el 11-05.
- Sin tags, sin reverts y **sin ningún commit dedicado a arreglar Live Activity o watch**.
- Mensajes "Story X.Y". Las historias 3.3b, 3.3c y 3.5b quedaron dentro de otros commits.

---

## 8. Dependencias de la filosofía anterior (a retirar)

**Reglas documentadas** **[Leído]**:
- `CLAUDE.md:10-20` (filosofía).
- `DESIGN.md:27-68` (paleta "sin rojos de alarma", marea, tono).
- `PLAN.md:496-506` ("Momentos": "nada de rachas que se rompan, puntajes, ni logros").

**Copy en la UI** **[Leído]**:
- `OnboardingView.swift:333-334`: "A tu ritmo, sin presión" / "Aquí no hay metas calóricas, ni rachas, ni regaños".
- `Info.plist:11`: el usage string de HealthKit dice "nunca como meta ni regaño".
- `CravingSupport.swift:5-21`: frases "nunca coercitivas", sin "aguanta" ni "resiste".
- `CravingSupportView.swift:63, 180-183`.
- `FastingActiveView.swift:74`.
- `CustomProtocolEditorView.swift:40`.
- `SettingsView.swift:268`.
- `FoodView.swift:119, 175, 505-508`.
- `MealEditorView.swift:127`.
- `MealHistoryView.swift:274-277`.
- `MealNutritionView.swift:249`.

**Decisiones de diseño codificadas** **[Leído]**:
- Tope visual de la marea sin meta: `WaterView.swift:97-103`.
- Sin neto, déficit ni % en el resumen: `TodayView.swift:272-276`.
- La "referencia" de kcal es explícitamente "no una meta": `AppPreferences.swift:107-110`.
- Barra nutricional con nombres en vez de número: `MealNutritionView.swift:5-17, 217-226`.
- Sin comparaciones: `FastingIdleView.swift:201`.
- `endedEarly` "sin juicio": `FastingSession.swift:22`.
- "Saltar hoy" sin rachas: `ScheduledTodayBanner.swift:8`.
- Comentarios con la misma regla en los DTOs: `FastingActivityAttributes.swift`, `WidgetSnapshot.swift`, `WatchSnapshot.swift`.
- Tokens de color "jamás un puntaje": `DesignSystem.swift:9-11`.

**Prompts de IA** **[Leído]**:
- `ClaudeMealScanner.swift:285, 330`: "sin juicios sobre la comida".
- La salida usa "nivel nutricional" con nombres neutros.

**Impacto**:
- Todo esto es **copy y presentación**, no estructura. En un repo nuevo desaparece solo.
- En un refactor habría que tocar unos 25 archivos.
- Ojo: la nueva filosofía permite metas, pero la parte de "antojo vs hambre real" y "romper el ayuno si te sientes mal" sigue siendo buena práctica de seguridad. Recomiendo conservar la **idea**, con tono nuevo. Lo decides en la Fase 2.

---

## 9. Editor de horario circular (`FastingWindowDial`)

**Qué es** **[Leído]**:
- Un aro de 24 h con medianoche arriba y sentido horario.
- Carril oscuro con una banda teñida con textura de ranuras (Canvas enmascarado).
- Dos knobs: luna para el inicio, cubiertos para el fin.
- Etiquetas 12 AM / 6 AM / 12 PM / 6 PM, y la duración + "inicio → fin" al centro.

**Interacción** **[Leído]**:
- Un solo `DragGesture` con hit-testing por zona:
  - **Arrastrar un extremo** cambia solo ese extremo.
  - **Arrastrar el arco** mueve todo y conserva la duración, por el camino corto alrededor de medianoche.
- Snap configurable (5 min).
- Háptica `.sensoryFeedback(.selection)` en cada paso.
- Sin animación durante el arrastre ni con Reduce Motion.
- VoiceOver lo representa como dos controles ajustables (inicio y duración).

**Acoplamiento** **[Leído]**:

| Dependencia | Dónde | Costo de extraer |
|---|---|---|
| API pública: `@Binding startMinutes: Int`, `@Binding durationMinutes: Int`, `tint`, `snap` | `:26-33` | Ninguno: ya es genérica |
| Tokens de color (`appBackground`, `appSurfaceStroke`, `textPrimary/Secondary`, `brandPrimary`, `accentWarm`) | varias | Bajo: cambiar por tokens nuevos |
| `Theme.Spacing`, `Theme.Font`, `Theme.Motion.calmEase` | varias | Bajo |
| `FastingScheduleService.durationText` (única dependencia de dominio) | `:279` | Trivial: un formateador propio |
| `FastingSchedule` / SwiftData | **ninguna**; la conversión vive en `ScheduleEditorView.swift:55-56, 225-228` | Ninguno |
| Etiquetas "12 AM…" fijas, no localizadas | `:162-165` | Bajo |
| Límites de duración 60-1435 min | `:36-38` | Parametrizar |

**Veredicto: extraer y adaptar, no reescribir.**
- La lógica difícil ya está resuelta: geometría angular, wrap de medianoche, hit-testing, accesibilidad ajustable y háptica sin conflicto de motores.
- Lo visual (carril, textura, knobs, íconos) se rediseña con la identidad nueva sin tocar esa lógica.
- Recomiendo partirlo en dos capas:
  1. `DialGeometry`: matemática pura y testeable (minutos ↔ ángulo, snap, wrap, hit-test).
  2. La vista.
- Así se puede reusar en el watch (Digital Crown) y en el onboarding.
- El prototipo de la Fase 3 debe partir de este código para validar la interacción con el estilo nuevo.

---

## 10. Veredicto por módulo

| Módulo | Veredicto | Razón |
|---|---|---|
| `FastingWindowDial` | **Rescatar código** (extraer y adaptar) | Lógica de interacción madura y desacoplada; solo cambia lo visual (sección 9). |
| Lógica pura de programación (`scheduledStart`, `applies`, `isSkipped`, cálculo de backdate) | **Rescatar código** con tests nuevos | Correcta y sin UI; hay que extraerla de `FastingScheduleService` y cubrirla con tests de medianoche, zona horaria y horario de verano. |
| `FastingScheduleService` (orquestación) | **Rescatar solo la idea** | Mezcla lógica, persistencia, notificaciones, Live Activity y widget; tiene duplicados y rutas que no publican estado. |
| Modelo `FastingSession` / `FastingProtocol` / `FastingSchedule` | **Rescatar solo la idea** | Duración en horas enteras, sin vínculo sesión→horario, sin versionado, sin unicidad. El nuevo debe guardar duración en minutos, origen (manual/programado/watch) y estado de cumplimiento (lo pide la gamificación). |
| Flujo reconcile / alreadyEnded / "Saltar hoy" | **Rescatar solo la idea** | Buen UX para backdate; reimplementar sobre el modelo nuevo. |
| Notificaciones locales | **Rescatar solo la idea** | La ventana de 14 días sin reprogramación es frágil; rediseñar con reprogramación en cada foreground y acción vía App Intent. |
| `HealthKitService` (wrappers async de log/delete/total/observer) | **Rescatar código** parcialmente | Wrappers correctos y defensivos; ampliar a workouts, peso y medidas, y agregar deduplicación por fuente. |
| Agua: estrategia `max(local, HK)` + espejo local | **Rescatar solo la idea**, revisar | Funciona pero genera 5 fórmulas; la nueva estrategia manual + HK sin duplicar se decide en la Fase 2. |
| `DrinkKind` + presets + íconos dibujados | **Rescatar código** (datos), **idea** (íconos) | La tabla de tipos y kcal/ml es reusable; los glyphs dependen de la identidad visual. |
| Comida: `ClaudeMealScanner` | **Rescatar código** | Autocontenido, Structured Outputs, errores tipados, resize de imagen; solo cambia el tono del prompt y el modelo (verificar el modelo vigente al portarlo). |
| Comida: UI (resultado, editor, historial) | **Rescatar solo la idea** | Muy ligada a la identidad visual y al tono anterior. |
| `KeychainStore` | **Rescatar código** | Pequeño y correcto. |
| Backup JSON | **Rescatar idea + escribir importador v4** | Formato documentado y testeado; la app nueva necesita su propio formato versionado y un lector del v4. |
| Dashboard Hoy | **Rescatar solo la idea** | El concepto cross-dominio sigue, pero el contenido cambia (puntos, metas, peso). |
| Antojo + respiración | **Rescatar solo la idea** | Útil; el copy y los haptics se rehacen con el nuevo tono. `BreathingHaptics` (Core Haptics) puede portarse si se conserva. |
| Hitos corporales | **Rescatar solo la idea** (contenido) | Los textos pueden reutilizarse tras revisarlos. |
| Onboarding / Ajustes | **Descartar** (rehacer) | Dependen del flujo y la identidad anteriores. |
| Live Activity (`LiveActivityManager`, `FastingLiveActivity`) | **Descartar código, rescatar la idea** | Las causas raíz son de arquitectura (sección 4); el layout de 3 anillos sirve como referencia. |
| Widget de inicio | **Rescatar solo la idea** (y el patrón `effectiveState(at:)`) | El enfoque por fechas con App Group es el correcto; reescribir sobre el modelo compartido. |
| Watch (`WatchConnectivityManager/Provider`, vistas) | **Descartar código, rescatar la idea** | Espejo pasivo sin re-evaluación ni cola; rehacer con plan compartido, complicaciones y cola de comandos. |
| `WidgetSnapshot` / `WatchSnapshot` / `FastingActivityAttributes` | **Descartar** | Tres DTOs con la misma lógica copiada; se reemplazan por un solo modelo compartido. |
| Design system (`DesignSystem`, `Components`, `TideBackdrop`, `TideWave`, colores, ícono) | **Descartar** | Pediste identidad nueva desde cero. |
| Copy y comentarios de la filosofía anterior | **Descartar** | Sección 8. |
| Tests de backup | **Rescatar como referencia** | Patrón de contenedor en memoria reutilizable. |

---

## 11. Recomendación: repo nuevo vs refactor

**Recomendación honesta: repo nuevo.** Coincide con tu inclinación, y no por gusto sino por estos criterios:

| Criterio | Refactor en este repo | Repo nuevo |
|---|---|---|
| **Riesgo** | Alto. Habría que cambiar el modelo de datos central (`FastingSession` en horas enteras, sin origen ni estado de cumplimiento) **debajo** de 12k líneas sin tests de lógica. Cada cambio puede romper rutas que hoy funcionan sin que nada lo detecte. | Bajo. Se construye la lógica crítica con tests desde el inicio y se porta código probado de forma selectiva. |
| **Deuda que se arrastra** | Swift 5 con aislamiento inconsistente entre targets; 3 DTOs duplicados; 7 derivaciones del estado del ayuno; nombres "Marea" en targets, carpetas, bundle IDs, App Group y display name; restos de plantilla (macOS/visionOS); unos 25 archivos con copy de la filosofía anterior. | Ninguna: Swift 6, aislamiento explícito, un solo modelo compartido, nombres nuevos. |
| **Esfuerzo** | Parece menor al inicio, pero renombrar targets, bundle IDs y App Group en Xcode es delicado; y la identidad visual nueva toca casi todas las vistas igual. Estimo que **más del 70% de las vistas se reescribirían** de todos modos. | Mayor al inicio, compensado porque solo se portan las piezas valiosas (unas 1,500-2,000 líneas: dial, `ClaudeMealScanner`, wrappers de HealthKit, `KeychainStore`, lógica de programación, tabla de bebidas). |
| **Arquitectura de sincronización** | Hay que desmontar la actual (manager por superficie, llamadas sueltas en vistas) mientras sigue funcionando. | Se diseña desde el día uno: modelo de fechas compartido + un publicador + App Intents. |
| **Nuevas áreas** (gamificación, peso, medidas, ejercicio, gym futuro) | Se agregarían sobre un modelo que no las contempla. | Se modelan como módulos desde la base. |
| **Datos** | Se conservan "gratis". | Se importan del backup v4 con poco esfuerzo (sección 6.2). |

**Plan de rescate sugerido** (a detallar en la Fase 4):
1. Portar a mano, con tests: `FastingWindowDial` (partido en geometría + vista), lógica pura de programación y backdate, `ClaudeMealScanner`, wrappers de `HealthKitService`, `KeychainStore`, `DrinkKind`.
2. Escribir el importador del backup v4.
3. Este repo queda intacto como referencia (no se toca ni se borra).

**Cuándo sí convendría el refactor** (para que tengas el contraargumento):
- Si quisieras conservar la identidad "Marea" y solo agregar features.
- O si el objetivo fuera tener algo usable en días y no en semanas.

Ninguna de las dos aplica a lo que pediste.

---

## 12. Decisiones tras tu revisión (2026-11-08)

Registro de lo que decidiste al revisar este documento. Pasará a `docs/DECISIONS.md` en la Fase 4.

1. **Repo nuevo: aprobado.** Ajuste a la sección 11: en lugar de "portar a mano" piezas, **se reescribe todo o casi todo**. El repo viejo queda como **referencia de lógica y de casos borde** (qué resolvía el dial, cómo se calculaba el backdate, qué devolvía Claude), no como fuente de código copiado. Así no se cuela la filosofía ni el diseño anteriores. Del dial se conserva **el concepto y la interacción** (arrastrar el arco, arrastrar extremos, snap, háptica, VoiceOver), no su código.
2. **Plataforma: iOS 27.2 y watchOS 27.2.** Xcode 27.2 ya apunta a `/Applications/Xcode.app` y los simuladores iOS 27.2 y watchOS 27.2 están disponibles **[Corrido]**. El repo nuevo usará **iOS 27.2** como versión mínima. **Corrección posterior (Fase 2, P7):** tu Apple Watch Ultra 1 se quedó en watchOS 26.6, así que el watch apuntará a **watchOS 26.0**. Esto resuelve el problema de CoreSimulator de la sección 7.1.
3. **Live Activity: no permanente.** Una actividad visible todo el día es intrusiva. Dirección a definir en la Fase 2: que aparezca solo alrededor de los cambios de fase (unos minutos antes de que abra o cierre la ventana de comida). Hay una restricción técnica importante para esto (sin push, iniciar una Live Activity requiere la app en primer plano o una interacción), que se explica en `docs/QUESTIONS.md`.
4. **Inicio manual de ayuno: en evaluación.** Te inclinas por quitarlo y seguir siempre un horario fijo. Las opciones se ponderan en `docs/QUESTIONS.md`.

---

## Anexo A. Pendientes de verificar en fases siguientes

- **Fitness+ en HealthKit** (si los entrenamientos se guardan como `HKWorkout`, cómo distinguirlos por fuente o metadata, qué datos traen): **no investigado aún**. Se hará con documentación oficial y luego con tus datos reales cuando exista la app.
- Iniciar una Live Activity en background con `LiveActivityIntent` y con cuenta gratuita: confirmar versión de iOS en docs y probar en device.
- Complicaciones del watch y App Group del watch con cuenta gratuita: no se probó (4.2e nunca se hizo).
- ~~Ejecución de los tests existentes: bloqueada hasta arreglar CoreSimulator (sección 7.1).~~ **Resuelto 2026-11-08:** con Xcode 27.2 bien configurado, `xcodebuild test` del target `FastTrackTests` en un simulador iPhone 18 Pro con iOS 27.2 da `TEST SUCCEEDED` **[Corrido]**.
- Comportamiento real en device de RC1 a RC5: deducido del código y la documentación; no lo reproduje en tu iPhone.
