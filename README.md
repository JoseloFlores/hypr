# Hyprland + Noctalia en Debian 13 — listo para usar

> Tu escritorio Wayland, bonito y sin pelearte con la config.
> **Hyprland + Noctalia + Thunar** en una instalación limpia de **Debian 13 `trixie`**, con todo lo esencial: barra, launcher, notificaciones, fondo automático y colores que combinan solos.

![Debian](https://img.shields.io/badge/Debian-13_trixie-A81D33?logo=debian)
![Hyprland](https://img.shields.io/badge/Hyprland-0.55-00A8F4?logo=hyprland)
![Noctalia](https://img.shields.io/badge/Noctalia-v5-8DA68A)
![Portable](https://img.shields.io/badge/portable-%E2%9C%93-8DA68A)

Instalador **modular y seguro**: 12 pasitos re-ejecutables en `install-scripts/`, con presets, modo simulación (`dry-run`) y chequeo final.

## 🎬 Demo

<video src="https://github.com/user-attachments/assets/c4aea930-48fc-4d0a-ba01-5023112762f3" poster="./preview.png" controls muted loop playsinline width="100%">
  Tu navegador no soporta video. <a href="https://github.com/JoseloFlores/hypr/releases/download/demo/preview.mp4">Ver/descargar demo</a>
</video>

![Demo del escritorio](./preview.png)

---

## ✨ ¿Qué te llevas?

- **Hyprland 0.55** (desde `trixie-backports`) con `hyprlock`, `hypridle`, `hyprpolkitagent` y `hyprland-guiutils`
- **Noctalia v5 como corazón del escritorio**: barra, launcher, notificaciones y centro de control. Se inicia sola con `exec-once = noctalia`
- **Todo combina solo**: Noctalia saca la paleta de tu fondo (`theme.source = wallpaper`) y pinta GTK, bordes de Hyprland, Foot, wlogout, hyprlock y Neovim. Sin pywal, sin swaybg
- **Launcher único**: `SUPER + Espacio` (Noctalia). Sin launchers duplicados
- **Archivos y confort**: Thunar + automontaje (`udiskie`), keyring, polkit, Bluetooth (BlueZ), portapapeles persistente (`cliphist`)
- **Capturas y vídeo fáciles**: `grim + slurp | swappy` y `wf-recorder` con toggle, todo a `~/Pictures/Capturas`
- **Tu PC, detectado solo**: microcode Intel/AMD, aceleración VA-API según tu GPU, firmware y brillo con `brightnessctl`
- **Login limpio**: `greetd + noctalia-greeter` gráfico (sync con tu wallpaper; `GREETER=tuigreet` = texto de respaldo en `tty1`)

---

## 📁 ¿Qué hay en este repo?

```
hypr/
├── install.sh               # instalador: --preset / --only / --skip / --dry-run / --check
├── preset.example.sh        # todo ON (uso normal)
├── preset.minimal.sh        # solo dots, para probar sin tocar el sistema
├── dry-run-build.sh         # simula los 12 módulos (PASS/FAIL por módulo)
├── uninstall-lite.sh        # revierte dots + timer (--full toca greetd/NM/udev)
├── install-scripts/         # un script por fase, re-ejecutables
│   ├── Global_functions.sh  # logs, apt con reintentos, dry-run
│   ├── 10-repos.sh / 20-drivers.sh / 30-base.sh / 40-hypr.sh
│   ├── 50-fonts.sh / 60-greetd.sh / 70-dots.sh / 71-noctalia.sh
│   └── 80-pam-portals.sh / 90-services.sh / 95-grub.sh / 99-final-check.sh
├── hyprland.conf            # tu escritorio: atajos, reglas, autostart
├── local.conf.example       # overrides locales (monitor, apps); 70-dots lo siembra una vez
├── noctalia/                # theming y shell
│   ├── bar-monitors.toml    # barra solo en la laptop (ajusta tu conector)
│   ├── templates.toml       # paleta + templates + rotación de fondo
│   ├── templates/           # foot.ini, hyprlock.conf, wlogout.css, matugen-template.lua
│   ├── hooks/               # foot-apply.sh, sync-lock-wallpaper.sh
│   ├── capture-apply.sh     # re-despliega plugin foto+video jo/capture (idempotente)
│   ├── plugins-apply.sh     # legado region-recorder + parche (jubilado por jo/capture)
│   └── plugins/capture/     # plugin local foto+video (widget+service wf-recorder)
│       └── ../region-recorder-wf-fix.patch  # legado (fix ya integrado en capture)
├── foot.ini                 # terminal (los colores los pone Noctalia)
├── nvim/                    # Neovim con base16 (lazy.nvim baja los plugins)
├── wlogout/                 # menú de apagado: layout + icons/ (style.css lo genera Noctalia)
├── confirm_power.sh / screen_recorder.sh / auto_timezone.sh
├── hypridle.conf
├── systemd/user/            # auto-timezone.service + .timer (zona horaria al viajar)
├── preview.mp4 + preview.png  # demo del escritorio (video + miniatura)
└── NOCTALIA_COMANDOS.md     # chuleta de Noctalia ([ver](./NOCTALIA_COMANDOS.md))
```

---

## ⚙️ Antes de empezar

- Debian 13 `trixie` mínima, sin entorno gráfico previo (sin `sddm`/`gdm`)
- Internet a `deb.debian.org` y `pkg.noctalia.dev`, `sudo` a mano
- El instalador añade `contrib non-free non-free-firmware` y `trixie-backports` solo

---

## 🚀 Instalación

### Interactiva (menús `gum` + core en background)

```bash
git clone https://github.com/JoseloFlores/hypr.git
cd hypr
sudo ./install.sh           # detecta tu hardware, descarga base en 2º plano
                            # y te pregunta: terminal, file manager, browser, dev tools, hw extra
sudo reboot
```

Mientras la base (Hyprland, Noctalia, portales, red, login, dots) se instala en background, `gum choose` te deja seleccionar:
- **Terminal**: `foot` / `alacritty` / `kitty`
- **Gestor de archivos**: `thunar` / `nemo` / `nautilus`
- **Navegador**: `firefox-esr` / `chromium`
- **Dev tools**: `neovim` / `vscode` (flatpak) / `docker` / `flatpak`
- **Hardware extra**: `fprintd` / `tlp`

### Desatendida (un solo comando, defaults predefinidos)

```bash
sudo ./install.sh --unattended          # o -y
# o con preset:
sudo ./install.sh -y --preset preset.example.sh
```

Modo `--unattended` / `-y` omite los menús y usa: `foot`, `thunar`, `firefox-esr`, `neovim`, sin hw extra. También se activa automáticamente si `stdin` no es TTY (CI, scripts).

### Otras opciones

```bash
sudo ./install.sh --preset preset.example.sh      # todo ON (igual que antes)
sudo ./install.sh --only 70-dots,99-final-check   # solo dots + check
./install.sh --dry-run --only 70-dots             # simular sin root
./install.sh --check                              # listar módulos
./dry-run-build.sh                                # PASS/FAIL de todos los módulos
sudo ./install-scripts/70-dots.sh                 # módulo suelto
```

---

### Módulos: Core (obligatorios) vs Opcionales

| Tipo | Módulos / Opciones | Descripción |
|------|-------------------|-------------|
| **Core** (background) | `10-repos` `20-drivers` `30-base` `40-hypr` `50-fonts` `60-greetd` `70-dots` `71-noctalia` `80-pam-portals` `90-services` | Base del sistema: repos, GPU, apps, Hyprland, Noctalia, login, dots, portales, red |
| **Tail** (secuencial) | `95-grub` `99-final-check` | Tema GRUB + verificación final |
| **Opcionales** (gum → 1 solo `apt`) | Terminal: `foot` `alacritty` `kitty`<br>FM: `thunar` `nemo` `nautilus`<br>Browser: `firefox-esr` `chromium`<br>Dev: `neovim` `vscode` `docker` `flatpak`<br>HW: `fprintd` `tlp` | Se instalan en **un solo `apt-get` con `eatmydata`** tras elegir en menús. En `--unattended` usan defaults. |

> Los presets `INSTALL_THUNAR=OFF`, `INSTALL_FIREFOX=OFF`, etc. se respetan y cambian el default en los menús.

| Módulo | ¿Qué hace por ti? |
|---|---|
| `10-repos` | Deja APT fino + backports + repo Noctalia + pin para `noctalia-greeter` |
| `20-drivers` | Microcode, Mesa/VA-API según tu GPU, firmware |
| `30-base` | Base del sistema: PipeWire/WirePlumber, BlueZ, portales xdg, keyring, capturas (grim/slurp/swappy/wf-recorder), cliphist, brightnessctl, fuentes base… |
| `40-hypr` | Hyprland + lock + idle + polkit + greetd |
| `50-fonts` | Meslo Nerd Font + símbolos, en tu `~/.local/share/fonts` |
| `60-greetd` | Login gráfico Noctalia (`GREETER=tuigreet` = texto en `tty1`) + `greeter.toml` (usuario/sesión/teclado es) |
| `70-dots` | Copia mis configs a tu `~/.config` (sin pisar tu Noctalia/nvim si ya existen) + `greeter-sync-apply.sh` para el primer Sync del login |
| `71-noctalia` | Instala Noctalia (`noctalia-trixie`) + valida tu config (el plugin foto+video `jo/capture` se aplica con `noctalia/capture-apply.sh`) |
| `80-pam-portals` | Keyring desbloqueado al entrar + diálogos de archivo GTK |
| `90-services` | Red con NetworkManager, Bluetooth y greetd activados |
| `95-grub` | GRUB gráfico de Debian |
| `99-final-check` | Te dice si quedó `COMPLETADA` o falta algo |

Detalles de `30-base` y de la fase de opcionales:

- `30-base` instala la base común: `pipewire`/`wireplumber`, `bluez` + `blueman`, `xdg-desktop-portal*`, `gnome-keyring`, capturas (`grim slurp swappy wf-recorder`), `wl-clipboard`/`cliphist`, `brightnessctl`/`playerctl`, `nwg-look`, fuentes base y `mako-notifier` (solo para satisfacer el virtual `notification-daemon` de `blueman`; nunca se muestra: las notificaciones las da Noctalia).
- Terminal (`foot`/`alacritty`/`kitty`), gestor de archivos (`thunar`/`nemo`/`nautilus`), navegador (`firefox-esr`/`chromium`) y dev tools (`neovim`/`vscode`/`docker`/`flatpak`) se instalan en la **fase de opcionales** (un solo `apt-get` con `eatmydata`), no en `30-base`. Los presets `INSTALL_THUNAR=OFF` e `INSTALL_FIREFOX=OFF` cambian los defaults de los menús.
- `LANG=es_ES.UTF-8 xdg-user-dirs-update --force` crea `~/Imágenes`, `~/Documentos`, `~/Vídeos`… en español.
- `imv`/`mpv` **no** los instala el instalador (usa el reproductor que prefieras).

> Al entrar, verifica: `hyprland --verify-config` → `config ok` y `noctalia config validate` → `✓ Config is valid`.

### Pasos manuales (fuera del instalador)

El instalador no toca repos de terceros ni configura tu shell. Estos pasos quedan a tu cargo:

| Tema | Cómo |
|---|---|
| zsh + oh-my-zsh + powerlevel10k | `sudo apt install zsh`, instalar OMZ/p10k, `chsh -s /usr/bin/zsh` y desplegar tu `.zshrc`/`.p10k.zsh` |
| Google Chrome | repo o `.deb` oficial de Google; el menú solo ofrece `firefox-esr`/`chromium` |
| Spotify | repo oficial de Spotify (`spotify-client`); el bind `SUPER+Z` lo espera |
| GNOME Software + Flatpak | `sudo apt install flatpak gnome-software gnome-software-plugin-flatpak` y añadir el remoto `flathub` |
| Wallpapers | copiar tu repo de fondos a `~/Imágenes/wallpapers/wallpaper/`; el instalador solo crea la carpeta |
| Plugin de captura Noctalia | `~/.config/hypr/capture-apply.sh` registra `jo/capture`; el widget se configura en la GUI y hay que reconfigurarlo tras reinstalar |

Para overrides locales de Hyprland (monitor, `$fileManager`, `$browser`, binds propios) edita `~/.config/hypr/local.conf`. `70-dots` lo crea desde `local.conf.example` solo si no existe, migra automáticamente los `monitor=`/`$terminal`/`$fileManager`/`$browser` que ya tuvieras y nunca lo sobrescribe.

### Desinstalar sin drama

```bash
sudo ./uninstall-lite.sh          # quita mis dots (con backup fechado) + timer
sudo ./uninstall-lite.sh --full   # además apaga greetd y limpia overrides míos
```

No borra programas (si quieres: `sudo apt autoremove hyprland noctalia`).

---

## 🖥️ Tu día a día

| Atajo | Acción |
|---|---|
| `SUPER + Return` / `SUPER + F` | Terminal (Foot) |
| `SUPER + Espacio` | Launcher de Noctalia ⭐ |
| `SUPER + X` | Archivos (Thunar) |
| `SUPER + C` | Navegador (Firefox) |
| `SUPER + O` | Centro de control |
| `SUPER + coma` | Ajustes de Noctalia |
| `ALT + Tab` | Cambiar de ventana |
| `SUPER + 1..0` / `SHIFT + 1..0` | Ir a escritorio / llevar ventana |
| `SUPER + S` | Guardar ventana en scratchpad |
| `SUPER + L` | Apagar / salir (wlogout) |
| `SUPER + SHIFT + W` | Fondo aleatorio |
| `SUPER + SHIFT + B` | Reiniciar Noctalia si algo se ve raro |
| `Print` / `ALT+Print` / `SUPER+Print` | Captura área / ventana / monitor |
| `SHIFT+Print` / `CTRL+Print` | Grabar área / pantalla (pulsa otra vez para parar) |
| Teclas de brillo/volumen | Funcionan directo |

### Fondos y colores (todo desde Noctalia)

```bash
noctalia msg wallpaper-set /ruta/a/tu/foto.jpg   # pone fondo + recolorea todo
noctalia msg wallpaper-random                     # sorpréndeme (también SUPER+SHIFT+W)
noctalia msg templates-apply                      # repintar apps tras tocar templates
```

Tus fondos viven en `~/Imágenes/wallpapers/wallpaper` (se crean solos; puedes precargarlos con `WALLPAPER_URL` en tu preset). Rotan cada 30 min. `nwg-look` queda solo como visor: el tema real lo pone Noctalia.

### Zona horaria que viaja contigo

Cada 30 min revisa tu zona por IP y la aplica. Compruébalo con:

```bash
systemctl --user list-timers auto-timezone.timer
systemctl --user enable --now auto-timezone.timer   # si no estaba activo
```

---

## 🔧 Hazlo tuyo

- **Monitores**: este repo arranca con `monitor=,preferred,auto,1` (vale para cualquiera). Para dual-monitor mira `hyprctl monitors` y descomenta el ejemplo en `hyprland.conf`. La barra de Noctalia sale solo en la laptop (`noctalia/bar-monitors.toml`, ajusta el `match` a tu conector como `eDP-1`).
- **Rutas portables**: todo usa `$HOME`/`~`. Nada de `/home/tu-usuario` a fuego.
- **Presets**: copia `preset.example.sh`, pon `OFF` a lo que no quieras (`INSTALL_THUNAR`, `INSTALL_MEDIA`, `INSTALL_FIREFOX`…) y lanza con `--preset`.
- **GPU NVIDIA**: se detecta sola (`NVIDIA_MODE=auto`; `OFF` la ignora).

---

## 🛠️ Mantenimiento: `hypr-mgr`

Instalado en `~/.local/bin/hypr-mgr` (módulo `70-dots`). Requiere `gum` para ayuda bonita (opcional).

| Comando | Qué hace |
|---------|----------|
| `hypr-mgr sync` | Re-aplica **symlinks** de todos los dotfiles (idempotente), recarga `hyprctl reload` si Hyprland corre, y ejecuta `noctalia msg templates-apply`. |
| `hypr-mgr update` | `git pull --ff-only` en el repo + `sync`. |
| `hypr-mgr theme <img>` | `wal -i <img>` (pywal) → `noctalia msg wallpaper-set` + `templates-apply` → recarga Hyprland/Foot. |
| `hypr-mgr doctor` | Verifica binarios (requeridos/opcionales), servicios `systemd --user` (pipewire, wireplumber, xdg-desktop-portal-hyprland, hyprpolkitagent), symlinks de `~/.config`, valida `hyprland --verify-config` y `noctalia config validate`. |

```bash
# Ejemplos
hypr-mgr sync
hypr-mgr update
hypr-mgr theme ~/Imágenes/wallpapers/wallpaper/foto.jpg
hypr-mgr doctor
```

---

## 🩹 Si algo se tuerce

**El brillo dice `Permission denied`**
> Te falta el grupo `video` o recargar udev. El instalador ya lo hace, pero si vienes de otra config:
> ```bash
> sudo usermod -aG video,input $USER
> echo 'SUBSYSTEM=="backlight", ACTION=="add", RUN+="/bin/chgrp video /sys/class/backlight/%k/brightness", RUN+="/bin/chmod g+w /sys/class/backlight/%k/brightness"' | sudo tee /etc/udev/rules.d/90-backlight.rules
> sudo udevadm control --reload-rules && sudo udevadm trigger --subsystem-match=backlight --action=add
> ```
> Entra de nuevo para que los grupos apliquen.

**La hora sale en UTC**
> ```bash
> sudo timedatectl set-timezone America/Montevideo   # tu zona
> ```
> El timer lo mantiene solo a partir de ahí.

**Noctalia no arranca o no hay barra**
> ```bash
> noctalia config validate
> tail -n 50 ~/.cache/noctalia/noctalia.log
> hyprctl layers | grep noctalia
> noctalia msg config-reload
> ```
> Si tu `~/.config/noctalia/` ya existía, no se pisa: compárala con la del repo. Y si tocaste la GUI, manda `~/.local/state/noctalia/settings.toml`.

**Un módulo falló / quiero repetir solo una parte**
> ```bash
> ./dry-run-build.sh --only 70-dots,99-final-check
> sudo ./install.sh --only 70-dots,99-final-check
> cat Install-Logs/70-dots-*.log
> ```

---

## 📜 Licencia y gracias

Dotfiles bajo MIT (ver `LICENSE`). Hyprland es BSD-3.

Gracias a [Hyprland](https://hypr.land), [Noctalia](https://noctalia.dev), [Nerd Fonts](https://www.nerdfonts.com) y la idea modular inspirada en [Debian-Hyprland (KooL Dots)](https://github.com/LinuxBeginnings/Debian-Hyprland) (aquí todo vía `apt`, sin compilar).

> **Truco final:** `SUPER + SHIFT + B` reinicia Noctalia. Y para logs: `cat install.log`, `ls Install-Logs/`, `hyprland --verify-config`, `noctalia config validate`.
