# Graph Report - hypr  (2026-12-15)

## Corpus Check
- 46 files · ~23,532 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 16 file(s) not represented in the graph (top: .toml 4, (none) 3, .conf 3)

## Summary
- 161 nodes · 213 edges · 40 communities (11 shown, 29 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS · INFERRED: 1 edges (avg confidence: 0.5)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `0ad6d087`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Global_functions.sh
- install.sh
- service.luau
- updates-debian/widget.luau
- capture/widget.luau
- plugins-apply.sh
- confirm_power.sh
- auto_timezone.sh
- dry-run-build.sh
- 50-fonts.sh
- 99-final-check.sh
- capture-apply.sh
- foot-apply.sh
- check-updates.sh
- updates-apply.sh
- 10-repos.sh
- 20-drivers.sh
- 30-base.sh
- 40-hypr.sh
- 60-greetd.sh
- 70-dots.sh
- 71-noctalia.sh
- 80-pam-portals.sh
- 90-services.sh
- 95-grub.sh
- greeter-sync-apply.sh
- sync-lock-wallpaper.sh
- upgrade.sh
- preset.example.sh
- preset.minimal.sh
- screen_recorder.sh
- uninstall-lite.sh
- service.lua
- panel.lua

## God Nodes (most connected - your core abstractions)
1. `install.sh script` - 9 edges
2. `log_warn()` - 7 edges
3. `doCheck()` - 6 edges
4. `runCheck()` - 6 edges
5. `install_optionals()` - 5 edges
6. `doUpgrade()` - 5 edges
7. `log_error()` - 5 edges
8. `apt_install_resilient()` - 5 edges
9. `apt_install_eatmydata()` - 5 edges
10. `plugins-apply.sh script` - 5 edges

## Surprising Connections (you probably didn't know these)
- `install.sh script` --calls--> `log_warn()`  [EXTRACTED]
  install.sh → install-scripts/Global_functions.sh
- `install_optionals()` --calls--> `apt_hypr_stack()`  [EXTRACTED]
  install.sh → install-scripts/Global_functions.sh
- `install_optionals()` --calls--> `apt_install_eatmydata()`  [EXTRACTED]
  install.sh → install-scripts/Global_functions.sh
- `install_optionals()` --calls--> `log_warn()`  [EXTRACTED]
  install.sh → install-scripts/Global_functions.sh

## Import Cycles
- None detected.

## Communities (40 total, 29 thin omitted)

### Community 0 - "Global_functions.sh"
Cohesion: 0.21
Nodes (12): install_optionals(), apt_hypr_stack(), apt_install_eatmydata(), apt_install_resilient(), apt_update_resilient(), common_init(), detect_gpu(), detect_os() (+4 more)

### Community 2 - "install.sh"
Cohesion: 0.42
Nodes (8): bootstrap_tools(), choose_optionals(), execute_script(), PRESET_SKIPS, run_core(), install.sh script, sudo_keepalive(), usage()

### Community 3 - "service.luau"
Cohesion: 0.28
Nodes (4): cfg(), outputDirectory(), publishStatus(), setState()

### Community 4 - "updates-debian/widget.luau"
Cohesion: 0.44
Nodes (7): cfg(), checkScript(), onRightClick(), parseCounts(), render(), runCheck(), update()

### Community 5 - "capture/widget.luau"
Cohesion: 0.48
Nodes (5): onClick(), onIpc(), onMiddleClick(), onRightClick(), send()

### Community 6 - "plugins-apply.sh"
Cohesion: 0.60
Nodes (5): log(), log_ok(), log_warn(), run_as_user(), plugins-apply.sh script

### Community 7 - "confirm_power.sh"
Cohesion: 0.40
Nodes (4): GTK_A11Y, PATH, confirm_power.sh script, XDG_RUNTIME_DIR

### Community 15 - "check-updates.sh"
Cohesion: 0.83
Nodes (3): count_backports(), count_deb(), check-updates.sh script

### Community 31 - "upgrade.sh"
Cohesion: 0.70
Nodes (4): run_apt_backports(), run_apt_system(), run_flatpak(), upgrade.sh script

### Community 38 - "service.lua"
Cohesion: 0.54
Nodes (6): cfg(), doCheck(), doUpgrade(), onCommand(), publish(), update()

### Community 39 - "panel.lua"
Cohesion: 0.60
Nodes (3): applyStatus(), onCommand(), render()

## Knowledge Gaps
- **4 isolated node(s):** `PRESET_SKIPS`, `PATH`, `XDG_RUNTIME_DIR`, `GTK_A11Y`
  These have ≤1 connection - possible missing edges. (Counts symbols only; 57 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **29 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `install.sh script` connect `install.sh` to `Global_functions.sh`?**
  _High betweenness centrality (0.002) - this node is a cross-community bridge._
- **What connects `PRESET_SKIPS`, `PATH`, `XDG_RUNTIME_DIR` to the rest of the system?**
  _4 weakly-connected nodes found - possible missing edges._
- **Why does `log_warn()` connect `Global_functions.sh` to `install.sh`?**
  _High betweenness centrality (0.002) - this node is a cross-community bridge._
- **Why does `install_optionals()` connect `Global_functions.sh` to `install.sh`?**
  _High betweenness centrality (0.001) - this node is a cross-community bridge._