#!/usr/bin/env bash
set -euo pipefail

INPUT="${1:-user.dconf}"
OUTPUT="${2:-00-gnome.ini}"

if [[ ! -f "$INPUT" ]]; then
  echo "❌ No trobo el fitxer $INPUT"
  exit 1
fi

echo "# GNOME defaults generats des de $INPUT" > "$OUTPUT"

awk '
  # Quan trobem una línia que comença i acaba amb /
  /^\/.*\/$/ {
    sec=$0
    gsub("/", "", sec)
    print "\n[" sec "]"
    next
  }

  # Línies buides
  /^$/ { next }

  # Clau: valor
  {
    # GNOME usa format "clau=valor" o "clau='valor'"
    # Si la línia té :, canviem-ho per =
    sub(":", "=", $0)
    print $0
  }
' "$INPUT" >> "$OUTPUT"

echo "✅ Fitxer convertit a format INI: $OUTPUT"
echo "   Pots copiar-lo a /etc/dconf/db/local.d/ i fer:"
echo "     sudo dconf update"
