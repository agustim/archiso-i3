#!/usr/bin/env bash
# Aplica un perfil GNOME empaquetat (tar.gz) tant en entorns amb sessió (D-Bus)
# com en build/chroot (sense D-Bus). Gestiona extensions i dconf.
# Ús:
#   gnome-profile-apply.sh /path/perfil.tar.gz [--mode auto|system|user] [--target-user USER] [--target-home HOME]

set -euo pipefail

PKG="${1:-/usr/local/etc/gnome-profile-default.tar.gz}"
shift || true

MODE="auto"   # auto | system | user
TARGET_USER="${SUDO_USER:-${USER:-root}}"
TARGET_HOME="$(test -n "${SUDO_USER:-}" && eval echo ~"$SUDO_USER" || echo "${HOME:-/root}")"

# ---------- Args opcionals ----------
while [[ $# -gt 0 ]]; do
  case "$1" in
    --mode) MODE="$2"; shift 2;;
    --target-user) TARGET_USER="$2"; TARGET_HOME="$(eval echo ~"$2")"; shift 2;;
    --target-home) TARGET_HOME="$2"; shift 2;;
    *) echo "Arg desconegut: $1" >&2; exit 2;;
  esac
done

[[ -f "$PKG" ]] || { echo "❌ No trobo el paquet: $PKG"; exit 1; }

need(){ command -v "$1" >/dev/null 2>&1 || { echo "Falta la comanda '$1'"; exit 3; }; }
need tar
need rsync
command -v dconf >/dev/null 2>&1 || echo "⚠️ AVÍS: 'dconf' no trobat; només faré defaults (mode system)."

# ---------- Detecció fiable de session bus ----------
has_session_bus() {
  if command -v gdbus >/dev/null 2>&1; then
    gdbus introspect --session --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus >/dev/null 2>&1
  elif command -v dbus-send >/dev/null 2>&1; then
    dbus-send --session --type=method_call --dest=org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus.ListNames >/dev/null 2>&1
  else
    return 1
  fi
}

# ---------- Converter: dump dconf -> INI (per /etc/dconf/db/local.d) ----------
convert_dconf_dump() {
  local input="$1" output="$2"
  mkdir -p "$(dirname "$output")"
  {
    echo "# GNOME defaults generats automàticament (des de $input)"
    awk '
      # Línies de secció com /org/gnome/.../
      /^\/.*\/$/ {
        sec=$0; gsub("/", "", sec);
        print ""; print "[" sec "]";
        next
      }
      # Buits/comentaris
      /^(\s*#|\s*)$/ { next }

      # clau = valor (ja amb =) -> imprimir tal qual
      /^[a-zA-Z0-9_.-]+\s*=/ { print $0; next }

      # clau: valor -> canvia NOMÉS el primer ':'
      /^[a-zA-Z0-9_.-]+\s*:/ {
        line=$0; i=index(line, ":");
        if (i>0) { print substr(line,1,i-1) "=" substr(line,i+1) } else { print line }
        next
      }

      # resta (per seguretat)
      { print $0 }
    ' "$input"
  } > "$output"
}

# ---------- Compilar schemas d’extensions (si n’hi ha) ----------
compile_ext_schemas() {
  local base="$1"
  [[ -d "$base" ]] || return 0
  command -v glib-compile-schemas >/dev/null 2>&1 || return 0
  find "$base" -maxdepth 2 -type d -name schemas | while read -r sdir; do
    echo "[+] Compilant schemas: $sdir"
    glib-compile-schemas "$sdir" || true
  done
}

# ---------- Habilitar extensions des d’una llista gsettings ----------
enable_from_list() {
  local list_file="$1"
  [[ -f "$list_file" ]] || return 0
  command -v gnome-extensions >/dev/null 2>&1 || return 0
  # Format gsettings: ['uuid1','uuid2',…] → a espais
  uuids=$(sed -e "s/^\[//" -e "s/\]$//" -e "s/'//g" -e "s/,/ /g" "$list_file")
  for u in $uuids; do
    gnome-extensions enable "$u" >/dev/null 2>&1 || true
  done
}

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
echo "[+] Desempaquetant perfil…"
tar -C "$TMP" -xzf "$PKG"

DUMP="$TMP/dconf/user.dconf"
INI="$TMP/dconf/00-gnome.ini"
ENABLED_LIST="$TMP/dconf/enabled-extensions.txt"

# ---------- Copiar fitxers al HOME ----------
echo "[+] Copiant fitxers GNOME a $TARGET_HOME…"
rsync -a --ignore-existing "$TMP/home/." "$TARGET_HOME/" 2>/dev/null || true
chown -R "${TARGET_USER:-root}":"${TARGET_USER:-root}" "$TARGET_HOME" 2>/dev/null || true

# ---------- Extensions de sistema (si el paquet en porta) ----------
if [[ -d "$TMP/system-extensions/extensions" ]]; then
  echo "[+] Instal·lant extensions de sistema a /usr/share/gnome-shell/extensions…"
  install -d -m 755 /usr/share/gnome-shell/extensions
  rsync -a "$TMP/system-extensions/extensions/." /usr/share/gnome-shell/extensions/
fi

# ---------- Funcions d’aplicació ----------
apply_system_defaults() {
  [[ -f "$DUMP" ]] || { echo "⚠️ No hi ha dconf dump a $DUMP"; return 0; }
  convert_dconf_dump "$DUMP" "$INI"

  # Força la llista d’extensions a capa d’usuari si tenim la llista exportada
  if [[ -f "$ENABLED_LIST" ]]; then
    en="$(tr -d '\n\r' < "$ENABLED_LIST")"     # tal com ho retorna gsettings, p.ex. ['uuid1','uuid2']
    if [[ -n "${TARGET_USER:-}" && "$TARGET_USER" != "root" ]]; then
      su -l "$TARGET_USER" -c "dconf write /org/gnome/shell/enabled-extensions \"$en\""
    else
      dconf write /org/gnome/shell/enabled-extensions "$en"
    fi
  fi

  # Activa explícitament cada UUID (per si la clau no fos suficient)
  if command -v gnome-extensions >/dev/null 2>&1; then
    uuids=$(sed -e "s/^\[//" -e "s/\]$//" -e "s/'//g" -e "s/,/ /g" "$ENABLED_LIST" 2>/dev/null || true)
    for u in $uuids; do
      gnome-extensions enable "$u" >/dev/null 2>&1 || true
    done
  fi

  install -d -m 755 /etc/dconf/db/local.d
  install -m 644 "$INI" /etc/dconf/db/local.d/00-gnome.ini

  if command -v dconf >/dev/null 2>&1; then
    echo "[+] dconf update…"
    dconf update
  else
    echo "⚠️ 'dconf' no és al PATH; executa 'dconf update' en runtime."
  fi

  # Compila schemas d’extensions copiades
  compile_ext_schemas "/usr/share/gnome-shell/extensions"
  compile_ext_schemas "$TARGET_HOME/.local/share/gnome-shell/extensions"

  echo "[✓] Defaults de sistema aplicats."
}

apply_user_session() {
  [[ -f "$DUMP" ]] || { echo "⚠️ No hi ha dconf dump a $DUMP"; return 0; }
  echo "[+] Sessió detectada — import amb dconf load /"
  if [[ -n "${TARGET_USER:-}" && "$TARGET_USER" != "root" ]]; then
    su -l "$TARGET_USER" -c "dconf load / < '$DUMP'"
  else
    dconf load / < "$DUMP"
  fi

  # Compila schemas d’extensions d’usuari i activa-les
  compile_ext_schemas "$TARGET_HOME/.local/share/gnome-shell/extensions"
  compile_ext_schemas "/usr/share/gnome-shell/extensions"
  has_session_bus && enable_from_list "$ENABLED_LIST" || true

  echo "[✓] Perfil d’usuari aplicat."
  echo "[i] Tanca sessió i torna a entrar perquè GNOME Shell (Wayland) carregui totes les extensions."

}

# ---------- Decidir mode ----------
case "$MODE" in
  system) apply_system_defaults ;;
  user)
    if has_session_bus; then
      apply_user_session
    else
      echo "❌ No hi ha session bus per mode 'user'." >&2; exit 4
    fi
    ;;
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

echo "[✓] Fet."
