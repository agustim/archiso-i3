#!/usr/bin/env bash
set -euo pipefail

STAMP="$(date +%Y%m%d-%H%M%S)"
OUT="${1:-$HOME/gnome-profile-$STAMP.tar.gz}"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

mkdir -p "$TMP/dconf" "$TMP/home/.local/share" "$TMP/system-extensions"

echo "[+] Exportant dconf…"
dconf dump / > "$TMP/dconf/user.dconf"

# Guarda la llista d'extensions habilitades (per si cal injectar-la a system defaults)
if command -v gsettings >/dev/null 2>&1; then
  gsettings get org.gnome.shell enabled-extensions > "$TMP/dconf/enabled-extensions.txt" || true
fi

echo "[+] Copiant extensions d'usuari…"
# (usuari) ~/.local/share/gnome-shell/extensions
if [[ -d "$HOME/.local/share/gnome-shell/extensions" ]]; then
  cp -a "$HOME/.local/share/gnome-shell" "$TMP/home/.local/share/"
fi

# (opcional) extensions de sistema -> requereix root
if [[ -r /usr/share/gnome-shell/extensions ]]; then
  echo "[+] Copiant extensions de sistema (opcional)…"
  cp -a /usr/share/gnome-shell/extensions "$TMP/system-extensions/" || true
fi

# Altres assets habituals (opcional)
cp -a "$HOME/.themes" "$TMP/home/" 2>/dev/null || true
cp -a "$HOME/.icons"  "$TMP/home/" 2>/dev/null || true
cp -a "$HOME/.config" "$TMP/home/" 2>/dev/null || true
cp -a "$HOME/.local/share/backgrounds" "$TMP/home/.local/share/" 2>/dev/null || true

echo "[+] Creant paquet $OUT…"
tar -C "$TMP" -czf "$OUT" .

echo "[✓] Fet: $OUT"
