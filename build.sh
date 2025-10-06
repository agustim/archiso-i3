#!/bin/bash
set -euo pipefail

# === FUNCIONS ===

cleanup() {
  echo "🔁 Restaurant fitxers de backup..."
  [[ -f "$SCRIPT_DIR/packages.x86_64.backup" ]] && mv "$SCRIPT_DIR/packages.x86_64.backup" "$SCRIPT_DIR/packages.x86_64"
  [[ -f "$SCRIPT_DIR/pacman.conf.backup" ]] && mv "$SCRIPT_DIR/pacman.conf.backup" "$SCRIPT_DIR/pacman.conf"
}
trap cleanup EXIT

# === CONFIGURACIÓ ===
SCRIPT_DIR="$(dirname "$(readlink -f "$0")")"

# If first argument is S then s in read when asking to continue with existing AUR packages
SKIP_AUR_PROMPT="${1:-}"

AUR_LIST="${2:-$SCRIPT_DIR/packages.x86_64.aur}"
BUILD_DIR="${3:-/tmp/aur-build}"
REPO_NAME="${4:-customrepo}"
REPO_DIR="${5:-$SCRIPT_DIR/packages}"
WORK_DIR="${6:-$SCRIPT_DIR/workdir}"
OUT_DIR="${7:-$SCRIPT_DIR/out}"

PACMAN_CONF="$SCRIPT_DIR/pacman.conf"
PACKAGES_FILE="$SCRIPT_DIR/packages.x86_64"

# === VALIDACIONS ===
[[ -f "$AUR_LIST" ]] || { echo "❌ Fitxer de paquets AUR no trobat: $AUR_LIST"; exit 1; }
[[ -f "$PACMAN_CONF" ]] || { echo "❌ Fitxer pacman.conf no trobat a: $PACMAN_CONF"; exit 1; }
[[ -f "$PACKAGES_FILE" ]] || { echo "❌ Fitxer packages.x86_64 no trobat a: $PACKAGES_FILE"; exit 1; }

# === NETEJA ===
echo "🧹 Netejant $WORK_DIR i $OUT_DIR..."
sudo rm -rf "$WORK_DIR" "$OUT_DIR"
mkdir -p "$WORK_DIR"

# === BACKUPS ===
cp "$PACKAGES_FILE" "$PACKAGES_FILE.backup"
cp "$PACMAN_CONF" "$PACMAN_CONF.backup"

# === COMPILACIÓ DE PAQUETS AUR ===
# Si el directori existeix, no compilem els paquets AUR i avisem que
# si l'usuari ha modificat el fitxer $AUR_LIST, ha de netejar el directori.
# Però SKIP_AUR_PROMPT = S o s no entris al if
if [[ -n "$SKIP_AUR_PROMPT" && ( "$SKIP_AUR_PROMPT" == "s" || "$SKIP_AUR_PROMPT" == "S" ) ]]; then
  echo "⚠️  Saltant comprovació del directori del repo AUR per l'opció S."
elif [[ -d "$REPO_DIR" && $(ls -A "$REPO_DIR") ]]; then
  echo "⚠️  El directori del repo $REPO_DIR ja existeix i no està buit."
  # Preguntar si vol seguir o neteja el directori
  read -rp "Vols continuar utilitzant els paquets AUR ja compilats? (s/n): " resposta
  if [[ "$resposta" != "s" && "$resposta" != "S" ]]; then
    sudo rm -rf "$REPO_DIR"
  fi
fi
# Si el directori no existeix compilem els paquets AUR.
if [[ ! -d "$REPO_DIR" || -z "$(ls -A "$REPO_DIR")" ]]; then
  echo "📦 Compilant paquets AUR i creant repo..."
  mkdir -p "$BUILD_DIR" "$REPO_DIR"
  while read -r pkg; do
    [[ -z "$pkg" || "$pkg" == \#* ]] && continue
    echo "➡️  Compilant $pkg..."
    cd "$BUILD_DIR"
    rm -rf "$pkg"
    git clone "https://aur.archlinux.org/${pkg}.git"
    cd "$pkg"
    makepkg -s --noconfirm
    cp *.pkg.tar.zst "$REPO_DIR/"
  done < "$AUR_LIST"
fi

# Crear la base de dades del repo i afegim el repo.
cd "$REPO_DIR"
echo "📚 Generant base de dades del repo..."
rm -f "${REPO_NAME}".db* "${REPO_NAME}".files*
repo-add "${REPO_NAME}.db.tar.gz" *.pkg.tar.zst

# Tornar al directori de treball
cd "$SCRIPT_DIR"

# === MODIFICACIÓ DE CONFIG ===
echo -e "\n# Paquets AUR" >> "$PACKAGES_FILE"
cat "$AUR_LIST" >> "$PACKAGES_FILE"
sed -i "s|file://\[path-to-your-repo\]|file://$REPO_DIR|g" "$PACMAN_CONF"

# === GENERACIÓ DE LA ISO ===
echo "📀 Generant ISO..."
sudo mkarchiso -v .

echo '✅ Tot completat correctament!'
