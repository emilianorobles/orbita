# Export de Claude Design

`orbita-pantallas.html`: lienzo completo de Órbita (21 tableros en 8 secciones, claro y oscuro), exportado el 2026-11-10. Funciona sin conexión; cada tablero va en su propio marco. Es la **referencia visual** para construir las pantallas. Si contradice a `docs/DESIGN_BRIEF.md` o a `docs/DECISIONS.md`, mandan esos dos documentos.

Secciones: Hoy · Ayuno (horarios e historial) · Resultado de la IA · Agua · Progreso (peso, medidas, ejercicio y racha) · Sistema (ajustes y Face ID) · Fuera de la app (Live Activity y watch) · Celebraciones.

## Revisado

- Profundidad y luz (D-051): arco grueso con brillo, sol con halo, estrellas doradas, controles de vidrio y tarjetas planas.
- Fuente del sistema (SF), sin Inter.
- Comodines: 2 como máximo, con la línea que explica cómo se ganan.
- Nivel 7: barra "2,440 / 3,500 XP". La celebración del nivel 8 dice "Siguiente nivel: 4,000 XP".
- Live Activity: la racha ("13 noches") aparece junto a la cuenta regresiva.

## Desviaciones conocidas (se corrigen al construir, no en el export)

1. **Ayuno · Historial vacío** muestra el botón "Empezar un ayuno ahora". Ese botón no va en la app, porque solo se ayuna por horario fijo con arranque automático (D-004 y D-005). En ese estado vacío solo queda "Ver mi horario".
2. **Valores sin datos** ("h promedio" en Ayuno y "min" en Ejercicio, con una raya larga en lugar del número) no cumplen la regla del proyecto, que prohíbe la raya larga. En la app ese estado se muestra con texto ("Sin datos aún") o con "0 h" / "0 min".
3. **Hoy · horas extra** dibuja las horas extra como un arco punteado. En la app son una estela dorada que sigue al arco y pasa de lila a dorado (D-068).
4. **Live Activity** cuenta con segundos ("28:41" sin horas; "7:57:52" con horas, todo del mismo tamaño porque un formato propio no funciona dentro de una Live Activity, D-076) y, a la hora del cambio, muestra el estado nuevo con el botón "Listo" (D-076), que la maqueta no dibuja. La barra no lleva las marcas de cada 10 % ni "12 → 13" en la racha; la racha aparece cuando exista (#29).
