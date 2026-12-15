# AGENTS.md

Repo de dotfiles + instalador modular para **Debian 13 trixie**: Hyprland + Noctalia v5.
No es una aplicación: no hay build, tests, linter ni CI. La verificación es dry-run + validadores del sistema.

## Comandos

```bash
./install.sh --check                    # lista módulos
./install.sh --dry-run --only 70-dots   # simula sin root
./dry-run-build.sh [--only ...]         # PASS/FAIL por módulo (usa DRY_RUN=1)
sudo ./install.sh --preset preset.example.sh
sudo ./install.sh --only 70-dots,99-final-check
sudo ./install-scripts/70-dots.sh       # un módulo suelto
DRY_RUN=1 ./install-scripts/70-dots.sh  # ídem, simulando
bash -n install.sh install-scripts/*.sh noctalia/*.sh
```

En la sesión desplegada: `hyprland --verify-config` y `noctalia config validate`.

## Instalador
- `install.sh` ejecuta `install-scripts/NN-*.sh` en orden. Cada módulo es idempotente, hace `source .../Global_functions.sh` y `common_init "<nombre>"`.
- Módulo nuevo: registrarlo en `ALL_MODULES` (`install.sh`) y `DEFAULT_MODULES` (`dry-run-build.sh`). El nombre sin `.sh` es el que usan `--only/--skip`.
- Un fallo de un módulo core aborta, salvo `71-noctalia` (no bloqueante: siempre sale 0 y deja `Install-Logs/noctalia-missing.flag`). En tail, un fallo de `95-grub`/`99-final-check` aborta; `99` solo devuelve 1 si falta Hyprland (instalación incompleta).
- La fase de opcionales (`install_optionals`) **no aborta**: si falla, se registra un `WARN` y siguen los tail. Si `FM_CHOICE=nautilus`, adelanta `libxkbregistry0` de backports para evitar el conflicto con `libxkbcommon` de Hyprland.
- Presets = Bash sourceado (`ON`/`OFF`), no un formato de datos.
- Logs: `install.log` + `Install-Logs/NN-*.log` (gitignored). `dry-run-build.sh` escribe `Install-Logs/build-dry-run-*.log`.
- `99-final-check` no respeta `DRY_RUN`: solo reporta, pero puede devolver 1 si falta Hyprland.
- El pin de `10-repos` a `pkg.noctalia.dev` (Prioridad 600 para libdrm/libwayland/libwlroots) es intencional para `noctalia-greeter`; no lo quites.

## Usuario y sudo
- `install.sh` exige root salvo `--dry-run`. Bajo sudo `$HOME=/root`: nunca lo uses para el usuario destino.
- Usa `REAL_USER`/`USER_HOME` y ejecuta lo del usuario con `sudo -u "$REAL_USER" env HOME="$USER_HOME" ...`.
- Rutas portables: `$HOME`, `~` o `__HOME__` (placeholder de Noctalia). Nada de `/home/<usuario>` fijo.

## Dotfiles (70-dots)
- Fuente de verdad: el repo. `70-dots.sh` copia a `~/.config`; aplica cambios con `sudo ./install.sh --only 70-dots` o el módulo suelto.
- Sobrescribe `hyprland.conf`, `hypridle.conf`, `systemd/user/*`, layout de wlogout y `noctalia/templates|hooks/`. No pisa `~/.config/nvim` existente, `noctalia/*.toml`, `foot.ini` ni `~/.config/hypr/local.conf` ya presentes.
- `hyprland.conf` carga `~/.config/hypr/local.conf` después de las variables y antes de los keybinds. `70-dots.sh` lo siembra desde `local.conf.example` solo si falta, migra los `monitor=`/`$terminal`/`$fileManager`/`$browser` del `hyprland.conf` anterior y nunca lo sobrescribe: ahí van monitor, apps y binds propios.
- La copia desplegada puede tener ajustes locales (monitores, binds, apps) que el repo portable no tiene. No sincronices `~/.config` de vuelta sin distinguir lo intencional.
- Terminal: `hyprland.conf` usa `$terminal = foot`. La fase de opcionales de `install.sh` ajusta `$terminal`, `$fileManager` y `$browser` a la elección del menú; `70-dots.sh` **no** reescribe esas variables.

## Noctalia
- `~/.local/state/noctalia/settings.toml` (GUI) gana sobre `~/.config/noctalia/*.toml`. El repo despliega `templates.toml` y `bar-monitors.toml`.
- Templates: tras editar inputs, `noctalia msg templates-apply`. No actives el builtin `foot`: genera `[colors-dark]` y Foot falla; usa `noctalia/templates/foot.ini`.
- Plugins locales: `capture-apply.sh` (70-dots lo copia a `~/.config/hypr/` y la fuente del plugin a `~/.config/noctalia/plugins/`) despliega/mergea `jo/capture`; `71-noctalia` lo ejecuta best-effort al instalar (copia el plugin a `~/.local/share`; el merge de `settings.toml` necesita Noctalia corriendo). `updates-apply.sh` (solo vive en `noctalia/`, no se despliega) hace lo propio con `jo/updates-debian` y **no lo ejecuta `install.sh`**. Ambos son idempotentes y hacen backup de `settings.toml`; el merge real se completa tras el primer login.
- `plugins-apply.sh` es el camino legado de `h-jangra/region-recorder`; la captura activa es `jo/capture`. No extiendas el legado.
- Los merges de `settings.toml` son con Python stdlib y conservadores; no reemplaces el archivo entero.
- `mako-notifier` está solo para satisfacer el virtual de `blueman`; las notificaciones reales las da Noctalia. No lo autostartees.
- Referencia operativa detallada: `NOCTALIA_COMANDOS.md`.

## Convenciones
- Comentarios, logs y docs en español. Scripts con `set -eo pipefail` (`99` usa `set -u`).
- Mantén idempotencia y backups `*.bak-*` al tocar configuración del usuario.
- No versiones wallpapers, logs ni `wlogout/style.css` (ver `.gitignore`).
- PAM en `80-pam-portals`: el `auth pam_gnome_keyring` debe quedar después de `@include common-auth` y `session ... auto_start` al final; el script normaliza ese orden, no lo cambies.

## graphify

This project has a knowledge graph at graphify-out/ with god nodes, community structure, and cross-file relationships.

When the user types `/graphify`, use the installed graphify skill or instructions before doing anything else.

Rules:
- When graphify-out/graph.json exists, run `graphify query "<question>"` before your first grep, search or source-file read for a codebase question, and put this rule in every subagent prompt that explores code. Read raw files only for lines the graph or an earlier read already located. Use `graphify path "<A>" "<B>"` for relationships and `graphify explain "<concept>"` for focused concepts. When the answer is under a Markdown heading, `graphify section "<heading>"` prints that section's text, so the .md need not be opened. These return a scoped subgraph, usually much smaller than GRAPH_REPORT.md or raw grep output.
- Dirty graphify-out/ files are expected after hooks or incremental updates; dirty graph files are not a reason to skip graphify. Only skip graphify if the task is about stale or incorrect graph output, or the user explicitly says not to use it.
- If graphify-out/wiki/index.md exists, use it for broad navigation instead of raw source browsing.
- Read graphify-out/GRAPH_REPORT.md only for broad architecture review or when query/path/explain do not surface enough context.
- After modifying code, run `graphify update .` to keep the graph current (AST-only, no API cost).
- A committed graphify-out/graph.json is rewritten whole on every build, so a large diff to it in a pull request is expected. Do not flag it as churn or suggest skipping the graph rebuild or its hooks.
