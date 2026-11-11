# Fase 2: Preguntas para definir la app nueva

Fecha: 2026-11-08. Base: `docs/AUDIT.md` y tus comentarios al revisarlo (sección 12 de la auditoría).

## Cómo contestar

Cada pregunta trae contexto breve, opciones con pros y contras, y **mi recomendación** con el porqué. Para ahorrarte tiempo puedes contestar en bloque, por ejemplo:

> "De acuerdo con todas tus recomendaciones salvo P3 (prefiero el modelo B) y P9 (quiero también foto de progreso)."

Las preguntas están ordenadas por prioridad:

- **P1 a P7 (bloqueantes):** cambian el modelo de datos o la arquitectura. Sin ellas no puedo diseñar.
- **P8 a P14 (importantes):** definen pantallas y alcance de la primera versión.
- **P15 a P20 (afinación):** se pueden decidir más adelante, pero conviene saberlas ya.

Etiquetas: **[Docs Apple]** confirmado en documentación oficial; **[Por verificar]** lo confirmaré en la Fase 3 o 4 antes de construir encima.

---

## Bloque 1. Bloqueantes

### P1. ¿Ayuno solo por horario fijo, o también inicio manual?

Hoy la app permite dos caminos: iniciar un ayuno manual en cualquier momento, o seguir un horario recurrente. Te inclinas por quitar el manual. La pregunta de fondo es **qué pasa cuando la vida no coincide con el horario** (una cena tarde, un viaje, un día sin ayuno).

| Opción | Cómo funciona | Pros | Contras |
|---|---|---|---|
| **A. Solo horario, rígido** | El ayuno empieza y termina a la hora programada. Sin excepciones. | Lo más simple. Un solo estado posible por día. | La realidad no es rígida: si cenaste a las 21:30 y el ayuno "empezó" a las 20:00, el registro miente. Eso contamina los puntos y las rachas. |
| **B. Horario + ajustes del día** (recomendada) | Siempre hay un horario. Ese día puedes: **"Empecé más tarde"** (corres el inicio a la hora real de tu último bocado), **"Terminé antes"** (rompes el ayuno, queda registrado), **"Hoy no ayuno"** (día de descanso o saltado). No existe "empezar un ayuno desde cero". | Mantiene la disciplina del horario fijo, pero el registro es honesto. Cada ayuno queda ligado a un plan, así que la gamificación puede medir **cumplimiento** (lo que planeaste vs lo que hiciste). Una sola máquina de estados. | Un poco más de UI que A (un menú de ajustes del día). |
| **C. Horario + manual como secundario** | Como hoy, pero el manual escondido. | Máxima flexibilidad. | Dos caminos que mantener; un ayuno manual no tiene "plan" contra el cual medir puntos. Es lo que ya generó 7 derivaciones del estado en la app vieja. |

**Recomendación: B.** Quitar el manual simplifica mucho, siempre y cuando haya una forma honesta de registrar los desvíos. Consecuencias que conviene que sepas:

- El onboarding **obliga a crear un horario** (con el dial circular). Sin horario no hay app.
- El botón "Iniciar ayuno" del watch desaparece. Se reemplaza por "Empecé más tarde" y "Terminar".
- Idea opcional: si registras una comida **después** de la hora de inicio del ayuno, la app puede preguntarte "¿Tu ayuno empezó a las 21:30?" y ajustarlo sola.

**Sub-pregunta P1.1:** ¿el ayuno **arranca solo** a la hora programada, o necesitas **confirmar** ("Ya terminé de comer")?

- **Arranque automático** (recomendado): menos fricción. Si comiste tarde, usas "Empecé más tarde".
- **Confirmación**: más exacto, pero si se te olvida confirmar, el día queda en un estado raro (es justo el flujo "reconcile" de la app vieja, que era complejo).

**Sub-pregunta P1.2:** ¿necesitas **más de un horario**? Por ejemplo, 16:8 entre semana y 14:10 en fin de semana. La app vieja lo permitía; mantenerlo cuesta poco si se diseña desde el inicio.

---

### P2. ¿Cómo se define "el día" para puntos y rachas?

Un ayuno de 20:00 a 12:00 cruza la medianoche. Hay que decidir a qué día le cuenta.

| Opción | Pros | Contras |
|---|---|---|
| **A. El ayuno cuenta para el día en que TERMINA** (recomendada) | Lo completas ese día, y ese día ves la recompensa. El resto de los datos (comida, agua, ejercicio) también son de ese día calendario. | El día en que empieza no tiene ayuno "propio". Visualmente se resuelve mostrando el ayuno en curso. |
| **B. Cuenta para el día en que EMPIEZA** | Natural si piensas "el ayuno del lunes". | El puntaje del lunes no se cierra hasta el martes a mediodía. Las rachas se calculan con retraso. |

**Corte del día:**

- **Medianoche local** (recomendada): es lo que espera cualquiera y coincide con Apple Salud.
- **Corte personalizado** (por ejemplo 4:00 a.m.): sirve si te desvelas seguido. Agrega complejidad.

**Detalle técnico que ya decido yo (te lo explico para que lo sepas):** la duración del ayuno se mide en **tiempo real transcurrido**, no en horas del reloj. La noche del cambio de horario, un ayuno de 20:00 a 12:00 dura 15 o 17 horas reales. Se contará lo real, y habrá tests para ese caso, para la medianoche y para los cambios de zona horaria.

---

### P3. Modelo de puntos (el corazón de la gamificación)

Te propongo tres modelos. Los tres comparten unas reglas base que considero importantes:

> **Regla base 1: nunca castigar el acto de registrar.** Si registrar una comida durante el ayuno te quita puntos, aprendes a no registrarla, y los datos se vuelven falsos. Lo que se pierde es un **bono**, no se resta por decir la verdad.
>
> **Regla base 2: romper el ayuno antes da crédito parcial**, nunca cero ni negativo. 14 de 16 horas es un logro real.
>
> **Regla base 3: los días de descanso programados no rompen rachas.**

#### Modelo A. "Puntaje del día" (0 a 100)

Cada día recibe una calificación de 0 a 100, sumando pilares con peso:

| Pilar | Peso sugerido | Cómo se gana |
|---|---|---|
| Ayuno | 40 | Proporcional a horas cumplidas vs plan. 100% del plan = 40. |
| Comida | 20 | Registrar tus comidas + quedar dentro de tu rango de calorías (si defines meta). |
| Agua | 15 | Proporcional a la meta diaria. |
| Ejercicio | 15 | Proporcional a la meta de minutos de ejercicio. |
| Cuerpo | 10 | Pesarte el día que toca / medirte cuando toca. Si ese día no toca, el peso se reparte. |

- **Racha:** días consecutivos con puntaje >= 70 (umbral configurable).
- **Niveles:** suma acumulada de puntos.
- **Pros:** un número claro por día; balancea todos los hábitos; fácil de comparar semana contra semana.
- **Contras:** un número compuesto esconde qué fallaste (un 75 puede ser "ayuno perfecto, cero agua"); los pesos son arbitrarios y habrá que ajustarlos.

#### Modelo B. "Anillos" (estilo Apple Fitness)

Cada pilar es un anillo con meta diaria: **Ayuno** (horas), **Agua** (ml), **Movimiento** (minutos de ejercicio), **Comida** (registro / rango de calorías).

- **Día perfecto:** todos los anillos cerrados.
- **Rachas:** una por anillo y una de "día perfecto".
- **Logros:** hitos (primer ayuno de 18 h, 30 días de agua, etc.).
- **Pros:** muy visual e inmediato; es el lenguaje que ya conoces de Apple; se ve increíble en Live Activity, widget y watch.
- **Contras:** el anillo de **comida es raro**: los demás se llenan haciendo más, pero comer más no es mejor. Habría que diseñarlo como "rango" o como "registro completo", lo que rompe la metáfora. No da una sensación de progreso de largo plazo (niveles) por sí solo.

#### Modelo C. "XP y racha" (estilo Duolingo)

Cada acción da puntos de experiencia (XP):

| Acción | XP sugerido |
|---|---|
| Completar el ayuno del plan | 100 (proporcional si rompes antes) |
| Cada hora extra sobre el plan | 10 (con tope) |
| Registrar una comida | 10 |
| Llegar a la meta de agua | 20 |
| Ejercicio | 1 por minuto (con tope diario) |
| Pesarte | 15 |
| Medirte (cinta) | 40 |

- **Meta diaria de XP** para mantener la racha.
- **Comodines ("congelar racha")**: ganas uno por semana cumplida; un día malo no destruye 60 días de racha.
- **Niveles** por XP total; **récords personales** semanales en lugar de ligas (eres un solo usuario).
- **Pros:** motiva muchas acciones pequeñas; los comodines evitan la frustración de "todo o nada", que es la razón principal por la que la gente abandona rachas; los niveles dan progreso de largo plazo.
- **Contras:** premia la **cantidad** de registros más que la calidad del día; tiende a inflación de XP (hay que calibrar).

#### Mi recomendación: híbrido B + C

- **Para el día:** anillos de Ayuno, Agua y Movimiento (los tres se llenan "haciendo más", la metáfora funciona). La comida **no es anillo**: es un indicador de rango de calorías aparte.
- **Para el largo plazo:** XP por acciones, niveles y logros.
- **Racha principal:** basada en el **ayuno** (es el corazón de la app), con comodines.
- **Rachas secundarias:** por anillo.

Así tienes lo visual e inmediato de Apple y la motivación de largo plazo de Duolingo, sin el problema del anillo de comida.

**Sub-preguntas P3:**

- **P3.1** ¿Quieres que algo **reste** puntos (por ejemplo, pasarte de calorías)? Mi recomendación: **no restar**, solo dejar de ganar el bono (por la regla base 1).
- **P3.2** "Ayuno cumplido" significa: ¿>= 100% del plan, o hay tolerancia (por ejemplo >= 95%)? Recomiendo **100% para el ayuno perfecto** y crédito proporcional abajo de eso.
- **P3.3** ¿Cuenta empezar tarde? Ejemplo: plan 20:00 a 12:00; empezaste 21:00 y terminaste 13:00 (16 h completas). Recomiendo **sí cuenta como cumplido** (lo que importa es la duración), con un logro aparte por puntualidad si te interesa.

---

### P4. ¿Cómo cuenta el ejercicio?

| Métrica | De dónde sale | Pros | Contras |
|---|---|---|---|
| **Minutos de ejercicio** (`appleExerciseTime`) (recomendada) | Apple Watch, automático | Es el anillo verde de Apple: lo calcula el watch con criterios consistentes. Cuenta caminatas rápidas, no solo entrenamientos. | Sin watch puesto no cuenta. |
| **Entrenamientos** (`HKWorkout`) | Watch, Fitness+, otras apps, gym futuro | Cada sesión es un evento claro (tipo, duración, kcal). Ideal para logros ("10 sesiones de fuerza"). | No cuenta movimiento casual. |
| **Calorías activas** (`activeEnergyBurned`) | Watch | Ya lo leía la app vieja. | Depende de peso y ritmo cardíaco; premiar quemar calorías empuja a pensar en "pagar" comida, y no mide bien la fuerza. |

**Recomendación:** el anillo de Movimiento usa **minutos de ejercicio**; los **entrenamientos** dan XP y logros extra (y aquí entraría Fitness+ y el módulo de gym en el futuro). Las calorías activas se muestran como dato, sin puntos.

**Pregunta:** ¿usas el Apple Watch todo el día, o solo a ratos? Si no lo usas siempre, conviene que el registro manual de ejercicio también llene el anillo.

**Nota Fitness+:** sigue en investigación (Anexo A de la auditoría). Lo confirmaré con documentación y con tus datos reales. No lo uso para decidir nada aún.

---

### P5. Registro manual y Apple Salud sin duplicar

Esto aplica a agua, calorías consumidas, peso, % de grasa, cintura y entrenamientos. Los que **no** existen en Apple Salud (cadera, pecho, brazo, etc., y los ayunos) viven solo en la app.

| Opción | Cómo funciona | Pros | Contras |
|---|---|---|---|
| **A. Apple Salud como única fuente** | La app escribe todo a Salud y siempre lee de ahí para mostrar. | Imposible duplicar: solo hay un lugar. Salud queda completo. | Sin permiso, la app no funciona. Con el iPhone bloqueado, Salud **no se puede leer** (los datos están cifrados), lo que afecta a widgets, Live Activity y watch. Todo es asíncrono y más lento. |
| **B. Base local como fuente + espejo con Salud** (recomendada) | Lo que registras en la app se guarda local **y** se escribe en Salud. Lo que otras apps o dispositivos escriben en Salud se **importa** a la base local. Cada registro guarda el identificador (UUID) del dato en Salud, así que nunca entra dos veces. Lo que tú mismo escribiste se reconoce por la fuente (tu app) y se salta al importar. Si borras algo en Salud, la app se entera y lo borra local. | Rápido, funciona sin permiso y con el iPhone bloqueado; los puntos se calculan de una sola base, siempre igual. Widgets, Live Activity y watch leen lo mismo. | Hay lógica de sincronización que escribir y probar (es la parte técnica más delicada, y la cubriré con tests). |
| **C. `max(local, Salud)` como la app vieja** | Mostrar el mayor de los dos. | Ya existía. | Generó 5 fórmulas distintas para el agua. Descartada. |

**Recomendación: B.** La pieza técnica es `HKAnchoredObjectQuery`, que devuelve "qué se agregó y qué se borró desde la última vez" **[Docs Apple, a citar en la Fase 4]**. Esto también deja la puerta abierta para el módulo de gym: sus entrenamientos entrarían como una fuente más.

**Sub-pregunta P5.1:** si el mismo día tienes un peso de báscula inteligente y otro manual, ¿qué muestra la app? Recomiendo **guardar ambos** y mostrar **el primero de la mañana** (la medida más comparable día a día). ¿Tienes báscula inteligente? ¿Cuál?

---

### P6. Metas: ¿cuáles defines tú?

Con la filosofía nueva ya se permiten metas. Necesito saber cuáles quieres para modelarlas:

| Meta | ¿La quieres? | Nota |
|---|---|---|
| Peso objetivo | ? | Con fecha opcional, la app proyecta si vas en camino. |
| Rango de calorías diarias | ? | Ejemplo: 1,800 a 2,200 kcal. |
| Proteína diaria | ? | Útil si haces fuerza; la IA ya estima proteína. |
| Agua diaria | ? | Ejemplo: 2.5 L. |
| Minutos de ejercicio | ? | Apple usa 30 por defecto. |
| Medidas objetivo (cintura, etc.) | ? | Opcional. |

**Recomendación:** peso objetivo, rango de calorías, agua y minutos de ejercicio desde la v1; proteína y medidas objetivo opcionales.

---

### P7. Plataforma y dispositivos

Para usar iOS 27.2 y watchOS 27.2 como versión mínima (lo que pediste), confirma:

1. ¿Tu **iPhone** (¿sigue siendo el 14 Pro?) ya tiene **iOS 27.2 instalado**? Con mínimo 27.2, la app no instala en versiones anteriores.
2. ¿Tu **Apple Watch** (¿qué modelo?) tiene **watchOS 27.2**?
3. ¿El watch es parte de la **v1**, o puede llegar en una segunda etapa? Mi recomendación: el **modelo de datos y la sincronización** se diseñan para el watch desde el día uno, pero las **pantallas del watch** llegan después de que el iPhone esté sólido. Así la base no se rehace y no te quedas semanas sin app usable.

---

## Bloque 2. Importantes

### P8. ¿Qué funcionalidades de la app vieja quieres de vuelta?

Como vas a reescribir todo, esto es sobre **qué hace** la app, no sobre código. Marca cada una con **Sí / No / Cambiar**. Puse mi sugerencia.

| # | Funcionalidad | Sugerencia |
|---|---|---|
| 1 | Protocolos predefinidos (16:8, 18:6, 20:4) + personalizado | Sí |
| 2 | Horarios recurrentes con días de la semana, pausa y "saltar hoy" | Sí (es la base de P1) |
| 3 | Rango de fechas en horarios (inicio/fin) | No (poco uso; se puede pausar) |
| 4 | Dial circular para editar el horario | **Sí** (ya lo pediste: concepto e interacción) |
| 5 | "Qué hace tu cuerpo" (hitos por hora: 12 h, 16 h, 18 h...) | Sí, reescrito |
| 6 | "Tengo ganas de comer": antojo vs hambre + frases | Cambiar: tono motivador nuevo |
| 7 | Respiración guiada con háptica | Sí |
| 8 | Agua con tipos de bebida (café, refresco, jugo, cerveza) y kcal estimadas | Sí |
| 9 | Presets de cantidad por tipo de bebida, con íconos propios | Sí, íconos nuevos |
| 10 | Escaneo de comida con foto e IA (Claude) | Sí |
| 11 | Estimar comida solo con texto (sin foto) | Sí |
| 12 | Corregir platillo / agregar o quitar ingredientes y reanalizar | Sí |
| 13 | Barra de "nivel nutricional" de la comida | Cambiar (ahora puede ser una calificación real) |
| 14 | Historial de comidas con fotos | Sí |
| 15 | Notas en cada ayuno | ? |
| 16 | Dashboard "Hoy" que junta todo | Sí, rediseñado con anillos y puntos |
| 17 | Widgets de inicio y pantalla de bloqueo | Sí |
| 18 | Live Activity (ver P10) | Cambiar |
| 19 | Watch: ver el día, ajustar ayuno, registrar bebidas, antojo | Sí, después del iPhone (P7.3) |
| 20 | Respaldo en archivo JSON (exportar/importar) | Sí |
| 21 | Importar tus datos de la app vieja | Ver P11 |

¿Hay algo que **usabas mucho** y no está en la lista, o algo que **nunca usaste**?

---

### P9. Peso y medidas

**P9.1 ¿Qué medidas registras?** Las que existen en Apple Salud se sincronizan; las demás viven solo en la app.

| Medida | En Apple Salud | Sugerencia |
|---|---|---|
| Peso | Sí (`bodyMass`) **[Docs Apple]** | Sí |
| % de grasa corporal | Sí (`bodyFatPercentage`) **[Docs Apple]** | Sí, si tu báscula lo da |
| Cintura | Sí (`waistCircumference`) **[Docs Apple]** | Sí |
| Cadera | No | Sí |
| Pecho | No | ? |
| Brazo (bíceps) | No | ? |
| Muslo | No | ? |
| Cuello | No | ? (sirve para estimar % de grasa con fórmula de la Marina de EE. UU.) |
| Estatura (una vez) | Sí | Sí, para calcular IMC y cintura/estatura |

**P9.2 Frecuencia de recordatorios** (configurables, pero necesito el valor por defecto):

- **Peso:** recomiendo **diario, en la mañana** (la tendencia funciona mejor con muchos datos), con la opción de semanal.
- **Medidas con cinta:** recomiendo **cada 2 semanas**, en un día y hora fijos que elijas (necesitas a otra persona que te mida, así que conviene que sea predecible).

**P9.3 Métricas y análisis** que propongo:

- **Peso de tendencia**: promedio móvil que suaviza el ruido diario (agua, sal). Es lo que hacen apps como Happy Scale. El número del día sube y baja; la tendencia te dice la verdad.
- Cambio semanal y desde el inicio; ritmo (kg por semana).
- Proyección a tu peso objetivo ("a este ritmo, llegas el 14 de marzo").
- Por medida: cambio desde la última y desde el inicio.
- Relaciones derivadas: **cintura/cadera** y **cintura/estatura** (esta última es un buen indicador de salud).
- Cruces: peso de tendencia vs cumplimiento de ayunos por semana.

**P9.4 ¿Foto de progreso?** Opcional en cada medición (frente/lado). Se guardaría solo en el teléfono. ¿Te interesa?

**P9.5 Unidades:** ¿kg y cm? (asumo que sí).

---

### P10. Live Activity: ¿cuándo aparece?

Tu idea: que **no** esté todo el día, sino que aparezca sola unos minutos antes de que abra o cierre la ventana de comida.

**Restricción técnica:** con cuenta gratuita no hay notificaciones push, y normalmente una Live Activity solo se puede iniciar con la app abierta. **Pero** desde iOS 26 ActivityKit permite **programar** el inicio de una Live Activity para una fecha futura (parámetro `start:` en `Activity.request`) **[Docs Apple]**. Hay reportes en los foros de Apple de comportamientos raros (por ejemplo, que crea una actividad duplicada), así que **hay que probarlo en tu iPhone** antes de construir encima **[Por verificar]**.

| Opción | Cómo funciona | Pros | Contras |
|---|---|---|---|
| **A. Programada alrededor de cada cambio** (recomendada, si la prueba en device sale bien) | Cada vez que abres la app, programa las próximas Live Activities: aparece X minutos antes de que abra la ventana (cuenta regresiva para comer) y X minutos antes de que cierre (cuenta regresiva para empezar el ayuno). Desaparece unos minutos después del cambio. | Justo lo que pediste; no intrusiva; cada actividad dura poco, así que nunca choca con el límite de 8 h de iOS. | Depende de una API reciente que hay que validar. Solo programa lo que la app alcanzó a calcular la última vez que la abriste. |
| **B. Notificación con botón** | X minutos antes, llega una notificación con un botón "Mostrar en pantalla de bloqueo" que inicia la Live Activity (vía App Intent). | No depende de la API nueva. | Requiere un toque tuyo cada vez. |
| **C. Siempre durante el ayuno** | Como la app vieja, pero bien hecha. | Visibilidad total. | La descartaste por intrusiva. |

**Recomendación:** A, con B como respaldo si A falla en device. El **widget de pantalla de bloqueo** cubre el resto del tiempo sin ser intrusivo.

**Sub-preguntas:**

- **P10.1** ¿Cuántos minutos antes? Sugiero **30 minutos** antes de cada cambio, configurable.
- **P10.2** ¿Qué te interesa ver en ella? Sugiero: cuenta regresiva, la fase (ayuno o ventana), y tu racha.

---

### P11. ¿Importas tus datos de la app vieja?

El backup JSON v4 de la app vieja trae ayunos, comidas (sin fotos), agua y protocolos. Los horarios no vienen.

- **Importar** (recomendada si tienes historial real en tu iPhone): conservas tu historia; los ayunos viejos entrarían **sin puntos** (no había plan contra qué medir) o con puntos calculados retroactivamente. ¿Cuál prefieres?
- **Empezar de cero**: más limpio; tu historial de agua y calorías sigue existiendo en Apple Salud de todos modos.

¿Cuánto historial real tienes? (¿semanas, meses?)

---

### P12. Tono y motivación

La filosofía nueva permite motivar activamente. ¿Qué tan intenso?

| Tono | Ejemplo de mensaje al romper una racha |
|---|---|
| **Coach amigable** (recomendada) | "Se cortó la racha de 12 días. Tu récord sigue en pie: hoy empieza la siguiente." |
| **Coach exigente** | "12 días tirados. Mañana a las 20:00 empieza el ayuno, sin excusas." |
| **Juguetón** (estilo Duolingo) | "Tu racha se fue de vacaciones sin ti. ¿La traemos de vuelta?" |

¿Español solamente? (Recomiendo escribir los textos con String Catalog aunque sea un solo idioma, para no tenerlos regados en el código; la app vieja no lo hacía.)

---

### P13. Comida y la IA

- **P13.1** ¿Sigues usando **tu propia API key de Claude** (pago por uso, ~1 centavo de dólar por escaneo)? Recomendado: sí. Verificaré en la Fase 4 cuál es el modelo vigente con mejor relación calidad/precio para visión.
- **P13.2** ¿La comida debe dar puntos por **calidad** (por ejemplo, alta en proteína) o solo por **registrar** y **quedar en tu rango**? La estimación de la IA tiene error de ~40% en calorías, así que recomiendo **no** basar puntos en la calidad estimada, solo en registrar y en el rango.
- **P13.3** ¿Registras **todas** tus comidas o solo algunas? Si son algunas, el rango de calorías no es confiable y conviene que la comida pese poco en los puntos.

---

### P14. Notificaciones

¿Cuáles quieres y cuántas al día como máximo? Sugerencia:

| Notificación | Sugerencia |
|---|---|
| X min antes de que empiece el ayuno ("última comida") | Sí |
| Fin del ayuno ("ya puedes comer") | Sí |
| Recordatorio de peso (mañana) | Sí |
| Recordatorio de medidas (cada 2 semanas) | Sí |
| Agua (si vas atrasado a cierta hora) | ? |
| Racha en riesgo (noche, si no has cumplido) | Sí |
| Logro desbloqueado | Solo dentro de la app |

---

## Bloque 3. Afinación

### P15. Nombre

En la Fase 3 te propongo opciones con investigación. Para orientarla: ¿prefieres nombre en **español**, **inglés** o **inventado**? ¿Alguna palabra o idea que te guste (velocidad, disciplina, fuego, tiempo, cuerpo...) o que quieras evitar?

### P16. Dirección visual

También va en la Fase 3, pero me ayuda saber: ¿hay alguna **app que te encante cómo se ve** (no necesariamente de salud)? Y: ¿modo oscuro solamente, o claro y oscuro?

### P17. Módulo de gym (futuro, no se implementa)

Para dejar la puerta bien puesta: ¿la PWA de gym guarda los entrenamientos como **series/repeticiones/peso por ejercicio**? ¿Exporta algo (JSON, CSV) o escribe a Apple Salud? Si me pasas el link del repo en la Fase 4, lo reviso solo para diseñar el punto de conexión.

### P18. Privacidad

¿Quieres **bloqueo con Face ID** al abrir la app (fotos de comida, peso y fotos de progreso son datos sensibles)? Es barato de agregar.

### P19. Ayuno extendido

¿Haces o piensas hacer ayunos de **más de 24 horas** (36 h, 48 h)? Cambia el dial (que hoy solo representa 24 horas) y la definición del día.

### P20. ¿Algo que odiabas de la app vieja?

Además de lo técnico de la auditoría: ¿algo que te **molestaba al usarla** día a día (pasos de más, pantallas confusas, información que no veías)? Es la mejor guía para el diseño nuevo.

---

## Respuestas (2026-11-08)

Tus respuestas y lo que implican para el diseño. Pasarán a `docs/DECISIONS.md` en la Fase 4.

### Decisiones

| # | Decisión |
|---|---|
| P1 | **Horario fijo + ajustes del día** ("Empecé más tarde", "Terminé antes", "Hoy no ayuno"). Sin inicio manual desde cero. |
| P1.1 | **Arranque automático** a la hora programada. |
| P1.2 | **Varios horarios** (por ejemplo, entre semana y fin de semana), si no generan conflictos. Regla: un día solo puede tener un horario activo; el editor avisa si dos se enciman. |
| P2 | El ayuno cuenta para el **día en que termina**; corte a **medianoche local**; duración en tiempo real transcurrido. |
| P3 | **Híbrido**: anillos del día (Ayuno, Agua, Movimiento) + XP, niveles, logros y racha principal de ayuno con comodines. La comida no es anillo. |
| P3.1 | Nada resta puntos. **Nuevo requisito: indicador de déficit calórico** (tu meta es estar siempre en déficit). Ver implicación 2. |
| P3.2 | Ayuno perfecto = **100% del plan**; crédito proporcional abajo de eso. |
| P3.3 | Empezar tarde **cuenta como cumplido** si completas la duración. |
| P4 | Anillo de Movimiento = **minutos de ejercicio** (`appleExerciseTime`). Entrenamientos dan XP y logros. Calorías activas solo como dato. Usas el watch todo el día. |
| P5 | **Base local + espejo bidireccional con Apple Salud**, sin duplicar (UUID + fuente). |
| P5.1 | Varios pesos el mismo día: se guardan todos; se muestra **el primero de la mañana**. Báscula Omron sin conexión a Salud: registro manual. |
| P6 | Metas desde la v1: **peso objetivo, rango de calorías, agua, minutos de ejercicio**. Proteína y medidas objetivo opcionales. |
| P7 | iPhone 17 con iOS 27.2; **Apple Watch Ultra 1 atorado en watchOS 26.6**. Watch después del iPhone, con la base diseñada para él desde el inicio. Ver implicación 1. |
| P8 | Todas las sugerencias, **incluidas notas en cada ayuno**. El módulo de antojo se **replantea** (sin "antojo vs hambre" ni frases): algo más útil, a proponer en la Fase 3. |
| P9.1 | Peso, % de grasa, cintura, cadera, **pecho, cuello**, estatura. Sin brazo ni muslo. **Instrucciones de cómo medir cada una, con animación.** |
| P9.2 | Peso diario en la mañana; medidas cada 2 semanas en día y hora fijos. |
| P9.3 | Todas las métricas propuestas (tendencia, ritmo, proyección, relaciones, cruces). |
| P9.4 | **Foto de progreso** opcional, solo cuando toca medirse. |
| P9.5 | Sistema métrico (kg, cm). |
| P10 | Live Activity **programada** alrededor de cada cambio (`start:`); respaldo: notificación con botón. |
| P10.1 | **30 min antes** de cada cambio, configurable. |
| P10.2 | Muestra cuenta regresiva, fase y racha. |
| P11 | **Empezar de cero.** Sin importador del backup v4. |
| P12 | Tono **híbrido entre coach amigable y juguetón**. **Español e inglés** según el idioma del dispositivo, con String Catalog. |
| P13.1 | IA de Claude con tu API key. Verificaré en la Fase 4 qué modelo vigente conviene más para visión (calidad y precio) y te lo propongo. |
| P13.2 | La comida da puntos por **registrar** y **quedar en rango**, no por calidad estimada. |
| P13.3 | La comida pesa **poco** en los puntos. **Nuevo requisito: investigar el flujo de registro más rápido posible** sin perder calidad (Fase 3). |
| P14 | Todas las notificaciones sugeridas, incluida la de agua. **Sin duplicar con la Live Activity**: si la Live Activity ya avisa un cambio, no llega notificación de ese mismo cambio. |
| P15 | Te propongo nombres en la Fase 3 y tú eliges. |
| P16 | **El diseño es la prioridad número uno.** Referencia: apps de Apple, animaciones refinadas, buena háptica. Explorar Liquid Glass sin caer en lo genérico. Sin saturar. Modo claro y oscuro. Tiempo ilimitado para investigación y exploración. |
| P17 | **Apple Fitness+ entra en el plan inicial.** Revisaré el repo de gym (`emilianorobles/gym`) solo para el punto de conexión; el módulo de gym queda como posibilidad futura de baja prioridad. Ver implicación 4. |
| P18 | **Bloqueo con Face ID opcional** en Ajustes. |
| P19 | Ayuno extendido (más de 24 h) **opcional**, sin quitar el dial. Ver implicación 5. |
| P20 | Flujo más fácil de entender. **Control total: la app no te impide ni te sermonea.** Todo bien planeado, y que cambiar o agregar algo a medio camino sea fácil. Nada de la temática "Marea". |

### Implicaciones que salen de tus respuestas

**1. Versiones mínimas distintas para iPhone y watch.** El Ultra 1 no recibe watchOS 27, así que:

- iPhone: **iOS 27.2** como mínimo (como pediste).
- Watch: **watchOS 26.0** como mínimo, para que instale en tu Ultra 1 con watchOS 26.6.
- Consecuencia: en el watch solo se pueden usar APIs que existan en watchOS 26. Xcode 27.2 permite apuntar a versiones anteriores sin problema; el simulador de watchOS 27.2 sirve para desarrollar, y la prueba final se hace en tu Ultra 1. **[Por verificar en la Fase 4]** que Xcode 27.2 instala y depura en watchOS 26.6.
- Pregunta pendiente menor: ¿instalaste también el runtime de simulador de watchOS 26? Si no, no hace falta todavía.

**2. Déficit calórico.** Para saber si estás en déficit hay que comparar lo que comes con **todo** lo que gastas, no solo el ejercicio:

- Gasto total = energía basal (`basalEnergyBurned`, la estima el watch todo el día) + energía activa (`activeEnergyBurned`). Como usas el watch día y noche, el dato será bueno. **[Por verificar en la Fase 4]** el identificador exacto y cómo se acumula a lo largo del día.
- Propuesta: en "Hoy", un indicador claro "En déficit: 420 kcal" / "Sin déficit: 150 kcal arriba", más una vista semanal (el déficit de un día suelto engaña; el de la semana es lo que mueve el peso).
- No resta puntos (P3.1); puede dar un **logro** por semanas en déficit si te interesa.
- Advertencia honesta: la estimación de calorías por foto tiene ~40% de error, y el gasto del watch también es una estimación. El indicador será tan bueno como los registros; por eso importa el flujo rápido de P13.3.

**3. Control total (P20) como principio de diseño.** Lo traduzco así:

- Todas las metas, rangos, recordatorios, medidas activas y horas de aviso son **editables** en Ajustes.
- La app **informa, no bloquea**: si eliges un ayuno de 40 h o una meta de 1,200 kcal, la app lo acepta sin advertencias de "es malo para tu salud". (Solo hay límites técnicos, como que un horario no puede durar 0 minutos.)
- Las **medidas** se pueden activar o desactivar y, si después quieres brazo o muslo, se agregan sin tocar código (lista configurable).
- **Facilidad de cambiar a medio desarrollo:** se resuelve en la arquitectura (Fase 4) con módulos por dominio, un modelo de datos versionado desde el día uno y tests que te avisan si un cambio rompe algo.

**4. Fitness+ desde el plan inicial: sí, es recomendable**, y cuesta poco, porque leer entrenamientos de Apple Salud ya es parte del módulo de ejercicio (P4). Lo que falta investigar es si los entrenamientos de Fitness+ se distinguen de otros (por fuente o metadatos) y qué datos traen. Eso lo hago en la Fase 3 con documentación y lo confirmo con tus datos reales cuando exista la app. El módulo de gym no se planea; solo se deja la puerta abierta (los entrenamientos son una fuente más).

**5. Ayuno extendido y el dial.** Afecta poco al diseño si se modela bien desde el inicio:

- El dial representa un **ciclo diario de 24 h** (ayuno + ventana = 24 h). Ahí sigue igual.
- Un ayuno extendido no es diario: es un **plan de una sola vez** (por ejemplo, "36 h desde el domingo a las 20:00"). Se editaría con otro control (fecha de inicio + duración), no con el dial.
- Si el modelo de datos distingue "horario recurrente" de "plan de una vez" desde la Fase 4, agregar el extendido después es barato. Propuesta: **el modelo lo soporta desde el inicio; la pantalla queda en el backlog.**

**6. Nuevos temas de investigación para la Fase 3** (además de los originales):

- Flujo de registro de comida más rápido (P13.3).
- Reemplazo del módulo de antojo por algo más útil (P8.6).
- Animaciones de "cómo medirte" para cada medida (P9.1).
- Liquid Glass con personalidad propia (P16).
- Fitness+ en HealthKit (P17).

---

## Fuentes

- `Activity.request(attributes:content:pushType:style:alertConfiguration:start:)`: https://developer.apple.com/documentation/activitykit/activity/request(attributes:content:pushtype:style:alertconfiguration:start:)
- Reporte de comportamiento al programar el inicio (foros de Apple): https://developer.apple.com/forums/thread/851732
- `HKQuantityTypeIdentifier` (incluye `bodyMass`, `bodyFatPercentage`, `waistCircumference`): https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier
- `bodyFatPercentage`: https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier/bodyfatpercentage
