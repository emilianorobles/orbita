# Órbita · Design brief

**Estado:** Fase 3 completa (2026-11-09), pendiente de tu aprobación. Este documento tiene tres partes:

- **Parte I · Brief para Claude Design**: autocontenido, listo para pegar. Define la identidad, los tokens, los componentes, el movimiento, la háptica, el tono y cada pantalla con sus estados.
- **Parte II · Cómo llegamos aquí**: elección de nombre y dirección, conceptos de racha y nivel.
- **Parte III · Investigación**: fuentes, guías de Apple, apps de referencia y las tres direcciones originales.

Prototipo de referencia: `prototypes/DesignLab/DesignLab.xcodeproj` (SwiftUI, iOS 27.2). Capturas en `prototypes/screenshots/`.

---

# Parte I · Brief para Claude Design

> Copia desde aquí hasta "Fin de la Parte I". Adjunta las capturas de `prototypes/screenshots/partB/`, `round2/` y `round3/` como referencia visual.

## I.1 Qué es

**Órbita** (en inglés, **Orbit**) es una app personal de iPhone (iOS 27.2) y Apple Watch (watchOS 26) para **ayuno intermitente con horario fijo**, con seguimiento de comida, agua, ejercicio, peso y medidas corporales, y **gamificación** (XP, niveles, rachas, logros). Un solo usuario. Español e inglés según el idioma del dispositivo. Modo claro y oscuro.

**Idea central:** tu día es una **órbita de 24 horas**. El ayuno es la noche; la ventana de comida es el día. Un **sol** recorre el dial marcando la hora actual. Cada noche que cumples tu ayuno se **enciende una estrella** en tu cielo (racha), y una **luna** da una vuelta a su planeta por cada nivel que subes.

**Principios:**
1. **El cielo es información, no decoración.** Su color dice en qué fase estás: índigo nocturno mientras ayunas (se entibia hacia el amanecer al acercarse la ventana), azul de día con la ventana abierta.
2. **Emoción arriba, precisión abajo.** El cielo con el dial es el protagonista; el contenido vive en un panel sólido ("el suelo") con la exactitud de un instrumento: cifras tabulares, etiquetas en versalitas, indicadores con marcas.
3. **Vidrio solo en controles** (Liquid Glass): barra de tabs, barra de registro rápido, botones sobre el cielo. Nunca en tarjetas de contenido.
4. **Control total, cero sermones.** La app informa y motiva; nunca bloquea ni juzga.
5. **Nunca castigar el registro.** Registrar algo nunca resta puntos; lo que se pierde es un bono.
6. **Nada de anillos tipo Apple.** Los pilares del día son indicadores lineales con marcas; los anillos de Actividad no se imitan.

## I.2 Tokens

### Color (claro / oscuro)

| Token | Claro | Oscuro | Uso |
|---|---|---|---|
| `background` (suelo) | `#F3F4F9` | `#0B0D1A` | Panel inferior de cada pantalla |
| `surface` (tarjeta) | `#FFFFFF` | `#151831` | Tarjetas |
| `surfaceRaised` | `#E7E9F3` | `#1E2240` | Pistas de barras, fondos de íconos |
| `ink` | `#10132B` | `#F3F2FA` | Texto principal |
| `inkSecondary` | `#646985` | `#9095B4` | Texto secundario, etiquetas |
| `hairline` | `#DCDFEC` | `#252A4A` | Borde de tarjetas (1 pt) |
| `fast` (ayuno, acento) | `#4B4FCF` | `#8F94FF` | Ayuno, XP, acción principal |
| `fastGlow` | `#8C7CF5` | `#C3B8FF` | Degradado del arco de ayuno |
| `window` = `food` | `#E59A2F` | `#FFC46B` | Ventana de comida y todo lo de comer (mismo color, mismo significado) |
| `water` | `#2A86D1` | `#6CC8FF` | Agua |
| `move` | `#E0613F` | `#FF8A65` | Movimiento y ejercicio; también "sin déficit" |
| `good` | `#2E9C78` | `#5FD3A6` | Déficit logrado, metas cumplidas |
| `sun` | `#FFD27A` | `#FFD27A` | Marcador de hora actual, estrellas de racha (con `#FFC860` a `#FFE8B0`) |

**Cielo** (degradado de malla 3×3, de arriba abajo):
- **Ayunando, oscuro:** `#070A1E` `#0C1030` `#161A48` / `#141A45` `#241F5E` `#2B2370` / fila inferior que va de la fila media hacia el amanecer `#5A3570` `#B8655E` `#E8A062` según el progreso del ayuno (0 a 100%).
- **Ayunando, claro:** `#1E2A6B` `#2B3384` `#3C3F9E` / `#3C3F9E` `#5A4CB8` `#6E5BC7` / hacia `#C97FA0` `#F2A08A` `#FFC48A`.
- **Ventana, oscuro:** `#0E2445` `#123058` `#1A3D6E` / `#1D4E86` `#2A5F98` `#3A6FA6` / `#6E6A7A` `#B5875A` `#D99A55`.
- **Ventana, claro:** `#174F9C` `#1C5CB0` `#2468BE` / `#1F5FB4` `#2565BA` `#2D6DC0` / `#BFDDF5` `#FFE3B0` `#FFD08A` (D-081).
- En la ventana, y de noche en claro, la fila de en medio va al 64% de la altura (no al 50%), para que el texto bajo el dial no quede sobre el horizonte (D-081).
- Sobre el cielo, el texto es blanco (secundario completo de día y en claro, y al 75% de noche en oscuro, D-081) con sombra suave (negro 12%, radio 8).

### Tipografía (SF Pro; cifras siempre tabulares)

| Estilo | Especificación | Uso |
|---|---|---|
| Display | 64 a 72 pt semibold, tabular | Cuenta regresiva, horas de ayuno |
| Número grande | 32 a 56 pt semibold, tabular, unidad al 32% del tamaño | kcal, peso, medidas |
| Título | Title 2 semibold (Large Title en onboarding) | Título de pantalla sobre el cielo |
| Etiqueta (eyebrow) | Caption 2 semibold, MAYÚSCULAS, tracking 1.5 | "AGUA", "AYER", "PESO · TENDENCIA" |
| Cuerpo | Subheadline / Footnote | Texto de tarjetas |
| Watch | SF Compact Rounded | Complicaciones |

Nunca pesos ligeros. Dynamic Type en todo; en tamaños de accesibilidad las filas se apilan.

**En mockups HTML:** usa la fuente del sistema de Apple (`font-family: -apple-system, "SF Pro Display", "SF Pro Text", system-ui`), nunca Inter ni otra fuente web. Las cifras tabulares de SF Pro son parte de la sensación de instrumento.

### Forma y espacio

- Panel "suelo": esquinas superiores de **34 pt**, sube sobre el cielo.
- Tarjetas: radio **22 pt**, borde de 1 pt `hairline`, padding **16 pt**, separación **14 pt**.
- Márgenes laterales: 16 a 20 pt. Controles de al menos 44 pt.

### Profundidad y luz

El relieve de Órbita viene de **luz** (degradados, resplandores y vidrio), no de sombras en tarjetas. Se concentra en el cielo, el dial, los astros, el vidrio y los números grandes. Sin estos efectos la interfaz se ve plana; con ellos en todas partes, se ve recargada.

| Token | Dónde se usa | Especificación |
|---|---|---|
| `glow.arc` | Arco de ayuno del dial | Grosor 22 pt (14 pt en el dial compacto), extremos redondos, degradado angular `fast` → `fastGlow`, resplandor del mismo color del arco: sombra de color, radio 10, opacidad 55% (45% en el editor). Sobre el cielo, los colores son siempre los de oscuro, y la parte aún no recorrida es una banda blanca al 26% (D-081). |
| `glow.sun` | Sol (hora actual) | Círculo con degradado de `sun` (más claro arriba), borde blanco al 90% de 2 pt, halo dorado de radio 9 al 90%. Diámetro = 78% del grosor del arco. |
| `glow.star` | Estrellas de racha, destello del encabezado, luna | Relleno con degradado dorado (`#FFE8B0` a `#FFC860`) y halo dorado de radio 4 a 6 al 70-80%. Las recientes brillan más. |
| `glow.window` | Ventana de comida en el dial | Línea `window` con resplandor del mismo color, radio 10 al 60%. |
| `fill.gradient` | Barras de pilares, planetas, medallas, botón principal | Degradado vertical del mismo color, unos 8% más oscuro abajo (en SwiftUI, `color.gradient`). Nunca color sólido plano. |
| `glass.control` | Barra de tabs, barra de registro rápido, botones sobre el cielo | Liquid Glass `regular` e interactivo; sobre el cielo, teñido índigo (`#3D3D9E`) al 45%. **En mockups HTML:** desenfoque del fondo + reflejo de 1 px blanco al 35% en el borde superior + sombra suave debajo; al presionar, escala 0.97. |
| `shadow.onSky` | Texto e íconos sobre el cielo | Negro al 12%, radio 8, desplazamiento vertical 1. |
| `surface.flat` | Tarjetas de contenido y panel "suelo" | **Sin sombras.** Superficie sólida + borde de 1 pt `hairline`. |

**Avisos y errores:** no usan ámbar (ámbar = ventana y comida). Van como aviso neutro: fondo `surfaceRaised`, ícono de advertencia en `ink`, texto. Sin color nuevo; el ícono y el texto llevan el significado.

## I.3 Componentes

| Componente | Descripción | Estados |
|---|---|---|
| **Dial de 24 h** | Aro con medianoche arriba, sentido horario. Marcas cada 15 min, números cada 3 h (tabulares, 11 pt). Arco de ayuno según `glow.arc`; línea fina `window` para la ventana (`glow.window`); **sol** en la hora actual según `glow.sun`. | **Editable**: luna = inicio, sol = fin; arrastrar extremo cambia duración, arrastrar el arco lo mueve completo; snap 5 min; háptica en cada paso; VoiceOver ajustable. **Hoy · ayunando**: parte recorrida brillante, resto como banda blanca al 26% (D-081). **Hoy · ventana**: ayuno completo y la ventana se llena en ámbar. **Compacto** (widgets): sin números ni marcas, aro de 14 pt. |
| **Encabezado de cielo** | Etiqueta + título en blanco; a la derecha el indicador de racha y el de nivel. El cielo completo cabe en el encabezado: el amanecer queda en una franja de 40 pt debajo del texto, nunca detrás (D-084). | |
| **Mini dial** | Aro de 46 pt con el arco del ayuno, sin números, uno por horario en la lista. Adorno: VoiceOver lo ignora (D-084). | |
| **Indicador de racha** | Destello de 4 puntas dorado + número + "NOCHES". | |
| **Indicador de nivel** | Planeta (degradado índigo) con el número; órbita elíptica inclinada −18°; **luna** dorada en la posición del XP (pasa por detrás y por delante). | Normal; vuelta completa = subida de nivel. |
| **Estrellas de racha** | Una estrella por noche de racha en el cielo, rodeando el dial sin taparlo; las recientes más brillantes. Solo de noche. | |
| **Fila de pilar** | Etiqueta, valor tabular, unidad; barra con 10 marcas; palomita al cumplir; banda opcional para rangos (calorías). | Vacío, en progreso, cumplido, sin datos ("conecta Salud"). |
| **Constelación de la semana** | 7 destellos L a D: lleno = cumplido, luna = comodín, el de hoy se llena con el ayuno, contorno = futuro. | |
| **Luna de la semana** | Una luna cuya fase = noches cumplidas / 7. | Para widgets y watch. |
| **Mapa estelar del año** | Rejilla de días: punto con brillo según cumplimiento; días perfectos = estrella. | |
| **Barra de registro rápido** | Accesorio nativo sobre la barra de tabs (vidrio): "+250 ml · Comida · Peso". | |
| **Botón de vidrio sobre cielo** | Cápsula de vidrio teñida de índigo (45%), texto blanco. | |
| **Fila de acción** | Ícono en cuadro teñido, título, detalle, chevron. | |
| **Aviso** | Fondo `surfaceRaised`, ícono de advertencia en `ink`, título y detalle, acción opcional. Sin ámbar ni color nuevo. | Conflicto de horarios, sin red, sin clave, rechazo de la IA, foto ilegible. |
| **Guía de medidas** | Mapa "Órbitas del cuerpo": contorno de línea fina con una elipse por medida (verde = hecha, ámbar = ahora con una luna recorriéndola, gris punteado = sigue) y lista lateral. Al entrar a cada medida: acercamiento en línea fina con el punto de referencia latiendo y la cinta dibujándose. Captura con **cinta métrica deslizable** (vibra cada 0.5 cm) y teclado como alternativa. | Hecha, actual, pendiente; recordatorio vencido. |
| **Medallas de logros** | Desbloqueada: círculo teñido con brillo. Bloqueada: plana y gris con arco de progreso. | |

## I.4 Movimiento

| Momento | Especificación | Con Reduce Motion |
|---|---|---|
| **Números** | Cada dígito rueda al cambiar (`numericText`, resorte "snappy"); la cuenta regresiva rueda hacia abajo cada segundo. | Cambio directo |
| **Dial** | Los extremos siguen al dedo sin retraso; presets animan con resorte corto. | Igual (es interacción directa) |
| **Cambio de fase** | El cielo hace fundido de 1.5 s entre noche y día; se entibia minuto a minuto con el ayuno. | Fundido |
| **Estrella nueva** | Al completar el ayuno aparece con escala 0→1 y resorte (0.6 s); brillo sutil de 3 a 6 s en las estrellas. | Aparece sin escala; sin parpadeo |
| **Subir de nivel** | La luna completa la órbita, la órbita brilla 0.8 s, el planeta late; el número rueda. | Fundido del número |
| **Celebración** | Amanecer: el sol sube con resorte de 2.2 s (rebote 0.15), las estrellas se desvanecen, el XP rueda desde 0 a los 0.9 s. Se cierra solo con "Seguir". | Fundido de 0.4 s |
| **Respiración ("Respira con la luna")** | Ciclo 4 s inhala, 4 s sostén, 6 s exhala. **Fases de la luna:** al inhalar la luna crece iluminándose por la derecha (nueva a llena), al sostener queda llena con su resplandor máximo, al exhalar mengua apagándose también por la derecha, de modo que el último trozo iluminado queda a la izquierda (como la luna real, no se vacía por el mismo lado). Curvas suaves de entrada y salida; toque háptico suave al cambiar de fase. Cada ciclo completo enciende una estrella ("lunas completas"). El mar sube y baja con la luna y sus olas se calman en 10 minutos (D-083). | Luna llena y mar alto, quietos, con el texto de la fase |
| **Cómo medirte** | La cinta se dibuja alrededor de la cintura en bucle de 1.6 s. | Cinta fija |
| **Live Activity** | Animaciones de 2 s o menos; transición numérica. | |

Regla: el movimiento es corto, cancelable y nunca es el único canal de información.

**Calidad del movimiento (requisito para el desarrollo).** Los prototipos usan animaciones sencillas (en varios casos lineales o calculadas cuadro por cuadro) porque su objetivo era comparar ideas visuales; **no representan el acabado final**. En la app real:
- **Nada lineal** salvo lo que debe ser constante (un giro continuo). Todo lo demás usa **resortes** (`spring` con duración y rebote definidos, o los presets `.smooth`, `.snappy`, `.bouncy`) o curvas con entrada y salida suaves.
- Un **sistema de movimiento** con tokens nombrados (por ejemplo `motion.tap`, `motion.reveal`, `motion.celebrate`, `motion.breath`), igual que los colores: cada animación usa un token, no números sueltos.
- **Coreografía**: los elementos entran escalonados (decenas de milisegundos entre uno y otro), con transiciones compartidas entre pantallas (zoom de navegación, `matchedGeometryEffect`) y animaciones por fotogramas clave (`KeyframeAnimator`) en celebraciones.
- **Profundidad y respuesta táctil**: los controles reaccionan al presionar (escala o brillo sutil), el vidrio usa su modo interactivo, y la háptica coincide exactamente con el momento visual.
- **Definición de terminado**: ninguna historia de interfaz se cierra sin revisar sus animaciones en el iPhone real, en cámara lenta (Xcode permite ralentizarlas) y con Reduce Motion activado.

## I.5 Háptica

| Momento | iPhone | Watch |
|---|---|---|
| Arrastrar el dial (cada 5 min) | Selection | Click (por hora) |
| Registrar agua, comida o peso | Impact suave | Click |
| Cruzar la meta del ayuno / celebración | Success | Up |
| Empieza el ayuno / abre la ventana | (aviso del sistema) | Start / Stop |
| Respiración: cambio de fase | Impact suave | Up al inhalar, Down al exhalar |
| Subir de nivel / logro | Success | Success |
| Error (sin red, sin clave) | Error | Failure |
| Reintentar sincronización | | Retry |

Todo se puede apagar en Ajustes.

## I.6 Tono (híbrido: coach amigable + juguetón)

| Situación | Español | English |
|---|---|---|
| Ayuno completo | ¡Ayuno completo! La estrella 13 ya brilla en tu cielo. | Fast complete! Star 13 is now shining in your sky. |
| 30 min antes del ayuno | Última llamada: tu ayuno empieza a las 20:00. | Last call: your fast starts at 8:00 PM. |
| Racha en riesgo | Tu cielo te espera: faltan 30 min para tu ayuno. | Your sky is waiting: 30 minutes until your fast. |
| Racha rota | Se apagó tu racha de 12 noches. Tu récord sigue ahí; esta noche enciende la primera. | Your 12-night streak went dark. Your record stands; light the first star tonight. |
| Comodín usado | Usaste un comodín: tu racha sigue intacta. | You used a freeze: your streak is safe. |
| Nivel nuevo | ¡Nivel 8! Tu luna completó otra órbita. | Level 8! Your moon finished another orbit. |
| Agua | Vas en 1.1 de 2.5 L. ¿Un vaso ahora? | You're at 1.1 of 2.5 L. A glass now? |
| Medidas | Toca medirte hoy: 3 minutos con la cinta. | Measuring day: 3 minutes with the tape. |
| Sin clave de IA | Falta tu clave de Claude. Puedes registrar a mano o repetir una comida. | Your Claude key is missing. You can log manually or repeat a meal. |

Nunca: "es malo para tu salud", culpa, sarcasmo sobre la comida.

## I.7 Navegación

Tabs: **Hoy · Ayuno · Comida · Progreso**. Ajustes desde Hoy (barra superior). Barra de registro rápido sobre las tabs en todas las pantallas principales. Onboarding, celebraciones y "Momento difícil" van a pantalla completa.

## I.8 Pantallas y estados

**Prototipadas** (capturas en claro y oscuro):

| Pantalla | Archivo de captura | Contenido |
|---|---|---|
| Hoy · ayunando | `round3/orbit-today-fasting-*.png` | Cielo nocturno con estrellas, encabezado con racha y nivel, dial con cuenta regresiva en vivo; suelo con XP, pilares, déficit de ayer, peso. |
| Hoy · ventana abierta | `round2/orbit-today-window-*.png` | Cielo de día; tarjeta "Ayuno completo +100 XP"; pilares con rango de comida. |
| Hoy · primer día (vacío) | `partB/empty-*.png` | "Tu primer ayuno en 6:12"; constelación vacía; pilares en cero; invitación a conectar Salud. |
| Horario (editor) | `round2/orbit-schedule-fasting-*.png` | Dial editable, presets 14:10 a 20:4, días de la semana, guardar. |
| Ayuno en curso | `partB/fast-*.png` | 13:41 de 16 h, barra con marcas; "¿Momento difícil?"; ajustes del día (Empecé más tarde, Terminar ahora con crédito, Hoy no ayuno); línea de tiempo de lo que pasa en el cuerpo; nota. |
| Momento difícil | `breath/final-hard-*.png`, `breath/filmstrip-moonphase.png` | Pantalla completa. "Respira con la luna": un antojo tiene fases como la luna (crece, llega a su punto y mengua en unos 10 minutos); luna que se llena y mengua con la respiración; el mar sube y baja con ella y se calma hacia el minuto 10; una estrella por ciclo en el cielo; la fase y un solo renglón de texto; sin scroll (D-083); "Tomar agua", "Ya pasó", "Romper el ayuno ahora". La tarjeta de entrada en Ayuno dice "Respira con la luna: en 10 minutos el antojo casi siempre mengua". El logro se llama "Fases completas". |
| Comida · hoy | `partB/food-*.png` | 980 kcal vs rango; déficit de la semana con barras comí/gasté; macros; lista de lo registrado. |
| Registrar comida | `partB/foodlog-*.png` | Repetir (1 toque), "Lo mismo que ayer", describir con texto o voz + "Estimar con IA", foto, galería, a mano. |
| Registrar comida · sin clave | `partB/foodlog-error-*.png` | Aviso ámbar con acción "Configurar clave"; IA deshabilitada; lo demás funciona. |
| Progreso | `partB/progress-*.png` | Nivel con la luna en órbita; peso con puntos diarios y línea de tendencia, meta y proyección; medidas con cambios y cintura/estatura; ejercicio con insignia Fitness+; año en estrellas. |
| Cómo medirte (versión 1) | `partB/measure-*.png` | Paso 1 de 5, silueta con cinta animada en el ombligo, 3 pasos, captura de la medida con anterior e inicio. Reemplazada por la combinación de abajo. |
| Guía de medidas · opciones | `partB/measurelab1-*.png`, `partB/measurelab2-*.png` | A contorno de línea, B cinta en volumen, C órbitas del cuerpo, D cinta como control. **Elegida: C para el mapa + A para el acercamiento + D para capturar** (ver II.3). |
| Progreso · ejercicio y año | `partB/progress2-*.png` | Ejercicio con insignia Fitness+ y XP por entrenamiento; año en estrellas; constelación de la semana. |
| Logros y nivel | `partB/achievements-*.png` | Planeta grande; 9 medallas (4 desbloqueadas). |
| Onboarding · bienvenida | `partB/onb1-*.png` | Dial como marca, "Órbita", "Tu día tiene una órbita. Vamos a darle forma." |
| Onboarding · horario | `partB/onb2-*.png` | Paso 2 de 4, instrucciones del dial, dial editable. |
| Celebración | `partB/celebrate-*.png` | Amanecer, "¡Ayuno completo!", +100 XP, 13 noches. |
| Live Activity y pantalla de bloqueo | `partB/live-*.png` | Isla dinámica compacta, widgets circulares (luna de la semana, tiempo) y rectangular, Live Activity "Tu ventana abre en 28:41". |
| Widgets y watch | `partB/widgets-*.png` | Widget pequeño y mediano con dial compacto; app del watch con aro y datos. |
| Conceptos de racha y nivel | `round3/orbit-streak*-*.png` | Constelación, luna de la semana, luna en órbita, XP como amanecer, mapa estelar. |

**Por diseñar en Claude Design** (no prototipados):

| Pantalla | Estados |
|---|---|
| Hoy · día de descanso | Cielo de día con una órbita punteada y el sol, sin arco de ayuno (D-082); "Hoy descansas, tu racha sigue". |
| Hoy · ayuno cumplido y sigues | Al llegar a la meta el ayuno queda completo (arco lleno). Las horas extra solo cuentan si la persona toca **"Sigo ayunando"**; después el arco sigue como una estela dorada de horas extra (+10 XP por hora, tope 40; D-068). |
| Horarios (varios) | Encabezado de cielo y lista de horarios con mini dial, horas y días (D-084); aviso de conflicto si dos se enciman. |
| Historial de ayunos | Semana a semana, detalle con nota, gráfica de 7 y 30 días. Vacío. |
| Resultado de la IA | Platillo, porción, kcal, macros, ingredientes con emoji, editar y reanalizar. Estados: analizando, error de red, rechazo, foto ilegible. |
| Agua | Hoja rápida con tipos de bebida y presets; deshacer; historial. |
| Peso · registro | Captura rápida; con 1 dato y con menos de 7 (sin tendencia todavía). |
| Medidas · comparación y foto de progreso | Antes y después lado a lado; recordatorio vencido. |
| Ejercicio · detalle | Entrenamientos del día y semana; sin watch o sin permiso. |
| Racha · detalle | Comodines disponibles y usados; récord. |
| Ajustes | Metas, horarios, recordatorios, Live Activity (minutos antes), Face ID, unidades, Salud, clave de Claude, respaldo, háptica. |
| Bloqueo Face ID | Desbloqueo, fallo, sin Face ID. |
| Live Activity · expandida y mínima | Isla dinámica expandida; varias actividades (mínima). |
| Watch · complicaciones | Circular (luna de la semana o gauge de ayuno), rectangular, esquina; modo teñido. |
| Celebraciones | Subida de nivel (XP como amanecer), logro desbloqueado (medalla en 3D), racha salvada con comodín. |

## I.9 Restricciones de plataforma

- **Live Activity**: aparece programada 30 min antes de cada cambio y se va 15 min después; isla dinámica con fondo negro no personalizable; compacta en un círculo de 28 pt; nada sensible en pantalla de bloqueo.
- **Widgets**: cuenta regresiva con fechas del sistema; deben funcionar en modo teñido y "vibrant" (escala de grises) sin depender del color.
- **Watch**: Apple Watch Ultra 1 con watchOS 26.6 (solo funciones de watchOS 26).
- **Accesibilidad**: Dynamic Type hasta tamaños AX, Reduce Motion, Reduce Transparency (el vidrio se vuelve sólido), Increase Contrast, VoiceOver (el dial es ajustable con gestos).
- **No imitar los anillos de Actividad de Apple** en ninguna forma.

## I.10 Reglas de XP (para mostrar cifras coherentes)

| Hecho | XP |
|---|---|
| Ayuno del plan | 100 × fracción cumplida (85% = +85) |
| Hora extra marcada con "Sigo ayunando" | +10 por hora (tope 40) |
| Comida registrada | +10 (tope 30 al día) |
| Calorías dentro del rango | +20 al cerrar el día |
| Meta de agua | +20 |
| Meta de minutos de ejercicio | +30 |
| Entrenamiento | 1 por minuto (tope 60 al día) |
| Pesarte | +15 |
| Sesión de medidas | +40 |
| Respira con la luna completa | +10 (tope 2 al día) |

Nada resta XP. Nivel `n` requiere `250 × (n − 1) × n` XP acumulado (nivel 7 = 10,500); cada nivel pide 500 × n más que el anterior, así que la barra del nivel 7 se muestra como "2,440 / 3,500 XP" (XP dentro del nivel). Racha = noches de ayuno al 100% o más; "Hoy no ayuno" ni suma ni rompe; 1 comodín por semana completa, máximo 2.

*Fin de la Parte I.*

---

# Parte II · Cómo llegamos aquí

## II.1 Elección: Órbita (B + A)

**Nombre:** **Órbita** en español, **Orbit** en inglés (se muestra según el idioma del dispositivo). Cada día es una vuelta completa del dial de 24 h y el sol recorre esa órbita. Nota: ya existe en la App Store una app de ayuno llamada "Intermittent Fasting: Orbit" ([Orbit Fast](https://apps.apple.com/app/orbit-fast/id6756070517)), que solo es un temporizador. No importa para una app personal; solo importaría si algún día se publicara.

**Dirección:** el orden que diste fue B, A, C. La mezcla toma:

| De B · Día solar (emoción) | De A · Cronógrafo (precisión) |
|---|---|
| El cielo **es la fase**: noche índigo mientras ayunas, que se entibia hacia el amanecer al acercarse la ventana; día azul con bruma cálida cuando la ventana está abierta. | Dial con marcas finas cada 15 min y etiquetas cada 3 h, cifras tabulares, etiquetas en versalitas. |
| El **sol** recorre la órbita marcando la hora actual. | Superficies **sólidas** para el contenido (arregla las tarjetas turbias de B). |
| Ámbar = ventana = comer (mismo color, mismo significado). | Indicadores **lineales con marcas** para los pilares (no son anillos: respetan la guía de Activity rings). |

**Estructura de "Hoy":** el cielo con el dial arriba y un **panel sólido** que sube como el horizonte, con XP y nivel, los pilares, el déficit y el peso. **Vidrio** solo en controles: barra de tabs, botones del editor sobre el cielo y una **barra de registro rápido** nativa de iOS 26 (`tabViewBottomAccessory`) con "+250 ml · Comida · Peso", siempre a un toque.

Capturas de la ronda 2 (`prototypes/screenshots/round2/`): "Hoy" ayunando, "Hoy" con la ventana abierta y el editor de horario.

![Órbita oscuro](../prototypes/screenshots/round2/sheet-orbit-dark.png)
![Órbita claro](../prototypes/screenshots/round2/sheet-orbit-light.png)

## II.2 Racha y nivel (ronda 3)

Pediste algo más creativo que "texto + número", dentro del mismo diseño. Idea central, coherente con el cielo: **la racha llena tu cielo de estrellas y el nivel es una luna que recorre su órbita.**

Referencias: las medallas de Apple Fitness se muestran planas y monocromas mientras están bloqueadas, y en 3D a color (se pueden girar con el dedo) al desbloquearlas; un logro debe sentirse como "un pequeño evento" con una línea de "qué hiciste" **[Fuente externa]**. Las vistas anuales tipo "año en píxeles" (Streakly, Rituals) muestran constancia de largo plazo sin depender de una sola racha **[Fuente externa]**.

| # | Concepto | Dónde lo usaría |
|---|---|---|
| 1 | **Constelación de la semana**: 7 estrellas (L a D). Dorada = ayuno cumplido, luna = comodín usado, la de hoy se llena con el ayuno en curso, contorno = día por venir. Las 7 completan la constelación. | Hoy (o Ayuno), tira semanal. |
| 2 | **Luna de la semana**: una sola luna que crece con cada ayuno; luna llena = semana perfecta; se reinicia el lunes. | Widget circular de pantalla de bloqueo y complicación del watch (cabe en 28 pt y se entiende sin color). |
| 3 | **Nivel: luna en órbita**: el número del nivel vive en un planeta; una luna avanza por la órbita con el XP (con profundidad: pasa por detrás y por delante del planeta). Vuelta completa = subes de nivel. Encaja literal con el nombre Órbita. | Encabezado de Hoy (ya integrado), pantalla de logros y nivel. |
| 4 | **XP como amanecer**: el sol sube por el arco del horizonte. | Animación de subida de nivel, más que una barra permanente. |
| 5 | **Mapa estelar del año**: cada día es un punto, más brillante cuanto más completo; los días perfectos son estrellas. | Progreso. |

**Además, en el cielo de Hoy:** cada noche de racha enciende una estrella real en el fondo (12 estrellas = racha de 12). Rodean el dial sin taparlo y **solo se ven de noche** (mientras ayunas); con la ventana abierta es de día y desaparecen. El indicador del encabezado dice "12 NOCHES" con un destello dorado.

**Mi recomendación:** usar los 5, cada uno en su lugar (columna derecha). Son la misma metáfora a distintas escalas: día (estrella), semana (constelación o luna), nivel (órbita), año (mapa estelar).

**Números que ruedan:** la animación que te gustó del editor (cada dígito rueda al cambiar, `contentTransition(.numericText())`) se conserva y se extiende a **todos** los números que cambian. La cuenta regresiva de Hoy ya corre en vivo en el prototipo, con horas y minutos grandes y los segundos pequeños. Además, las cifras son **tabulares** (todas del mismo ancho), así que el texto no se mueve de lado al cambiar: son dos cosas distintas que se complementan.

![Racha y nivel, oscuro](../prototypes/screenshots/round3/sheet-streak-level-dark.png)
![Racha y nivel, claro](../prototypes/screenshots/round3/sheet-streak-level-light.png)

**Aprendizajes técnicos del prototipo** (para `DECISIONS.md` en la Fase 4):
- Con Swift 6 y aislamiento por defecto en `MainActor`, las figuras (`Shape`) deben declararse `nonisolated`, porque SwiftUI las dibuja fuera del hilo principal.
- En `Canvas`, `addFilter` es **acumulativo**: aplicar una sombra por estrella en el mismo contexto colgó la app. Cada elemento con filtro va en su propia capa (`drawLayer`).

**Notas para la Parte B:**
- Decidir si la barra de registro rápido aparece en todas las tabs o solo en Hoy.
- La gamificación (XP, logros, celebraciones) necesita su momento de brillo sin romper la sobriedad: propuesta, un **amanecer animado** del cielo al completar el ayuno.
- Probar con Reduce Transparency, Increase Contrast y texto grande.

Base: `docs/AUDIT.md` y las decisiones de `docs/QUESTIONS.md`.

Etiquetas: **[HIG]** guía oficial de Apple leída; **[Docs Apple]** documentación técnica; **[Fuente externa]** artículo o blog; **[Por verificar]** se confirma en la Fase 4.

---


## II.3 Guía de medidas: cuatro opciones (2026-11-09)

Pediste más ideas para la silueta de "cómo medirte". Prototipé cuatro:

| Opción | Idea | A favor | En contra |
|---|---|---|---|
| **A · Contorno de línea** | Ilustración de una sola línea fina, estilo Salud de Apple; la cinta se dibuja y el punto de referencia (ombligo) late. | Elegante, ligera, se lee al instante. | Sola, no muestra en qué parte del proceso vas. |
| **B · Cinta en volumen** | Torso como volumen con sombra; la cinta tiene marcas de centímetros que se deslizan para mostrar que rodea el cuerpo. | Comunica muy bien "alrededor". | Más pesada y menos de la marca. |
| **C · Órbitas del cuerpo** | Todas las medidas como órbitas alrededor del cuerpo: verde = hecha, ámbar = ahora (una luna la recorre), gris = sigue. Lista lateral con valores. | Es la marca Órbita aplicada al cuerpo; muestra todo el proceso de un vistazo. | Las elipses chicas (cuello) son pequeñas para explicar el punto exacto. |
| **D · La cinta como control** | En lugar de teclear, deslizas una cinta métrica real; vibra cada medio centímetro. VoiceOver la ajusta con gestos. | Táctil y divertida; reduce errores de tecleo. | Necesita alternativa de teclado para valores lejanos. |

**Decisión (aprobada 2026-11-09): combinar C + A + D.** C como mapa del proceso al iniciar ("hoy mides 4 cosas"), A como acercamiento en cada paso para el punto exacto, y D para capturar el valor (con teclado como alternativa).

![Opciones de medidas, claro](../prototypes/screenshots/partB/sheet-6-medidas-light.png)

**Corrección de capturas:** la pantalla "Momento difícil" salía en negro porque la primera captura después de cambiar a modo oscuro se tomaba antes de que la app terminara de dibujar. Ahora el script hace una apertura de calentamiento. Además, "Momento difícil" pasó a pantalla completa (sin tabs), como dice I.7.

## II.4 Respiración: cuatro visualizaciones celestes (2026-11-09)

Pediste reemplazar el círculo simple por algo que siga los conceptos de la app. Todas usan el mismo ciclo 4-4-6, la misma háptica (toque suave al cambiar de fase) y encienden una estrella por cada respiración completa ("lunas completas").

| Estilo | Cómo respira | A favor | En contra |
|---|---|---|---|
| **1 · Luna en órbita** | Una respiración = una vuelta. Al inhalar la luna viene de detrás del planeta hacia el frente (crece y brilla); al sostener se queda al frente; al exhalar se va por detrás. | Es exactamente la metáfora del nivel; muy de la marca. | "Llenar los pulmones" se lee menos directo que algo que crece. |
| **2 · Fases de la luna** | La luna se llena al inhalar (nueva a llena), sigue llena al sostener y mengua al exhalar. | La señal más clara de "lleno / vacío", se entiende con la vista periférica; conecta con la luna de la semana; funciona igual de bien en el watch. | Menos movimiento, más contemplativa. |
| **3 · Amanecer** | El sol sube sobre el horizonte al inhalar y se pone al exhalar; todo el cielo se aclara y oscurece contigo. | La más inmersiva: la pantalla entera respira. | Puede distraer; en modo claro el contraste del cielo cambia mucho. |
| **4 · Órbitas que se expanden** | Una estrella al centro; las órbitas se abren al inhalar (como los pulmones) y se cierran al exhalar, mientras los planetas giran sin parar. | Combina expansión y movimiento; hipnótica. | La más compleja visualmente; los planetas siempre en movimiento compiten con el ritmo. |

**Decisión (2026-11-09): 2 · Fases de la luna**, con un ajuste tuyo: la luna **mengua por el lado contrario** al que se llenó, como la luna real (se ilumina por la derecha al crecer y se apaga por la derecha al menguar, quedando iluminado el lado izquierdo). También pediste quitar todas las referencias a "la ola" (surfear, sube y baja) y usar lenguaje de fases lunares para no mezclar metáforas: la pantalla ahora se llama "Respira con la luna", el contador dice "lunas completas" y el logro "Fases completas". Mi recomendación original era la misma, porque para guiar la respiración lo más importante es una señal clarísima de "lleno / vacío", y la luna que se llena lo es, sin dejar de ser de la marca (la luna es la protagonista en el nivel, la semana y ahora la respiración). La luna en órbita es la segunda opción si prefieres más movimiento.

![Respiración, cuatro estilos](../prototypes/screenshots/breath/sheet-breath-dark.png)
![Respiración, una respiración completa por estilo](../prototypes/screenshots/breath/filmstrip-breath.png)

*Tira de cuadros: cada fila es un estilo; columnas = inicio de inhalar, mitad de inhalar, sostén, mitad de exhalar, final de exhalar.*

Versión elegida, un ciclo completo (arriba inhala y sostén; abajo exhala, menguando por el lado contrario):

![Fases de la luna, ciclo completo](../prototypes/screenshots/breath/filmstrip-moonphase.png)

---

# Parte III · Investigación (Parte A)

Etiquetas: **[HIG]** guía oficial de Apple leída; **[Docs Apple]** documentación técnica; **[Fuente externa]** artículo o blog; **[Por verificar]** se confirma en la Fase 4.

## III.1 Lo que la investigación cambia (resumen)

1. **No podemos dibujar "anillos" tipo Apple para el día.** La guía de Activity rings dice: "Don't replicate or modify Activity rings for other purposes" y "Never show Move, Exercise, and Stand progress in another ring-like element" **[HIG]**. Nuestro pilar de Movimiento usa los minutos de ejercicio de Apple, así que **no puede ser un anillo**. La decisión P3 se mantiene (pilares del día que se llenan + XP de largo plazo), pero la **forma** cambia: los prototipos usan subcarátulas, barras o mosaicos, nunca anillos concéntricos. Si algún día queremos mostrar los anillos reales de Apple, existe `HKActivityRingView` **[HIG]**, que se muestra tal cual, sobre fondo negro y sin modificar.
2. **Liquid Glass solo en la capa de navegación y controles.** "Don't use Liquid Glass in the content layer" y "Use Liquid Glass effects sparingly" **[HIG]**. Las tarjetas de contenido usan materiales estándar o superficies sólidas; el vidrio va en la barra de tabs, en las barras de herramientas, en los botones flotantes y en los controles mientras los usas. El vidrio transparente ("clear") solo va sobre fondos visualmente ricos. Esto es justo lo que evita que se vea "mainstream": la mayoría de las apps abusan del vidrio en el contenido. Además, Liquid Glass recibió muchas críticas de legibilidad en iOS 26 **[Fuente externa]**: es otra razón para usarlo con medida.
3. **Tu idea de la Live Activity coincide con la guía.** "Live Activities work best for tracking short to medium duration activities that don't exceed eight hours", hay que terminarla en cuanto acaba el evento, y "In most cases, 15 to 30 minutes is adequate" para que desaparezca **[HIG]**. Aparecer 30 minutos antes de cada cambio y quitarse poco después es el uso ideal.
4. **El widget no muestra tiempo real; la Live Activity sí.** El widget usa fechas que el sistema actualiza solo (cuenta regresiva con `Text(timerInterval:)`) **[HIG]**.
5. **Fitness+ se puede distinguir.** Un entrenamiento hecho en Fitness+ trae la llave de metadatos `HKMetadataKeyAppleFitnessPlusCatalogIdentifier` **[Docs Apple]**. Falta confirmar con tus datos reales qué más trae (duración, calorías, tipo) **[Por verificar]**.
6. **Haptics con significado fijo.** La guía pide usar los patrones del sistema según su significado documentado y no abusar **[HIG]**. Ver la sección 6.

---

## III.2 Investigación

### III.2.1 Guías de Apple (HIG)

| Tema | Reglas que aplicamos |
|---|---|
| **Materiales** | Vidrio = capa funcional (tabs, barras, botones flotantes). Contenido = materiales estándar (ultra thin, thin, regular, thick). Variante "regular" por defecto; "clear" solo sobre fotos o fondos ricos, con capa oscura de 35% si el fondo es brillante. No apilar vidrio sobre vidrio. Color en el vidrio "sparingly": solo estado o acción principal. |
| **Movimiento** | "Add motion purposefully". Breve y preciso; que se pueda cancelar; no animar acciones muy frecuentes; nunca usar el movimiento como único canal de información. Con Reduce Motion: menos rebote, fundidos en lugar de desplazamientos, nada de entrar o salir con desenfoque. |
| **Háptica** | Patrones del sistema según su significado; consistentes; cortos; opcionales. iOS: Success/Warning/Error (resultado), Impact (choque físico), Selection (un valor cambia). watchOS: Up/Down (cruzar un umbral), Start/Stop (actividad), Click (incrementos), Success/Failure/Retry. |
| **Live Activities** | Presentaciones: compacta, mínima, expandida, pantalla de bloqueo (y StandBy, Smart Stack del watch). Texto grande, peso medium o mayor. Mostrar el tiempo restante, no un logo. Animaciones de máximo 2 s; transición numérica para cifras. Una sola acción interactiva como máximo. Nada de datos sensibles en pantalla de bloqueo. |
| **Color** | Mismo color = mismo significado. Variantes claro, oscuro y alto contraste para cada color propio. No depender solo del color (usar texto o forma). Rojo y verde son una pareja problemática para daltonismo. |
| **Tipografía** | Evitar pesos ligeros (Ultralight, Thin, Light). Mínimo 11 pt en iOS, 12 pt en watchOS. SF Pro Rounded para elementos redondeados; las complicaciones del watch usan SF Compact Rounded. Dynamic Type en todo. |
| **Gráficas** | Un mensaje por gráfica, con título en lenguaje claro ("Últimos 7 días: 5 de 7 ayunos completos"). Rango fijo cuando los extremos significan algo (0 a 24 h). No esconder lo importante detrás de un toque. Accesibles con VoiceOver. |
| **Gauges** | Circular o lineal; estilo "capacidad" se llena hasta el valor. Etiquetas del valor y ambos extremos. El estilo "accessory" sirve para widgets de pantalla de bloqueo y complicaciones. |
| **Widgets** | Familias: small, medium, large; accesorios circular, rectangular e inline (y corner en el watch). Modos de render: full color, accented/tinted (el usuario tiñe), vibrant (pantalla de bloqueo, escala de grises). Márgenes de 16 pt. Texto de 11 pt o más. |
| **Complicaciones** | Gauge cerrado (porcentaje de un total) para el ayuno. Líneas de 2 pt o más. Modo teñido: no depender del color. Ojo con la privacidad en pantalla siempre encendida. |
| **Accesibilidad** | Texto ampliable al menos 200% (140% en watch). Contraste AA (4.5:1 texto normal). Controles de 44 pt (mínimo 28). Alternativas a los gestos (el dial necesita una forma sin arrastrar). Evitar elementos con tiempo límite; preferir cerrar con una acción explícita (importa para las celebraciones). |
| **Onboarding** | "Fast, fun, and optional"; enseñar haciendo; pedir permisos en contexto; posponer lo no esencial con buenos valores por defecto. |

Fuentes: [Materials](https://developer.apple.com/design/human-interface-guidelines/materials), [Motion](https://developer.apple.com/design/human-interface-guidelines/motion), [Playing haptics](https://developer.apple.com/design/human-interface-guidelines/playing-haptics), [Live Activities](https://developer.apple.com/design/human-interface-guidelines/live-activities), [Color](https://developer.apple.com/design/human-interface-guidelines/color), [Typography](https://developer.apple.com/design/human-interface-guidelines/typography), [Charts](https://developer.apple.com/design/human-interface-guidelines/charts), [Gauges](https://developer.apple.com/design/human-interface-guidelines/gauges), [Widgets](https://developer.apple.com/design/human-interface-guidelines/widgets), [Complications](https://developer.apple.com/design/human-interface-guidelines/complications), [Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility), [Onboarding](https://developer.apple.com/design/human-interface-guidelines/onboarding), [Activity rings](https://developer.apple.com/design/human-interface-guidelines/activity-rings).

### III.2.2 Apps de referencia

| App | Qué tomamos | Qué evitamos |
|---|---|---|
| **Zero / Simple / Fastic** (ayuno) | El temporizador como protagonista; un anillo de progreso claro. | Funciones básicas tras muro de pago, interfaces recargadas, coaching genérico **[Fuente externa]**. |
| **Gentler Streak** (Apple Design Award 2024, Social Impact) | Equilibrio entre elementos familiares de iOS y un lenguaje visual propio; adoptó Liquid Glass con éxito **[Fuente externa]**. | Su tono "suave" no es el nuestro. |
| **Moonlitt** (Apple Design Award 2026, Interaction) | Premiada por su onboarding y su implementación de Liquid Glass **[Fuente externa]**: prueba de que se puede usar el vidrio con personalidad. | Es contemplativa; nosotros somos de acción. |
| **Tide Guide** (Apple Design Award 2026, Visuals and Graphics) | Visualización de datos de tiempo como protagonista. | **[Por verificar]** su interfaz a detalle. |
| **MacroFactor** (registro de comida) | Mide la velocidad de registro en **número de acciones** (su índice FLSI); métodos: foto/etiqueta, búsqueda, rápido, "describir con IA", recetas **[Fuente externa]**. Adoptamos su métrica: contar toques por flujo. | Datos publicados por la propia empresa. |
| **Bevel / Athlytic** (salud) | Pantalla principal con el estado del día de un vistazo; diseño claro en iPhone y watch **[Fuente externa]**. | Puntajes opacos que no dicen qué hacer. |
| **Apple Fitness / Actividad** | El cierre de meta como celebración; la claridad de "cuánto falta". | Copiar sus anillos (prohibido, sección 1). |

### III.2.3 Gamificación

- **Duolingo**: la retención es más frágil en los **primeros 7 días**; pasar de 1 a 2 días de racha es el salto más grande; los **comodines** ("streak freeze") funcionan porque la racha "se dobla, no se rompe" **[Fuente externa: entrevista a su PM de retención en Lenny's Newsletter]**. Aplicación: celebrar fuerte los días 1 a 7; comodín ganado cada semana completa.
- **Anillos de Apple**: diseñados para provocar acción, no para decorar **[Fuente externa]**.
- **Reglas propias ya decididas** (Fase 2): nunca castigar el registro; crédito parcial al romper el ayuno; días de descanso no rompen racha; la comida pesa poco en los puntos.

### III.2.4 Temas nuevos de la Fase 2

**Registro de comida rápido (P13.3).** Objetivo medible: **3 toques o menos** para lo más frecuente.
- **Repetir**: tus comidas frecuentes y "lo mismo que ayer" arriba de todo (1 a 2 toques).
- **Describir** con texto o voz ("2 tacos de pastor y una coca") → Claude estima (el modo solo-texto ya funcionaba en la app vieja).
- **Foto** → Claude estima, con corrección rápida.
- Accesos sin abrir la app: widget, Live Activity de "ventana abierta" y control del Centro de Control **[Docs Apple: `ControlWidget`, iOS 18; ver D-078]**.

**Reemplazo del módulo de antojo (P8.6).** Propuesta: **"Momento difícil"**, una herramienta práctica, sin frases:
- Muestra cuánto falta y cuánto llevas ("85%, faltan 2 h 19 min").
- **Respirar con la luna** (antes "surfear la ola"; renombrado en II.4): temporizador de 10 minutos con respiración guiada y háptica. Se basa en "urge surfing", técnica de Alan Marlatt para antojos y adicciones **[Fuente externa]**; la evidencia en comida es modesta, así que lo presento como herramienta, no como promesa.
- **Un toque para tomar agua** (registra 250 ml): útil y conectado al pilar de agua.
- **Romper el ayuno** sin drama: registra la hora real y da el crédito parcial.
- Gamificación opcional: un logro por momentos difíciles superados ("Fases completas").

**Cómo medirte (P9.1).** Cada medida tiene una tarjeta animada (silueta + cinta + punto de referencia) con 3 pasos cortos. Referencias de la fórmula de la Marina de EE. UU.: **cuello** justo debajo de la laringe, cabeza recta; **cintura** al nivel del ombligo, tras exhalar normal; **cadera** en la parte más ancha de los glúteos; repetir dos veces y promediar **[Fuente externa]**. **Pecho**: a la altura de los pezones, brazos relajados **[Por verificar]**. Lo más importante es medir **siempre en el mismo punto**; la app lo recuerda con la animación. **[Por verificar]** el protocolo de la OMS para la cintura (punto medio entre la última costilla y la cresta ilíaca) y elegir uno solo.

**Peso de tendencia (P9.3).** Promedio con más peso a los datos recientes, como el que describe MacroFactor **[Fuente externa]**; un promedio móvil exponencial es la forma estándar **[Por verificar en la Fase 4: factor de suavizado]**.

---

## III.3 Nombre

No revisé marcas registradas ni la App Store a fondo; para una app personal importa poco, pero lo reviso con el elegido.

| Nombre | Idea | Funciona en ES y EN | Va con |
|---|---|---|---|
| **Kairos** ⭐ | En griego, "el momento justo". Tu app es eso: un horario fijo y respetarlo. Corto, distintivo, sin ser literal. | Sí | A o C |
| **Meridiano / Meridian** ⭐ | La línea del mediodía; el dial de 24 h es un meridiano. Suena a instrumento de precisión. | Sí (se traduce) | A |
| **Órbita / Orbit** ⭐ | Cada día es una vuelta completa del dial; el sol recorre la órbita. | Sí (se traduce) | B |
| **Brasa** | El fuego de la racha y "quemar". Cálido y con energía. | No (en inglés sería Ember) | C |
| **Umbral** | Cruzar el umbral de las 16 h. | Solo ES | A |
| **Fase / Phase** | Ayuno y ventana son fases. Claro, pero genérico. | Sí | Cualquiera |
| **Tempo** | Ritmo, cadencia diaria. Ya hay apps de fitness con ese nombre. | Sí | C |

**Mi recomendación: Kairos.** Es el único que habla de la **filosofía** (el momento justo, el horario fijo) y no solo del objeto (reloj, fuego). Es fácil de decir en español e inglés y da para un ícono simple (una K en un aro de 24 h, o una marca en el punto exacto del dial).

---

## III.4 Tres direcciones visuales

Las tres se construyeron como prototipos SwiftUI reales (iOS 27.2) con los mismos datos: sábado 8 de noviembre, 9:41, ayuno 16:8 de 20:00 a 12:00, 85% completado, racha 12, nivel 7. Las tres usan el **mismo dial de 24 h** con la interacción del dial viejo (arrastrar extremos cambia la duración, arrastrar el arco mueve el horario, snap a 5 min, háptica de selección, VoiceOver ajustable), escrito desde cero con la geometría separada de la vista.

Capturas en `prototypes/screenshots/round1/` (claro y oscuro de "Hoy" y del editor de horario):

### Dirección A · Cronógrafo
![A](../prototypes/screenshots/round1/sheet-a.png)

- **Idea:** un instrumento de precisión, como un reloj mecánico fino. Serio, exacto, premium.
- **Color:** lienzo grafito (oscuro) o papel cálido (claro); **un solo acento** naranja "ignición" para el ayuno. Todo lo demás es tinta y gris.
- **Tipografía:** SF Pro con cifras tabulares (no bailan al cambiar), etiquetas en versalitas espaciadas.
- **Pilares:** subcarátulas de cronógrafo con aguja. ⚠️ La de Movimiento es "ring-like" y choca con la guía de Activity rings: en la Parte B la cambiaría por un indicador lineal.
- **Movimiento y háptica:** mecánicos y secos: resortes cortos, "clicks" al pasar cada hora en el dial.
- **Vidrio:** solo barra de tabs y botón principal.
- **Riesgo:** puede sentirse frío o "de herramienta"; la gamificación (XP, logros) tiene que encontrar su lugar sin romper la sobriedad.

### Dirección B · Día solar
![B](../prototypes/screenshots/round1/sheet-b.png)

- **Idea:** el fondo **es** tu día: cielo de madrugada (índigo) mientras ayunas, que se calienta hacia el amanecer conforme te acercas a la ventana. El ayuno es "la noche" en el aro y el sol marca la hora actual.
- **Color:** índigo y violeta para el ayuno, ámbar para la ventana; cada pilar con su color.
- **Tipografía:** SF Pro Rounded, cálida.
- **Pilares:** barras horizontales sobre una tarjeta de material.
- **Movimiento:** el cielo cambia lento y continuo (MeshGradient); el resto, suave.
- **Vidrio:** tabs, chip de racha y botones, sobre un fondo rico (el caso ideal del vidrio según la guía).
- **Riesgo:** es la más "bonita" pero también la más cercana a la idea de Marea (un fondo ambiental). La diferencia: aquí el fondo **significa algo** (la fase y la hora), no es decoración. Las tarjetas sobre el degradado se ven algo turbias; habría que afinarlas.

### Dirección C · Arcade
![C](../prototypes/screenshots/round1/sheet-c.png)

- **Idea:** juguetona y con energía, como Duolingo pero con acabado Apple. La gamificación es protagonista.
- **Color:** violeta para el ayuno, un color vivo por pilar (azul agua, naranja movimiento, coral comida, verde déficit), crema (claro) o ciruela (oscuro) de fondo.
- **Tipografía:** SF Pro Rounded Black, cifras grandes y gordas.
- **Pilares:** mosaicos que se **llenan como líquido** desde abajo.
- **Botones "con cuerpo":** borde inferior más oscuro que se hunde al tocar (háptica Impact suave).
- **XP y racha** siempre arriba; mensajes con personalidad ("¡85%! ya casi").
- **Movimiento:** rebotes, confeti al completar, números que ruedan.
- **Vidrio:** solo barra de tabs; el resto son superficies sólidas.
- **Riesgo:** puede saturar si no se controla; con modo oscuro pierde algo de alegría.

### Mi recomendación

**C como base, con la disciplina de A.** Tu tono es "coach amigable + juguetón" y la gamificación es central: C es la única donde los puntos y la racha se sienten en casa. Pero tomaría de A el rigor: cifras tabulares, el dial con marcas finas, pocos colores por pantalla y animaciones cortas. De B rescataría una sola idea: que el color del fondo cambie sutilmente entre ayuno y ventana.

Puedes probarlas tú mismo en el simulador (sección 8).

---

## III.5 Pantallas y estados (borrador de la Parte A; la versión final está en I.8)

Tabs propuestas: **Hoy · Ayuno · Comida · Progreso**. Ajustes desde Hoy. El agua se registra desde Hoy, el widget, el watch y el Centro de Control, sin tab propia (es un toque, no una pantalla).

| Pantalla | Estados a diseñar (con datos reales, vacíos y de error) |
|---|---|
| **Onboarding** | Bienvenida → metas (peso objetivo, rango kcal, agua, ejercicio) → **horario con el dial (obligatorio)** → permisos en contexto (Salud, notificaciones). Saltar todo menos el horario. |
| **Hoy** | Ayunando (normal / última hora / ya cumplido y sigues). Ventana abierta (cuánto falta para cerrar). Día de descanso. Primer día sin datos. Sin permiso de Salud (los pilares de agua y comida siguen con datos locales; Movimiento muestra "Conecta Salud"). Sin datos del watch hoy. |
| **Ayuno · en curso** | Línea de tiempo de hitos ("qué hace tu cuerpo"), ajustes del día (Empecé más tarde, Terminé antes, Hoy no ayuno), "Momento difícil". |
| **Ayuno · horarios** | Editor con el dial; varios horarios con días; conflicto de días (aviso); plan extendido (backlog). |
| **Ayuno · historial** | Lista por semana, detalle con nota, gráfica de 7/30 días. Vacío. |
| **Comida · registrar** | Repetir frecuentes, describir (texto/voz), foto. Analizando. Resultado editable. Errores: sin API key, sin red, la IA se negó, foto ilegible. |
| **Comida · día y semana** | Total vs rango, **déficit del día y de la semana**, lista de comidas. Vacío. Datos incompletos ("faltan comidas por registrar"). |
| **Agua** | Hoja rápida con tipos de bebida y presets, deshacer, historial. |
| **Progreso · peso** | Registro rápido, tendencia vs diario, ritmo, proyección a la meta. Vacío (1 dato), pocos datos (menos de 7). |
| **Progreso · medidas** | Asistente con animación por medida, foto de progreso opcional, comparación entre fechas. Recordatorio vencido. |
| **Progreso · ejercicio** | Minutos del día y semana, entrenamientos (insignia Fitness+). Sin watch o sin permiso. |
| **Progreso · logros y nivel** | Nivel, XP, racha y comodines, logros desbloqueados y por desbloquear. |
| **Celebraciones** | Ayuno completado, subida de nivel, logro, racha salvada con comodín. Siempre se cierran con un toque (accesibilidad). |
| **Ajustes** | Metas, horarios, recordatorios, Live Activity (minutos antes), Face ID, unidades, Salud, API key, respaldo, háptica on/off. |
| **Bloqueo Face ID** | Pantalla de desbloqueo, fallo, sin Face ID configurado. |

---

## III.6 Sistema de háptica (borrador; la versión final está en I.5)

| Momento | iOS | watchOS |
|---|---|---|
| Arrastrar el dial (cada 5 min) | Selection | Click (por hora, no por cada 5 min) |
| Cruzar la meta del ayuno | Success | Up |
| Empieza el ayuno / abre la ventana | (notificación del sistema) | Start / Stop |
| Registrar agua o comida | Impact suave | Click |
| Subir de nivel / logro | Success + animación | Success |
| Error (sin red, sin key) | Error | Failure |
| Reintentar sincronización | | Retry |

Todo se puede apagar en Ajustes.

---

## III.7 Restricciones nativas

- **Live Activity:** programada con `start:` (iOS 26+) **[Docs Apple, Por verificar en device]**; máximo 8 h activa y hasta 4 h en pantalla de bloqueo; en la isla dinámica el fondo es negro y no se personaliza; la compacta debe caber en un círculo de 28 pt en ancho limitado; terminarla 15 a 30 min después del cambio.
- **Widgets:** sin tiempo real (cuenta regresiva con fechas del sistema); deben verse bien en modo teñido y en "vibrant" (escala de grises) de la pantalla de bloqueo.
- **Watch:** tu Ultra 1 con **watchOS 26.6** → solo APIs de watchOS 26. Complicaciones con SF Compact Rounded, gauges cerrados, líneas de 2 pt o más.
- **Activity rings:** no imitarlos (sección 1).
- **Accesibilidad:** Dynamic Type hasta tamaños AX; Reduce Motion (sin rebotes, fundidos); Reduce Transparency (el vidrio se vuelve sólido: probarlo); alto contraste con variantes propias; VoiceOver en el dial (ajustable con gestos de subir y bajar).
- **Idiomas:** español e inglés con String Catalog; los textos en inglés suelen ser más cortos y en español más largos: diseñar con el español.

---

## III.8 Prototipos

- Proyecto: `prototypes/DesignLab/DesignLab.xcodeproj` (SwiftUI, iOS 27.2, Swift 6). Archivos: `DayDial.swift` (dial + geometría), `Theme.swift` (paletas), `DirectionOrbit.swift` (Hoy y piezas de Órbita), `OrbitKit.swift` (página, encabezados, botones), `OrbitScreensFast.swift`, `OrbitScreensProgress.swift`, `OrbitScreensMoments.swift`, `StreakLevel.swift` (racha y nivel), `ScheduleScreen.swift`, y las direcciones originales `DirectionA_Chrono.swift`, `DirectionB_Solar.swift`, `DirectionC_Arcade.swift`.
- En la tab **Lab ▸ Pantallas de Órbita** está el catálogo de las 17 pantallas; las tabs Ayuno, Comida y Progreso ya muestran sus pantallas reales del prototipo.
- **Para probarlo tú:** ábrelo en Xcode, elige un simulador de iPhone (o tu iPhone 17) y corre. Arranca en Órbita; en la tab **Lab** cambias de dirección. En la tab **Ayuno** puedes **arrastrar el dial** para sentir la interacción y la háptica (la háptica solo se siente en el teléfono).
- Capturas: `prototypes/screenshots/round1/` (generadas con `xcrun simctl io booted screenshot`).
- Son prototipos visuales: datos de ejemplo, sin persistencia, solo las pantallas Hoy y Horario.

---

## Fuentes externas

- Críticas de legibilidad de Liquid Glass: [MacRumors](https://www.macrumors.com/2025/09/17/ios-26-liquid-glass-critiques/), [9to5Mac](https://9to5mac.com/2025/09/15/ios-26-officially-launches-today-but-some-developers-arent-sure-it-should/)
- Apple Design Awards 2026: [Apple Newsroom](https://www.apple.com/newsroom/2026/06/apple-reveals-winners-of-the-2026-apple-design-awards/), [ADA Q&A Moonlitt](https://developer.apple.com/news/?id=v1nphz91)
- Gentler Streak: [Sketch blog](https://sketch.com/blog/gentler-streak), [9to5Mac](https://9to5mac.com/2025/03/18/gentler-streak-update-health/)
- Duolingo streaks: [Lenny's Newsletter](https://lennysnewsletter.com/p/behind-the-product-duolingo-streaks)
- Apps de ayuno: [Fortune](https://fortune.com/article/best-intermittent-fasting-apps), [Unstar ranking 2026](https://unstar.app/blog/zero-simple-fastic-life-fasting-bodyfast-intermittent-fasting-apps-ranked-2026)
- MacroFactor: [Fastest food logger](https://macrofactorapp.com/fastest-food-logger/), [FLSI 2025](https://macrofactorapp.com/fastest-food-logger-2025/), [Algoritmos](https://macrofactor.com/macrofactors-algorithms-and-core-philosophy/)
- Fitness+ en HealthKit: [HKMetadataKeyAppleFitnessPlusCatalogIdentifier](https://developer.apple.com/documentation/healthkit/hkmetadatakeyapplefitnesspluscatalogidentifier), [foro de Apple](https://developer.apple.com/forums/thread/775322)
- Activity rings, historia: [Engadget](https://www.engadget.com/2015-03-10-apple-watch-activity-design.html)
- Medidas con cinta (método de la Marina): [Livestrong](https://livestrong.com/waist-circumference), [Measurement Toolkit](https://www.measurement-toolkit.org/anthropometry/objective-methods/simple-measures-circumference)
- Urge surfing: [ChooseHelp](https://choosehelp.com/topics/recovery/cravings-mindfulness-urge-surfing), [NZ Herald (estudio de Drexel)](https://nzherald.co.nz/lifestyle/biscuits-chips-pizza-heres-how-to-own-your-cravings/LV3QEKNCHO7FFCNGAG7M3XYTIM)
