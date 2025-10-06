# ArchISO personalitzat amb gnome i AUR 🪶

Distribució Arch Linux personalizada, construïda amb `mkarchiso`, amb entorn **gnome**, eines de desenvolupament i paquets **AUR precompilats** integrats en un repositori local.

---

## 🚀 Objectiu

Crear una ISO autoexecutant que inclogui:

- **Window manager gnome** amb configuració personalitzada
- **Paquets de l’AUR** ja compilats i disponibles en un repo local
- Facilitat per arrancar en qualsevol màquina amb **autologin**

---

## 🛠️ Estructura del repositori

```
archiso-i3/
├── airootfs/                         # Arrel del sistema live
├── efiboot/                          # Arranc en efiboot
├── syslinux/                         # Arranc en syslinux
├── build.sh                          # Script per generar la ISO
├── generate-aur-packages.sh          # Compila AUR i crea el repo local
├── packages.x86_64                   # Paquets a instal·lar amb pacman
├── packages.x86_64.aur               # Llista de paquets AUR
├── pacman.conf                       # Configuració de pacman per la ISO
└── profiledef.sh                     # Perfil d’archiso (label, modes, etc.)
```

---

## ⚙️ Com funciona

`build.sh` és l’script principal:
   - Netega directoris (`workdir`, `out`)
   - Fes backup de `packages.x86_64` i `pacman.conf`
   - Si no existeix el directori de repo_aur, compilar els packets 
   - Executa `generate-aur-packages.sh`
   - Afegeix els paquets AUR a `packages.x86_64`
   - Actualitza `pacman.conf` per incloure el `repo local`
   - Genera la ISO amb `mkarchiso`
   - Restaura els fitxers originals de configuració


---

## 🧾 Prerequisits

- Executar com a `root` o amb `sudo`
- Arch Linux amb `archiso` i eines com `git`, `makepkg`, `repo-add`

Instal·la les dependències base si cal:

```bash
sudo pacman -Syu archiso base-devel git squashfs-tools
```

---

## ✅ Com construir la ISO

Des del directori del projecte:

```bash
chmod +x build.sh
sudo ./build.sh
```

L’arxiu ISO es generarà a `out/arch-gnome-YYYY.MM.DD-x86_64.iso`.

---

## 🚀 Provar la ISO

 pots provar-la amb QEMU:

```bash
run_archiso -i out/arch-gnome-YYYY.MM.DD-x86_64.iso
```
o amb emulació UEFI:
```bash
run_archiso -u -i out/arch-gnome-YYYY.MM.DD-x86_64.iso
```


L'usuari live és `carme`, o l’autologin s'activa si està configurat.

---

## 🔧 Personalització

- **Paquets**: edita `packages.x86_64` i `packages.x86_64.aur` per afegir o eliminar paquets.
- **Perfil d’ISO**: `profiledef.sh` permet modificar label, modes d’arrencada (UEFI/Bios), compresió, etc.
- **Hooks o scripts**: Si vols afegir funcionalitats (com `autologin`, clonació ssh), copia fitxers o scripts a `airootfs/`.

---

## 💡 Consells finals

- Si els paquets AUR fallen a compilar, revisa logs i dependències.
- Assegura't que `BUILD_DIR` existeix (si falles amb error de `cd`, afegeix `mkdir -p` si cal).
- Pots regenerar la ISO tantes vegades com vulguis; si tot està bé, hi ha molt poc temps de construcció.

---

## 📜 Llicència

Distribuit amb llicència **LGPL** .

---

### 🙌 Gràcies per utilitzar aquest projecte! qualsevol dubte, pregunta o millora... welcome! 💬