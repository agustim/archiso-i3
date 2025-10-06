#!/usr/bin/env bash
set -euo pipefail

PKG="${1:-/usr/local/etc/gnome-profile-default.tar.gz}"
shift || true

MODE="auto"           # auto | system | user
TARGET_USER="${SUDO_USER:-${USER:-}}"
TARGET_HOME="${HOME:-/root}"

# Parse args opcionals
while [[ $# -gt 0 ]]; do
  case "$1" in
    --mode) MODE="$2"; shift 2;;
    --target-user) TARGET_USER="$2"; TARGET_HOME="$(eval echo ~"$2")"; shift 2;;
    --target-home) TARGET_HOME="$2"; shift 2;;
    *) echo "Arg desconegut: $1" >&2; exit 2;;
  esac
done

[[ -f "$PKG" ]] || { echo "❌ No trobo el paquet: $PKG"; exit 1; }

need(){ command -v "$1" >/dev/null 2>&1 || { echo "Falta '$1'"; exit 3; }; }
need tar
need rsync
command -v dconf >/dev/null 2>&1 || echo "⚠️ AVÍS: 'dconf' no trobat; només podré generar defaults (system)."

has_session_bus() {
  # Retorna 0 només si hi ha session bus usable
  if command -v gdbus >/dev/null 2>&1; then
    gdbus introspect --session --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus >/dev/null 2>&1
  elif command -v dbus-send >/dev/null 2>&1; then
    dbus-send --session --type=method_call --dest=org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus.ListNames >/dev/null 2>&1
  else
    return 1
  fi
}

convert_dconf_dump() {
  local input="$1" output="$2"
  mkdir -p "$(dirname "$output")"
  echo "# GNOME defaults generats automàticament" > "$output"
  awk '
    /^\/.*\/$/ { sec=$0; gsub("/", "", sec); print "\n[" sec "]"; next }
    /^$/ { next }
    { sub(":", "=", $0); print $0 }
  ' "$input" >> "$output"
}

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
echo "[+] Desempaquetant perfil…"
tar -C "$TMP" -xzf "$PKG"

DUMP="$TMP/dconf/user.dconf"
INI="$TMP/dconf/00-gnome.ini"

echo "[+] Copiant fitxers GNOME a $TARGET_HOME…"
rsync -a --ignore-existing "$TMP/home/." "$TARGET_HOME/" 2>/dev/null || true
chown -R "${TARGET_USER:-root}":"${TARGET_USER:-root}" "$TARGET_HOME" 2>/dev/null || true

apply_system_defaults() {
  [[ -f "$DUMP" ]] || { echo "⚠️ No hi ha dconf dump a $DUMP"; return 0; }
  convert_dconf_dump "$DUMP" "$INI"
  install -d -m 755 /etc/dconf/db/local.d
  install -m 644 "$INI" /etc/dconf/db/local.d/00-gnome.ini
  if command -v dconf >/dev/null 2>&1; then
    echo "[+] dconf update…"
    dconf update
  else
    echo "⚠️ 'dconf' no present; fes 'dconf update' en runtime."
  fi
  echo "[✓] Defaults de sistema aplicats (dconf update)."
}

apply_user_session() {
  [[ -f "$DUMP" ]] || { echo "⚠️ No hi ha dconf dump a $DUMP"; return 0; }
  echo "[+] Sessió detectada — import amb dconf load /"
  if [[ -n "${TARGET_USER:-}" && "$TARGET_USER" != "root" ]]; then
    # executa com l’usuari objectiu (recomanat si l’script corre com root)
    su -l "$TARGET_USER" -c "dconf load / < '$DUMP'"
  else
    dconf load / < "$DUMP"
  fi
  echo "[✓] Perfil d’usuari aplicat (dconf load)."
}

# Decidir mode
case "$MODE" in
  system) apply_system_defaults ;;
  user)   apply_user_session   ;;
  auto)
    if has_session_bus; then
      apply_user_session || apply_system_defaults
    else
      echo "[ℹ️] No hi ha session bus → mode SYSTEM."
      apply_system_defaults
    fi
    ;;
  *) echo "Mode invàlid: $MODE"; exit 2;;
esac

# Activa extensions si n’hi ha i és possible
if command -v gnome-extensions >/dev/null 2>&1; then
  EXT_DIR="$TARGET_HOME/.local/share/gnome-shell/extensions"
  if [[ -d "$EXT_DIR" ]]; then
    for d in "$EXT_DIR"/*; do
      [[ -d "$d" ]] || continue
      name="$(basename "$d")"
      gnome-extensions enable "$name" >/dev/null 2>&1 || true
    done
  fi
fi

echo "[✓] Fet."
