#!/usr/bin/env bash
# Prueba todo Órbita con una sola orden (PLAN §13, D-043, D-054).
#
#   scripts/test.sh             fronteras, rayas largas, formatos, swift test y los 4 targets
#   scripts/test.sh --paquete   todo menos compilar los targets (lo que corre CI)
#
# Se detiene en el primer paso que falle y sale con código distinto de 0.
# Funciona con el bash 3.2 que trae macOS.

set -euo pipefail
cd "$(dirname "$0")/.."

SOLO_PAQUETE=0
case "${1:-}" in
  "") ;;
  --paquete) SOLO_PAQUETE=1 ;;
  -h|--help) sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
  *) echo "Opción desconocida: $1 (usa --help)" >&2; exit 2 ;;
esac

DERIVED_DATA="build/DerivedData"
PASO_ACTUAL=""

paso() {
  PASO_ACTUAL="$1"
  printf '\n\033[1m▸ %s\033[0m\n' "$1"
}
ok() { printf '  \033[32m✓\033[0m %s\n' "$1"; }
falla() { printf '  \033[31m✗\033[0m %s\n' "$1" >&2; exit 1; }
trap 'printf "\n\033[31mFalló: %s\033[0m\n" "$PASO_ACTUAL" >&2' ERR

# 1. OrbitaCore solo puede importar Foundation (D-020). El compilador no lo
#    impide con frameworks del sistema, así que se revisa aquí. Reconoce
#    `import X`, `public import X`, `@testable import X` e `import struct X.Y`.
paso "Fronteras: OrbitaCore solo importa Foundation"
PERMITIDOS="Foundation"
# Función aparte: bash 3.2 no acepta un `case` dentro de `$( )`.
imports_prohibidos() {
  grep -rnE '^[[:space:]]*(@[A-Za-z_]+[[:space:]]+)*((public|package|internal|fileprivate|private)[[:space:]]+)?import[[:space:]]+' \
    --include='*.swift' OrbitaKit/Sources/OrbitaCore \
  | sed -E 's/^([^:]+:[0-9]+):.*import[[:space:]]+((typealias|struct|class|enum|protocol|let|var|func)[[:space:]]+)?([A-Za-z_][A-Za-z0-9_]*).*/\1 \4/' \
  | while read -r donde modulo; do
      case " $PERMITIDOS " in
        *" $modulo "*) ;;
        *) echo "$donde importa $modulo" ;;
      esac
    done
}
prohibidos=$(imports_prohibidos || true)
if [ -n "$prohibidos" ]; then
  echo "$prohibidos" | sed 's/^/    /' >&2
  falla "OrbitaCore importa algo distinto de $PERMITIDOS"
fi
ok "sin imports prohibidos"

# 2. Sin rayas largas (U+2014) en textos y código (regla de CLAUDE.md).
#    Se escribe en octal porque bash 3.2 no entiende —.
paso "Sin rayas largas"
RAYA=$(printf '\342\200\224')
if rayas=$(grep -rn "$RAYA" --include='*.md' --include='*.swift' --include='*.xcstrings' \
    --exclude-dir=prototypes --exclude-dir=.git --exclude-dir=.build --exclude-dir=build .); then
  echo "$rayas" | sed 's/^/    /' >&2
  falla "hay rayas largas; usa coma, dos puntos o paréntesis"
fi
ok "ninguna"

# 3. Sin formatos de texto propios que corran solos (D-080): iOS dibuja los
#    widgets y la Live Activity en otro proceso, no puede con ellos y deja el
#    contenido tapado. Compila y los demás tests pasan, así que se revisa aquí.
paso "Sin DiscreteFormatStyle propio"
if formatos=$(grep -rnE '^[^/]*:[^/]*DiscreteFormatStyle' --include='*.swift' \
    OrbitaKit/Sources Orbita OrbitaWidgets OrbitaWatch OrbitaWatchWidgets); then
  echo "$formatos" | sed 's/^/    /' >&2
  falla "usa un formato del sistema (D-080)"
fi
ok "ninguno"

# 4. Pruebas del paquete, en la Mac y sin simulador.
paso "swift test (OrbitaKit)"
(cd OrbitaKit && swift test)
ok "pruebas del paquete"

if [ "$SOLO_PAQUETE" -eq 1 ]; then
  printf '\n\033[32mTodo bien (solo paquete).\033[0m\n'
  exit 0
fi

# 5. Los 4 targets. El esquema Orbita compila app y widgets y arrastra el
#    watch con sus complicaciones; OrbitaWatch confirma el watch por separado.
#    Destinos genéricos para no depender del nombre de un simulador.
compilar() {
  paso "Compilar esquema $1 ($2)"
  xcodebuild -project Orbita.xcodeproj -scheme "$1" \
    -destination "generic/platform=$2" \
    -derivedDataPath "$DERIVED_DATA" -quiet build
  ok "$1 compila"
}
compilar Orbita "iOS Simulator"
compilar OrbitaWatch "watchOS Simulator"

printf '\n\033[32mTodo bien.\033[0m\n'
