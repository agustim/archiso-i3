#!/usr/bin/env bash
set -euo pipefail

# On desarem el paquet
STAMP="$(date +%Y%m%d-%H%M%S)"
OUT="${1:-$HOME/gnome-profile-$STAMP.tar.gz}"

# Carpeta temporal
TMP="$(mktemp -d)"
cleanup(){ rm -rf "$TMP"; }
trap cleanup EXIT

echo "[+] Exportant dconf…"
mkdir -p "$TMP/dconf"
dconf dump / > "$TMP/dconf/user.dconf"

echo "[+] Copiant fitxers rellevants…"
# Config bàsica de GNOME/GTK
mkdir -p "$TMP/home"
# Preferències i aplicacions per defecte
cp -a ~/.config "$TMP/home/" 2>/dev/null || true
# Extensions de GNOME Shell
mkdir -p "$TMP/home/.local/share/gnome-shell"
cp -a ~/.local/share/gnome-shell/extensions "$TMP/home/.local/share/gnome-shell/" 2>/dev/null || true
# Fons de pantalla + temes + icones + fonts
cp -a ~/.local/share/backgrounds "$TMP/home/.local/share/" 2>/dev/null || true
cp -a ~/.themes "$TMP/home/" 2>/dev/null || true
cp -a ~/.icons "$TMP/home/" 2>/dev/null || true
cp -a ~/.fonts "$TMP/home/" 2>/dev/null || true

# Qualsevol altra cosa que vulguis afegir:
# cp -a ~/.bashrc ~/.profile "$TMP/home/" 2>/dev/null || true

echo "[+] Creant el paquet $OUT …"
tar -C "$TMP" -czf "$OUT" .

echo "[✓] Fet: $OUT"
echo "    Copia aquest arxiu a la màquina/ISO i aplica’l amb: gnome-profile-apply.sh $OUT"
