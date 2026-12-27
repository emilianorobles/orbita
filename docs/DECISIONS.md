# Órbita · Registro de decisiones

Cada decisión con su contexto, lo que se decidió, **por qué**, las **alternativas descartadas** y sus consecuencias. Se citan desde `docs/PLAN.md` como `D-0xx`. Cuando una decisión cambie, no se borra: se marca **Reemplazada por D-0yy** y se agrega la nueva.

Estados: **Aceptada** · **Propuesta** (pendiente de aprobación) · **Pendiente de spike** (depende de una prueba en device) · **Reemplazada**.

Fuentes: `AUDIT` = `docs/AUDIT.md`; `P#` = pregunta de `docs/QUESTIONS.md`; `Brief` = `docs/DESIGN_BRIEF.md`; `Fase 4` = revisión del plan del 2026-11-09.

## Índice

| ID | Decisión | Estado |
|---|---|---|
| D-001 | Repo nuevo y reescritura | Aceptada |
| D-002 | Nombre e identidad: Órbita / Orbit | Aceptada |
| D-003 | Plataformas y firma | Aceptada |
| D-004 | Ayuno solo por horario fijo | Aceptada |
| D-005 | Arranque automático | Aceptada |
| D-006 | Día de crédito, medianoche local y tiempo real | Aceptada |
| D-007 | Ajustes del día | Aceptada |
| D-008 | Empezar tarde cuenta si completas la duración | Aceptada |
| D-009 | Nada resta puntos | Aceptada |
| D-010 | Varios pesos el mismo día | Aceptada |
| D-011 | Gamificación híbrida, sin anillos | Aceptada |
| D-012 | Control total: informar, no bloquear | Aceptada |
| D-013 | La comida pesa poco en los puntos | Aceptada |
| D-014 | Indicador de déficit calórico | Aceptada |
| D-015 | Ejercicio: minutos, entrenamientos y Fitness+ | Aceptada |
| D-016 | Español e inglés con String Catalog; tono | Aceptada |
| D-017 | Empezar de cero | Aceptada |
| D-018 | Ayuno extendido: en el modelo, pantalla en backlog | Aceptada |
| D-019 | Dirección de diseño | Aceptada |
| D-020 | Paquete local `OrbitaKit` con módulos | Aceptada |
| D-021 | Swift 6 y aislamiento por target | Aceptada |
| D-022 | Esquema versionado desde V1 | Aceptada |
| D-023 | El plan se calcula, la historia se asienta | Aceptada |
| D-024 | Horarios en hora flotante | Aceptada |
| D-025 | `LocalDay` para el día de crédito | Aceptada |
| D-026 | Una sola `phase(at:)`; superficies sin estado | Aceptada |
| D-027 | Varios horarios: uno por día y recorte | Aceptada |
| D-028 | Un solo publicador y un solo `SurfaceSnapshot` | Aceptada |
| D-029 | App Intents compartidos y store en el App Group | Aceptada |
| D-030 | Espejo con Salud por anclas | Aceptada (spike S5, 2026-11-13) |
| D-031 | Live Activity programada | Aceptada (spikes S1 y S4, 2026-11-13) |
| D-032 | Notificaciones en ventana móvil, sin duplicar | Aceptada; ajustada por D-064 |
| D-033 | Metas versionadas por fecha | Aceptada |
| D-034 | Libro de XP reconciliable | Aceptada (Fase 4) |
| D-035 | Registro de comida en 3 toques | Aceptada |
| D-036 | Modelo de Claude configurable, Sonnet 5.5 por defecto | Aceptada (Fase 4) |
| D-037 | Espejo local de entrenamientos y acumulados | Aceptada |
| D-038 | Sistema de movimiento y háptica con tokens | Aceptada |
| D-039 | Punto de conexión del gym | Aceptada |
| D-040 | Racha y comodines | Aceptada |
| D-041 | Horas extra solo si las marcas | Aceptada |
| D-042 | Peso de tendencia exponencial | Aceptada |
| D-043 | Estrategia de pruebas | Aceptada |
| D-044 | Watch: fase local y cola de comandos | Aceptada (spikes S2 y S3, 2026-11-12) |
| D-045 | Orden de hitos: gamificación antes que agua y comida | Aceptada (Fase 4) |
| D-046 | Medidas, frecuencias y guía | Aceptada |
| D-047 | Privacidad: Keychain, Face ID, nada sensible en bloqueo | Aceptada |
| D-048 | `Shape` siempre `nonisolated` | Aceptada |
| D-049 | En `Canvas`, un `drawLayer` por elemento con filtro | Aceptada |
| D-050 | Capturas del simulador con apertura de calentamiento | Aceptada |
| D-051 | Profundidad y luz como tokens; avisos neutros | Aceptada |
| D-052 | Approachable Concurrency sobre Swift 6 | Aceptada |
| D-053 | Identidad y configuración del proyecto de Xcode | Aceptada |
| D-054 | Script de pruebas y CI mínimo en GitHub Actions | Aceptada |
| D-055 | Tokens de color en código, contraste y accesibilidad | Aceptada |
| D-056 | Háptica del watch con `sensoryFeedback` | Aceptada |
| D-057 | Texto sobre `fast` y radio de botones con texto | Aceptada |
| D-058 | Instalar y depurar en el Apple Watch con cuenta gratuita | Aceptada (spike S3, 2026-11-12) |
| D-059 | Fijar el ayuno en curso para que sobreviva a un viaje | Aceptada |
| D-060 | Reglas finas del motor del ayuno | Aceptada |
| D-061 | Refresco en segundo plano: oportunista, nunca puntual | Aceptada (spike S4, 2026-11-13) |
| D-062 | Salud despierta la app con cada cambio | Aceptada (spike S5, 2026-11-13) |
| D-063 | Fitness+ se reconoce por su clave; el historial puede venir recortado | Aceptada (spike S6, 2026-11-13) |
| D-064 | Notificaciones: tope propio de 48 e identificadores estables | Aceptada (spike S7, 2026-11-14) |
| D-065 | Modelo de datos V1 y comandos del ayuno | Aceptada (#13, 2026-11-14) |
| D-066 | Dial del horario: geometría pura, gesto sobre el aro y VoiceOver | Aceptada (#14, 2026-11-14) |
| D-067 | Onboarding: lo decide la base, tres pasos y el horario al final | Aceptada (#15, 2026-11-14) |
| D-068 | Hoy: estado puro cada segundo, "Sigo ayunando" la primera hora y dial de solo lectura | Aceptada (#17, 2026-11-14) |
| D-069 | Editor de horarios: conflicto que no se guarda, recorte que solo avisa y cambios desde ahora | Aceptada (#16, 2026-11-17) |
| D-070 | Pestaña Ayuno: ajustes del día según el momento, hitos aproximados y nota | Aceptada (#18, 2026-11-17) |
| D-071 | Respira con la luna: vibración que respira con Core Haptics, luna 3D que gira y agua como recordatorio | Aceptada (#19, 2026-11-17) |
| D-072 | Avisos del ayuno: identificadores por ayuno, hora flotante hasta fijarlo y acciones sin abrir la app | Aceptada (#21, 2026-11-21) |
| D-073 | Historial: corregir un ayuno pasado en un solo paso, "No ayuné" como día sin ayuno y navegación con la barra de pestañas | Aceptada (#20, 2026-11-21) |
| D-074 | `StatePublisher` y `SurfaceSnapshot`: una pasada a la vez, la fase se calcula en cada superficie y versiones que se agregan sin romper | Aceptada (#22, 2026-11-21) |
| D-075 | Widget del ayuno: pantallas exactas más una cada 10 minutos, cuenta con segundos y vistas en `OrbitaDesign` | Aceptada (#23, 2026-11-21) |
| D-076 | Live Activity: regla pura, desactualizada a la hora del cambio, avisos cubiertos por cambio y vistas en `OrbitaDesign` | Aceptada (#24, 2026-11-21) |
| D-077 | App Intents: todos `LiveActivityIntent` en el proceso de la app, `IntentHost` con `@Dependency`, misma regla que la pestaña Ayuno y Live Activity a mano | Aceptada (#25, 2026-11-21) |
| D-078 | Control del Centro de Control: fase con hora fija, recarga en cada pasada y tres botones | Aceptada (#26, 2026-11-21) |
| D-079 | Estados de prueba: recetas puras, comandos reales, la misma base y una sola pasada | Aceptada (#93, 2026-12-25) |
| D-080 | La cuenta de los widgets va en horas y minutos, solo con formatos del sistema | Aceptada (#93, 2026-12-26) |
| D-081 | Cielo de día más profundo, banda clara en el dial y acento índigo | Aceptada (#96, 2026-12-26) |
| D-082 | Panel de Hoy con una tarjeta que no repite el dial, y descanso con órbita punteada | Aceptada (#97, 2026-12-26) |
| D-083 | Respira como "Marea": la luna mueve el mar, las estrellas cuentan y no hay scroll | Aceptada (#98, 2026-12-26) |
| D-084 | El cielo completo cabe en cada encabezado, horarios con mini dial y hojas a la medida | Aceptada (#99, 2026-12-26) |

---

## Parte 1 · Heredadas de las fases 1 a 3

### D-001 · Repo nuevo y reescritura
- **Fuente:** AUDIT §11 y §12.1 (2026-11-08).
- **Decisión:** la app nueva vive en un repo nuevo. Se reescribe todo; el repo viejo queda como **referencia de lógica y casos borde**, no como fuente de código copiado. Del dial se conservan el concepto y la interacción.
- **Por qué:** cambiar el modelo central bajo 12 mil líneas sin tests era de alto riesgo; más del 70% de las vistas se reescribirían de todos modos por la identidad nueva; así no se cuelan la filosofía ni el diseño anteriores.
- **Descartado:** refactor en el repo viejo (arrastra Swift 5, aislamiento inconsistente, 3 DTOs copiados, nombres "Marea"); portar a mano piezas del código viejo (se cambió por reescribir).
- **Consecuencias:** semanas antes de tener algo usable; se compensa con hitos pequeños (D-045). El repo viejo no se toca ni se borra.

### D-002 · Nombre e identidad: Órbita / Orbit
- **Fuente:** Brief II.1.
- **Decisión:** "Órbita" en español, "Orbit" en inglés. Dirección: cielo que indica la fase + precisión de instrumento.
- **Por qué:** cada día es una vuelta del dial de 24 h; la metáfora da la racha (estrellas), el nivel (luna en órbita) y la respiración (fases de la luna).
- **Descartado:** Kairos, Meridiano, Brasa, Umbral, Fase, Tempo (Brief III.3). Existe una app "Orbit Fast" en la App Store; no importa para uso personal.

### D-003 · Plataformas y firma
- **Fuente:** AUDIT §12.2; P7.
- **Decisión:** iOS **27.2** mínimo; watchOS **26.0** mínimo (Apple Watch Ultra 1 atorado en watchOS 26.6); iPhone 17; Xcode 27.2; firma con Apple ID gratuito (Personal Team), sin push remoto ni CloudKit.
- **Por qué:** usar lo más nuevo de iOS; el watch no puede subir a watchOS 27.
- **Descartado:** watchOS 27.2 (no instalaría en tu watch).
- **Consecuencias:** en el watch solo APIs de watchOS 26; sin push, todas las superficies deben funcionar con actualizaciones locales (D-026, D-031). Certificado de 7 días: se reinstala desde Xcode.

### D-004 · Ayuno solo por horario fijo
- **Fuente:** P1 (opción B).
- **Decisión:** siempre hay un horario; no existe "empezar un ayuno desde cero". El onboarding obliga a crear uno.
- **Por qué:** un solo camino de estado (la app vieja tenía siete) y cada ayuno queda ligado a un plan contra el cual medir cumplimiento.
- **Descartado:** horario rígido sin ajustes (el registro mentiría); horario + inicio manual (dos caminos, sin plan para medir puntos).

### D-005 · Arranque automático
- **Fuente:** P1.1.
- **Decisión:** el ayuno empieza solo a la hora programada.
- **Descartado:** confirmar "Ya terminé de comer" (si se olvida, el día queda en un estado raro: el flujo "reconcile" viejo).

### D-006 · Día de crédito, medianoche local y tiempo real
- **Fuente:** P2.
- **Decisión:** el ayuno cuenta para el día en que **termina**; el día corta a la medianoche local; la duración es tiempo real transcurrido.
- **Por qué:** la recompensa llega el mismo día en que completas el ayuno; coincide con Apple Salud; el horario de verano no altera la duración real.
- **Descartado:** contar para el día en que empieza (las rachas se calculan con retraso); corte personalizado a las 4:00 (complejidad sin necesidad).

### D-007 · Ajustes del día
- **Fuente:** P1, P3.2.
- **Decisión:** "Empecé más tarde", "Terminé antes" (crédito proporcional; ayuno perfecto = 100% del plan) y "Hoy no ayuno" (no rompe la racha).
- **Por qué:** registro honesto sin perder la disciplina del horario.

### D-008 · Empezar tarde cuenta si completas la duración
- **Fuente:** P3.3.
- **Decisión:** "Empecé más tarde" corre el inicio y el fin, conservando la duración. Si la completas, es ayuno cumplido.
- **Descartado:** medir contra la hora original del plan (castigaría un registro honesto).

### D-009 · Nada resta puntos
- **Fuente:** P3.1; Brief I.1.5.
- **Decisión:** no hay eventos negativos. Lo que se pierde es un bono.
- **Por qué:** si registrar algo quita puntos, aprendes a no registrarlo y los datos se vuelven falsos.

### D-010 · Varios pesos el mismo día
- **Fuente:** P5.1.
- **Decisión:** se guardan todos; se muestra el primero de la mañana. La báscula Omron no está conectada a Salud: registro manual.

### D-011 · Gamificación híbrida, sin anillos
- **Fuente:** P3; Brief III.1.1 (HIG Activity rings).
- **Decisión:** pilares del día (Ayuno, Agua, Movimiento) como **indicadores lineales con marcas**; XP, niveles y logros para el largo plazo; racha principal de ayuno con comodines; la comida es un rango aparte.
- **Por qué:** la HIG dice "Never show Move, Exercise, and Stand progress in another ring-like element"; el pilar de Movimiento usa los minutos de Apple.
- **Descartado:** anillos tipo Apple (prohibido); puntaje compuesto 0 a 100 (esconde qué fallaste); solo XP estilo Duolingo (premia cantidad sobre calidad).

### D-012 · Control total: informar, no bloquear
- **Fuente:** P20.
- **Decisión:** todas las metas, horarios, recordatorios y medidas son editables. La app acepta cualquier valor salvo límites técnicos (un horario no puede durar 0 minutos). Sin advertencias de salud ni sermones.

### D-013 · La comida pesa poco en los puntos
- **Fuente:** P13.2, P13.3.
- **Decisión:** puntos por registrar y por quedar en rango, nunca por la calidad estimada; tope diario bajo.
- **Por qué:** la estimación por foto tiene error de ~40%; y no todas las comidas se registran.

### D-014 · Indicador de déficit calórico
- **Fuente:** P3.1; implicación 2 de QUESTIONS.
- **Decisión:** déficit = (`basalEnergyBurned` + `activeEnergyBurned`) − kcal consumidas; diario ("hasta ahora" hoy, calificado con ayer) y semanal. Sin penalizaciones.
- **Por qué:** comparar solo con el ejercicio ignora el gasto basal, que es la mayor parte del gasto diario.
- **Verificado [Docs Apple]:** `basalEnergyBurned` y `activeEnergyBurned` existen y son acumulativos.

### D-015 · Ejercicio: minutos, entrenamientos y Fitness+
- **Fuente:** P4, P17.
- **Decisión:** pilar = minutos de ejercicio (`appleExerciseTime`); los entrenamientos (`HKWorkout`) dan XP y logros; Fitness+ entra en el plan inicial con su insignia; calorías activas solo como dato.
- **Por qué:** los minutos los calcula el watch con criterios consistentes (minutos completos a intensidad de caminata rápida [Docs Apple]); premiar calorías quemadas empuja a "pagar" comida.
- **Verificado [Docs Apple]:** `HKMetadataKeyAppleFitnessPlusCatalogIdentifier` (iOS 18.2) solo existe si el entrenamiento se hizo en Fitness+.
- **Confirmado con S6 (D-063):** los 4 entrenamientos de Fitness+ del usuario traen la clave y los 62 manuales no; la app de origen no sirve para distinguirlos.

### D-016 · Español e inglés con String Catalog; tono
- **Fuente:** P12; Brief I.6.
- **Decisión:** idioma según el dispositivo; textos en String Catalog desde el primer día; tono híbrido coach amigable + juguetón; nunca culpa ni "es malo para tu salud".

### D-017 · Empezar de cero
- **Fuente:** P11.
- **Decisión:** sin importar el backup v4 de la app vieja. Lo que la app vieja escribió en Salud sigue ahí y se lee como datos de otra fuente.

### D-018 · Ayuno extendido: en el modelo, pantalla en backlog
- **Fuente:** P19; implicación 5.
- **Decisión:** `OneOffFastPlan` existe desde V1 y `FastingTimeline` lo entiende; la pantalla de creación queda en el backlog. El dial sigue representando el ciclo diario de 24 h.

### D-019 · Dirección de diseño
- **Fuente:** Brief Parte I y II.
- **Decisión:** el cielo es información (fase); contenido en superficies sólidas; **Liquid Glass solo en controles**; dial de precisión con cifras tabulares; racha = estrellas, nivel = luna en órbita; respiración "Respira con la luna" con fases que menguan por el lado contrario; sin referencias a olas ni a la temática "Marea".
- **Por qué:** la HIG pide no usar Liquid Glass en la capa de contenido; un fondo que significa algo (la fase) no es decoración.

---

## Parte 2 · Arquitectura (Fase 4)

### D-020 · Paquete local `OrbitaKit` con módulos
- **Contexto:** la app vieja compartía archivos entre targets marcándolos en dos lugares y mezclaba lógica con vistas; la lógica de fechas no tenía tests.
- **Decisión:** un paquete Swift local con librerías `OrbitaCore`, `OrbitaSurface`, `OrbitaData`, `OrbitaHealth`, `OrbitaAI`, `OrbitaIntents`, `OrbitaDesign` (PLAN §1).
- **Por qué:** el compilador impide que `OrbitaCore` importe SwiftUI o SwiftData; los tests del núcleo corren con `swift test` en segundos sin simulador; compartir entre app, widgets y watch es declarar una dependencia.
- **Descartado:** un solo target con carpetas (nada impide el acoplamiento); frameworks dinámicos en el `.xcodeproj` (más configuración, mismo resultado); paquetes en repos separados (versionado innecesario para un proyecto personal).
- **Consecuencias:** hay que declarar `public` lo que se exporta; se gana disciplina de fronteras.
- **Nota (2026-11-11, #1):** el compilador sí vigila las dependencias **entre módulos del paquete** (`OrbitaCore` no puede importar `OrbitaData` porque no la declara), pero **no** impide importar frameworks del sistema como SwiftUI o SwiftData. Esa regla de `OrbitaCore` se vigila con una revisión automática en `scripts/test.sh` (#2).

### D-021 · Swift 6 y aislamiento por target
- **Contexto:** la app vieja usaba Swift 5 con aislamiento distinto por target; eso causó warnings que en Swift 6 son errores (AUDIT RC7, RW3).
- **Decisión:** modo de lenguaje Swift 6 y concurrencia estricta completa en todo. Aislamiento por defecto `MainActor` solo en targets de app y extensiones; librerías sin aislamiento por defecto. DTOs compartidos, `Shape` y delegados de sistema `nonisolated`.
- **Por qué:** el compilador detecta las carreras de datos antes de que pasen; la lógica pura queda `Sendable` y usable desde cualquier hilo (intents, delegados de WatchConnectivity y HealthKit).
- **Descartado:** Swift 5 con "approachable concurrency" (los errores llegan tarde, en el device).

### D-022 · Esquema versionado desde V1
- **Contexto:** la app vieja dependía de migraciones ligeras automáticas, sin plan de versiones (AUDIT §6.1).
- **Decisión:** `VersionedSchema` V1 + `SchemaMigrationPlan` desde el primer modelo; cada cambio de esquema es una versión nueva con su migración y su test.
- **Por qué:** "que cambiar o agregar algo a medio camino sea fácil" (P20) exige migraciones explícitas y probadas.
- **Descartado:** migración automática (funciona hasta que no, y falla en silencio).

### D-023 · El plan se calcula, la historia se asienta
- **Decisión:** los horarios no generan filas futuras; `FastingTimeline` calcula ocurrencias. Una ocurrencia se guarda (`FastRecord`) solo al ajustarla o al terminar, con llave única `slotKey`, de forma idempotente.
- **Por qué:** cambiar un horario se refleja al instante sin borrar y regenerar el futuro; asentar dos veces no duplica.
- **Descartado:** materializar sesiones por adelantado (la app vieja programaba 14 días de notificaciones y nada las reprogramaba); guardar solo un "estado actual" (fue la raíz de las 7 derivaciones).
- **Aclarada por D-059:** el ayuno en curso también se asienta (fijado) para que sobreviva a un viaje.

### D-024 · Horarios en hora flotante
- **Decisión:** un horario guarda "minuto del día" (20:00 = 1200) y se interpreta en la zona horaria donde estés. Al empezar, la ocurrencia se fija en instantes absolutos; un ayuno en curso conserva su fin aunque viajes.
- **Por qué:** "ayuno a las 8 de la noche" es una intención local; pero un ayuno ya empezado es tiempo real que no debe estirarse ni encogerse por un vuelo.
- **Descartado:** horarios en instantes absolutos (al viajar empezarías a las 4 de la mañana); recalcular el ayuno en curso con la zona nueva (cambiaría su duración real).
- **Aclarada por D-059:** quién y cuándo fija el ayuno en curso.

### D-025 · `LocalDay` para el día de crédito
- **Decisión:** el día al que cuenta un registro se guarda como `(año, mes, día)`, no como `Date`.
- **Por qué:** un `Date` es un instante; "medianoche del 9" en otra zona horaria cae el 8 o el 10. Las rachas dependen de días, no de instantes.
- **Descartado:** guardar `Date` de inicio del día (error clásico de rachas que se rompen al viajar).

### D-026 · Una sola `phase(at:)`; superficies sin estado
- **Contexto:** AUDIT §5: siete derivaciones de "ayunando / ventana / idle" y dos significados de "ventana".
- **Decisión:** `FastingTimeline.phase(at:)` en `OrbitaCore` es la única función que decide la fase. "Ventana" = del fin efectivo del ayuno al inicio de la siguiente ocurrencia. Todas las superficies calculan la fase con esta función a partir de fechas; ninguna guarda "estado".
- **Por qué:** sin push (D-003), un widget o el watch deben cambiar de fase solos a la hora correcta; con fechas y una función pura, lo hacen aunque la app esté cerrada.
- **Descartado:** que el iPhone empuje el estado ya calculado (el watch viejo se quedaba en "En ayuno 0:00", RW1).

### D-027 · Varios horarios: uno por día y recorte
- **Fuente:** P1.2.
- **Decisión:** como máximo un horario activo por día de la semana; el editor no deja guardar un conflicto. Si el ayuno de un día y el siguiente se enciman en el tiempo, gana el que empezó y el siguiente se recorta.
- **Descartado:** prioridades entre horarios (complejidad sin caso real).

### D-028 · Un solo publicador y un solo `SurfaceSnapshot`
- **Contexto:** AUDIT RC3, RC5, RC6: rutas que no publicaban, llamadas sueltas desde vistas y tres DTOs con lógica copiada.
- **Decisión:** todo cambio pasa por un comando que termina en `StatePublisher.publish()`. Este arma un `SurfaceSnapshot` (versionado, `nonisolated`, `Codable`, `Sendable`) y lo reparte a widgets, Live Activity, notificaciones y watch. Se publica también al abrir, al volver a primer plano y tras cada importación de Salud.
- **Por qué:** es imposible olvidar una superficie, porque ninguna se actualiza por su cuenta.
- **Descartado:** un manager por superficie llamado desde cada vista (el diseño viejo); observar SwiftData desde cada extensión (lecturas concurrentes del store y cuatro lugares de lógica).
- **Consecuencias:** el snapshot debe probarse por tamaño (límite de 4 KB del `ContentState`) y por compatibilidad de versiones.

### D-029 · App Intents compartidos y store en el App Group
- **Decisión:** las acciones fuera de la app (widgets, controles, Live Activity, Atajos, notificaciones) son App Intents en `OrbitaIntents`, que llaman a los mismos comandos. El store de SwiftData vive en el contenedor del App Group.
- **Por qué:** `LiveActivityIntent` permite iniciar una Live Activity sin abrir la app ("launches your app process without opening the app" [Docs Apple]); con el store en el App Group, el intent puede escribir corra donde corra.
- **Descartado:** acciones que abren la app (fricción); store en el contenedor privado de la app (las extensiones no podrían escribir).
- **Por verificar (M2):** en qué proceso corre cada intent según desde dónde se dispare. *(Resuelto por D-077: todos son `LiveActivityIntent` y corren en la app, confirmado en device con la bitácora `intents.json`.)*

### D-030 · Espejo con Salud por anclas
- **Fuente:** P5 (opción B).
- **Decisión:** base local como fuente de verdad; escritura a Salud guardando el UUID; lectura con `HKAnchoredObjectQueryDescriptor` y ancla guardada: altas ajenas se importan, altas propias se saltan, bajas se borran local. `#Unique` en los UUID.
- **Por qué:** rápido, funciona sin permiso y con el iPhone bloqueado (Salud está cifrado en ese momento), y los puntos salen de una sola base.
- **Descartado:** Salud como única fuente (no se lee con el iPhone bloqueado; afecta widgets y watch); `max(local, Salud)` de la app vieja (cinco fórmulas para el agua).
- **Verificado [Docs Apple]:** anclas desde iOS 15.4 / watchOS 8.5, `results(for:)` como `AsyncSequence`, ancla guardable. `#Unique` desde iOS 18. La entrega en segundo plano exige el entitlement `com.apple.developer.healthkit.background-delivery` (spike S5).
- **Resultado del spike S5 (D-062):** la cuenta gratuita firma la entrega en segundo plano y Salud despierta la app con cada cambio, aunque esté cerrada. La lectura por anclas corre también en cada aviso, no solo al abrir.

### D-031 · Live Activity programada
- **Fuente:** AUDIT §12.3; P10.
- **Decisión:** se programa con `Activity.request(... start:)` 30 min antes de cada cambio de fase (configurable), con `staleDate` 15 min después del cambio y vista alterna al quedar desactualizada. Muestra cuenta regresiva, fase y racha. Su aviso de inicio es el recordatorio de los 30 min.
- **Por qué:** una actividad todo el día es intrusiva; la HIG recomienda actividades cortas y cerrarlas de 15 a 30 min después del evento.
- **Verificado [Docs Apple]:** `start:` desde iOS 26.0; "starts the Live Activity at the specified date, even if the app is in the background"; exige `alertConfiguration`; estado `pending`; las programadas cuentan para el límite de simultáneas.
- **Descartado:** siempre visible durante el ayuno (intrusiva, choca con el límite de 8 h); solo notificación con botón (requiere un toque cada vez; queda como respaldo).
- **Resultado del spike S1 (2026-11-12, iPhone 17, iOS 27.2, cuenta gratuita; #5, PR #69):**
  - **Funciona con la cuenta gratuita:** la actividad programada aparece sola a la hora (a los 4 s del `start:`) con aviso y sonido, con la app en segundo plano **y con la app cerrada a la fuerza**. Pasa de `pending` a `active` y, al llegar a `staleDate`, a `stale`; la vista desactualizada se muestra sola. Se ve en la isla dinámica (compacta y expandida) y **también en el Apple Watch**, con sonido.
  - **Sin cierre automático:** después de desactualizarse siguió en la pantalla de bloqueo más de 3.5 h, hasta que se terminó a mano. El sistema no la quita en `staleDate`.
  - **No se puede fijar el cierre al programar:** `end(_:dismissalPolicy: .after(fecha))` sobre una actividad `pending` la cancela (pasa a `dismissed` y nunca aparece).
  - **Sin duplicación propia del sistema:** una sola petición da una sola actividad; dos peticiones iguales dan dos. Evitar duplicados es trabajo de `reconcile`.
  - **Límite: 5 a la vez** contando las `pending`; la sexta falla con `targetMaximumExceeded`.
  - `Text(fecha, style: .timer)` cuenta hacia arriba después del cambio; no sirve para "faltan".
- **Ajustes al diseño (Aceptada):**
  - `reconcile` revisa `Activity.activities` antes de pedir: una sola actividad por transición (identificada por su fecha) y nunca más de **4** entre `pending` y activas, para dejar un lugar libre. Con dos cambios al día, eso cubre unos dos días sin abrir la app; más allá avisan las notificaciones (D-032).
  - Cuenta regresiva con `Text(timerInterval: inicio...cambio, countsDown: true)` (iOS 16) [Docs Apple], que se detiene en cero.
  - **Cierre:** al desactualizarse muestra el estado nuevo y un botón "Listo" (`LiveActivityIntent`) que la termina sin abrir la app; `reconcile` termina las desactualizadas cada vez que corre, también desde el refresco en segundo plano (confirmado en S4, D-061), pero ese refresco llega cuando el sistema quiere, así que el botón "Listo" se queda. Si nada de eso ocurre, el sistema la termina al cumplir su duración máxima.
  - El respaldo con notificación y `LiveActivityIntent` para **iniciarla** ya no hace falta.
  - El watch también la muestra: #24 revisa cómo se ve ahí.
- **Ajustada por D-076 (#24):** `staleDate` a la hora del cambio, no 15 min después; los 15 min son cuándo se termina. La racha va como campo opcional.

### D-032 · Notificaciones en ventana móvil, sin duplicar
- **Fuente:** P14.
- **Decisión:** en cada `publish()` se borran y reprograman las notificaciones propias dentro del límite de pendientes. Si la Live Activity ya avisa un cambio, no hay notificación de ese mismo cambio (mapa en PLAN §7.4).
- **Descartado:** programar 14 días al guardar un horario sin reprogramar nunca (app vieja).
- **Ajustada por D-064 (spike S7):** el límite es 64, pero iOS se queda con los últimos programados. La ventana es de 7 días con un tope propio de 48, identificadores estables y reemplazo en lugar de borrar todo.

### D-033 · Metas versionadas por fecha
- **Decisión:** las metas viven en `GoalSet` con `effectiveFrom`; un día se califica con la meta vigente ese día.
- **Por qué:** si subes tu meta de agua hoy, ayer no debería dejar de estar cumplido.
- **Descartado:** metas en `@AppStorage` (cambiarlas reescribe la historia).

### D-034 · Libro de XP reconciliable
- **Fuente:** Fase 4, punto E.2 (aprobado).
- **Decisión:** el XP se deriva de los hechos con una función pura; el libro se reconcilia por llave única. Corregir un dato pasado recalcula el XP de ese hecho (puede bajar). Nunca existen eventos negativos.
- **Por qué:** el registro se mantiene honesto y el motor es testeable.
- **Descartado:** congelar el XP de días cerrados (los números dejarían de corresponder a tu historia).

### D-035 · Registro de comida en 3 toques
- **Fuente:** P13.3; Brief III.2.4.
- **Decisión:** repetir (1 a 2 toques), describir con texto o voz, foto, a mano. "Repetir" y "Lo mismo que ayer" se derivan del historial; sin tabla de plantillas en V1.
- **Por qué:** MacroFactor mide velocidad en número de acciones; se adopta esa métrica.
- **Descartado:** plantillas guardadas desde V1 (se agregan si el derivado no basta).

### D-036 · Modelo de Claude configurable, Sonnet 5.5 por defecto
- **Fuente:** P13.1; Fase 4, punto E.3 (aprobado).
- **Decisión:** `claude-sonnet-5-5` por defecto ($2 / $10 por millón de tokens, ~1.2¢ por foto); el modelo es un ajuste. Prueba en M4 con ~20 fotos contra `claude-haiku-5-5` ($0.10 / $0.50).
- **Por qué:** más nuevo y más barato que `claude-sonnet-4-6` ($3 / $15) de la app vieja; Haiku podría bastar a una fracción del costo, pero se decide con datos.
- **Descartado:** `claude-opus-5-5` ($4 / $20; más caro sin ganancia esperada para estimar una foto); modelos en el dispositivo (descartados en la app vieja: Foundation Models exige otro chip, Gemma inmaduro en iOS).
- **Notas técnicas:** HTTP directo (Swift no tiene SDK oficial); Structured Outputs con `output_config.format`; API `2026-10-21` sin `temperature`; `thinking: {type: "between_tools"}` para respuestas rápidas en Sonnet 5.5; manejar `stop_reason: "refusal"`. **Por verificar:** Haiku 5.5 con imágenes.

### D-037 · Espejo local de entrenamientos y acumulados
- **Decisión:** `WorkoutRecord` y `DailyHealthSummary` guardan localmente lo leído de Salud.
- **Por qué:** XP, logros, widgets y watch no pueden depender de que el iPhone esté desbloqueado.

### D-038 · Sistema de movimiento y háptica con tokens
- **Fuente:** HANDOFF §6; Brief I.4 y I.5.
- **Decisión:** tokens de movimiento con nombre (`tap`, `reveal`, `stagger`, `numeric`, `phase`, `dialPreset`, `starBirth`, `levelUp`, `celebrate`, `breath`), cada uno con su versión para Reduce Motion; tokens de háptica con significado fijo; una sola API de háptica en iPhone (`sensoryFeedback`), Core Haptics solo en la respiración. Revisión en device como parte de la definición de terminado de cada historia de interfaz (PLAN §9.4).
- **Por qué:** los prototipos se ven planos (animaciones lineales); con tokens, el acabado es consistente y se afina en un solo lugar. Mezclar UIKit y `sensoryFeedback` apagó la háptica del dial en la app vieja.
- **Descartado:** valores sueltos en cada vista; animaciones lineales.

### D-039 · Punto de conexión del gym
- **Fuente:** P17; revisión del repo `emilianorobles/gym`.
- **Decisión:** no se construye el módulo. Se deja `WorkoutRecord.origin` con caso `gym` y un protocolo `ExerciseSource`. Los entrenamientos de fuerza del watch ya entran por Salud. En el futuro, una entidad `StrengthSet` importada del JSON del gym.
- **Por qué:** el gym ya corre en el Apple Watch y su rumbo es un registro atómico `{ejercicioId, fecha, serie, peso, reps}` que encaja como fuente adicional.

### D-040 · Racha y comodines
- **Decisión:** racha = noches de ayuno cumplido (100% del plan o más). "Hoy no ayuno" ni suma ni rompe. Un ayuno cortado rompe la racha salvo que haya comodín, que se usa solo. Se gana 1 comodín por semana completa; máximo 2 guardados. Se guarda el récord.
- **Por qué:** los comodines evitan el "todo o nada", la causa principal de abandono de rachas [Fuente externa: Duolingo].
- **Descartado:** que un ayuno parcial cuente para la racha (la racha dejaría de significar algo); comodines ilimitados.

### D-041 · Horas extra solo si las marcas
- **Decisión:** al llegar al fin del plan, el ayuno se da por completo. Las horas extra (+10 XP por hora, tope 40) se registran solo si marcas "Sigo ayunando".
- **Por qué:** con arranque automático y sin confirmación, la app no puede saber si seguiste; inventar horas haría falso el registro.
- **Descartado:** asumir que sigues hasta que registres una comida (inflaría los ayunos si no registras todo).

### D-042 · Peso de tendencia exponencial
- **Fuente:** P9.3.
- **Decisión:** promedio móvil exponencial con `α = 0.1` por día, ajustado por días sin dato (`1 − (1 − α)^Δ`); ritmo = pendiente de 14 días; proyección solo si el ritmo va hacia la meta; con menos de 7 datos no se muestra tendencia.
- **Por qué:** suaviza el ruido diario (agua, sal) y es el método estándar (The Hacker's Diet, MacroFactor [Fuente externa]).
- **Descartado:** promedio simple de 7 días (reacciona tarde y se distorsiona con huecos).
- **Por verificar (M6):** el factor `α`.

### D-043 · Estrategia de pruebas
- **Decisión:** Swift Testing en el paquete; reloj, calendario y zona horaria inyectados; tablas parametrizadas de duraciones, medianoche, zonas horarias y horario de verano; escenarios dorados para puntos y rachas; dobles falsos para Salud y schedulers; checklist en device para lo que el simulador no cubre (PLAN §13).
- **Por qué:** la lógica de fechas fue la parte sin tests de la app vieja y la más frágil.
- **Descartado:** depender de pruebas de UI (lentas y frágiles para lógica de fechas); pruebas de capturas con dependencias externas (D-020: sin dependencias).

### D-044 · Watch: fase local y cola de comandos
- **Contexto:** AUDIT RW1 a RW4.
- **Decisión:** el watch guarda el último `SurfaceSnapshot` y calcula la fase con `OrbitaCore`. Los comandos llevan id: `sendMessage` si el iPhone está alcanzable, si no `transferUserInfo`. El iPhone los aplica una vez (`ProcessedCommand`), responde sin esperar a Salud y luego publica.
- **Por qué:** `transferUserInfo` encola y entrega en orden aunque la app se suspenda [Docs Apple]; el watch funciona sin el iPhone cerca.
- **Descartado:** el watch escribiendo agua directo en Salud (requiere permiso de Salud en el watch y deduplicar dos escritores; se reevalúa si la cola no basta).
- **Spikes S2 y S3 (2026-11-12):** depurar watchOS 26.6 quedó resuelto en S3 (D-058). S2 confirmó en el Ultra 1 que, con la cuenta gratuita, la app del watch y su complicación comparten archivos por el App Group:
  - **Firma:** la app del watch y la extensión de complicaciones llevan `group.com.emilianorobles.orbita` en su firma y en su perfil gratuito. No hubo que pedir nada aparte: Xcode lo agregó al registrar los App IDs.
  - **Lectura:** la complicación rectangular mostró el mismo contador que escribió la app, sin caer en "sin contenedor" ni "sin archivo".
  - **Recarga:** con `WidgetCenter.shared.reloadTimelines(ofKind:)` pedido desde la app abierta, la carátula ya tenía el número nuevo al salir de la app; la hora de lectura cambió en cada recarga. Con la app en primer plano esas recargas no gastan el presupuesto diario [Docs Apple].
  - **Persistencia:** el número siguió igual tras bloquear el watch y tras reiniciarlo.
- **Consecuencias:** se mantiene PLAN §7.6: el watch guarda el snapshot en un archivo de su App Group y las complicaciones lo leen de ahí. El identificador y la búsqueda del contenedor viven en `OrbitaSurface.AppGroup`. El App Group del watch y el del iPhone son contenedores distintos aunque tengan el mismo nombre, así que del iPhone al watch los datos siguen viajando por WatchConnectivity. `transferUserInfo` no funciona en el simulador: se prueba en device con #50.

### D-045 · Orden de hitos: gamificación antes que agua y comida
- **Fuente:** Fase 4, punto E.1 (aprobado).
- **Decisión:** M0 fundaciones · M1 ayuno · M2 superficies · M3 gamificación del ayuno · M4 agua, comida y déficit · M5 ejercicio · M6 cuerpo · M7 watch · M8 respaldo y pulido.
- **Por qué:** la motivación llega pronto con el pilar central; cada hito deja la app usable.
- **Descartado:** agua y comida antes de la gamificación.

### D-046 · Medidas, frecuencias y guía
- **Fuente:** P9; Brief II.3.
- **Decisión:** peso, % de grasa, cintura, cadera, pecho, cuello y estatura (lista configurable); peso diario en la mañana; medidas cada 2 semanas en día y hora fijos; foto de progreso opcional al medirse; sistema métrico. Guía: mapa "Órbitas del cuerpo" + acercamiento de línea + cinta deslizable con teclado alterno.

### D-047 · Privacidad
- **Fuente:** P18; HIG Live Activities.
- **Decisión:** API key solo en Keychain; Face ID opcional al abrir; nada sensible (peso, fotos) en pantalla de bloqueo, widgets ni Live Activity.

---

## Parte 3 · Aprendizajes de los prototipos

### D-048 · `Shape` siempre `nonisolated`
- **Contexto:** con Swift 6 y aislamiento por defecto en `MainActor`, SwiftUI dibuja las figuras fuera del hilo principal.
- **Decisión:** toda `Shape` se declara `nonisolated`.

### D-049 · En `Canvas`, un `drawLayer` por elemento con filtro
- **Contexto:** `addFilter` es acumulativo; aplicar una sombra por estrella en el mismo contexto colgó el prototipo.
- **Decisión:** cada elemento con filtro se dibuja en su propia capa (`drawLayer`).

### D-050 · Capturas del simulador con apertura de calentamiento
- **Contexto:** la primera captura tras cambiar la apariencia salía negra.
- **Decisión:** tras `xcrun simctl ui <sim> appearance`, abrir la app una vez, esperar unos 5 s y luego capturar.

### D-051 · Profundidad y luz como tokens; avisos neutros
- **Fecha:** 2026-11-10. **Fuente:** revisión del primer bloque de Claude Design.
- **Contexto:** Claude Design siguió el brief al pie de la letra y quedó "plano": el brief daba colores como valores fijos y no fijaba los efectos que daban relieve al prototipo (arco de 22 pt con resplandor, halo del sol, rellenos con degradado, vidrio). Además usó Inter en vez de SF Pro y ámbar para advertencias.
- **Decisión:** la Parte I del brief gana la tabla "Profundidad y luz" (`glow.arc`, `glow.sun`, `glow.star`, `glow.window`, `fill.gradient`, `glass.control`, `shadow.onSky`, `surface.flat`), la regla de fuente del sistema en mockups HTML, un componente "Aviso" neutro y las reglas de XP (I.10). Los mismos tokens se implementan en `OrbitaDesign`.
- **Por qué:** el relieve sale de la luz en pocos elementos (cielo, dial, astros, vidrio, números grandes), no de sombras en tarjetas, que la HIG pide mantener sobrias. Fijarlo como tokens evita que cada pantalla lo interprete distinto. Ámbar ya significa ventana y comida (mismo color, mismo significado).
- **Descartado:** sombras en todas las tarjetas (recarga la interfaz); un color nuevo de advertencia (otro significado más que aprender; el ícono y el texto bastan); dejar la profundidad "a criterio" de cada pantalla.

---

## Parte 5 · Desarrollo (M0 en adelante)

### D-052 · Approachable Concurrency sobre Swift 6
- **Fecha:** 2026-11-11. **Fuente:** #1.
- **Contexto:** D-021 descartó "Swift 5 con Approachable Concurrency". Al crear el proyecto quedaba por decidir si, ya en modo Swift 6, se activan las dos funciones que agrega ese ajuste de Xcode: `NonisolatedNonsendingByDefault` (una función `async` no aislada corre en el actor de quien la llama) e `InferIsolatedConformances` (un tipo `@MainActor` puede cumplir un protocolo con una conformidad aislada). El prototipo DesignLab ya las usaba.
- **Decisión:** se activan en los 4 targets (`SWIFT_APPROACHABLE_CONCURRENCY = YES` en `Config/Base.xcconfig`) y en todas las librerías de `OrbitaKit` (`enableUpcomingFeature` en `Package.swift`), para que app y paquete se comporten igual. El modo Swift 6 y la concurrencia estricta completa (D-021) no cambian.
- **Por qué:** es el comportamiento al que va Swift, y evita errores de "sending" que no protegen de nada: con él, llamar una función `async` del núcleo desde la interfaz no salta de hilo sin que se pida. Tenerlo igual en ambos lados evita que el mismo código signifique cosas distintas según el módulo.
- **Descartado:** activarlo solo en los targets de Xcode (app y paquete con reglas distintas, confuso al mover código); dejarlo apagado (más anotaciones `sending` y `@concurrent` sin ganar seguridad).
- **Consecuencias:** el trabajo pesado que deba salir del hilo principal se marca explícitamente con `@concurrent`.

### D-053 · Identidad y configuración del proyecto de Xcode
- **Fecha:** 2026-11-11. **Fuente:** #1.
- **Decisión:**
  - Bundle IDs: `com.emilianorobles.orbita` (app), `.widgets`, `.watchkitapp` y `.watchkitapp.widgets`. App Group: `group.com.emilianorobles.orbita`. El ID del watch empieza con el de la app de iPhone, como pide watchOS para una app con compañera.
  - Ajustes comunes en `Config/Base.xcconfig`; lo propio de cada target (bundle ID, SDK, Info.plist) en el proyecto. El App Group va escrito tal cual en los 4 entitlements, sin variable: la pestaña Signing & Capabilities muestra la variable sin resolver y no está verificado que la firma automática la sustituya al registrar el grupo con Apple.
  - El Team ID del Personal Team va en `Config/Team.xcconfig.local`, que git ignora, incluido con `#include?` (si el archivo no existe, se compila igual para simulador).
  - Carpetas sincronizadas de Xcode (`PBXFileSystemSynchronizedRootGroup`): un archivo nuevo en `Orbita/` entra al target sin tocar el `.pbxproj`. Info.plist de extensiones y entitlements viven en `Config/`, fuera de esas carpetas, para que no se copien como recursos.
  - Cada target lleva su propio `Localizable.xcstrings` e `InfoPlist.xcstrings` (es fuente, en traducido), porque una extensión busca sus textos en su propio bundle.
- **Por qué:** un solo lugar para cada ajuste; el `.pbxproj` casi no cambia con el día a día (menos conflictos); el Team ID es personal y no hace falta en el repo.
- **Descartado:** XcodeGen o Tuist (herramienta externa solo para generar el proyecto); el asistente de Xcode (requiere clics y deja ajustes repetidos en cada target); el Team ID en el `.pbxproj` (se colaría al repo cada vez que se elige en la pestaña Signing).
- **Consecuencias:** si eliges el equipo en la pestaña Signing de Xcode, Xcode lo escribe en el `.pbxproj` y gana sobre el `.xcconfig`; hay que usar el archivo local. Las pruebas del paquete no se cuelgan del esquema de la app (Xcode no las encuentra con un paquete local); se corren con `swift test` y el #2 decide el resto.

### D-054 · Script de pruebas y CI mínimo en GitHub Actions
- **Fecha:** 2026-11-11. **Fuente:** #2.
- **Contexto:** PLAN §13 pedía una sola orden para probar todo y dejaba abierto si usar GitHub Actions. Verificado hoy en la documentación de GitHub: el plan gratuito incluye **$12 USD al mes** de cómputo (ya no se cuenta en minutos ni hay multiplicador); Linux cuesta $0.006 por minuto y macOS $0.062, unos 190 minutos de macOS al mes. Xcode 27.2 solo está en la imagen `xcode-27`, en vista previa; `macos-latest` llega a Xcode 26.6.
- **Decisión:**
  - `scripts/test.sh` corre en orden: fronteras de `OrbitaCore` (solo Foundation, D-020), rayas largas, `swift test` y la compilación de los esquemas `Orbita` y `OrbitaWatch` en simuladores genéricos. Con `--paquete` omite la compilación.
  - CI en GitHub Actions: en cada PR a `main`, imagen `xcode-27`, solo `scripts/test.sh --paquete`, `timeout-minutes: 10`, cancelación de la corrida anterior y `actions/checkout` fijado por SHA. El límite de gasto de Actions de la cuenta se deja en $0 para que se detenga al acabarse lo incluido.
- **Por qué:** una sola orden que es la misma en la Mac y en CI, así que no pueden divergir. Las pruebas del paquete tardan segundos y caben de sobra en lo incluido; compilar los 4 targets en CI gastaría el saldo en pocas corridas y ya se hace en la Mac antes de cada PR.
- **Descartado:** sin CI (pierde el aviso automático si algo se rompe); compilar los targets en CI (costo); correr el paquete en Linux, 10 veces más barato (el paquete importará SwiftData y HealthKit, que no existen en Linux); `macos-latest` (no tiene Xcode 27.2).
- **Consecuencias:** la imagen en vista previa puede fallar por causas ajenas al código; si pasa seguido, se apaga el workflow. Cuando `macos-latest` traiga Xcode 27.2, se cambia `runs-on`. El script se escribe para el bash 3.2 de macOS (sin `\u` ni `case` dentro de `$( )`).

### D-055 · Tokens de color en código, contraste y accesibilidad
- **Fecha:** 2026-11-12. **Fuente:** #3.
- **Contexto:** al implementar los tokens del brief I.2 en `OrbitaDesign` había que decidir dónde viven los colores, qué pasa con Increase Contrast y Reduce Transparency (PLAN §9.3 lo pedía sin números) y cómo se comprueba que la paleta se lee.
- **Decisión:**
  - **Colores en código:** cada `ColorToken` guarda su hex de claro y oscuro (`RGB`, sin SwiftUI) y se convierte a `Color` con `UIColor(dynamicProvider:)` en iOS [Docs Apple]. En watchOS esa API no existe [Docs Apple] y el watch siempre es oscuro: usa el valor oscuro. En macOS (solo para `swift test` y previews), `NSColor(name:dynamicProvider:)`. Se usan como `.orbita(.ink)` y `.orbitaGradient(.water)`.
  - **Increase Contrast:** resplandores a la mitad de opacidad, borde de tarjetas de `hairline` a `inkSecondary`, texto secundario sobre el cielo de 75 % a 90 % (solo de noche en oscuro: de día y en claro va completo, D-081).
  - **Reduce Transparency:** Liquid Glass se adapta solo a Reduce Transparency e Increase Contrast [HIG Materials; Adopting Liquid Glass]; no se agrega un respaldo propio. Se revisa en device.
  - **Contraste (WCAG 2.x, probado en `OrbitaDesignTests`):** `ink`, `inkSecondary` y `fast` pasan 4.5:1 sobre `background` y `surface` en ambos modos. Dos reglas salen de los números: (1) `inkSecondary` sobre `surfaceRaised` en claro da 4.45:1, así que el Aviso usa `ink` también en el detalle; (2) en claro, `window`, `water`, `move` y `good` no sirven como texto (2.1 a 3.9:1); en oscuro sí (más de 7:1). `window` en claro tampoco llega a 3:1 como gráfico; se acepta porque sus barras siempre van con valor y etiqueta en texto.
  - **Display** (64 pt) y **número grande** crecen con `@ScaledMetric` relativo a Large Title y se encogen hasta 50 % antes de cortarse en tamaños AX.
  - **Catálogo** (`TokenCatalog`) es herramienta de desarrollo: textos con `verbatim`, sin traducir, y la app lo muestra solo en Debug hasta que llegue Hoy (#17).
- **Por qué:** en código, los colores se prueban en segundos sin simulador (contraste, que existan claro y oscuro, el cielo); un Asset Catalog no se puede probar con `swift test`. Las reglas de contraste salen de medir, no de opinar.
- **Descartado:** Asset Catalog con variantes de alto contraste (no se prueba fuera de Xcode y esconde los valores en JSON); respaldo propio para el vidrio (duplicaría lo que ya hace el sistema); oscurecer los acentos del brief para que sirvan como texto en claro (cambia la identidad; la regla de uso basta).
- **Consecuencias:** quien use un acento como texto en claro rompe la regla; la revisión de contraste en device (PLAN §9.4) lo cuida. La fuente redondeada del watch se aplica con las complicaciones (#53).

### D-056 · Háptica del watch con `sensoryFeedback`
- **Fecha:** 2026-11-12. **Fuente:** #4. **Cambia:** PLAN §9.2, que decía `WKInterfaceDevice.play` en el watch.
- **Contexto:** `sensoryFeedback` existe en watchOS 10 [Docs Apple] y `SensoryFeedback` trae `selection`, `increase`, `decrease`, `start`, `stop`, `success` y `error`, que cubren casi toda la tabla de háptica del watch.
- **Decisión:** iPhone y watch usan solo `sensoryFeedback`, a través de `.orbitaHaptic(_:trigger:)` y `.orbitaHaptic(trigger:_:)`. Watch: Click = `selection`, Up = `increase`, Down = `decrease`, Start/Stop = `start`/`stop`, Success = `success`, Failure = `error`. `retry` no tiene equivalente y no se crea todavía: se decide con la cola de comandos del watch (#51). El interruptor global vive en `UserDefaults` (`orbita.haptics.enabled`) y se aplica con la `condition` de `sensoryFeedback`.
- **Por qué:** una sola API y un solo interruptor en las dos plataformas (la regla de CLAUDE.md); la háptica queda atada al cambio de estado que la provoca, igual que la animación.
- **Descartado:** `WKInterfaceDevice.play` en el watch (segunda API, segundo lugar para respetar el interruptor, imperativa).
- **Verificado en el Ultra 1 (2026-11-12, watchOS 26.6.1, spike S3, #7) [Device]:**

  | `SensoryFeedback` | Tokens | Cómo se siente |
  |---|---|---|
  | `selection` | `dialStep`, `logged` | Un toque suave, sin sonido |
  | `increase` | `goalReached`, `breathInhale` | Dos toques; sonido de dos tonos, como de "completado" |
  | `start` | `phaseStart` | Un toque; sonido de un tono |
  | `stop` | `phaseEnd` | Dos toques; sonido de dos tonos iguales |
  | `decrease` | `breathExhale` | Dos toques rápidos; dos tonos descendentes |
  | `success` | `levelUp` | Tres toques; tres tonos ascendentes |
  | `error` | `error` | Vibración larga; sonido de tres toques, como de "error" |

  Ninguna se confunde con otra y ninguna se siente demasiado fuerte o débil para su uso, ni `logged`. En el watch **todas menos `selection` llevan sonido**, y el interruptor `orbita.haptics.enabled` apaga la vibración y el sonido juntos.
- **Consecuencia:** en la respiración del watch (#52), `breathInhale` y `breathExhale` sonarían en cada ciclo; ahí se decide si se usa `selection` o si basta con que el modo silencioso del watch apague el sonido [Por verificar].

### D-057 · Texto sobre `fast` y radio de botones con texto
- **Fecha:** 2026-11-12. **Fuente:** #4, capturas del catálogo de movimiento.
- **Contexto:** (1) en oscuro `fast` es `#8F94FF`, claro, y el texto blanco del botón principal queda en 2.68:1; (2) con Dynamic Type AX el texto de un botón ocupa varias líneas y una `Capsule` (radio = media altura) recorta sus esquinas.
- **Decisión:** token `onFast` (blanco en claro, `#0B0D1A` en oscuro; 6.33:1 y 7.22:1, probado) para texto e íconos sobre relleno `fast`. Los botones con texto usan `RoundedRectangle` con `OrbitaSpace.controlRadius` (22 pt): a 44 pt de alto se ve igual que una cápsula y con texto alto no recorta. La cápsula queda para controles de una sola línea que no crecen (íconos, vidrio).
- **Por qué:** el botón principal es el control más importante y debe leerse en ambos modos; el texto grande no debe salirse de su fondo.
- **Descartado:** oscurecer `fast` en oscuro (pierde el brillo del arco); limitar Dynamic Type en los botones (rompe accesibilidad).

### D-058 · Instalar y depurar en el Apple Watch con cuenta gratuita
- **Fecha:** 2026-11-12. **Fuente:** #7 (spike S3).
- **Contexto:** al correr el esquema `Orbita` en el iPhone, la app de iPhone se instalaba pero la del watch no. En la app Watch del iPhone, Órbita salía en "Apps disponibles"; el botón Instalar mostraba progreso, terminaba sin error y la app nunca aparecía en el Ultra 1.
- **Causas (dos, encontradas en este orden):**
  1. **El perfil no incluía el watch.** Con el Personal Team, Xcode registra en la cuenta **solo el dispositivo que es destino de la compilación**. Como siempre se compiló para el iPhone, los perfiles de `.watchkitapp` y `.watchkitapp.widgets` solo traían el UDID del iPhone en `ProvisionedDevices`. Esto impedía también la instalación directa.
  2. **watchOS no acepta apps con perfil gratuito que lleguen desde el iPhone.** Ya con el perfil correcto, la instalación desde la app Watch siguió fallando. El log del iPhone (`appconduitd`) trae la respuesta del watch: `MIInstallerErrorDomain` código 111, "is authorized by a free provisioning profile, but apps validated by those are not allowed to be installed from this source" (`ApplicationVerificationFailed`). El iPhone transfiere la app completa y el watch la rechaza al validarla; la app Watch no muestra el error y en el watch queda un ícono que al tocarlo dice "No se pudo instalar". Es una regla del sistema, no del proyecto. [Device, log del iPhone]
- **Decisión (procedimiento):**
  1. Con la cuenta gratuita, la app del watch **solo se instala directo desde la Mac**: esquema `OrbitaWatch` con el watch como destino, o `xcrun devicectl device install app --device <UDID del watch> <ruta>/Debug-watchos/OrbitaWatch.app`. El esquema `Orbita` instala solo la app de iPhone.
  2. Con cada watch nuevo, o si cambia el Personal Team, la primera compilación para el watch debe registrarlo: `xcodebuild -scheme OrbitaWatch -destination 'id=<UDID del watch>' -allowProvisioningUpdates -allowProvisioningDeviceRegistration build` (o Cmd+R con el watch elegido en Xcode). Se comprueba con `security cms -D -i <ruta>/OrbitaWatch.app/embedded.mobileprovision`: debe listar el UDID del watch en `ProvisionedDevices`.
  3. Cada 7 días, al vencer el certificado, se reinstalan **las dos**: `Orbita` en el iPhone y `OrbitaWatch` en el watch.
- **Hallazgos [Device]:**
  - Ultra 1 (Watch6,18) con watchOS 26.6.1 y modo de desarrollador encendido. Xcode 27.2 lo lista como destino `arm64_32`. El error del 2026-11-11 (versión de watchOS vacía) desapareció solo, cuando Xcode terminó de preparar el watch; el proyecto no cambió.
  - **Primera depuración:** Xcode intenta descargar de Apple los símbolos de watchOS 26.6.1 y falla con un HTTP 403 (`DataGatheringNSURLSessionDelegate`). Después los copia del watch por Wi-Fi: unos 2.1 GB en unos 15 min, en `~/Library/Developer/Xcode/watchOS DeviceSupport/Watch6,18 26.6.1 (23U95)`. El 403 no impide nada; hay que dejar el watch desbloqueado hasta que termine. Se repite solo si cambia la versión de watchOS.
  - Con breakpoints, Xcode se detiene y continúa bien en el watch.
  - Si se borra la app del watch, el iPhone la marca para no reinstalarla ("marked to skip watch install"). Con la cuenta gratuita no cambia nada, porque ese camino tampoco funciona.
  - El binario del watch ya traía `arm64` y `arm64_32` (`ARCHS_STANDARD`); la arquitectura no era el problema.
  - `xcrun devicectl device install app` puede fallar con "Connection invalid" (`CoreDeviceError` 3002) si el watch se bloquea durante la instalación. Con el watch desbloqueado, el reintento funciona.
  - No hizo falta confiar en el certificado desde el watch: la app abrió con la confianza que ya tenía el iPhone.
  - Los logs de un dispositivo (`sudo log collect --device-udid`, `devicectl device sysdiagnose`) **necesitan cable**; por Wi-Fi fallan con "Device not configured" o `DiagnoseError`.
  - El perfil del watch trae el App Group `group.com.emilianorobles.orbita`. Falta probar que el watch y su complicación lo lean (S2, #6).
  - Se usan 4 App IDs de los 10 que permite la cuenta gratuita cada 7 días.
- **Descartado:** cambiar `ARCHS` (ya incluía `arm64_32`); instalar desde la app Watch (el watch rechaza perfiles gratuitos por ese camino); elegir el equipo en la pestaña Signing (lo escribe en el `.pbxproj`, D-053); pagar el Apple Developer Program solo por esto (la instalación directa basta para una app personal).
- **Consecuencias:** la app del watch no llega sola al reloj; cualquier guía de instalación (README, notas de M7) debe pedir los dos esquemas. Si algún día se paga la cuenta, se revisa esta decisión.
- **Prueba en device (2026-11-12):** instalación directa, breakpoint (se detiene, `po` muestra el valor, continúa y vuelve a detenerse) y háptica, todo correcto. El error 111 se reprodujo desde la app Watch. Resultados de háptica en D-056.

### D-059 · Fijar el ayuno en curso para que sobreviva a un viaje
- **Fecha:** 2026-11-12. **Fuente:** #12. Aclara D-023 y D-024.
- **Contexto:** D-024 dice que un ayuno que ya empezó conserva su fin absoluto aunque viajes. Pero D-023 solo guarda una ocurrencia al ajustarla o al terminar. Si empiezas a las 20:00 en Ciudad de México, vuelas a Madrid y no tocas la app, nada fijó ese ayuno: el motor lo recalcula con el horario flotante como "20:00 de Madrid" y el fin se mueve 7 horas.
- **Decisión:** la ocurrencia en curso se **fija** como un registro `active` con su zona horaria (`FastOccurrence.pinnedAsActive()`). El motor solo ofrece la función; quien la llama es OrbitaData, cada vez que la app corre: al abrir, en el refresco en segundo plano (S4, #8) y al cambiar la zona horaria del sistema. El `SurfaceSnapshot` de widgets y watch lleva la ocurrencia en curso ya fijada (#22).
- **Por qué:** el motor no sabe dónde estabas cuando empezó el ayuno, solo recibe el calendario de ahora. Guardar ese dato es justo el trabajo de un registro, y fijarlo es idempotente gracias a `slotKey`.
- **Descartado:** que el motor recuerde la zona de cada día (necesitaría un historial de zonas que nadie le da); calcular todo en una zona fija (rompe el horario flotante de D-024); fijar todos los ayunos al crear el horario (es materializar el futuro, lo que D-023 evita).
- **Consecuencias:** queda un hueco: si el ayuno empieza con la app cerrada y viajas antes de que corra cualquier camino que lo fije, el fin se mueve. Con el refresco en segundo plano y la apertura de la app el hueco es pequeño; se revisa con el resultado de S4. `FastRecord` suma el campo `continuesPastPlan` (D-060).
- **Revisado con S4 (D-061):** el refresco sí corre con la app cerrada, pero puede pasar más de 7 h sin correr (toda la noche). El hueco existe sobre todo en un vuelo nocturno. Se cierra en #13 si OrbitaData guarda la última zona horaria vista: al correr en otra zona, fija con la zona anterior la ocurrencia que ya había empezado.
- **Resuelto en #13 (D-065):** `StoreMarker` guarda la última zona y `settle` hace una pasada con la zona anterior antes de la nueva.

### D-060 · Reglas finas del motor del ayuno
- **Fecha:** 2026-11-12. **Fuente:** #12. Detalla PLAN §3.1 donde no decía qué hacer.
- **Decisiones:**
  1. **Fin en hora de reloj.** El fin de un horario es la hora local del reloj (20:00 + 16 h = 12:00 del día siguiente), no el inicio más 16 h reales; la duración sí se cuenta en segundos reales (D-006). Un plan de una vez, en cambio, dura tiempo real: 36 h son 36 h.
  2. **Horas que no existen o se repiten.** Si el inicio o el fin cae en la hora que se salta en primavera, se recorre lo que dura el salto (02:30 pasa a 03:30); si cae en la hora repetida de otoño, se usa la primera. Es lo que hace `Calendar.date(from:)`, probado en los tests.
  3. **"Sigo ayunando" es un campo.** `RecordSpec.continuesPastPlan` distingue un ayuno abierto por horas extra de uno solo fijado (D-059): un registro `active` sin ese campo se da por completo al llegar al fin del plan (D-041).
  4. **Un ayuno abierto absorbe al siguiente.** Mientras sigues ayunando, la ocurrencia calculada que empezaría encima no aparece. Al registrar el fin, la siguiente se recorta a ese fin (D-027).
  5. **Lo asentado no se recorta.** El recorte de D-027 solo mueve ocurrencias calculadas; dos registros que se enciman se quedan como están, y `phase(at:)` elige el que empezó primero. Al recortar se mueve también el inicio del plan, así su crédito se mide contra el plan recortado.
  6. **Sin ventana infinita.** Si no hay ningún ayuno por delante, la fase es `noSchedule`; `window(until:after:)` siempre tiene fin. `after` es `nil` si todavía no hubo ningún ayuno.
  7. **Un horario no inventa el pasado.** `ScheduleSpec.createdAt` (ya en el modelo de PLAN §2.2): no se calculan ocurrencias que empiecen antes de crear el horario.
  8. **La historia se queda.** Un registro cuyo horario cambió o se borró sigue apareciendo tal cual.
  9. **Transiciones.** Solo inicio y fin de ayunos, dentro de 60 días; "Hoy no ayuno" no genera ninguna y un ayuno abierto no tiene fin. A la misma hora va primero el fin y luego el inicio del recortado.
  10. **Calendario gregoriano siempre.** El motor usa solo la zona horaria del calendario que recibe; así `LocalDay` y `slotKey` son iguales en cualquier aparato, aunque el teléfono use otro calendario.
- **Descartado:** fin en tiempo real para horarios (un 20:00 a 12:00 terminaría a las 11:00 o a las 13:00 la noche del cambio, y el plan dice "a las 12"); recortar también lo asentado (reescribiría historia); `window(until: nil)` (una ventana sin fin no le sirve a ninguna superficie y es lo mismo que "sin horario").

### D-061 · Refresco en segundo plano: oportunista, nunca puntual
- **Fecha:** 2026-11-13. **Fuente:** spike S4 (#8, PR #72). Cierra lo que D-031 dejó pendiente y responde la duda de PLAN §7.1.
- **Contexto:** ¿iOS despierta la app con un `BGAppRefreshTask` si está firmada con la cuenta gratuita? Y si la despierta, ¿alcanza para terminar las Live Activities desactualizadas y para publicar el estado sin abrir la app?
- **Resultado del spike (2026-11-12 y 13, iPhone 17, iOS 27.2, cuenta gratuita) [Device]:**
  - **Funciona con la cuenta gratuita.** Solo hacen falta dos llaves en el Info.plist (`BGTaskSchedulerPermittedIdentifiers` y `UIBackgroundModes` con `fetch`); no es un entitlement.
  - **Termina Live Activities sin abrir la app:** con el refresco forzado desde Xcode, terminó la actividad desactualizada ("1 desactualizadas terminadas de 1").
  - **Corrió solo, sin abrir la app en toda la noche:** 4 veces en unas 10 h, y cada corrida pidió la siguiente.
  - **Cuándo corre lo decide iOS.** Con 15 min como piso, la demora sobre la fecha mínima fue de 15 s, 38 s, 1 h 9 min y **7 h 33 min**. Entre las 00:54 y las 08:27 no corrió nada; volvió a correr en la mañana.
  - **Reprogramar empuja la fecha.** Como solo puede haber un refresco pendiente y pedir otro lo reemplaza, cada vez que la app pasaba a segundo plano la fecha mínima se movía 15 min más tarde. Con un uso normal (abrir y cerrar varias veces), el refresco nunca llegaría.
- **Decisión:**
  1. La app registra **un** `BGAppRefreshTask` (`<prefijo>.refresh`, con `.backgroundTask(.appRefresh(_:))` de SwiftUI, iOS 16 [Docs Apple]). Al correr hace lo mismo que al abrir la app: fija el ayuno en curso (D-059) y llama a `StatePublisher.publish(reason: .backgroundRefresh)`. Así `reconcile` termina las Live Activities desactualizadas, recarga widgets y reprograma notificaciones.
  2. **Es una oportunidad, no una cita.** Nada que tenga hora depende de él: la Live Activity se programa con `start:` y `staleDate` (D-031), las notificaciones quedan programadas de antemano (D-032) y los widgets llevan en su timeline una entrada por cada transición próxima (PLAN §7.2).
  3. **Cómo se pide:** desde el propio refresco siempre se pide el siguiente. Al pasar a segundo plano, solo si no hay uno pendiente (`pendingTaskRequests()`), para no empujar la fecha. Piso de 15 min.
  4. Se pide con `try await submitTaskRequest(_:)`: `submit(_:)` sale como deprecado con el SDK de iOS 27.2 (aviso del compilador).
- **Descartado:** pedir el refresco cada vez que la app pasa a segundo plano (lo que hacía el spike: empuja la fecha y el refresco no llega); poner la fecha mínima en la próxima transición (con demoras de horas no gana nada y pierde oportunidades); `BGProcessingTask` (es para trabajo largo, se suele dar con el iPhone cargando y no aporta aquí).
- **Consecuencias:** el botón "Listo" de la Live Activity se queda (D-031). La mañana se pone al día cuando el sistema vuelve a correr el refresco o cuando abres la app, no a una hora fija. El hueco del viaje de D-059 queda pequeño de día y grande de noche. El código del spike sigue en Debug como herramienta; la versión real va con `StatePublisher` (#22).

### D-062 · Salud despierta la app con cada cambio
- **Fecha:** 2026-11-13. **Fuente:** spike S5 (#9, PR #74). Completa D-030 y responde PLAN §6 ("Cuándo corre").
- **Contexto:** D-030 lee Salud por anclas al abrir y al volver a la app. Faltaba saber si, con la cuenta gratuita, Salud puede avisar a la app de datos nuevos sin abrirla (`HKObserverQuery` con `enableBackgroundDelivery`).
- **Resultado del spike (iPhone 17, iOS 27.2, cuenta gratuita, agua) [Device]:**
  - **Firma e instala.** El perfil gratuito trae `healthkit` y `healthkit.background-delivery`; activar la entrega inmediata no da error.
  - **Avisa con cada registro, sin límite por hora para el agua:** dos registros con un minuto de diferencia dieron dos avisos (44 s entre ellos), de 9 a 25 s después del registro, con la app en segundo plano.
  - **Despierta la app aunque la hayas cerrado a la fuerza:** iOS la abrió en segundo plano (proceso de 0 s) a los 26 s del registro, sin que la tocaras. El refresco del S4 no hace eso (D-061).
  - **Con el iPhone bloqueado no avisa:** un registro hecho con el iPhone bloqueado (desde Atajos) llegó como aviso al desbloquear, con la app todavía en segundo plano. No hubo error de "Salud cifrada": Salud guarda lo nuevo en un archivo temporal y lo junta al desbloquear [Docs Apple: `errorDatabaseInaccessible`].
  - **La consulta avisa sola al crearse y al volver a la app.** Cada arranque dio un aviso inmediato, y también hubo avisos al abrir la app sin datos nuevos.
  - **Una consulta creada antes del permiso no sirve:** recibe "Authorization not determined" y ya no avisa aunque después des el permiso. Hubo que cerrar y abrir la app.
- **Decisión:**
  1. El espejo de Salud (#33) usa la entrega en segundo plano. En cada aviso hace la lectura por anclas de ese tipo (D-030) y, si hubo cambios, publica (`StatePublisher`, #22). Así, el agua que registras desde el watch, Atajos u otra app llega a los widgets sin abrir Órbita.
  2. Las consultas que vigilan se crean **al arrancar la app** (como pide Apple) y solo si ya hay permiso. Al dar el permiso en la app, se crean en ese momento.
  3. **El aviso no trae datos,** solo dice "algo cambió". Como llega también al crear la consulta y al volver a la app, la lectura debe ser barata e idempotente: con el ancla, un aviso sin cambios no hace nada.
  4. Siempre se llama al `completion` de Salud, incluso si la lectura falla; si no, tras 3 fallos Salud deja de avisar [Docs Apple].
  5. **Frecuencia (propuesta para #33):** `.immediate` para lo que registras tú (agua, comida, peso, medidas) y para los entrenamientos; `.hourly` para la energía activa y basal y los minutos de ejercicio, que el watch escribe todo el tiempo. Se ajusta en #33 viendo la batería.
- **Descartado:** solo leer al abrir y al volver (plan B; deja los widgets atrasados cuando registras desde otra app); `.immediate` para todo (la energía activa cambia cada pocos minutos y despertaría la app sin necesidad); depender del refresco del S4 para Salud (llega cuando iOS quiere).
- **Consecuencias:** la app arranca en segundo plano con más frecuencia, así que todo lo que corre al arrancar debe ser ligero (sin interfaz ni trabajo pesado antes de que lo pida una escena). Al registrar desde el iPhone bloqueado (Atajos, Siri) el aviso llega al desbloquear. En el watch la entrega comparte presupuesto con su refresco (unas 4 por hora con complicación [Docs Apple]); se revisa en M7. El código del spike sigue en Debug como herramienta.

### D-063 · Fitness+ se reconoce por su clave; el historial puede venir recortado
- **Fecha:** 2026-11-13. **Fuente:** spike S6 (#10, PR #75). Confirma D-015 y completa PLAN §6.
- **Contexto:** D-015 da insignia y logros a Fitness+ y PLAN §6 supone que un entrenamiento es de Fitness+ si trae `HKMetadataKeyAppleFitnessPlusCatalogIdentifier`. Faltaba verlo con datos reales y saber qué más trae un entrenamiento. Al preparar el spike salió algo nuevo de iOS 27: la persona puede compartir solo una parte de su historial [Docs Apple: `earliestAuthorizedSampleDate(for:)`, iOS 27.0].
- **Resultado del spike (iPhone 17, iOS 27.2, Apple Watch Ultra 1, 66 entrenamientos del 6 de mayo al 19 de agosto de 2026) [Device]:**
  - **La clave distingue bien:** los 4 entrenamientos de Fitness+ (core, yoga, kickboxing y enfriamiento) la traen, con el número del catálogo como texto (por ejemplo `"1891157026"`); los 62 manuales no. Los de Fitness+ traen además `HKMetadataKeyAppleFitnessPlusSession = 1` (iOS 17, sin descripción en la documentación).
  - **La app de origen no sirve para distinguir:** los 66 vienen de la misma fuente, el watch, con bundle `com.apple.health.<UUID del aparato>`. Fitness+ no aparece como una app aparte.
  - **Sin duplicados:** solo el watch guarda entrenamientos; ninguno se encima con otro de otra fuente.
  - **Un entrenamiento puede traer muchas actividades:** los de fuerza traen hasta 35 `workoutActivities` de 1 min (parecen las series y descansos); los demás, una.
  - **Las máquinas del gimnasio se registran solas:** las corridas en caminadora (GymKit) dicen el aparato que midió (`fitnessmachinemodel.treadmill`) y traen `HKFitnessMachineDuration` y a veces `HKElevationAscended`. Un calentamiento de 6 min quedó como entrenamiento aparte.
  - **Todos traen** `HKTimeZone`, `HKIndoorWorkout`, `HKAverageMETs` y el clima. Con permiso de energía activa, los 66 dieron calorías con `statistics(for:)`.
  - **Historial:** en el iPhone, `earliestPermittedSampleDate()` es el año 1, así que el sistema no limita nada. La hoja de Salud deja elegir **"últimos 30 días" o "todo"**. Con 30 días, la consulta devolvió **cero** entrenamientos (todos tenían más de 30 días) y sin error. Al volver a "todo", reaparecieron. No se anotó qué fecha dio `earliestAuthorizedSampleDate` en ese momento [Por verificar].
- **Decisión:**
  1. Un entrenamiento es de Fitness+ **solo** si trae `HKMetadataKeyAppleFitnessPlusCatalogIdentifier`; su valor se guarda en `WorkoutRecord.fitnessPlusCatalogID`. No se usa `HKMetadataKeyAppleFitnessPlusSession` (no está documentada) ni el bundle de origen.
  2. `sourceBundle` se guarda solo como dato: el del watch cambia con cada aparato, así que **nunca** se compara contra un bundle fijo.
  3. **Un `HKWorkout` es un entrenamiento,** aunque traiga muchas actividades. XP y logros cuentan entrenamientos y minutos, nunca actividades.
  4. **Historial recortado (iOS 27):** después de pedir permiso, `OrbitaHealth` consulta `earliestAuthorizedSampleDate(for:)` por tipo y guarda las fechas. Lo anterior a esa fecha es **desconocido, no vacío** (lo pide Apple): la tendencia de peso, los promedios y los logros acumulados trabajan con lo que se ve. Si hay recorte, Ajustes muestra una nota tranquila: "Compartir todo tu historial de Salud mejora tus tendencias". Nada más; no se insiste.
  5. Lo que ya se importó y ya dio puntos **se queda** aunque después la persona recorte el historial: el espejo local manda (D-037) y nada resta puntos.
- **Descartado:** reconocer Fitness+ por el bundle (todos comparten el del watch); usar `HKMetadataKeyAppleFitnessPlusSession` como respaldo (sin documentar; la clave del catálogo basta desde iOS 18.2); pedir solo entrenamientos sin energía activa (las calorías del entrenamiento salen de esas muestras; no se probó sin el permiso [Por verificar]); borrar lo importado al recortar el historial (castigaría por una decisión de privacidad).
- **Consecuencias:** #33 agrega la consulta del historial recortado y lo trata como desconocido. #43 usa la clave para la insignia y debe decidir si un calentamiento corto cuenta para el logro "10 entrenamientos" (los XP van por minuto, así que ahí no cambia nada). `HKTimeZone` permite mostrar cada entrenamiento en la hora del lugar donde se hizo, si hace falta con los viajes (D-059). El código del spike sigue en Debug como herramienta.

### D-064 · Notificaciones: tope propio de 48 e identificadores estables
- **Fecha:** 2026-11-14. **Fuente:** spike S7 (#11, PR #76). Ajusta D-032 y resuelve el límite que PLAN §7.4 daba por supuesto.
- **Contexto:** D-032 reprograma una ventana móvil "dentro del límite de pendientes", pero el único límite documentado (64, "keeps the soonest-firing 64 notifications") es de `UILocalNotification`, obsoleta desde iOS 10 [Docs Apple]. `UNUserNotificationCenter` no menciona ningún límite. Faltaba medir cuántas acepta, cuáles guarda al pasarse y si el borrado, que corre aparte en otro hilo [Docs Apple: `removePendingNotificationRequests(withIdentifiers:)`], se lleva avisos programados justo después.
- **Resultado del spike (simulador iPhone 17 y iPhone 17, iOS 27.2, cuenta gratuita; iguales en los dos) [Device]:**
  - **El límite es 64 por app,** y `add` **no da error** al pasarse: lo que sobra se descarta en silencio.
  - **Guarda los últimos 64 que se programaron, no los que suenan más pronto.** Con 100 avisos programados del más lejano al más cercano quedaron del 0 al 63; programados del más cercano al más lejano quedaron **del 36 al 99**: se perdieron los 36 más urgentes. Esto contradice la documentación vieja.
  - **Lo descartado no vuelve:** cuando sonó el aviso 0 quedaron 63 pendientes; el lugar libre no se llenó con ninguno de los descartados.
  - **Un aviso que se repite ocupa un solo lugar:** con 70 sueltos y uno diario quedaron 63 sueltos (del 8 al 70) y el diario.
  - **Borrar y reprogramar al instante es seguro:** los mismos 10 identificadores, borrados y vueltos a programar sin esperar, dieron 10 al instante y 10 medio segundo después. Reprogramar sin borrar tampoco duplica: el nuevo reemplaza al pendiente [Docs Apple].
  - **Sin permiso no se programa nada:** `add` falla con "Source is not authorized". El permiso provisional (`.provisional`, iOS 12, se concede sin mostrar la alerta [Docs Apple]) sí basta para programar.
  - **Tiempos en el iPhone:** programar 100 tarda unos 0.7 s (unos 7 ms cada uno); borrar 64, unos 80 ms.
- **Decisión:**
  1. **La app nunca se pasa de su propio tope: 48 pendientes,** con una ventana de **7 días**. Si iOS se queda con los últimos, pasarse puede borrar en silencio el aviso más urgente, así que no se confía en que iOS escoja. Los 16 lugares libres son margen para errores y funciones nuevas. Si el plan da más de 48, se quitan los más lejanos.
  2. **Cuenta del mapa de PLAN §7.4:** como máximo 3 sueltos por día ("Última llamada" y "abre la ventana" solo cuando no los da la Live Activity, más "¡Ayuno completo!"), es decir 21 en 7 días, más uno de agua, el de peso (se repite: uno solo) y el de medidas (el siguiente). Unos 24; el tope sobra.
  3. **Identificadores estables,** formados por el tipo de aviso y su fecha (por ejemplo, `fast.end.2026-11-14T20:00`). *(Ajustado por D-072: el identificador lleva el ayuno, no la fecha.)* En cada `publish()` se calcula el conjunto deseado, se borran solo los nuestros que ya no van y se vuelven a programar los deseados encima (el mismo identificador reemplaza). Así nunca hay un momento sin avisos.
  4. **Orden al programar:** del más lejano al más cercano y los que se repiten al final. Si algún día un error pasa el tope, iOS conserva los urgentes (lo que mostró la prueba A).
  5. **Antes de programar se lee el permiso** (`notificationSettings().authorizationStatus`). Con `.authorized`, `.provisional` o `.ephemeral` se programa; si no, no se intenta y no se registra como error. Cuándo pedir el permiso se decide con la bienvenida.
  6. **El cálculo es puro y el que programa es un adaptador:** `OrbitaCore` produce la lista deseada (identificador, fecha, tipo, si se repite) con la hora inyectada; un adaptador aplica la diferencia contra `UNUserNotificationCenter`. Así `reconcile` se prueba con un programador falso (PLAN §13).
- **Descartado:** llenar hasta 64 (un error o una función nueva borraría en silencio el aviso más próximo); confiar en que iOS guarde los más próximos (la documentación vieja; el spike dice lo contrario); borrar todos y reprogramar en cada `publish()` (funciona, pero deja un instante sin avisos y borra sin necesidad); comparar contenido para no reprogramar los que no cambian (ahorra milisegundos; se agrega solo si `publish()` se nota lento); una ventana de 14 días (cabe en el tope, pero con el refresco oportunista de D-061 una semana basta y deja más margen).
- **Consecuencias:** #21 implementa el plan, el adaptador y los tests de `reconcile` con estas reglas, y decide qué disparador usar para que los viajes respeten la hora flotante (D-024, D-059). Los avisos de agua, peso y medidas (M4 y M6) entran al mismo conjunto y al mismo tope. Si la app no se abre en más de 7 días, los avisos se acaban hasta que corra el refresco o la abras. El código del spike sigue en Debug como herramienta.

### D-065 · Modelo de datos V1 y comandos del ayuno
- **Fecha:** 2026-11-14. **Fuente:** #13. Implementa PLAN §2 y cierra el hueco del viaje que D-059 dejó para este issue.
- **Contexto:** faltaba la base de verdad: las entidades de PLAN §2.2 en SwiftData, el store en el App Group y los comandos que asientan y ajustan el ayuno sin duplicar nada.
- **Decisión:**
  1. **V1 trae las 16 entidades:** las 15 de PLAN §2.2 y `StoreMarker`, para datos sueltos de la propia base (la última zona horaria vista y la última vez que se asentó). Se agregan todas desde ya porque, en cuanto haya datos reales en el iPhone, cada entidad nueva exige una versión y su migración (D-022). El resto del código usa alias (`FastRecord = OrbitaSchemaV1.FastRecord`), así una V2 solo cambia esas líneas.
  2. **Cómo se guarda:** cada `LocalDay` como entero `20261109` (`creditDayKey`, `dayKey`...), con `LocalDay.key` e `init?(key:)` en `OrbitaCore`; los estados y tipos como texto (`statusRaw`), con la propiedad ya convertida en el modelo. Los filtros de SwiftData (`#Predicate`) trabajan bien con números y textos; el entero además se ordena solo.
  3. **Llaves únicas con `#Unique`** [Docs Apple, iOS 18]. Insertar otra fila con la misma llave **reemplaza** la anterior, y varias filas con la llave opcional vacía (`healthKitUUID == nil`) **no chocan** [Mac: tests de OrbitaData]. Aun así los comandos buscan primero y actualizan, para que el código diga lo que hace.
  4. **Store:** `ModelConfiguration("Orbita", groupContainer: .identifier(...), cloudKitDatabase: .none)` [Docs Apple, iOS 17], siempre con `OrbitaMigrationPlan`. El nombre del grupo lo pasa la app, así `OrbitaData` no depende de `OrbitaSurface`. En el simulador queda en `Library/Application Support/Orbita.store` dentro del grupo.
  5. **`FastingCommands` es un `@ModelActor`** [Docs Apple, iOS 17]: un actor con su propio contexto, fuera del hilo principal, porque los intents y el refresco en segundo plano no corren en el hilo de la interfaz y un `ModelContext` no se comparte entre hilos. La hora y la zona llegan como `Moment` en cada llamada. Cada comando **asienta primero**, es idempotente (repetirlo da `.unchanged`), con `commandID` no se aplica dos veces (`ProcessedCommand`) y, si falla, no guarda nada. No publica: eso le toca a `StatePublisher` (#22).
  6. **Asentar:** cierra como `completed` los fijados cuyo plan terminó (salvo "Sigo ayunando"), guarda como `completed` los calculados que terminaron desde la última vez y fija el que está en curso (D-059). La primera vez empieza en el primer horario o plan; nunca mira más de 60 días atrás.
  7. **Viaje (cierra el hueco de D-059):** si la zona cambió desde la última vez, primero se asienta y se fija con la zona anterior y luego con la nueva. El ayuno que empezó en Ciudad de México conserva su fin aunque abras la app en Madrid. Lo que pasó entre la última vez y ahora cuenta en el último lugar donde la app te vio, porque no sabe cuándo viajaste.
  8. **Reglas de los ajustes** (solo rechazan lo imposible, D-012):
     - "Empecé más tarde": entre el inicio y el fin del plan, nunca en el futuro.
     - "Terminé antes" y el fin de las horas extra son un solo comando, `endFast`: antes del fin natural queda `endedEarly`; con "Sigo ayunando" y después del fin, `completed` con horas extra. Se puede decir después del hecho para corregir el registro.
     - "Hoy no ayuno" vale antes de empezar y durante el ayuno; deshacerlo borra el registro y solo vale antes del fin del plan.
     - "Sigo ayunando" vale aunque el ayuno ya se haya asentado como completo.
- **Descartado:** usar el contexto principal (obliga a pasar por el hilo de la interfaz); guardar la última zona en `UserDefaults` (otra fuente de verdad, fuera de la transacción del ayuno); días como `Date` (D-025) o `LocalDay` como atributo `Codable` (los filtros no lo leen bien); confiar solo en `#Unique` (reemplaza en silencio, sin decir qué cambió); dos comandos para "Terminé antes" y "fin de horas extra" (comparten reglas y casi todo el código); asentar sin tope de días.
- **Consecuencias:** #22 llama a `settle` al abrir, en el refresco en segundo plano y al cambiar la zona del sistema, y luego publica. El editor de horarios (#16) asienta antes de guardar un cambio, para que el ayuno en curso quede fijado con el horario viejo. #18 decide hasta cuándo ofrecer "Sigo ayunando" y "Deshacer". `ProcessedCommand` crece con cada comando del watch: se limpia en M7. La pestaña Datos (solo Debug) sirve para probar la base en el iPhone.

### D-066 · Dial del horario: geometría pura, gesto sobre el aro y VoiceOver
- **Fecha:** 2026-11-14. **Fuente:** #14. Lleva a código el dial de brief I.3 y la recomendación de AUDIT §9 (separar geometría y vista).
- **Contexto:** el dial se usa en el editor (#16), el onboarding (#15), Hoy (#17) y el watch. La lógica difícil (ángulos, medianoche, qué se toca, límites) tiene que probarse sin simulador y la vista tiene que sentirse pegada al dedo.
- **Decisión:**
  1. **`DialGeometry` y `DialSelection` viven en `OrbitaCore`**, solo con Foundation: minutos y ángulos con medianoche arriba y sentido horario, ajuste a 5 min, `forward(from:to:)` para cruzar medianoche, qué parte se toca (`DialHandle`: luna, sol o arco con la distancia a la que lo tomaste) y la selección nueva al arrastrar. Las coordenadas son números relativos al centro, sin `CGPoint`.
  2. **Los extremos no dan la vuelta.** Al acortar o alargar hasta el límite (1 h y 23 h 55 min, D-012), el extremo se queda ahí aunque el dedo siga. Si la duración salta más de medio día entre dos eventos, el dedo cruzó al otro extremo y se queda en el límite por el que venía. Sin esto, de 1 h se pasaba a 23 h 50 min al cruzar la luna.
  3. **`ScheduleDial` en `OrbitaDesign`** con los tokens: `ArcMetrics`, `Glow.arcEditor`, `Glow.window` y medidas nuevas en `DialMetrics`. El arco se dibuja desde las 3 en punto y se gira al inicio, para que el degradado `fast` → `fastGlow` vaya siempre del inicio al fin. La luna y el sol son discos blancos con el ícono en `fast` claro fijo, que contrasta en los dos modos, y crecen al tomarlos con el token `tap`.
  4. **El arrastre no anima el dibujo** (brief I.4: el dedo manda): el arco, la ventana, la luna y el sol llevan `transaction(_:)` [Docs Apple, iOS 13] que quita la animación mientras arrastras. Lo del centro sí recibe sus animaciones, así los números ruedan con `numeric` en cada paso de 5 min. Un cambio que no viene del dedo, como un preset, lo anima quien llama con `withOrbitaAnimation(.dialPreset, ...)`. Para que el preset se vea bien:
     - **la luna y el sol recorren el aro:** su posición sale de un modificador `Animatable` [Docs Apple, iOS 13] que interpola el minuto, no x e y por separado (eso los hacía cruzar por el centro);
     - **el fin no se lleva a 0..<1440** para dibujar: el sol y el giro de la ventana usan `inicio + duración`. Si el fin cruzaba medianoche, el giro retrocedía un día entero y la ventana se vaciaba y se volvía a llenar.
     - **la ventana es una forma propia** (`DialArc`, con los dos minutos como `animatableData`) y no un `Circle` recortado y girado: el giro y el recorte se animaban por separado y el borde junto a la luna temblaba;
     - **la lectura del centro mide siempre lo mismo** (`DialFormat.readout`: "16 h 05 min", minutos con dos cifras, `Duration.UnitsFormatStyle` con `zeroValueUnits` y `valueLength` [Docs Apple, iOS 16]). Con "16 h" a secas el texto se recentraba antes de que el "min" terminara de rodar y se salía del aro.
  5. **El gesto solo responde sobre el aro:** `contentShape(_:eoFill:)` [Docs Apple, iOS 13] con un anillo de 26 pt a cada lado del aro. Un toque en el centro o en las esquinas pasa a lo de atrás, así el editor puede ir en un `ScrollView`. El blanco de la luna y el sol mide 52 pt, más que los 44 de la HIG.
  6. **VoiceOver:** dos controles ajustables con `accessibilityAdjustableAction` [Docs Apple, iOS 13]. La luna es "Inicio del ayuno" y mueve todo el horario. El sol es "Duración del ayuno" y mueve el fin. Los dos van de 15 en 15 min y dicen a qué hora termina. Las horas se leen en el formato del usuario con `Date.FormatStyle` en GMT [Docs Apple, iOS 15]; es una hora de reloj sin fecha y en GMT no hay cambio de horario que la mueva. Las duraciones usan `Duration.UnitsFormatStyle` [Docs Apple, iOS 16].
  7. **Háptica:** `.orbitaHaptic(.dialStep, trigger: selection)`; vibra una vez por cada valor nuevo, venga del dedo, de VoiceOver o de un preset.
  8. **`OrbitaDesign` tiene su propio String Catalog** (`Resources/Localizable.xcstrings`, `Text(..., bundle: .module)`) para los textos que son parte del componente, como su VoiceOver. `swift test` lo compila en la Mac y una prueba revisa que traiga es y en.
- **Descartado:** dejar la geometría dentro de la vista, como el dial viejo (no se prueba sin simulador); `DragGesture` sobre todo el cuadro (el centro no dejaría hacer scroll); un solo control de VoiceOver que solo mueve el inicio, como el prototipo; animar el arrastre con el resorte de `dialPreset` (se siente detrás del dedo); apagar todas las animaciones del arrastre con `disablesAnimations` (los números del centro dejaban de rodar); mover la luna y el sol con `offset` animado (cruzaban por el centro); pedir los textos de VoiceOver a quien llama (cada pantalla los repetiría); el sol dorado de la hora actual como extremo editable (se confundiría con la hora actual de Hoy).
- **Consecuencias:** #16 y #15 usan `ScheduleDial` con su propia lectura central (texto del String Catalog de la app) y presets animados con `dialPreset`. #17 agrega al mismo componente los estados de Hoy (parte recorrida, ventana que se llena y el sol de la hora actual). #23 hace la versión compacta. El watch reusa `DialGeometry` con la Digital Crown (háptica por hora, D-056).

### D-067 · Onboarding: lo decide la base, tres pasos y el horario al final
- **Fecha:** 2026-11-14. **Fuente:** #15. Lleva a código el onboarding de brief I.8 y D-004 (siempre hay un horario).
- **Contexto:** la primera vez que abres la app no hay horario y nada funciona sin uno. Había que decidir cuándo aparece el onboarding, cuántos pasos tiene en M1, cuándo se guarda el horario y cómo se pide el permiso de avisos.
- **Decisión:**
  1. **El onboarding aparece cuando la base no tiene ningún horario** (`FastingCommands.hasSchedule()`). No se guarda aparte una bandera de "ya lo vi". La app lo revisa al abrir y al volver a primer plano.
  2. **Tres pasos en M1:** bienvenida, horario con el dial y avisos. El brief dice "Paso 2 de 4"; el cuarto (Salud, #33, o metas, #36) se agrega cuando llegue su issue. La bienvenida no lleva número ni botón Atrás; los otros dos sí.
  3. **El horario se guarda al final, con un solo comando** (`createSchedule`), con un `commandID` para todo el onboarding: un doble toque crea un solo horario. Es para todos los días y se llama "Mi horario" en el idioma del teléfono; los días y los demás horarios son de #16. Cuenta desde que se guarda: el paso del horario dice si tu primer ayuno es hoy o mañana.
  4. **Avisos en contexto:** la pantalla explica para qué son y "Activar avisos" pide `requestAuthorization(options: [.alert, .sound])` [Docs Apple, iOS 10]. "Ahora no" termina igual. El permiso se pide antes de guardar, para que la alerta del sistema aparezca sobre la pantalla que la explica. Programar los avisos es de #21.
  5. **Piezas compartidas:** `ScheduleDialEditor` (dial, lectura y presets, en la app) para #16; `PrimaryButton` y `SecondaryButtonOnSky` en `OrbitaDesign` (D-057); `LocalStore`, una sola base para toda la app, que también usa la pestaña Datos de Debug.
  6. **Texto grande:** cada paso hace scroll y los botones quedan siempre a la vista con `safeAreaBar` [Docs Apple, iOS 26], que desvanece el contenido bajo las barras. El botón Atrás no crece más allá de `xxxLarge`, como el del sistema, y muestra el Large Content Viewer [Docs Apple, iOS 15].
- **Descartado:** una bandera `@AppStorage` de "onboarding visto" (dos fuentes de verdad: si la base se borra o se restaura, la app quedaría sin horario y sin onboarding); `NavigationStack` con pantallas empujadas (cada pantalla repite el cielo y el gesto de regresar compite con el dial); guardar el horario al salir del paso 2 (cerrar la app en el paso de avisos dejaría un onboarding a medias que ya no vuelve); pedir el permiso de avisos al abrir la app, sin explicar (HIG: pedirlo en contexto).
- **Consecuencias:** #16 reusa `ScheduleDialEditor` y agrega editar, borrar y el aviso de conflicto a los comandos de horarios. #17 reemplaza la pantalla temporal que aparece después del onboarding. #21 programa los avisos con el permiso que ya se pidió. En Debug, `ORBITA_ONBOARDING=<paso>` abre el onboarding en ese paso; borrar la base en Datos y volver a la app lo muestra desde el principio. "Borrar la base" usa `OrbitaStore.deleteAll(in:)` [Docs Apple: `delete(model:where:includeSubclasses:)`, iOS 17], que vacía la base sin cerrarla; con `erase()` y otra base abierta sobre el mismo archivo, en el iPhone el onboarding a veces no guardaba hasta reiniciar la app.

### D-068 · Hoy: estado puro cada segundo, "Sigo ayunando" la primera hora y dial de solo lectura
- **Fecha:** 2026-11-14. **Fuente:** #17. Lleva a código Hoy de brief I.3, I.4 e I.8.
- **Contexto:** Hoy tiene que cambiar de estado justo a la hora (empieza el ayuno, se cumple la meta, abre la ventana), mostrar una cuenta regresiva por segundo y ofrecer "Sigo ayunando" sin inventar horas (D-041). Todavía no existe `StatePublisher` (#22).
- **Decisión:**
  1. **`TodayState` en `OrbitaCore`**, puro y con pruebas: a partir de `phase(at:)` decide el estado (ayunando, última hora, meta cumplida, horas extra, ventana, primer día, descanso, sin horario) y cómo se dibuja el dial (`TodayDial`, en minutos del día).
  2. **Se recalcula cada segundo** con `TimelineView(.periodic(from:by:))` [Docs Apple, iOS 15]. Así cambia de estado en el segundo exacto sin programar temporizadores. Cuando cambia el tipo de estado, Hoy vuelve a asentar y leer la base, y el ayuno que empieza se fija (D-059).
  3. **"Meta cumplida" es la primera hora de la ventana** (`TodayState.continueOffer`) después de un ayuno que llegó a su meta. En ese rato Hoy ofrece "Sigo ayunando"; después es una ventana normal. Terminar antes (`endedEarly`) no lo ofrece. La pestaña Ayuno (#18) puede seguir ofreciéndolo.
  4. **El cielo:** de noche mientras ayunas, entibiándose con el avance (las horas extra van al máximo); de día en todo lo demás. El cambio entre noche y día es un fundido entre dos cielos con el token `phase` (`AnimatedSkyView`), porque `MeshGradient` no está documentado como animable.
  5. **`TodayDialView`**, un dial aparte y de solo lectura, comparte con el editable las marcas y el aro (`DialFace`). *(En descanso, órbita punteada desde D-082.)* Dibuja la parte recorrida con `glow.arc` y el resto al 28 % (desde D-081, banda blanca), la ventana del fin del ayuno al siguiente inicio (se llena en ámbar), las horas extra y el sol en la hora actual.
  6. **Cuenta regresiva:** `h:mm` grande y `:ss` más chico, con `numericText`. Redondea hacia arriba, así llega a 0:00:00 justo a la hora. VoiceOver la lee en horas y minutos, sin segundos.
  7. **Acciones:** "Sigo ayunando" (meta cumplida), "Terminar ayuno" (horas extra, "Terminar no quita nada") y "Ayunar hoy de todos modos" en un día de "Hoy no ayuno" (deshace el salto). Hoy lee la base con `TodayModel` y la vuelve a leer después de cada comando hasta que llegue #22; ninguna vista publica.
  8. **Encabezado:** fecha, título del estado, racha en 0 y nivel 1 hasta M3. Con texto de accesibilidad (`isAccessibilitySize` [Docs Apple, iOS 15]) la racha y el nivel bajan (`AnyLayout` [Docs Apple, iOS 16]) y la lectura va antes del dial, porque no cabe en el aro.
  9. **Debug:** `ORBITA_TODAY_DEMO=<estado>` muestra cada estado con una línea de tiempo falsa, sin tocar la base (`extra` con 1 h 40 y `extraLong` con 3 h 40 de horas extra). *(Reemplazado por `ORBITA_SCENARIO`, D-079.)*
  10. **Horas extra como estela dorada** (2026-11-16, tras probar en device): el arco sigue después de la meta, a casi la mitad del grosor del ayuno, y pasa de `fastGlow` a `sun` con el brillo del sol, como una cola detrás de él. Se eligió entre cuatro versiones comparadas en la pantalla real. Reemplaza el "arco punteado" del brief I.8 y del export (`docs/design/README.md`, desviación 3).
- **Descartado:** programar un temporizador para cada transición (más código y se desfasa si la app se suspende); animar los colores del `MeshGradient` (no documentado); reusar `ScheduleDial` con una opción de solo lectura (mezcla el gesto y VoiceOver de edición con la lectura); ofrecer "Sigo ayunando" durante toda la ventana desde Hoy (permitiría marcar horas extra muchas horas después, sin saber si fueron ciertas, D-041); leer los segundos con VoiceOver (cambian sin parar); para las horas extra, los puntos del diseño (se veían básicos), un segmento por hora que se llena y una estrella por hora cumplida (cuentan horas, pero recargan el aro; las horas ya van en el texto del centro) y un segundo aro por fuera (no hay espacio sin achicar el dial).
- **Consecuencias:** #16 verá sus cambios en Hoy al volver a la pestaña. #18 (Ayuno) reusa `TodayState` y `TodayModel`. #22 reemplaza la lectura directa de `TodayModel` por el snapshot. Los días sin horario de un plan semanal (#16) hoy se ven como una ventana larga; si hace falta, se agrega un estado propio.

### D-069 · Editor de horarios: conflicto que no se guarda, recorte que solo avisa y cambios desde ahora
- **Fecha:** 2026-11-17. **Fuente:** #16. *(El fondo plano de la lista cambia en D-084.)* Lleva a código "Horarios" de brief I.8 y la regla de D-027.
- **Contexto:** con varios horarios hay que decidir qué pasa cuando comparten días, cuando un ayuno pisa el del día siguiente y cuando se edita un horario con un ayuno corriendo. Tampoco existen todavía la pestaña Ayuno (#18) ni Ajustes (#55), donde el brief pone los horarios.
- **Decisión:**
  1. **`ScheduleRules` en `OrbitaCore`**, puro y con pruebas: `conflicts` (dos horarios activos comparten días) y `overlaps` (el ayuno de un día todavía no termina cuando empieza el del siguiente, de otro horario).
  2. **El conflicto no se guarda** (D-027): el editor lo explica con un aviso y desactiva "Guardar", y los comandos lo rechazan con `scheduleConflict`. **El recorte sí se guarda:** el editor solo avisa cuál ayuno empieza más tarde y cuánto.
  3. **Editar horas o días hace que el horario cuente desde ese momento** (`createdAt = now`), igual que uno nuevo. Así el cambio no inventa un ayuno que "ya empezó". El ayuno en curso y los pasados no cambian: están fijados o asentados (D-023, D-059). Cambiar solo el nombre no mueve nada.
  4. **Borrar:** el último horario no se puede borrar (D-004, `lastSchedule`). Los ayunos del horario borrado se quedan en la historia. Pide confirmación.
  5. **Interfaz:** una lista sobre fondo plano *(con cielo y mini dial desde D-084)* (nombre, horas y los siete días) y el editor sobre el cielo (nombre, `ScheduleDialEditor`, días y avisos). Se abre a pantalla completa (`fullScreenCover` [Docs Apple, iOS 14]) y la lista y el editor se intercambian en la misma vista. Un horario nuevo empieza con los días libres; si no quedan, no se ofrece agregar. En el editor, un día elegido lleva contorno blanco, como los presets, y uno apagado se ve tenue (tras probar en device: el relleno blanco se leía como "sin elegir"). En la lista, deslizar un horario hacia la izquierda ofrece borrarlo, con confirmación; por eso la lista es un `List` (`swipeActions` [Docs Apple, iOS 15]).
  6. **Entrada temporal:** un botón "Horarios" en Hoy, hasta que existan #18 y #55. Al cerrar, Hoy vuelve a leer la base.
  7. **Días de la semana:** letras y nombres vienen de `Calendar` (`veryShortStandaloneWeekdaySymbols`, `standaloneWeekdaySymbols` [Docs Apple]) en el orden de `firstWeekday`, no del String Catalog.
  8. **Debug:** `ORBITA_SCHEDULES=<list|new|edit|conflict>` abre Horarios al iniciar y `ORBITA_SCHEDULES_DEMO` usa dos horarios falsos sin tocar la base.
- **Descartado:** una hoja (`sheet`): arrastrar el dial hacia abajo la cerraría; `NavigationStack` con el editor empujado (el gesto de regresar compite con el dial, como en D-067); dejar guardar el conflicto y resolverlo después, como muestra el export (contradice D-027); un campo nuevo "vigente desde" en el modelo (obliga a migrar el esquema; `createdAt` ya significa "desde cuándo cuenta"); un interruptor para pausar horarios (nadie lo pidió; `isActive` queda para después); dejar la entrada solo en Debug (no se podría usar de verdad); un modo "Editar" para elegir y borrar varios horarios a la vez (hay siete como máximo, uno por día; deslizar alcanza).
- **Consecuencias:** #18 y #55 mueven la entrada y quitan el botón de Hoy. #21 tiene que reprogramar los avisos al guardar o borrar un horario, y #22 publica después de estos comandos. Los días sin horario se ven en Hoy como una ventana larga hasta el siguiente ayuno.

### D-070 · Pestaña Ayuno: ajustes del día según el momento, hitos aproximados y nota
- **Fecha:** 2026-11-17. **Fuente:** #18. Lleva a código "Ayuno · en curso" de brief I.8 y los ajustes de D-007, D-008 y D-041.
- **Contexto:** los comandos de los ajustes ya existían (D-065) pero no tenían interfaz. Hay que decidir qué ajuste se ofrece en cada momento, qué se confirma y cómo se ve "qué pasa en tu cuerpo" sin hacer afirmaciones médicas.
- **Decisión:**
  1. **Barra de pestañas real:** Hoy y Ayuno (`TabView` con `Tab` [Docs Apple, iOS 18]); Comida y Progreso llegan con sus issues. Las dos comparten un `TodayModel`: un ajuste en Ayuno se ve en Hoy sin esperar.
  2. **`FastAdjustment.available` en `OrbitaCore`**, puro y con pruebas, decide qué se ofrece a partir de `TodayState`: ayunando, "Empecé más tarde", "Terminar ahora" (con su crédito) y "Hoy no ayuno"; en horas extra, "Terminar ayuno"; en la ventana después de cumplir, "Sigo ayunando" durante toda la ventana (en Hoy solo la primera hora, D-068); antes de un ayuno que empieza hoy, "Hoy no ayuno" o deshacerlo; en día de descanso, "Ayunar hoy de todos modos". El ayuno de mañana no se puede saltar todavía.
  3. **Se confirman** "Terminar ahora" y "Hoy no ayuno", porque cambian el registro del día; los demás corren al tocar. "Empecé más tarde" abre una hoja con la hora, limitada entre el inicio del plan y ahora, y dice a qué hora termina el ayuno.
  4. **"Qué pasa en tu cuerpo":** `BodyTimeline` da los hitos (0, 4, 8 y 12 h, los del prototipo, y la meta del plan). La tarjeta dice "aproximado" y "cada cuerpo va a su ritmo"; sin XP hasta M3. Solo se muestra mientras ayunas.
  5. **Nota:** `setNote` guarda hasta 280 letras en el registro del ayuno en curso o del que acaba de terminar. No cambia horas, crédito ni racha.
  6. **Horarios** se abre con un botón de calendario arriba a la derecha, siempre a la vista, como los botones de barra [HIG Toolbars]; se quita el botón temporal de Hoy (D-069). La nota se queda como tarjeta porque muestra su texto. Tras probar en device: "faltan…" cuenta minutos completos hacia abajo, igual que Hoy; las confirmaciones van en cada fila para que salgan junto a lo que tocaste; el suelo sigue debajo del panel para que el rebote del scroll no muestre cielo.
  7. **"Respira con la luna"** no tiene entrada todavía: la tarjeta "¿Momento difícil?" se agrega con #19.
  8. **Debug:** `ORBITA_TAB=fasting` abre la pestaña; con `ORBITA_TODAY_DEMO` se ve cada estado. *(Reemplazado por `ORBITA_SCENARIO`, D-079.)*
- **Descartado:** una tarjeta de "Momento difícil" que no hace nada; hitos después de las 12 h (el prototipo no los trae y serían afirmaciones sin revisar); marcar "Sigo ayunando" antes de llegar a la meta (el comando lo permite, pero nadie lo pidió); un modelo aparte para la pestaña (dos lecturas de la base que podrían no coincidir).
- **Consecuencias:** #19 agrega su entrada aquí. #20 (historial) muestra y edita la nota de ayunos pasados. #22 reemplaza la lectura directa por el snapshot. #55 agrega otra entrada a Horarios desde Ajustes.

### D-071 · Respira con la luna: vibración que respira con Core Haptics, luna 3D que gira y agua como recordatorio
- **Fecha:** 2026-11-17. **Fuente:** #19. *(El acomodo, el texto y el contador cambian en D-083.)* Lleva a código "Momento difícil" de brief I.4, I.8 y II.4 (estilo 2, fases de la luna) y el requisito de háptica del usuario en #19.
- **Contexto:** la respiración guiada necesita una vibración que suba y baje con el aire, algo que `sensoryFeedback` no hace (solo da toques). El registro de agua todavía no existe (#35) y el XP llega en M3.
- **Decisión:**
  1. **Vibración con Core Haptics**, la única excepción a `sensoryFeedback` (PLAN §9.2): un `CHHapticEvent` `.hapticContinuous` de 14 s por ciclo y una `CHHapticParameterCurve` de `.hapticIntensityControl` por fase [Docs Apple, iOS 13; el evento continuo dura hasta 30 s y la curva interpola en línea recta]. Sube de 0.12 a 1 al inhalar, baja a 0.85 al sostener y a 0.12 al exhalar, con 9 puntos por fase sobre una curva con entrada y salida suaves y nitidez 0.15.
  2. **La curva son datos puros** (`BreathHaptics`, en `OrbitaDesign`) con pruebas: fases seguidas, sin saltos, sube y baja, suave en los extremos. `BreathHapticPlayer` (solo iOS) la toca.
  3. **Un patrón por ciclo**, que la vista arranca al empezar cada ciclo: la vibración va con la luna aunque un ciclo se retrase. El motor se arranca al entrar, se detiene al salir o al pasar a segundo plano, y se vuelve a arrancar tras `resetHandler` o `stoppedHandler`. Sin `supportsHaptics` quedan los toques `breathInhale` y `breathExhale` de respaldo; con Core Haptics esos toques no suenan, para no duplicar. Respeta el interruptor de háptica.
  4. **La luna en 3D** (tras probar en device, 2026-11-21): una esfera con mares, cráteres grandes y campos de cráteres chicos que gira sobre sí misma, con la luz pegada a la luna. Media vuelta al inhalar (de su cara oscura a la iluminada, la luz entra por la derecha), quieta al sostener y la otra media vuelta al exhalar (queda iluminado el lado izquierdo), como pide el brief II.4. La dibuja un shader de Metal (`Moon.metal`) con `colorEffect` [Docs Apple, iOS 17], calculando la esfera y la luz en cada píxel; sin texturas ni descargas. La cara oscura se alcanza a ver con luz de la Tierra. El giro sigue la respiración con entrada y salida suaves; se dibuja cada cuadro con `TimelineView(.animation)`. Con Reduce Motion queda llena y quieta y solo cambia el texto de la fase.
  5. **Pantalla completa** desde la tarjeta "¿Momento difícil?" de la pestaña Ayuno, solo mientras ayunas (brief I.7). Temporizador de 10 minutos con barra por minuto; al terminar, la luna queda llena y la vibración se detiene. Una estrella por ciclo ("lunas completas", hasta 8 dibujadas y el total en texto).
  6. **"Romper el ayuno ahora"** abre su confirmación anclada al botón, con "Seguir respirando" como botón normal y no de cancelar: en la burbuja, iOS esconde el botón de cancelar y el usuario quería ver las dos opciones.
  7. **"Tomar agua" es un recordatorio** que no guarda nada hasta que exista el registro de agua (#35). **"Ya pasó"** cierra. **"Romper el ayuno ahora"** pide confirmación sin juicio ("lo que ayunaste cuenta") y termina el ayuno con el mismo comando que "Terminar ahora".
  8. **Debug:** `ORBITA_BREATH=<segundos>` abre la pantalla ya avanzada.
- **Descartado:** la luna plana que solo se iluminaba (primera versión; el usuario pidió una luna real que gire); RealityKit o SceneKit con una textura de la Luna (hay que bajar o empaquetar una imagen, y una escena 3D completa es más pesada que un shader para una sola esfera); vibrar solo con toques al cambiar de fase (era el respaldo del catálogo del #4; el usuario pidió que la vibración respire); un solo patrón en bucle (`loopEnabled`) que podría desfasarse de la luna; animar la luna con SwiftUI entre fases (con `TimelineView` la luna y la vibración leen el mismo reloj); guardar agua en un modelo provisional antes de #35; XP por respiración antes de M3.
- **[Por verificar]:** el límite de puntos por curva no está documentado; se usan 9 por fase. La intensidad exacta se afina en device.
- **Consecuencias:** #35 conecta "Tomar agua" con el registro. #27 da los +10 XP por respiración completa (tope 2 al día). #52 lleva la respiración al watch con `increase` y `decrease` (D-056), porque Core Haptics no existe en watchOS.

### D-072 · Avisos del ayuno: identificadores por ayuno, hora flotante hasta fijarlo y acciones sin abrir la app
- **Fecha:** 2026-11-21. **Fuente:** #21. Lleva a código PLAN §7.4 con las reglas de D-064 y decide lo que D-064 dejó para este issue (el disparador para los viajes).
- **Contexto:** faltaban los avisos del ayuno. Todavía no existen `StatePublisher` (#22) ni la Live Activity (#24), así que alguien tiene que reprogramar después de cada cambio y los avisos de 30 min los dan las notificaciones.
- **Decisión:**
  1. **`FastReminderPlan` en `OrbitaCore`**, puro y con pruebas: a partir de `FastingTimeline.transitions(after:limit:)` da la lista deseada en los próximos 7 días con el tope de 48. Por ayuno: "Última llamada" (30 min antes de empezar) y "Tu ventana abre pronto" (30 min antes del fin) mientras la Live Activity no los dé (`liveActivityCovers`, siempre `false` hasta #24), y "¡Ayuno completo!" a la hora del fin. Nada que ya pasó, nada de los días de "Hoy no ayuno" y nada del fin de un ayuno con "Sigo ayunando".
  2. **El identificador lleva el ayuno, no la fecha:** `orbita.fast.<tipo>.<slotKey>`. Con "Empecé más tarde" el mismo aviso cambia de hora y se reemplaza en lugar de borrarse uno y crearse otro. Todos empiezan con `orbita.`, y `reconcile` solo borra los que lo llevan.
  3. **`ReminderReconciler` en `OrbitaCore`** contra el protocolo `ReminderScheduling`: lee el permiso, borra los nuestros que ya no van y programa los deseados encima, del más lejano al más cercano. Se prueba con un programador falso. El adaptador real (`NotificationCenterScheduler`) vive en la app.
  4. **Disparador según el ayuno (viajes):** un ayuno de horario que todavía no se asienta usa fecha y hora de reloj **sin zona** en `UNCalendarNotificationTrigger`, para que siga la hora del lugar (D-024). Un ayuno fijado o asentado (D-059) y un plan de una vez usan segundos desde ahora en `UNTimeIntervalNotificationTrigger`: su fin no se mueve si viajas. Antes de calcular se asienta, así el ayuno en curso queda fijado.
  5. **Quién reprograma hasta #22:** `ReminderSync.reconcile()`, una pasada a la vez (si la piden mientras corre, hace otra al terminar con lo más nuevo). La llaman Hoy después de cada lectura (abrir, volver a la app, cambio de fase y cada ajuste del día), Horarios después de guardar o borrar y las acciones de los avisos. Corre aparte para no retrasar la pantalla. *(Reemplazado por D-074: desde #22 lo hace `StatePublisher`.)*
  6. **Acciones sin abrir la app:** "Empecé más tarde" en "Última llamada" marca el inicio a la hora en que la tocas; "Terminar ahora" en "Tu ventana abre pronto" termina el ayuno a esa hora. El sistema despierta la app en segundo plano y llama al delegado [Docs Apple]. Llaman a los mismos comandos que la pestaña Ayuno, sin confirmación (un aviso no puede pedirla; los dos se corrigen después, D-065). Si tocas "Empecé más tarde" antes de que empiece el ayuno, no se marca nada y el aviso vuelve al instante (`trigger` en `nil` [Docs Apple]) con la misma acción para usarla después.
  7. **Con la app abierta** el aviso también se muestra (banner, lista y sonido).
  8. **Textos** en el String Catalog de la app (es y en), neutros (D-047), con la duración en `Duration.UnitsFormatStyle` y la hora en el formato del usuario. Sin `.timeSensitive`: necesita un entitlement que con la cuenta gratuita no se ha probado.
- **Por qué:** el plan y la diferencia son la parte difícil (orden, tope, ajustes, zonas) y así se prueban en segundos sin simulador. Un solo camino para reprogramar evita que dos pasadas encimadas vuelvan a programar los avisos de un horario que ya cambió.
- **Descartado:** identificador con la fecha (cada "Empecé más tarde" borra y crea en vez de reemplazar); todo con hora absoluta (un viaje sin abrir la app movería los ayunos futuros); todo sin zona (el fin de un ayuno en curso se movería al viajar, lo que D-059 evita); `UNCalendarNotificationTrigger` con `timeZone` en los componentes para lo absoluto (la documentación no dice que respete esa zona); acciones que abren la app (obligan a desbloquear y salir de lo que haces para un ajuste de un toque); un aviso aparte de "Sigo ayunando" en "¡Ayuno completo!" (nadie lo pidió; D-068 limita cuándo se ofrece).
- **[Por verificar]:** que un `UNCalendarNotificationTrigger` sin zona suene a la hora de reloj del lugar después de cambiar de zona sin abrir la app (no está documentado). Se prueba en device cambiando la zona a mano; si no funciona, todo pasa a hora absoluta y se corrige al abrir la app.
- **Consecuencias:** #22 cambia las llamadas a `ReminderSync` por `publish()` y suma el refresco en segundo plano. #24 pone `liveActivityCovers` en `true` mientras la Live Activity esté encendida. *(Ajustado por D-076: `liveActivityCovers` es el conjunto de cambios que ya avisa una actividad, no un sí o no general.)* Los avisos de agua, peso y medidas (M4, M6) se suman a la misma lista con su propio tipo y el mismo tope. Si la app no se abre en 7 días, los avisos se acaban hasta que corra el refresco o la abras (D-064).

### D-073 · Historial: corregir un ayuno pasado en un solo paso, "No ayuné" como día sin ayuno y navegación con la barra de pestañas
- **Fecha:** 2026-11-21. **Fuente:** #20. Lleva a código el historial de PLAN §11 M1 y el diseño "Historial · semana, detalle con nota y vacío".
- **Contexto:** faltaba ver los ayunos pasados y corregirlos. El issue pide que corregir use los mismos comandos; D-070 dejó para aquí la nota de ayunos pasados. Con arranque automático (D-005) y el ayuno completo al llegar a la meta (D-041), un día en que no ayunaste queda como cumplido si no lo corriges. El diseño trae "Borrar ayuno".
- **Decisión:**
  1. **`FastHistory` en `OrbitaCore`**, puro y con pruebas: convierte los registros asentados en `PastFast` (cumplido, horas extra, terminado antes o sin ayuno), los agrupa por semana con el primer día del calendario de la persona y resume 7 o 30 días. Cada ayuno cuenta para el día en que termina (D-006). Si un día tiene dos ayunos, la barra suma las horas y muestra el que menos cumplió. Lo que está en curso o abierto por "Sigo ayunando" todavía no es historia.
  2. **`PastFastEdit` en `OrbitaCore`** aplica a un ayuno terminado las reglas de los ajustes del día: el inicio entre el inicio y el fin del plan (más tarde sí, antes no, D-004 y D-008); el fin desde un minuto después del inicio hasta ahora o hasta que empieza el ayuno siguiente. Antes del fin natural queda "Terminé antes"; a menos de un minuto del natural, cumplido; después, cumplido con horas extra. Ponerlo tú cuenta como marcar "Sigo ayunando" (D-041).
  3. **`editFast` corrige inicio y fin en un solo comando.** Con `startedLate` y luego `endFast` habría dos guardados: si el segundo fallaba, el primero quedaba a medias, y mover el inicio más allá del fin viejo obligaba a cuidar el orden. Usa lo mismo que los demás comandos: asentar primero, `commandID`, idempotencia y nada guardado si algo falla.
  4. **"Borrar ayuno" es "No ayuné"** (elegido por el usuario): el ayuno queda como día sin ayuno, igual que "Hoy no ayuno". No da crédito ni rompe la racha (D-040), se confirma y se deshace con "Sí ayuné", que lo devuelve a las horas del plan. Nada se borra de la base.
  5. **Navegación:** la pestaña Ayuno queda dentro de un `NavigationStack` con la barra oculta en la raíz; el historial y el detalle se empujan con el botón de regresar del sistema y la barra de pestañas a la vista, como en el diseño. El título se quita de la barra (`toolbar(removing: .title)` [Docs Apple, iOS 18]) porque ya va sobre el cielo. Horarios sigue a pantalla completa (D-069).
  6. **Lo que se ve:** la lista sobre el cielo de día; el detalle sobre el cielo de noche que se entibia según lo que cumpliste. Las horas de cada ayuno se muestran en la zona donde pasó (D-059). La gráfica es propia (barras de SwiftUI): llena es cumplido, dorado arriba de la meta son horas extra (la estela de D-068), hueca es terminado antes. Los números de arriba de las barras se ocultan con 30 días y con texto de accesibilidad.
  7. **Fuera por ahora:** XP y la estrella del detalle (M3), agua durante el ayuno (M4) y respiraciones (no se guardan). Sin "Empezar un ayuno ahora" en el vacío (`docs/design/README.md`).
- **Por qué:** la parte difícil (semanas, días con dos ayunos, límites y estados al corregir) se prueba en segundos sin simulador. "No ayuné" mantiene el registro honesto sin castigar, que es lo que pide D-009.
- **Descartado:** usar `startedLate` y `endFast` por separado para corregir (no es atómico); borrar el registro (el ayuno calculado volvería a aparecer o el día quedaría como si no hubiera horario); que "No ayuné" rompa la racha (contradice "Hoy no ayuno" y castigaría la honestidad); otra pantalla completa para el historial (taparía las pestañas que muestra el diseño); Swift Charts (las barras huecas y la estela dorada piden más ajustes que dibujarlas); permitir un inicio antes del horario (se ayuna por horario, D-004).
- **Consecuencias:** M3 agrega XP, estrella y racha a la fila y al detalle, y el `ScoringEngine` recalcula el XP de un ayuno corregido (D-034). M4 agrega el agua durante el ayuno. #22 cambia la recarga de Hoy por `publish()` después de cada corrección. En Debug, `ORBITA_HISTORY=list|detail|empty` abre el historial y `ORBITA_HISTORY_DEMO` usa tres semanas falsas.

### D-074 · `StatePublisher` y `SurfaceSnapshot`: una pasada a la vez, la fase se calcula en cada superficie y versiones que se agregan sin romper
- **Fecha:** 2026-11-21. **Fuente:** #22. Lleva a código D-028 y PLAN §7.1 y §7.2, y cierra el paso 5 de D-072 (`ReminderSync`).
- **Contexto:** cada pantalla reprogramaba los avisos por su cuenta y no existía nada para widgets, Live Activity ni watch. M2 necesita una sola fuente que todas las superficies lean.
- **Decisión:**
  1. **`SurfaceSnapshot` en `OrbitaSurface`** lleva horarios, planes de una vez y los ayunos asentados de la línea de tiempo de la app (de unos 18 días atrás a 70 adelante), más los **16** cambios de fase siguientes. **No guarda la fase:** cada superficie la calcula con `snapshot.timeline(in: zonaActual).phase(at:)` (D-026). Los horarios se calculan en la zona de quien lee, porque son flotantes (D-024).
  2. **Tipos propios para el archivo** (`Schedule`, `OneOff`, `Record`, `Transition`), no los de `OrbitaCore` con `Codable`: así un cambio interno del núcleo no cambia sin querer lo que leen el widget o el watch. Fechas como número (segundos desde 2001), sin perder fracciones, y llaves en orden: el mismo snapshot da siempre los mismos bytes.
  3. **Versiones:** un campo opcional nuevo no sube la versión (los lectores viejos lo ignoran). Quitar o cambiar el sentido de un campo sube `currentVersion`, y `decode(_:)` aprende a convertir la anterior. Un lector que recibe una versión más nueva **la rechaza** (`newerVersion`) en vez de adivinar: pasa con el watch, que puede tener una app más vieja que la del iPhone. El motivo de la publicación va como texto para que un motivo nuevo no rompa a nadie. Un test lee la V1 escrita a mano y no se cambia nunca.
  4. **Archivo en el App Group** (`SnapshotStore`, `surface-snapshot.json`) escrito de forma atómica [Docs Apple: `Data.WritingOptions.atomic`]. Los widgets solo se recargan si el contenido cambió, sin contar hora ni motivo: fuera de primer plano cada recarga gasta del presupuesto diario (de 40 a 70) [Docs Apple: WidgetKit, "Keeping a widget up to date"].
  5. **`StatePublisher.publish(_:)` en la app**, una pasada a la vez (`PublishCoalescer` en `OrbitaSurface`, con pruebas): si llegan pedidos mientras corre, se juntan en **una** pasada más al terminar, con lo más nuevo de la base. Cada pasada asienta, arma el snapshot, lo escribe, recarga los widgets si cambió y reprograma los avisos. Los avisos se calculan **desde el snapshot**, como cualquier otra superficie; un test comprueba que salen los mismos que desde la base.
  6. **Cuándo se publica:** después de cada comando (Hoy, Ayuno, historial, Horarios, onboarding y la pestaña Datos en Debug), al abrir y al volver a primer plano (`scenePhase` de la `App`, que junta todas las escenas [Docs Apple]), cuando Hoy ve cambiar la fase con la app abierta (la primera lectura no cuenta), tras una acción de un aviso y en el refresco en segundo plano. Las pantallas piden publicar aparte (`Task`) para no retrasarse; la acción de un aviso y el refresco esperan a que termine.
  7. **Refresco en segundo plano** (`BackgroundRefresh`, de S4 y D-061): al correr publica y pide el siguiente; al salir de la app lo pide solo si no hay uno pendiente. Terminar las Live Activities desactualizadas desde ahí llega con #24, así que el botón del spike que lo probaba se quitó.
  8. **Live Activity y watch** quedan marcados dentro de la pasada para #24 y #50. El `ContentState` sale a `FastActivityContent`, fuera de `#if os(iOS)`, para probar en la Mac que pesa menos de 1 KB codificado: Apple pide no pasar de 4 KB sumando atributos y contenido [Docs Apple: ActivityKit].
  9. **En Debug** la pestaña Datos muestra el snapshot que leen los widgets y las últimas pasadas con su motivo (bitácora `publisher.json` del App Group), también las del refresco.
- **Por qué:** con una sola pasada a la vez es imposible que dos publicaciones encimadas dejen datos viejos sobre los nuevos, y diez cambios seguidos cuestan dos pasadas. Guardar los datos y no la fase hace que un widget dibujado a las 03:00 tenga razón aunque la app lleve horas cerrada.
- **Descartado:** esperar un tiempo fijo antes de publicar (cada cambio tardaría en verse y haría falta un reloj; la pasada pendiente ya junta los pedidos); guardar la fase o "estado del ayuno" (se vuelve vieja y lo prohíbe D-026); usar los tipos de `OrbitaCore` como formato del archivo; recargar los widgets en cada pasada (gasta el presupuesto sin cambiar nada); fechas en ISO 8601 (pierden las fracciones de segundo y una pasada idéntica parecería distinta); compartir el snapshot por `UserDefaults` (PLAN §2.2 pide que viaje dentro del snapshot); publicar desde cada vista (lo que D-028 elimina).
- **Consecuencias:** #23 lee `SnapshotStore` en su `TimelineProvider` y pone una entrada por cada cambio de `transitions`. #24 suma `LiveActivityScheduler.reconcile(snapshot)` a la pasada, completa `FastActivityContent` (el test de tamaño la sigue cuidando) y termina las desactualizadas desde el refresco. #25 publica después de cada intent. #50 manda el snapshot al watch. M3 y M4 agregan racha, nivel y pilares como campos opcionales, sin subir la versión.

### D-075 · Widget del ayuno: pantallas exactas más una cada 10 minutos, cuenta con segundos y vistas en `OrbitaDesign`
- **Fecha:** 2026-11-21. **Fuente:** #23. Lleva a código los widgets de PLAN §11 M2, el brief (I.3 dial compacto, I.8 widgets) y la maqueta `partB/widgets-*.png`.
- **Contexto:** el widget no corre código cada segundo. Recibe una lista de pantallas con su hora y el sistema las cambia solo, aunque la app esté cerrada. Tiene que cambiar de ayuno a ventana a tiempo y verse bien teñido y en "vibrant".
- **Decisión:**
  1. **Un solo widget "Ayuno"** con cuatro tamaños: pequeño y mediano de inicio, circular y rectangular de la pantalla de bloqueo. La app ya los recarga al publicar (D-074).
  2. **`GlanceTimeline` en `OrbitaCore`** decide las horas de las pantallas para las próximas 12 h:
     - **exactas** en cada cambio de fase, al empezar y terminar un "Hoy no ayuno", al acabar "Ayunaste" (una hora después de cumplir) y en la meta de "Sigo ayunando";
     - **una cada 10 minutos de reloj** (las :00, :10...) para que el dial y el medidor avancen.

     Al acabarse, WidgetKit pide otra lista (`.atEnd` [Docs Apple]) y el widget la arma del mismo snapshot, sin la app. Cada pantalla se calcula con `TodayState.make`, que usa `phase(at:)`: widget y Hoy nunca se contradicen. Una prueba revisa minuto a minuto que ninguna pantalla se quede vieja.
  3. **La cuenta va con segundos** ("2:19:08", como Hoy) con `SystemFormatStyle.Timer`, que el sistema cuenta solo [Docs Apple, iOS 18]. Con menos campos o sin segundos el sistema la escribe en palabras ("2 horas y 19 minutos"), probado con el SDK 27.2. Por eso no queda "2:19" como en la maqueta. **Con horas, los segundos van en chico** ("2:19" grande y ":08" chico, como en Hoy) con `GlanceTimerStyle`, que envuelve el contador del sistema y solo cambia la letra de los segundos marcados en lo que escribe; probado en un widget de verdad. **Sin horas** ("45:20") todo va del mismo tamaño: sobra espacio y los segundos chicos se ven raros (lo eligió el usuario). *(Los segundos en chico y `GlanceTimerStyle` se quitaron en D-080: iOS 27.3 ya no los dibuja. La cuenta va en horas y minutos.)* La cuenta va centrada (`multilineTextAlignment`): en un widget ocupa todo el ancho que tiene y, sin centrar, "45:20" quedaba a la izquierda.
  4. **Las vistas viven en `OrbitaDesign`** (`FastGlance` y sus cuatro vistas), no en la extensión. Así las reusan las complicaciones del watch (#53) y una galería en Debug (pestaña Widgets, `ORBITA_TAB=widgets` y `ORBITA_GLANCE=<estado>`) las muestra en el simulador sin agregar widgets a mano.
  5. **Dial compacto** (brief I.3): `TodayDialView(style: .compact(glows:))` sin números ni marcas y con aro de 14 pt (`ArcMetrics.compactThickness`). La cifra usa casi todo el hueco (`compactCenterRatio`). Fuera del modo a todo color va sin brillos (`Glow.none`): en teñido y "vibrant" iOS pinta todo de un color según la opacidad y la sombra solo ensucia. Lo hecho del ayuno, la ventana llena, el sol y los símbolos van en el grupo que iOS tiñe (`widgetAccentable` [Docs Apple]); lo pendiente, al 28 % (desde D-081, banda blanca al 26 %), queda en el otro, así que se distingue sin color.
  6. **Circular:** un medidor (`accessoryCircularCapacity` [Docs Apple]) con la cuenta en el centro; avanza con las pantallas de cada 10 minutos. **Rectangular:** qué pasa, la cuenta y la hora del cambio. **Mediano:** dial y, al lado, qué pasa, cuándo cambia y una barra que se llena sola (`ProgressView(timerInterval:)` [Docs Apple]). Racha, agua y movimiento de la maqueta llegan con M3 y M4.
  7. **Sin snapshot**, dañado o de una versión más nueva: "Abre Órbita para empezar". En la galería de widgets del sistema, sin datos, se ve un ejemplo de 16 h con 2:19 por delante.
  8. **Tamaño de texto con tope en `xxLarge`** (`GlanceText.largestSize`): con los tamaños de accesibilidad la cuenta no cabe en el espacio fijo de un widget y no se puede reacomodar. La app sí llega a AX (PLAN §9.4); el tope aplica solo a los widgets.
  9. **Textos** en el String Catalog de `OrbitaDesign` (es y en), con "a las 12:00", "mañana a las 12:00" o "el lunes a las 12:00" según el día de cada pantalla.
  10. **De paso:** después de un "Hoy no ayuno", Hoy mostraba "Ayunaste" y el arco lleno durante una hora. Ahora es una ventana normal (`TodayState`); lo encontró la prueba minuto a minuto.
- **Por qué:** con pantallas exactas el cambio llega a su hora sin depender del refresco, que iOS corre cuando quiere (D-061). Una cada 10 minutos basta para que el dial no se vea detenido; cada minuto serían 720 pantallas cada 12 h sin ganar nada a la vista.
- **Descartado:** una pantalla por minuto (demasiadas); recargar el widget cada pocos minutos (gasta el presupuesto, D-074); `ProgressView(timerInterval:)` en el circular (fuera de un widget dibuja un indicador de carga y no se puede revisar en la galería); "2:19" sin segundos con texto fijo (se quedaría hasta 10 minutos atrás); vistas solo en la extensión (el watch las volvería a escribir); un widget por tamaño (cuatro nombres en la galería para lo mismo).
- **Consecuencias:** #53 usa las mismas vistas para las complicaciones. M3 agrega racha y luna de la semana al mediano y al rectangular (y el circular de la luna, #30). M4 agrega agua y movimiento al mediano. El watch (#50) puede usar `GlanceTimeline` para las entradas de sus complicaciones.

### D-076 · Live Activity: regla pura, desactualizada a la hora del cambio, avisos cubiertos por cambio y vistas en `OrbitaDesign`
- **Fecha:** 2026-11-21. **Fuente:** #24. Lleva a código D-031 con lo que salió del spike S1 y cierra lo que D-072 y D-074 dejaron para este issue.
- **Contexto:** el S1 probó que una actividad programada con `start:` aparece sola, pero que el sistema no evita duplicados, no la quita al desactualizarse y cancela una pendiente si le pones fecha de cierre. Faltaba decidir quién pide, cuándo se termina, qué muestra después del cambio y cómo se reparten los avisos de 30 min con las notificaciones.
- **Decisión:**
  1. **`LiveActivityPlan` en `OrbitaCore`**, puro y con pruebas. `cues(for:now:)` da los próximos 4 cambios (inicio del ayuno y apertura de la ventana) con las fechas de antes y después, más los que pasaron hace menos de 15 min. `reconcile(...)` compara con lo que hay y decide qué terminar, actualizar y pedir: una actividad por cambio (llave: tipo y hora), 4 como máximo entre pendientes y activas, contando las de prueba, y solo con la app en primer plano. Termina las que ya no corresponden (un ajuste del día mueve la hora y cambia la llave), los duplicados y las que pasaron 15 min de su cambio. Si cambia lo que muestra, una activa se actualiza y una pendiente se termina y se pide de nuevo (`update` sobre una pendiente no está probado).
  2. **Bitácora de lo pedido** (`UserDefaults` de la app): un cambio que ya se pidió no se vuelve a pedir. Así, si quitas la actividad de la pantalla, abrir la app no la trae de vuelta. Se olvida 15 min después del cambio.
  3. **`staleDate` a la hora del cambio**, no 15 min después como decía D-031. Una actividad no corre código: lo único que cambia sola es la cuenta, la barra y el paso a desactualizada. Con `staleDate` 15 min después, la cuenta se quedaba en 0:00 un cuarto de hora. A la hora del cambio, en cambio, muestra el estado nuevo ("Ventana abierta", cuenta hacia el siguiente ayuno y "Listo"). Los 15 min de la guía [HIG] quedan como el momento en que `reconcile` la termina, desde la app o el refresco.
  4. **Avisos por cambio, no un sí o no:** `FastReminderPlan.Options.liveActivityCovers` pasa a ser el conjunto de cambios que ya avisa una actividad (pendiente, activa o ya pedida). Solo hay 4 programadas (unos dos días); con un sí o no general, si no abres la app en tres días el tercer día se quedaría sin avisos. Si la persona apaga las Live Activities de Órbita en Ajustes, todos los avisos vuelven a ser notificaciones.
  5. **El aviso de la actividad usa los textos de la notificación que reemplaza** ("Última llamada" y "Tu ventana abre pronto", D-072), ya traducidos al pedirla. Se pierden en esos cambios las acciones "Empecé más tarde" y "Terminar ahora" de la notificación: la guía pide una sola acción en la actividad y esa es "Listo". Quedan en la pestaña Ayuno.
  6. **Contenido:** los atributos guardan la llave (tipo, hora y si es de prueba) y el contenido las fechas del ayuno y la ventana, más la racha como `Int?` vacío hasta #29. Sin textos ni fase: la vista los calcula de las fechas y de `isStale` (D-026). Atributos y contenido juntos pesan menos de 1 KB (prueba), lejos de los 4 KB de Apple.
  7. **Vistas en `OrbitaDesign`** (`FastActivityGlance` y sus vistas), como las de los widgets (D-075): pantalla de bloqueo, isla expandida (a la izquierda solo el dial; el texto va abajo, a todo lo ancho, porque la región de la izquierda junto a la cámara es tan angosta que en device no se leía), compacta, mínima y la presentación chica del Apple Watch (`supplementalActivityFamilies([.small])` [SDK 27.2]). La cuenta usa el contador del sistema, `Text(timerInterval:countsDown:)`, que se detiene en cero (S1), **con los segundos del mismo tamaño**: con `GlanceTimerStyle` (un `DiscreteFormatStyle` propio, como en los widgets) la actividad salió en device con todo el texto como plantilla gris, el dial y la barra bien. El sistema no reconstruye un formato propio dentro de una Live Activity y descarta la vista entera (coincide con un reporte en los foros de Apple). Reusan la barra que se llena sola y el dial con un estilo nuevo, `.mini`, cuyo aro mide el 12.5 % del lado: el `.compact` de 14 pt fijos tapaba un dial de 22 pt. Van siempre en oscuro: la isla es negra y en la pantalla de bloqueo la actividad lleva su fondo `surface`, así los acentos pueden ir como texto (D-055). La hora del cambio va en el color de lo que viene, como en la maqueta.
  8. **"Listo" es `EndFastActivityIntent`** (`LiveActivityIntent` en `OrbitaIntents`, que enlazan la app y la extensión): el sistema corre el intent en el proceso de la app sin abrirla [Docs Apple] y termina esa actividad.
  9. **Debug:** la pestaña del spike S1 pasa a "Live Activity" (`ORBITA_TAB=live`): pide una de prueba que aparece en 2 min y cambia 3 min después (ajustables), lista las actividades y lo ya pedido, y anota cada pasada (`live-activity.json` del App Group). La galería de widgets (`ORBITA_GLANCE=live`) muestra todas las presentaciones antes y después de cada cambio. *(La de prueba se quitó en D-079: la reemplazan los estados de la pestaña Pruebas.)*
- **Por qué:** la parte difícil (duplicados, límite, ajustes del día, qué cubre a qué aviso) se prueba en segundos sin device. Desactualizar a la hora del cambio hace que la actividad diga la verdad en todo momento sin depender de que la app corra.
- **Descartado:** `GlanceTimerStyle` en la actividad (la vuelve plantilla gris, probado en device); `staleDate` 15 min después del cambio (cuenta en 0:00 un cuarto de hora); fijar el cierre al pedirla (`end(.after)` cancela una pendiente, S1); volver a pedir una actividad que la persona quitó; `liveActivityCovers` como sí o no (se pierden avisos después de las 4); `update` sobre una pendiente (no probado); el dial `.compact` en la isla (aro demasiado grueso); poner las vistas solo en la extensión (no se podrían revisar en la galería); el intent en los dos targets a mano (con las carpetas sincronizadas habría que duplicar el archivo).
- **[Por verificar en device]:** que "Listo" responda con la app cerrada desde un intent definido en el paquete (si no, el intent pasa a los targets); que la cuenta se vea completa en la isla compacta y en el watch; cómo se ve la presentación chica en el Apple Watch Ultra.
- **Corregido en #26 (2026-12-25):** de los cambios que pasaron hace menos de 15 min, `cues(for:now:)` solo conserva el último. Al terminar un ayuno a los 5 min de empezar, la actividad del inicio seguía contando como válida y se quedaba en "Ayunando" con la cuenta en 0:00.
- **Consecuencias:** #29 llena `streak` (y "12 → 13" de la maqueta si se quiere); los ajustes (P10.1) pueden cambiar `lead` de 30 min y apagar la actividad desde la app. #25 publica después de cada intent, así que también reconcilia la actividad. #26 (Centro de Control) puede usar otro `LiveActivityIntent` para pedirla sin abrir la app.

### D-077 · App Intents: todos `LiveActivityIntent` en el proceso de la app, `IntentHost` con `@Dependency`, misma regla que la pestaña Ayuno y Live Activity a mano
- **Fecha:** 2026-11-21. **Fuente:** #25. Lleva a código PLAN §7.5 y cierra lo que D-029 dejó por verificar.
- **Contexto:** los intents viven en el paquete `OrbitaIntents` (los enlazan la app y la extensión), pero `StatePublisher` vive en la app y cada `perform()` tiene que terminar en `publish()` (PLAN §7.1). Faltaba saber en qué proceso corre cada intent, cómo llega al publicador y qué hacen en los casos raros.
- **Decisión:**
  1. **Cuatro intents:** `EndFastNowIntent`, `StartedLateIntent` (hora opcional; sin hora es ahora), `SkipTodayIntent` y `ShowFastLiveActivityIntent`, con un App Shortcut cada uno (frases en es y en, `AppShortcuts.xcstrings`). **`LogWater(ml:)` pasa a #35:** `DrinkLog` ya existe en V1, pero sin comando, espejo con Salud (#33) ni pilar, el agua no se vería en ningún lado y #33 tendría que subir registros viejos.
  2. **En qué proceso corre** [Docs Apple, "Adding interactivity to widgets and Live Activities"]: un `AppIntent` normal tocado en un widget o una Live Activity corre en la extensión; uno que es `LiveActivityIntent`, `AudioPlaybackIntent`, `ForegroundContinuableIntent` u `openAppWhenRun` corre en la app. Un `LiveActivityIntent` puede pedir una actividad sin abrir la app; el ejemplo de Apple es un control del Centro de Control [Docs Apple: `LiveActivityIntent`]. **Los cuatro son `LiveActivityIntent`**, porque los cuatro cambian la actividad (la pasada la termina, la actualiza o pide otra), y llevan `supportedModes = .background` (iOS 26) para no abrir la app. Desde Atajos y Siri la documentación no lo dice; la bitácora lo confirmó en device (ver abajo).
  3. **Bitácora `intents.json`** (App Group): cada intent anota cuál, el bundle del proceso (`Bundle.main`), `systemContext.currentMode` y qué contestó. Se ve en la pestaña Live Activity (Debug).
  4. **Cómo llega al publicador:** `OrbitaIntents` define el protocolo `IntentHost` y la app registra `AppIntentHost` en `OrbitaApp.init` con `AppDependencyManager.shared.add` [Docs Apple, iOS 16]. Cada intent lo recibe con `@Dependency(default:)` [SDK 27.2]: si nadie lo registró (corrió fuera de la app), contesta "Abre Órbita" en vez de tronar y la bitácora lo deja ver. Los intents son cascarones: el trabajo y los textos están en la app (`IntentRunner`).
  5. **Un solo camino:** asentar, decidir con `FastIntentPlan` (`OrbitaCore`, puro y con pruebas), correr **el mismo comando** de la pestaña Ayuno (D-065), publicar y contestar. `FastIntentPlan` usa `FastAdjustment.available`, así que Atajos, Siri y la app ofrecen lo mismo. Sin confirmación, como las acciones de los avisos (D-072): todo se corrige en Historial.
  6. **Casos raros, con texto y sin error:** terminar sin ayuno en curso dice cuándo empieza el siguiente; en horas extra termina las horas extra. "Empecé más tarde" antes de empezar no marca nada (como el aviso); fuera del rango entre el inicio del plan y ahora explica el rango; después de la meta manda a Historial. "Hoy no ayuno" con el día ya marcado dice "Hoy ya es día de descanso"; si ya no queda ayuno hoy, lo dice. Sin horario, lo dice.
  7. **Las pasadas de un intent pueden pedir Live Activities** (`StatePublisher.publishFromIntent`): un ajuste por Siri que mueve un cambio ya puede pedir la actividad nueva sin esperar a que abras la app. Si iOS lo rechaza, queda en la bitácora y lo pide la siguiente pasada en primer plano.
  8. **"Mostrar la Live Activity"** pide al instante, y sin aviso, la del **siguiente cambio**: la fase actual con su cuenta, la misma vista de los 30 min. **Reemplaza a la programada** (termina la pendiente), así que nunca hay dos del mismo cambio. Cuenta para el tope, puede usar el lugar libre (el sistema admite 5) y entra en la bitácora de lo pedido. Se anota también en una bitácora aparte (`liveActivity.manual`) y **no cubre el aviso de 30 min**: aparece sin aviso y el sistema la termina a las 8 h [Docs Apple, ActivityKit], así que la notificación sigue. Si el cambio está a más de 8 h, la respuesta lo dice. Si ya está en pantalla, no pide otra.
  9. **Juntar pedidos sin perder ninguno:** `PublishCoalescer` acepta cómo juntar dos pedidos que esperan; `StatePublisher` se queda con el motivo más nuevo y con "puede pedir" y "mostrar" de cualquiera de los dos. Nuevo motivo `intent` (texto en el snapshot; no sube la versión).
  10. **Textos:** títulos, descripciones y parámetros guardan solo la llave en los metadatos de la app, sin tabla, así que iOS los busca en el `Localizable` de la app; ahí van, a mano, en es y en. Las respuestas las arma la app ya traducidas.
- **Por qué:** con todos en el proceso de la app no hay un segundo publicador ni dos caminos. La regla pura es la parte difícil y se prueba en segundos. Reemplazar la programada en vez de sumar otra evita dos actividades del mismo cambio y un aviso doble.
- **Descartado:** intents `AppIntent` normales (desde un widget correrían en la extensión, sin publicador); mover los intents al target de la app (#26 y los widgets interactivos los necesitan también en la extensión); una variable estática global en lugar de `@Dependency` (hace lo mismo sin el mecanismo de Apple); `@Dependency` sin `default` (podría tronar si corre fuera de la app); pedir confirmación (un botón no puede mostrarla, D-072); una actividad a mano además de la programada (dos del mismo cambio en pantalla y aviso doble); que la pedida a mano cubra el aviso de 30 min (aparece sin aviso y puede terminarse antes del cambio); `LogWater` ahora (ver punto 1).
- **Verificado en device (iPhone 17, iOS 27.2, 2026-11-21; las 15 pruebas del PR #89):** desde Siri, Atajos y el "Listo" de la Live Activity, la bitácora anota el proceso de la app (`com.emilianorobles.orbita`) en segundo plano, sin abrirla. Títulos, atajos y respuestas salen traducidos en es y en (el reporte del foro no aplica: las llaves están en el catálogo de la app). "Mostrar" aparece al instante, sin duplicado, y el aviso de 30 min llega aparte. Los casos raros contestan con su texto sin cambiar nada.
- **Consecuencias:** #26 usa estos intents en el control del Centro de Control: al ser `LiveActivityIntent` corren en la app aunque los dibuje la extensión; como ahí los textos se buscarían en el catálogo de la extensión, #26 revisa que salgan traducidos. #35 agrega `LogWater(ml:)` con la misma forma. Si un intent se tiene que mover a la app por un problema de textos, la regla y el host no cambian.

### D-078 · Control del Centro de Control: fase con hora fija, recarga en cada pasada y tres botones
- **Fecha:** 2026-11-21. **Fuente:** #26. Lleva a código el control de PLAN §11 M2 y cierra el pendiente "nombres de los tipos de controles" (PLAN §14).
- **Contexto:** el control sirve en el Centro de Control, la pantalla de bloqueo y el botón de Acción. Tenía que mostrar la fase y abrir el ajuste del día o terminar el ayuno, sin contradecir al widget ni a Hoy.
- **Verificado [Docs Apple, iOS 18; firmas en el SDK 27.2]:** `ControlWidget`, `StaticControlConfiguration(kind:provider:content:)` y `AppIntentControlConfiguration`, `ControlWidgetButton(action:label:)` y `ControlWidgetToggle`, `ControlValueProvider` (`previewValue` y `currentValue()`), `ControlCenter.shared.reloadControls(ofKind:)`, `displayName(_:)`, `description(_:)`, `controlWidgetActionHint(_:)` y `controlWidgetStatus(_:)`. Un botón abre la app con un `OpenIntent`, que debe estar en la app y en la extensión. **Un control no tiene línea de tiempo:** se actualiza cuando lo tocas, cuando la app lo recarga o con un push remoto ("Creating controls to perform actions across the system").
- **Decisión:**
  1. **Tres controles:**
     - **"Ayuno"** muestra la fase y la **hora fija** del siguiente cambio ("Ayunando · Ventana a las 12:00") y abre la pestaña Ayuno, donde están los ajustes del día con su confirmación (`OpenFastingIntent`, un `OpenIntent` con destino `OrbitaScreen`).
     - **"Terminar el ayuno"** y **"Mostrar el ayuno"** reusan los intents de #25. Son de un toque, pensados para el botón de Acción, y corren en la app (`LiveActivityIntent`, D-077).
  2. **Hora fija y no cuenta:** sin línea de tiempo, una cuenta se congelaría. Una hora fija sigue siendo cierta aunque el control no se recargue ("la ventana era a las 12:00").
  3. **Recarga en cada pasada de `StatePublisher`**, no solo cuando cambia el snapshot, porque la fase cambia con la hora aunque los datos sigan iguales. Entre pasadas, si la app no corre, el control puede mostrar la fase anterior hasta el siguiente refresco, intent o apertura (sin push con la cuenta gratuita, D-003).
  4. **Los mismos textos que el widget:** título, detalle, símbolo y tinte salen de `FastGlance` (`title`, `detail(now:)`, `symbolName`, `accent`), así que control y widget nunca se contradicen. Los textos se movieron de las vistas del widget a esas funciones, con las mismas llaves del catálogo de `OrbitaDesign`. El tinte es lila ayunando y ámbar en la ventana.
  5. **Botones y no interruptor:** un interruptor "Ayunando" necesitaría un "empezar ahora" que no existe como comando, y uno encendido que ya no es cierto confunde más que un botón.
  6. **Sin ocultar en la pantalla de bloqueo** y sin pedir desbloqueo: la fase ya está en el widget de bloqueo y D-047 solo protege peso y fotos. "Terminar el ayuno" se corrige en Historial, como la acción del aviso (D-072). Pedir desbloqueo también cambiaría a Siri, porque es el mismo intent.
  7. **Abrir la pestaña:** `AppNavigation` guarda el pedido y `MainView` cambia de pestaña al verlo, también si la app arrancó por el control.
  8. **Textos:** nombres y descripciones de los controles, y los títulos de los intents por si el sistema los muestra desde la extensión, van en el catálogo de la extensión (es y en).
  9. **Debug:** un control "Prueba: cuenta" revisó si el contador del sistema (`Text(timerInterval:)`) cuenta dentro de un control. No funcionó en device y se quitó antes de mergear.
  10. **El símbolo sale blanco en el Centro de Control, y así se queda.** El sistema solo pinta el tinte en los interruptores encendidos y en la isla, al usar el botón de Acción [HIG: Controls]. La fase la dicen la luna o el sol y el texto. Un interruptor solo por el color repetiría el problema del punto 5.
- **Por qué:** con la misma regla y los mismos textos que el widget no hay dos verdades. Los intents de #25 ya corren en la app, así que los controles de acción no necesitan nada nuevo.
- **Descartado:** cuenta regresiva (se congela sin línea de tiempo); interruptor (ver punto 5); recargar solo cuando cambia el snapshot (la fase se quedaría vieja con la app abierta); un control configurable con `AppIntentControlConfiguration` (tres controles simples se entienden mejor en la galería); una regla nueva en `OrbitaCore` (`FastGlance` ya decide la fase con `TodayState`).
- **Confirmado en device (2026-12-25, iOS 27.3):** título y detalle se ven y salen traducidos; el control abre la pestaña Ayuno; se actualiza al cambiar algo; el botón de Acción y la pantalla de bloqueo funcionan. Con la app cerrada, un cambio de fase no llega al control hasta abrir la app: abrir el Centro de Control no basta. El contador del sistema no aparece dentro de un control, así que "Ayuno" se queda con la hora fija.
- **Consecuencias:** #35 puede sumar un control "Agua" con `LogWater`; #53 (complicaciones) y un control del watch pueden reusar `FastGlance`.

### D-079 · Estados de prueba: recetas puras, comandos reales, la misma base y una sola pasada
- **Fecha:** 2026-12-25. **Fuente:** #93.
- **Contexto:** probar un PR en device obligaba a armar horarios con el dial y esperar. `ORBITA_TODAY_DEMO` solo cambiaba Hoy y solo en el simulador.
- **Decisión:**
  1. **Pestaña Pruebas, solo en Debug,** con 14 estados (`TestScenario`). Un toque cambia la app, los widgets, los controles, la Live Activity y los avisos. En el onboarding no hay pestañas: un botón arriba a la derecha abre la misma pantalla en una hoja.
  2. **Cada estado es una receta pura** en `OrbitaCore`: recibe la hora y da comandos, cada uno con la hora del pasado en que lo habrías tocado (crear el horario hace 7 días, "Sigo ayunando" 10 min antes de la meta). Los corren los comandos de siempre (`FastingCommands.replaceAll`), que ya reciben la hora. Siempre es un ayuno de 16 h con el inicio movido.
  3. **La misma base que la app.** La usan los intents, los avisos y el snapshot de los widgets, así que se prueba el camino real. Si hay un horario que no creó un botón, se pide confirmar antes de borrarlo.
  4. **Se limpia dentro de la pasada de `StatePublisher`:** terminar todas las Live Activities y olvidar lo pedido, quitar los avisos pendientes y los ya entregados, vaciar y armar la base en un solo método del actor, y seguir con la publicación normal. Como solo corre una pasada a la vez, ninguna otra publica a la mitad.
  5. **Id de horario nuevo en cada toque:** las llaves (`slotKey`) cambian, y una acción de un aviso viejo no puede tocar el estado nuevo.
  6. **`ORBITA_SCENARIO=<estado>`** pone uno al abrir, para capturas en el simulador. Reemplaza a `ORBITA_TODAY_DEMO`, `ORBITA_DATA_AUTORUN` y `ORBITA_LIVE_REHEARSE`.
  7. **Herramientas que se quitaron:** `TodayDemo`, las acciones de la pestaña Datos (queda para revisar) y la Live Activity de prueba con `isRehearsal`, que vivía en código de producción. La galería de widgets arma los estados en una base en memoria.
  8. **Regla nueva (`CLAUDE.md`):** la lista de pruebas de cada PR dice qué botón usar, y cada PR agrega los estados que necesite.
- **Por qué:** con comandos reales, un estado de prueba no puede ser algo que la app nunca produciría.
- **Descartado:** escribir los registros a mano (se saltan las reglas); una base aparte (habría que cambiarla en caliente en la app, los intents y los avisos); acortar los ayunos (mínimo 1 h, D-012, y no sería un ayuno normal); limpiar fuera de la pasada (otra publicación podría volver a pedir una actividad vieja).
- **Límites:** el horario va por minuto, así que "en 2 min" son entre 2 y 3. Si el inicio cae en la hora que se repite al terminar el horario de verano, el estado queda corrido 1 h. iOS no deja reiniciar el permiso de avisos: para verlo otra vez hay que borrar la app.
- **Consecuencias:** #91 revisa cada pantalla con estos botones y #92 usa "Un mes sin abrir la app". Cuando guardes ayunos de verdad en el iPhone, se revisa otra vez si conviene una base aparte o un respaldo (#54).

### D-080 · La cuenta de los widgets va en horas y minutos, solo con formatos del sistema
- **Fecha:** 2026-12-26. **Fuente:** pruebas en device de #93. Reemplaza la cuenta con segundos de D-075 (punto 3) y la del circular (punto 6).
- **Contexto:** con iOS 27.3 los cuatro widgets se quedaban en el ejemplo tapado (barras grises en lugar de texto, dial de ejemplo). La extensión entregaba sus pantallas sin error e iOS las guardaba, pero no las dibujaba. Se reprodujo en el simulador con iOS 27.3 en los de inicio, cambiando una sola cosa: con `GlanceTimerStyle` (un `DiscreteFormatStyle` propio) falla y con `SystemFormatStyle.Timer` funciona, también al volver a instalar. Ya sin él, el rectangular salía vacío: su cuenta llevaba `.fixedSize()`, y al quitarlo se ve completo. En el circular, la cuenta con segundos no cabía.
- **Decisión:**
  1. **Sin segundos en los widgets** (lo pidió el usuario): "7 h 58 min", con `Text(.dateRange(endingAt:), format: .components(style: .narrow, fields: [.hour, .minute]))` [SDK 27.3], que el sistema actualiza solo. Hoy y la Live Activity siguen con segundos.
  2. **Circular:** la hora del cambio ("8:14") dentro del medidor; en horas extra, las horas que llevas ("17 h"). VoiceOver lee qué pasa y cuándo cambia.
  3. **Rectangular:** la cuenta va sola en su renglón, sin "faltan": el título y el detalle ya lo dicen.
  4. Se borra `GlanceTimerStyle` y `scripts/test.sh` falla si alguien agrega un `DiscreteFormatStyle` propio.
- **Por qué:** iOS dibuja los widgets en otro proceso. Es el mismo síntoma que ya tenía la Live Activity (D-076). El motivo interno de iOS no está documentado [Por verificar]; lo probado es que quitar el formato lo arregla.
- **Descartado:** esperar un arreglo de Apple (los widgets no sirven mientras tanto); usar el formato propio solo en algunas versiones de iOS (dos aspectos que mantener y se puede romper otra vez); `SystemFormatStyle.Timer` sin segundos (escribe "7 horas y 58 minutos"); `Duration.TimeFormatStyle` (sale con signo menos, "-7:58", y se confunde con una hora de reloj); `.fixedSize()` en una cuenta que corre sola (deja el widget vacío).
- **Consecuencias:** la galería de Debug dibuja dentro de la app y no detecta este fallo: un cambio en la cuenta se revisa en un widget de verdad. Aplica también a las complicaciones del watch (#53).

### D-081 · Cielo de día más profundo, banda clara en el dial y acento índigo
- **Fecha:** 2026-12-26. **Fuente:** #96, variantes aprobadas en #91. **Cambia:** la malla de la ventana en claro y el 28 % del brief I.2, y la opacidad del texto secundario de D-055. D-057 queda igual.
- **Contexto:** medido en capturas, el texto chico sobre el cielo de día en claro daba de 1.9 a 3.3:1, y lo que falta del ayuno se confundía con el cielo (1.0 a 1.3:1). La variante aprobada daba 4.2:1 bajo el dial: no llegaba.
- **Decisión:**
  1. **Cielo de día en claro:** `174F9C 1C5CB0 2468BE` / `1F5FB4 2565BA 2D6DC0` / `BFDDF5 FFE3B0 FFD08A`. La fila de en medio de la malla baja del 50 al 64 % (`SkyPalette.middleRow`) de día y también de noche en claro: el horizonte claro empieza debajo del texto. Solo la noche en oscuro sigue al 50 %. Los colores de la noche no cambian.
  2. **Texto secundario:** blanco completo de día y en claro; al 75 % solo de noche en oscuro (90 % con Increase Contrast). Cada pantalla dice qué cielo tiene detrás con `.skyPhase(_:)`; `onSkySecondary()` y los números del dial eligen la opacidad.
  3. **Colores sobre el cielo:** `ColorToken.onSky` da siempre el valor de oscuro. Lo usan el dial de Hoy, el de Horarios, los widgets y la Live Activity.
  4. **Lo que falta:** banda blanca al 26 %, y al 45 % con Increase Contrast; la ventana pendiente, ámbar al 60 %. En Hoy, los widgets y la Live Activity, la línea ámbar llega justo al borde de las puntas del ayuno, con corte recto (`DialMetrics.windowInset`): las toca sin verse por debajo de la banda, que es translúcida. El primer intento dejaba un hueco y se quitó tras probarlo en device.
  5. **Hitos pendientes:** sin transparencia; los distingue el círculo vacío.
  6. **Acento:** `.tint(.orbita(.fast))` en `RootView`. "Editar horas" va en `ink`, y el selector de periodo del historial usa la apariencia oscura, porque está sobre el cielo.
- **Medido en capturas (iPhone 17, iOS 27.3):** en Hoy, sobre el cielo de día, de 5.3 a 7.0:1 en claro y de 5.6 a 13.6:1 en oscuro; sobre el de noche en claro, de 5.7 a 11.6:1 (antes, de 3.1 a 7.2:1). La banda, de 2.1 a 2.3:1 en claro y de 2.5 a 3.1:1 en oscuro. Hitos pendientes: 5.4:1 en claro y 5.9:1 en oscuro. "Editar horas": 7.6:1 en claro y 9.9:1 en oscuro.
- **Por qué:** bajar el horizonte resuelve el texto bajo el dial sin apagar más el azul. La banda no llega a 3:1 en claro y se acepta porque la cuenta del centro dice lo mismo en texto (igual que `window` en D-055).
- **Descartado:** la luna y el sol del editor en las puntas de los demás diales (el sol dorado ya marca la hora actual y los dos se enciman en la última hora, los discos blancos parecen arrastrables y en la Live Activity no se distinguen); los mismos íconos sin disco (la luna casi no se ve); fundir la línea con las puntas, como en las horas extra (el ámbar se ensucia sobre la banda blanca); de noche en claro, solo subir la opacidad (con blanco completo, "Última hora" y las horas extra se quedaban en 4.1:1); solo oscurecer la malla (con el horizonte al 50 %, la mejor prueba daba 4.7:1 bajo el dial y apagaba el azul); más sombra en el texto (el fondo sigue igual de claro); arco punteado (se reserva para el día de descanso); un `AccentColor` en el catálogo (los colores viven en código, D-055).
- **Consecuencias:** una pantalla nueva con cielo de día debe llevar `.skyPhase(_:)`. En claro, el texto secundario ya no se distingue del principal por la opacidad, solo por tamaño y peso.

### D-082 · Panel de Hoy con una tarjeta que no repite el dial, y descanso con órbita punteada
- **Fecha:** 2026-12-26. **Fuente:** #97, variantes C (panel) y B (descanso) aprobadas en #91. **Cambia:** el dibujo del día de descanso de D-068.
- **Contexto:** la mitad de abajo de Hoy estaba vacía y un día de descanso se veía como un ayuno pendiente. La variante aprobada decía "inicio, meta y siguiente" en todos los estados sin ayuno, pero en algunos el dial ya da una de esas horas.
- **Decisión:**
  1. **`TodayCard` en `OrbitaCore`**, regla pura y con pruebas: decide la tarjeta a partir de `TodayState`, la línea de tiempo y la hora. `TodayPanel` solo la dibuja.
  2. **Qué muestra:**

     | Estado | Tarjeta |
     |---|---|
     | Ayunando | El siguiente hito del cuerpo y su hora aproximada. Tocarla abre Ayuno. |
     | Ayunando sin hitos antes de la meta (incluye la última hora) | El último hito alcanzado y desde cuándo. También abre Ayuno. |
     | Horas extra | Inicio, meta y siguiente |
     | Meta cumplida | Inicio, siguiente y siguiente meta |
     | Ventana | Inicio, fin y siguiente meta |
     | Primer ayuno | Meta, duración y siguiente |
     | Descanso, y la ventana que le sigue | Meta y duración del siguiente ayuno |
     | Sin horario | Una fila que lleva a Ayuno |

  3. **La meta nunca sale como hito:** el dial ya dice "Termina a las". El último hito es a las 12 h, así que en un ayuno de 16 h las últimas 4 h muestran el alcanzado.
  4. **"Siguiente" en horas extra** es el que habría si terminaras ahora: un ayuno abierto absorbe al siguiente (D-027) y la línea de tiempo no lo tiene. Si ya pasó su hora, no se muestra.
  5. **Descanso:** `TodayDialStyle.rest`, 72 puntos (uno cada 20 min) donde iría el centro del arco, y el sol en la hora actual, en el mismo lugar que en los demás estados. Solo en Hoy: los widgets siguen igual hasta #95.
  6. **Del descanso al dial** (pedido tras probar en device): al tocar "Ayunar hoy de todos modos", los puntos crecen y se unen en el aro, aparecen las marcas, el arco se dibuja desde su inicio y la ventana cierra la vuelta. `DialMorph` reparte el avance (puro, con pruebas) y una vista `Animatable` [Docs Apple] lo dibuja cuadro por cuadro con el token `phase`, a la par del cielo; el sol no se mueve. Textos y panel cambian con `reveal`, más corto, para que no se vean encimados. Con Reduce Motion es un fundido. Los widgets y la Live Activity no usan esa vista.
  7. **El dial conserva su tamaño** con `fixedSize` vertical: sin eso, el panel y el dial se repartían el alto y el dial se encogía.
  8. **Texto de accesibilidad:** el cielo de Hoy se estira 1.6 veces hacia abajo (`lowersHorizon`) y el horizonte claro queda fuera de la pantalla, porque el texto la llena antes de que se vea el panel. El ícono de `CardRowLabel` crece hasta `accessibility1` para caber en su cuadro.
  9. **Suelo compartido:** `.floorOverscroll()` reemplaza el mismo bloque copiado en Ayuno, Historial y el detalle.
- **Medido en capturas (iPhone 17, iOS 27.3):** texto de la tarjeta, desde 5.4:1 en claro y 5.9:1 en oscuro; texto bajo el dial, desde 5.8:1 y 6.7:1; puntos de la órbita, 7.4:1 y 11.4:1. Con la letra más grande, en claro, el texto que caía sobre el horizonte da 6.2:1.
- **Por qué:** el dial cuenta hacia el siguiente cambio; la tarjeta vale el espacio si agrega lo que él no dice.
- **Descartado:** "inicio, meta y siguiente" también en Ventana y Meta cumplida (mismas columnas siempre, pero repite una hora del dial; se compararon en capturas); la meta como último hito (la repite); órbita chica (el sol cambia de lugar); un "siguiente" en el motor para el ayuno abierto (rompería D-027 en las demás superficies); un fundido simple de la órbita al dial (solo aparecía) y usar `phase` también en los textos (1.5 s encimados).
- **Consecuencias:** el nivel (#28), la racha (#29) y los pilares se suman a la columna de `TodayPanel` sin mover el dial. Fuera del descanso, el cambio de tarjeta no lleva animación propia: es de #101. Los días libres de un plan semanal siguen viéndose como ventana (D-068).

---

### D-083 · Respira como "Marea": la luna mueve el mar, las estrellas cuentan y no hay scroll
- **Fecha:** 2026-12-26. **Fuente:** #98. **Cambia:** el acomodo, el texto y el contador de D-071, y reemplaza la variante B aprobada en #91. La vibración, la luna y los ciclos quedan igual.
- **Contexto:** los botones tapaban texto, y con la letra más grande la luna no se veía. La variante B (contador chico y texto en una línea) lo arreglaba, pero al verla en capturas el usuario notó el problema de fondo: muchos renglones chicos, cada uno de un ancho distinto. Pidió algo más gráfico y sin scroll, y entre cinco maquetas animadas eligió "Marea".
- **Decisión:**
  1. **La respiración es el mar:** sube al inhalar y baja al exhalar, con la misma curva que el giro de la luna, y la refleja.
  2. **El tiempo son dos dibujos:** cada respiración enciende una estrella (42 en 10 minutos) y las olas, picadas al empezar, terminan casi planas. Es una metáfora, no una gráfica: no lleva ejes ni números, y el texto dice "suele".
  3. **Dos textos:** la fase, en `phase` (Large Title, estilo nuevo), y un renglón que cambia según el momento: la frase del antojo en la primera respiración, "Faltan 5 min", el comentario del agua durante 8 s y, al final, "¿Cómo vas?". Se van el título, el contador con segundos, la barra, "lunas completas" y "Llevas… faltan…", que ya está en Ayuno. VoiceOver sigue diciendo el nombre de la pantalla y las lunas completas.
  4. **Tres botones iguales** en una fila, con "Ya pasó" al centro y en blanco.
  5. **Sin scroll con ningún tamaño de letra.** `BreathScene` (puro, con pruebas en tres tamaños de iPhone) reparte el alto. La luna mide siempre 260 pt y ni la ola más alta la toca. Con letra de accesibilidad la luna sube, el mar se acerca y el texto se encoge si hace falta. El nombre de los botones crece hasta el máximo sin accesibilidad y, de ahí en adelante, se ve en grande al dejarlo presionado (`accessibilityShowsLargeContentViewer` [Docs Apple, iOS 15]).
  6. **El final no salta:** los 10 minutos caen a media exhalación, así que la luna termina su vuelta y el mar sube en 4 s, como una última inhalación.
  7. **Reduce Motion:** luna llena, mar alto y olas quietas. Las estrellas aparecen sin crecer y el mar se sigue calmando, así que el avance se nota.
  8. **Dibujo con `Canvas` y `TimelineView`,** sin librerías. Los colores del mar viven en `SeaPalette`.
  9. **Debug:** el botón "Respira, a 30 s del minuto 10" de Pruebas pone "A la mitad del ayuno" y abre Respira en 9:30. No es un `TestScenario`, porque Respira no guarda nada en la base y esos estados son recetas de comandos (D-079). `ORBITA_BREATH` sigue igual.
- **Descartado:** las otras maquetas (corona de 42 estrellas alrededor de la luna; dos órbitas, una por fase y otra por minuto; diez lunas chicas; corona sobre el mar); la luna más chica con el contador grande; librerías como Vortex, Inferno o Pow (ninguna declara Swift 6 y nada de esto las necesita); resplandor de las estrellas con sombra (42 desenfoques por cuadro; un degradado radial se ve igual y cuesta menos).
- **[Por verificar]** en device: que se mueva fluido y el gasto de batería en 10 minutos.
- **Consecuencias:** el criterio (un dibujo protagonista, pocos textos, pocos anchos) se revisa en las demás pantallas en #105. #35 conecta "Tomar agua" con el registro.

### D-084 · El cielo completo cabe en cada encabezado, horarios con mini dial y hojas a la medida
- **Fecha:** 2026-12-26. **Fuente:** #99, con las variantes aprobadas en #91. **Cambia:** el fondo plano de la lista de horarios de D-069.
- **Contexto:** en Ayuno, Historial y el detalle, el cielo se dibujaba del alto de la pantalla y el panel tapaba la mitad de abajo, así que nunca se veía amanecer. Además, "17 h y 40 min" ocupaba todo el ancho del detalle, la lista de horarios no se parecía al resto, la barra de "Guardar horario" cortaba el aviso, la cifra de un ayuno terminado antes se encimaba con la línea de meta y las hojas dejaban un vacío a media pantalla.
- **Decisión:**
  1. **El cielo se mide con el encabezado.** `SkyHorizon` pone la parte cálida justo debajo del texto, en una franja de 40 pt (`OrbitaSpace.dawn`) más el radio del panel. Así el texto blanco nunca queda sobre lo más claro: el peor contraste medido en capturas fue 5.1:1, y se piden 4.5:1.
  2. **`SkyHeaderScreen`** junta cielo, encabezado y panel, y lo usan Ayuno, Historial y el detalle.
  3. **`DurationNumber`** escribe la duración con cifras grandes y unidades chicas. Usa `Duration.UnitsFormatStyle.attributed` [Docs Apple, iOS 16], que marca qué parte es número en cada idioma, y VoiceOver dice la duración completa.
  4. **Lista de horarios** con encabezado de cielo y un `ScheduleMiniDial` de 46 pt por renglón, que VoiceOver ignora porque el renglón ya dice las horas. El cielo es fijo, una noche que empieza a aclarar: la lista no habla del ayuno de ahora. Queda un solo texto de ayuda, el que cambia según el caso. Con letra de accesibilidad el mini dial va arriba de las horas, y "Listo" crece hasta el máximo sin accesibilidad y se ve en grande al dejarlo presionado.
  5. **`fadesAboveBottomBar()`** desvanece lo que pasa por debajo de la barra de abajo, en el editor y en las hojas.
  6. **`BarValue.lift`** (`OrbitaCore`, con pruebas) sube la cifra de la gráfica hasta apoyarla en la línea de meta solo cuando se cruzan.
  7. **`FittedSheet`** mide su contenido y abre a esa altura (`presentationDetents(.height)`). Crece con la letra y, si no cabe, hace scroll.
  8. **Accesibilidad:** con Reducir transparencia o Aumentar contraste, los botones de vidrio sobre el cielo van en índigo sólido en toda la app; el sistema los dejaba casi blancos con texto blanco (2.6:1). Con Reducir transparencia, además, hay un suelo detrás de la barra de pestañas y la barra de arriba se pide oscura.
  9. **Debug:** el estado "Dos horarios y ayunos distintos" de Pruebas, y `ORBITA_SHEET=<late|edit>` para abrir las hojas al iniciar.
- **Descartado:** un alto fijo para el cielo (con letra grande el texto caía sobre el amanecer); `.medium` en las hojas (deja vacío con letra normal y corta con letra grande); `scrollEdgeEffectStyle(.soft)` para la barra de abajo (el texto se veía a través de "Guardar" desactivado); la cifra dentro de la barra (no cabe en la gráfica de 30 días); el encabezado dentro del `List` (se iría al desplazar); los dos textos de ayuda de la lista (decían casi lo mismo).
- **[Por verificar]** en device: el movimiento, VoiceOver y deslizar para borrar.
- **Consecuencias:** una pantalla nueva cuyo cielo sea solo el encabezado usa `SkyHeaderScreen`. El detalle repite inicio, fin y meta, y se revisa en #105.

## Parte 4 · Registro de verificaciones (2026-11-09)

| Tema | Resultado | Fuente |
|---|---|---|
| `Activity.request(... start:)` | iOS 26.0; arranca en la fecha aunque la app esté en background; exige `alertConfiguration`; estado `pending`; cuenta para el límite de simultáneas | [Docs Apple] |
| `LiveActivityIntent` | iOS 17.0; lanza el proceso de la app sin abrirla e inicia la actividad | [Docs Apple] |
| `ActivityContent.staleDate` | iOS 16.2; fecha en que el sistema la considera desactualizada | [Docs Apple] |
| Duración de Live Activities | Mejor sin pasar de 8 h; tras terminar, hasta 4 h en pantalla de bloqueo; cierre de 15 a 30 min | [HIG] |
| Live Activity programada en device | Aparece sola con la app cerrada; no se cierra sola en `staleDate`; `end` sobre `pending` la cancela; límite de 5 contando `pending` | Spike S1, 2026-11-12 [Device] |
| Instalar y depurar en el watch con cuenta gratuita | Solo directo desde la Mac (`OrbitaWatch` o `devicectl`); desde el iPhone, error 111 por perfil gratuito; primera depuración copia 2.1 GB de símbolos | Spike S3, 2026-11-12 [Device] |
| `SensoryFeedback` en el Ultra 1 | Todos distintos; todos menos `selection` con sonido; el interruptor apaga ambos | Spike S3, 2026-11-12 [Device] |
| `BGAppRefreshTask` con cuenta gratuita | Corre solo con la app cerrada (4 veces en 10 h); demora de 15 s a 7.5 h sobre la fecha mínima; termina Live Activities desactualizadas; pedir otro reemplaza al pendiente | Spike S4, 2026-11-13 [Device] |
| App Group y complicación del watch con cuenta gratuita | La app y la complicación comparten el archivo; la recarga pedida desde la app se ve al instante; sobrevive al reinicio | Spike S2, 2026-11-12 [Device] |
| `HKAnchoredObjectQueryDescriptor` | iOS 15.4, watchOS 8.5; `results(for:)` es `AsyncSequence`; el ejemplo de lotes usa `&&` (debería ser `||`) | [Docs Apple] |
| `basalEnergyBurned`, `appleExerciseTime` | Existen; acumulativos | [Docs Apple] |
| Fitness+ | `HKMetadataKeyAppleFitnessPlusCatalogIdentifier`, iOS 18.2 / watchOS 11.2 | [Docs Apple] |
| Entrega en segundo plano de Salud | Exige `com.apple.developer.healthkit.background-delivery`; en watch, 4 por hora con complicación | [Docs Apple] |
| Entrega en segundo plano de Salud con cuenta gratuita | Firma e instala; avisa de 9 a 25 s después de cada registro de agua, sin límite por hora; despierta la app cerrada a la fuerza; con el iPhone bloqueado avisa al desbloquear | Spike S5, 2026-11-13 [Device] |
| Fitness+ en datos reales | La clave del catálogo está en los 4 de Fitness+ y en ninguno de los 62 manuales; todos vienen del watch (`com.apple.health.<UUID>`); los de fuerza traen muchas `workoutActivities` | Spike S6, 2026-11-13 [Device] |
| `toolbar(removing: .title)` | iOS 18.0; quita el título de la barra de navegación | [Docs Apple] |
| Tamaño de una Live Activity | Atributos fijos y contenido no pueden pasar de 4 KB sumados, también en cada actualización | [Docs Apple] |
| Presupuesto de recargas de widgets | De 40 a 70 al día por widget; no cuentan las que se piden con la app en primer plano | [Docs Apple] |
| `scenePhase` leído en la `App` | iOS 14.0; junta todas las escenas: `active` si alguna lo está; `Scene.onChange(of:initial:_:)`: iOS 17.0 | [Docs Apple] |
| Refresco con el SDK 27.2 | `submitTaskRequest(_:)` async reemplaza a `submit(_:)`; `pendingTaskRequests()` async; `WidgetCenter.reloadAllTimelines()`: iOS 14.0 | SDK 27.2 y [Docs Apple] |
| `SystemFormatStyle.Timer` | iOS 18.0, watchOS 11.0; cuenta sola en widgets con `Text(.currentDate, format:)`. Con `maxFieldCount` menor a 3 o `maxPrecision` de minutos escribe "13 horas y 45 minutos"; solo con los valores por omisión da "13:45:20" | [Docs Apple] y SDK 27.2 [Mac] |
| Widgets: modos y fondo | `widgetAccentable`, `WidgetRenderingMode` y `AccessoryWidgetBackground`: iOS 16.0; `containerBackground(for:alignment:content:)`: iOS 17.0; `TimelineReloadPolicy.atEnd`: iOS 14.0; `accessoryCircularCapacity`: iOS 16.0 | [Docs Apple] |
| `ProgressView(timerInterval:)` fuera de un widget | En la app el estilo circular dibuja un indicador de carga, no el medidor | Simulador, 2026-11-21 |
| `Date.FormatStyle(... capitalizationContext:)` | iOS 15.0; mayúscula al inicio de frase | [Docs Apple] |
| Historial recortado | `earliestAuthorizedSampleDate(for:)`, iOS 27.0: fecha por tipo si la persona limita el historial; sin entrada si es completo o sin acceso. La hoja ofrece "últimos 30 días" o "todo"; con 30 días la consulta no devuelve lo anterior | [Docs Apple] y spike S6 [Device] |
| Límite de notificaciones locales pendientes | 64 por app; al pasarse no da error y se queda con las **últimas 64 programadas**, no con las más próximas; lo descartado no vuelve; una que se repite ocupa un lugar; sin permiso `add` falla; el mismo identificador reemplaza | Spike S7, 2026-11-14 [Device] y [Docs Apple] |
| `transferUserInfo` | En cola, en orden, continúa si la app se suspende; no funciona en simulador | [Docs Apple] |
| `#Unique` | iOS 18.0, watchOS 11.0 | [Docs Apple] |
| `#Unique` en la práctica | Otra fila con la misma llave reemplaza a la anterior; varias filas con la llave opcional vacía no chocan; SwiftData corre en memoria con `swift test` en la Mac | Tests de OrbitaData, 2026-11-14 [Mac] |
| APIs del dial | `Transaction.disablesAnimations`, `contentShape(_:eoFill:)` y `accessibilityAdjustableAction`: iOS 13, watchOS 6; `Date.FormatStyle(date:time:...timeZone:)`: iOS 15; `TimeZone.gmt` y `Duration.UnitsFormatStyle`: iOS 16, watchOS 9 | [Docs Apple] |
| APIs de Hoy | `TimelineView` y `PeriodicTimelineSchedule`: iOS 15; `DynamicTypeSize.isAccessibilitySize`: iOS 15; `AnyLayout`: iOS 16; `MeshGradient` no declara `Animatable` en sus conformidades | [Docs Apple] |
| APIs del onboarding | `requestAuthorization(options:)`: iOS 10; `accessibilityShowsLargeContentViewer()`: iOS 15; `Duration.UnitsFormatStyle(...zeroValueUnits:valueLength:...)`: iOS 16; `safeAreaBar(edge:alignment:spacing:content:)`: iOS 26 | [Docs Apple] |
| String Catalog en un paquete local | `swift test` compila `Localizable.xcstrings` de `OrbitaDesign` en `es.lproj` y `en.lproj` | Tests de OrbitaDesign, 2026-11-14 [Mac] |
| Store de SwiftData en el App Group | `ModelConfiguration(groupContainer: .identifier(_:))`, iOS 17; queda en `Library/Application Support/Orbita.store` del grupo y sobrevive a reabrir la app | [Docs Apple] y simulador, 2026-11-14 |
| `tabViewBottomAccessory` | iOS 26.0 | [Docs Apple] |
| Controles de WidgetKit | `ControlWidget`, `StaticControlConfiguration`, `ControlWidgetButton`, `ControlWidgetToggle`, `ControlValueProvider`, `ControlCenter.reloadControls(ofKind:)`: iOS 18; sin línea de tiempo; el tinte solo se ve en interruptores encendidos y en la isla (D-078) | [Docs Apple] y [HIG], 2026-12-25 |
| Modelos de Claude | Sonnet 5.5 $2/$10, Haiku 5.5 $0.10/$0.50, Sonnet 4.6 $3/$15, Opus 5.5 $4/$20 por millón de tokens; Structured Outputs en todos | Referencia de la API de Claude (tabla del 2026-10-06) |
| Repo de gym | PWA, JSON con `id` estables, series en el Apple Watch, exporta JSON | [Leído] |

**Pendientes:** ver PLAN §14.
