# Graph Report - hypr (copia 1)  (2026-12-02)

## Corpus Check
- cluster-only mode — file stats not available

## Summary
- 143 nodes · 177 edges · 38 communities (7 shown, 31 thin omitted)
- Extraction: 99% EXTRACTED · 1% INFERRED · 0% AMBIGUOUS · INFERRED: 1 edges (avg confidence: 0.55)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `132a5529`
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

## God Nodes (most connected - your core abstractions)
1. `install.sh script` - 8 edges
2. `runCheck()` - 6 edges
3. `cfg()` - 5 edges
4. `plugins-apply.sh script` - 5 edges
5. `parseCounts()` - 4 edges
6. `onIpc()` - 4 edges
7. `apt_install_resilient()` - 4 edges
8. `common_init()` - 4 edges
9. `log_error()` - 4 edges
10. `log_warn()` - 4 edges

## Surprising Connections (you probably didn't know these)
- `install_optionals()` --calls--> `apt_install_eatmydata()`  [EXTRACTED]
  install.sh → install-scripts/Global_functions.sh

## Import Cycles
- None detected.

## Communities (38 total, 31 thin omitted)

### Community 0 - "Global_functions.sh"
Cohesion: 0.19
Nodes (11): apt_hypr_stack(), apt_install_eatmydata(), apt_install_resilient(), apt_update_resilient(), common_init(), detect_gpu(), detect_os(), detect_user() (+3 more)

### Community 2 - "install.sh"
Cohesion: 0.38
Nodes (9): bootstrap_tools(), choose_optionals(), execute_script(), install_optionals(), PRESET_SKIPS, run_core(), install.sh script, sudo_keepalive() (+1 more)

### Community 3 - "service.luau"
Cohesion: 0.28
Nodes (4): cfg(), outputDirectory(), publishStatus(), setState()

### Community 4 - "updates-debian/widget.luau"
Cohesion: 0.47
Nodes (8): cfg(), checkScript(), onClick(), onRightClick(), parseCounts(), render(), runCheck(), update()

### Community 5 - "capture/widget.luau"
Cohesion: 0.48
Nodes (5): onClick(), onIpc(), onMiddleClick(), onRightClick(), send()

### Community 6 - "plugins-apply.sh"
Cohesion: 0.60
Nodes (5): log(), log_ok(), log_warn(), run_as_user(), plugins-apply.sh script

### Community 7 - "confirm_power.sh"
Cohesion: 0.40
Nodes (4): GTK_A11Y, PATH, confirm_power.sh script, XDG_RUNTIME_DIR

## Knowledge Gaps
- **4 isolated node(s):** `PRESET_SKIPS`, `GTK_A11Y`, `PATH`, `XDG_RUNTIME_DIR`
  These have ≤1 connection - possible missing edges. (Counts symbols only; 58 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **31 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `apt_install_eatmydata()` connect `Global_functions.sh` to `install.sh`?**
  _High betweenness centrality (0.001) - this node is a cross-community bridge._
- **What connects `PRESET_SKIPS`, `GTK_A11Y`, `PATH` to the rest of the system?**
  _4 weakly-connected nodes found - possible missing edges._
- **Why does `install_optionals()` connect `install.sh` to `Global_functions.sh`?**
  _High betweenness centrality (0.001) - this node is a cross-community bridge._