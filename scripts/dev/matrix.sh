#!/bin/zsh
# Banco de pruebas de la interfaz: fotografía cada página de Ajustes y Novedades en
# todas las combinaciones de idioma, aspecto (claro y oscuro) y tamaño
# de ventana, sin tocar los ajustes del Mac. La idea es la de mobile-agent-testers: un
# lote de capturas por configuración que luego revisa alguien (o un agente) buscando
# texto cortado, cosas que no se leen o que se salen de la ventana.
#
# Uso: zsh scripts/dev/matrix.sh [carpeta de salida]   (por defecto .build/ui-matrix)
#
# Corre una copia de la app con otro identificador: así no comparte ajustes con la
# OmniMac de verdad ni le entrega el control al detectar que ya hay una abierta.
set -e
cd "$(dirname "$0")/../.."
OUT=${1:-.build/ui-matrix}
APP=.build/ui-matrix-app/OmniMacMatrix.app

swift build -c release 2>&1 | grep -E "error|Build complete" || true
rm -rf "$APP"; mkdir -p "$(dirname "$APP")"
cp -R dist/OmniMac.app "$APP"
cp .build/release/OmniMac "$APP/Contents/MacOS/OmniMac"
install_name_tool -add_rpath "@executable_path/../Frameworks" "$APP/Contents/MacOS/OmniMac" 2>/dev/null || true
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier com.seergiii.omnimac.uimatrix" "$APP/Contents/Info.plist"
codesign --force --deep --sign - "$APP" 2>/dev/null

# Tamaños de la ventana de Ajustes: el de siempre, el mínimo que admite (pensado para
# pantallas de 1024×640 o 1280×720) y uno grande.
SIZES=(880x620 760x460 1280x800)
LANGS=(es en)
# El alto contraste no está: con `NSAppearance(named: .accessibilityHighContrast…)`
# SwiftUI pinta exactamente lo mismo (las capturas salían idénticas byte a byte). Solo
# cambia con «Aumentar contraste» puesto en Ajustes del Sistema › Accesibilidad, y eso
# es del Mac entero: se prueba a mano, encendiéndolo uno mismo antes de lanzar esto.
LOOKS=(light dark)

rm -rf "$OUT"; mkdir -p "$OUT"
for lang in $LANGS; do
  for look in $LOOKS; do
    for size in $SIZES; do
      dir="$OUT/$lang-$look-$size"; mkdir -p "$dir"
      log="$dir/app.log"
      OMNIMAC_LANG=$lang "$APP/Contents/MacOS/OmniMac" --ui-matrix --appearance $look --size $size --wait 12 > "$log" 2>&1 &
      pid=$!
      # Espera a que la app diga que tiene las ventanas listas.
      for i in {1..40}; do grep -q READY "$log" 2>/dev/null && break; sleep 0.25; done
      sleep 2   # que SwiftUI termine de dibujar
      grep '^WINDOW' "$log" | while read -r _ id name; do
        screencapture -x -o -l"$id" "$dir/$name.png"
      done
      kill $pid 2>/dev/null || true; wait $pid 2>/dev/null || true
      echo "✅ $lang $look $size: $(ls "$dir"/*.png 2>/dev/null | wc -l | tr -d ' ') capturas"
    done
  done
done

# El notch: cada pestaña con varios anchos de notch (los MacBook no lo tienen igual)
# y en los dos idiomas. Usa el modo de capturas de la web, que dibuja sin ventanas.
for lang in $LANGS; do
  for notch in 160 185 210; do
    dir="$OUT/notch-$lang-$notch"; mkdir -p "$dir"
    OMNIMAC_LANG=$lang "$APP/Contents/MacOS/OmniMac" --snapshots "$dir" --lang $lang --notch-width $notch > "$dir/app.log" 2>&1 || true
    echo "✅ notch $lang $notch: $(ls "$dir"/*.png 2>/dev/null | wc -l | tr -d ' ') capturas"
  done
done
echo "Capturas en $OUT"
