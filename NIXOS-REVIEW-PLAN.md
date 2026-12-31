# NixOS Review, Simplification & Modernisation Plan

- **Host:** `nixos-btw` (ASUS Vivobook M6500QF, Ryzen 5 5600H, AMD Radeon iGPU + NVIDIA RTX 2050 PRIME offload, 15 GiB RAM, 16.5 GiB encrypted swap, encrypted Btrfs root).
- **Running generation:** `78` (`NixOS 27.05.20261228`, nixpkgs `c4761e97a7a1`, kernel `6.18.71`, systemd `262.2`).
- **Working branch:** `refactor/simplify-modernise` (`main` untouched at `f6fc5ce`).
- **Baseline prior research:** [NIXOS-PERFORMANCE.md](/etc/nixos/NIXOS-PERFORMANCE.md), prior package/service audits, and the reference configs listed below.

> **Safety Rules**
> - Work on a separate git branch with small, logical commits.
> - Build and verify every change (`nix flake check --no-build` + `nix build ... --no-link`) before activation.
> - Never run `nixos-rebuild switch` / `boot` / `test` or reboot without user confirmation.
> - Keep known-good generations bootable; never delete old generations.
> - Never touch partitions, LUKS key slots, bootloader, or `hardware-configuration.nix` without explicit approval.
> - Back up keyrings and browser/app profiles before any keyring or PAM changes.
> - Items requiring interactive testing (reboot, keyring, suspend, recording) stay unchecked until the user confirms them.

---

## 1. Reference Research Summary

Eight reference configurations plus community discussion were inspected. Seven were reviewed from local clones under `/tmp/nix-research/`; `vimjoyer.com/nixmap` was reviewed from the article.

| Reference | Key pattern observed | Takeaway for this laptop |
| --- | --- | --- |
| `Misterio77/nix-starter-configs` | Plain, readable entry points (`flake.nix` + `configuration.nix`); multi-host scaffolding only when needed | Keep plain entry points; skip multi-host scaffolding until a second host exists |
| `bashbunni/dotfiles` | Native compositor directories plus a dedicated Sway module; single compositor only | Keep native KDL/Sway files and per-compositor modules; she only runs one compositor |
| `vimjoyer.com/nixmap` | Incremental adoption sequence from minimal config to structured modules | Adopt changes incrementally; do not rewrite everything at once |
| `hlissner/dotfiles` | Custom framework; single-compositor Niri; live-checkout `hey.dir`; root `shell.nix` | Live config linking is viable, but avoid custom framework and keep a root devShell |
| `Michael-C-Buckley/nixos` | Lamina + Hjem; multiple compositor modules but only one active per host; per-compositor portals; tuigreet | Running Niri + Sway on one laptop is possible with per-compositor portals and tuigreet |
| `iynaix/dotfiles` | Lamina + Hjem; Umbriel only; root `devshell.nix` and templates | No need for Lamina/Hjem; a small repo devShell is enough |
| `xddxdd/nixos-config` | flake-parts; Umbriel only; minimal `mkOutOfStoreSymlink` for fonts only; root devShell | Use `mkOutOfStoreSymlink` selectively, not across the whole config tree |
| `RGBCube/ncc` | Dendritic `*.mod.nix` structure; macOS/server focus; per-node devShells | Too heavy for one laptop; retain plain `imports` instead of Dendritic/flake-parts |

**Community verification:**
- NixOS Discourse confirms that a plain `flake.nix` + `imports` layout is best for a single laptop.
- System-level session registration (greetd/tuigreet listing all sessions) with **per-compositor portals** is the recommended way to offer both Niri and Sway.
- Selective `mkOutOfStoreSymlink` with **absolute path strings** is recommended over linking the entire config tree.
- Reddit `r/NixOS` returned **HTTP 403**, so it could not be directly verified; no decisions rely on it.

**Adopted for this laptop:**
- Plain `imports` layout; module consolidation reduced **65 → 39 `.nix` files** (no multi-host or Dendritic scaffolding).
- System-level Niri + Sway session registration (`programs.niri.enable`, `programs.sway.enable`, tuigreet lists both) with compositor-specific portals.
- Live-linked Niri & Sway configs with `mkOutOfStoreSymlink` using absolute path strings.
- Minimal repo `devShells.default` with `nixfmt`, `statix`, `deadnix` ([flake.nix:42](/etc/nixos/flake.nix:42)).

---

## 2. Completed Tasks

### 2.1 Repo baseline & branch (T0.1–T0.3)
- [x] **T0.1** Created branch `refactor/simplify-modernise` without touching `main` (still at `f6fc5ce`).
- [x] **T0.2** Committed the clean baseline in logical commits:
  - `2043520` `chore: snapshot pre-refactor staged config changes`
  - `ad94c30` `perf: adopt cached OBS/Toofan, release ai-usagebar, single OpenScreen FFmpeg`
  - Dropped accidental stray files `target/viewer/state.json` and `nixos-review-pipeline.md`.
- [x] **T0.3** `f2bb3cf` `chore: ignore build artifacts and stop rebuild aliases from staging everything` — hardened [.gitignore](/etc/nixos/.gitignore) (`result*`, `target/`) and changed rebuild aliases in [fish.nix:50](/etc/nixos/modules/home-manager/fish.nix:50) from `git add -A` to `git add -N .`.

### 2.2 PAM & login safety (T1.1)
- [x] **T1.1** `8482aa4` `security(greeter): restrict pam_fde_boot_pw session rule to vyrx` — guarded the rule in [greeter.nix:9](/etc/nixos/modules/nixos/greeter.nix:9) with `pam_succeed_if.so quiet user = vyrx` and control `[success=ignore default=1]`. Verified the generated `/etc/pam.d/greetd` has the guard and `pam_fde_boot_pw` on exact consecutive lines (order `9999` → `10000`, zero lines between).
- [x] **Verified `passwd` safety:** `users.mutableUsers` remains `true` (default, not overridden) and there is no `hashedPassword`, `hashedPasswordFile`, or `sops` login-password override ([system.nix](/etc/nixos/modules/nixos/system.nix), [secrets.nix](/etc/nixos/modules/nixos/secrets.nix)).

### 2.3 Module consolidation & compositor fixes (T2.1–T2.4)
- [x] **T2.1** `d5fd100` `refactor: consolidate tiny Nix modules and live-link Niri/Sway configs` — consolidated tiny modules into [system.nix](/etc/nixos/modules/nixos/system.nix), [desktop.nix](/etc/nixos/modules/home-manager/desktop.nix), [cli.nix](/etc/nixos/modules/home-manager/cli.nix), etc.; **65 → 39 `.nix` files**. Updated [README.md](/etc/nixos/README.md).
- [x] **T2.2** `f60ad0f` `chore: remove dead desktop modules, Herdr, Cursor editor, Noctalia and stale bindings` — removed `ghostty.nix`, `mako.nix`, `waybar.nix`, `herdr.nix`, `noctalia` (+ `noctalia.cachix.org`), `code-cursor` (Bibata mouse cursor theme kept), stale `voxtype` Sway binding (its module/input were already removed in `2043520`), and `toggle-waybar`.
- [x] **T2.3** `558930f` + `d5fd100` — verified `obar` owns `org.freedesktop.Notifications` (live-verified on Niri via `busctl`, config-verified on Sway); unified Vicinae on both compositors (launcher, clipboard, emoji, power menu), keeping Fuzzel solely for the 5 remaining dmenu scripts ([fuzzel.nix:1](/etc/nixos/modules/home-manager/fuzzel.nix:1)); added missing `wl-clip-persist` ([config.kdl:89](/etc/nixos/modules/home-manager/files/niri/config.kdl:89), [sway/config:23](/etc/nixos/modules/home-manager/files/sway/config:23)); fixed `toggle-output` to detect the compositor from environment variables ([toggle-output](/etc/nixos/modules/home-manager/files/scripts/toggle-output)); fixed Blueman; fixed MPD lazy-start by binding `mpd-mpris` and `mpdscribble` to `mpd.service` ([mpd.nix](/etc/nixos/modules/home-manager/mpd.nix)).
- [x] **T2.4** `d5fd100` — live-linked Niri and Sway configs via `mkOutOfStoreSymlink` with absolute path strings ([desktop.nix:9](/etc/nixos/modules/home-manager/desktop.nix:9), verified with `readlink`); deduplicated 5 NixOS/Home Manager packages.

### 2.4 Applications, packaging & dev tooling (T3.1–T3.3)
- [x] **T3.1** `9fada76` `perf(opencode): package official v2.6.7 desktop release and reuse pkgs.opencode` — added official prebuilt `opencode-desktop` v2.6.7 in [opencode-desktop.nix](/etc/nixos/modules/nixos/opencode-desktop.nix); verified zero missing ELF dependencies; sidecar CLI symlinked to `pkgs.opencode`; eliminates the previous **21m50s** source build.
- [x] **T3.2** `a6ba592` `feat(packages): add antigravity-cli, dux-shell, and Go/TUI dev tools` — added `pkgs.antigravity-cli` (`1.6.2`, live-verified running T3 Code ACP) and updated [ai-usagebar.nix](/etc/nixos/modules/home-manager/ai-usagebar.nix:52) to use it; removed `antigravity-ide` after confirming T3 works with Nix `agy`.
- [x] **T3.3** `a6ba592` — added `pkgs.dux-shell` (`2.2.0`, cached, bundles `dux-qt-runtime`, no autostart and no keybindings; clash with `obar` over `org.freedesktop.Notifications` documented); added 6 Go/TUI tools (`graphviz`, `sqlite`, `vhs`, `govulncheck`, `gotestsum`, `air`; skipped already-installed `hyperfine`/`lazygit`/`jq`); added minimal repo `devShell` ([flake.nix:42](/etc/nixos/flake.nix:42)). Kept all explicitly requested apps: `opencode`, `zed`, `neovim`, `vim`, `kitty`, `foot`, `zathura`, `evince`, `chatgpt`, `openscreen`, `iosevka`, `spicetify` (no duplicate `spotify`).

### 2.5 Laptop fixes & closure reduction (T4.1–T4.4)
- [x] **T4.1** `f52d378` `fix(laptop): enforce 60% battery threshold, disable EasyEffects autostart, enable fwupd & Docker socket activation` — battery 60% limit in [hardware.nix:4](/etc/nixos/modules/nixos/hardware.nix:4) via `extraHwdb` overriding UPower's 70/80 default, `resumeCommands`, and a boot oneshot ordered after `upower.service`.
- [x] **T4.2** `f52d378` — disabled EasyEffects autostart (was burning **32.5% CPU** while bypassed and logging **8,767 DeepFilterNet warnings**); kept `easyeffects` package available on demand.
- [x] **T4.3** `f52d378` — enabled `services.fwupd.enable = true` ([hardware.nix:8](/etc/nixos/modules/nixos/hardware.nix:8)) and set `virtualisation.docker.enableOnBoot = false` ([virtualisation.nix:14](/etc/nixos/modules/nixos/virtualisation.nix:14)).
- [x] **T4.4** Left MT7921 Bluetooth untouched — no evidence-backed configuration fix identified.
- [x] **Closure reduction:** `35.9 GiB → 35.0 GiB`.

### 2.6 Local tools and desktop scripts
- [x] `991c669` Removed `pkgs.toofan`. Alt+T and the window rules still use the locally installed Toofan.
- [x] `488d94a` Removed `game-menu` and its Sway shortcut. Audio switching now moves streams and reports the output via notifications. Niri screenshots use the focused output or output/freeform selection. Webcam mode checks Phone Cam at `/dev/video10`.
- [x] Mod+Backspace writes separate opacity overrides (0.96 ↔ 1). Kitty reloads live when started with dynamic opacity enabled. Foot reads the override on startup. SIGUSR1 selects its dark theme.
- [x] Latest build `/nix/store/sdwl2b9d8sn6xxwxni7arwzz69hyav77-nixos-system-nixos-btw-27.05.20261228.c4761e9` passed Niri and Sway validation. No activation.

- [x] **Disk cleanup (+16 GiB free on `/`):** Deleted the 8 unused local `GE-Proton11-{9..17}` folders (~13 GiB) and pruned 5.021 GB Docker build cache (`dhaniya-postgres`, images, volumes, Steam games/saves untouched).
- [x] **Removed `antigravity-ide`** — `pkgs.antigravity-cli` (`1.6.2`) already runs T3 Code live; removing the GUI saves ~569 MiB and ~8m local repackaging with zero impact on T3.

---

## 3. Not Done / Intentionally Deferred

- [ ] **Remove `--password-store=basic` wrappers** for Brave Origin ([packages.nix:139](/etc/nixos/modules/nixos/packages.nix:139)) and T3 ([packages.nix:51](/etc/nixos/modules/nixos/packages.nix:51)) — kept until you back up keyrings/profiles, set `Login` as default via Seahorse, sync `passwd`, and confirm unlock across a reboot (so your current Brave/T3 session is not logged out).
- [ ] **Enable automatic system-wide `nh clean --keep 5`** — kept off until everything is verified across reboot so known-good **generation 78** stays 100% protected (you now have 64 GiB free and old generations only hold ~40 MiB extra).
- [ ] Android emulator bindings remain unchanged in Niri and Sway at user request. The emulator binary is absent.

---

## 4. Recovery & Interactive User Verification Checklist

> **Rollback note (corrected):** At boot, pick **generation 78** directly in the `systemd-boot` menu for rollback. Do **not** rely on `nixos-rebuild switch --rollback` alone if multiple switches happen, because `--rollback` only steps back one generation. Keep a root-capable TTY open when testing PAM/login so you can recover even if graphical login breaks.

All steps below remain unchecked until the user confirms each one:

- [x] **V0 — Backup keyrings & profiles (completed by user):** Backed up `~/.local/share/keyrings`, `~/.config/BraveSoftware`, and `~/.config/t3code-v2` with fish (`umask 077`).

- [x] **V1 — Activation (completed by user):** `nh os switch` activated generation 80 (`34.5 GiB`, `antigravity-ide` removed); generation `78` remains intact in `systemd-boot`.

- [ ] **V2 — Keyring default, password sync, cold boot & manual logout:**
  1. [x] Opened Seahorse, set `Login` as default keyring, and inspected `Default Keyring` (confirmed `Brave Safe Storage`, `Chromium Safe Storage`, `Chrome Safe Storage Control`, `antigravity`, `tldraw@Codex MCP`, and `zed-github-account` were living in `Default Keyring`, proving the root cause of delayed prompts and logouts). Leave `Default Keyring` intact until everything works smoothly in `Login`.
  2. [ ] Sync the Linux login password with the LUKS/`Login` keyring password using `passwd`.
  3. [ ] Cold boot (LUKS → greetd autologin → Niri): confirm no delayed keyring prompt and `Login` is default and unlocked.
  4. [ ] Manual logout → tuigreet login: confirm the keyring unlocks automatically with the synced password.
  5. [ ] Confirm Brave Origin (including webapps), Zed, Codex MCP, and T3 behave cleanly (Zed GitHub / Codex MCP may ask once to save into `Login`; removing `--password-store=basic` happens only after this passes).

- [ ] **V3 — Niri and Sway sessions:**
  1. Log into **Niri**: verify `obar` bar and notifications, Vicinae launcher plus text/image clipboard history, `toggle-output` on an external monitor, portals (file picker + screen share), and live config editing (edit [config.kdl](/etc/nixos/modules/home-manager/files/niri/config.kdl), confirm Niri auto-reloads).
  2. Log into **Sway**: verify `obar` notifications, Vicinae (launcher/clipboard/emoji/power), `toggle-output`, portals, and live config editing (edit [sway/config](/etc/nixos/modules/home-manager/files/sway/config), reload with `Mod+Shift+c`).
  3. Confirm Fuzzel still works for the 5 remaining dmenu scripts and both sessions appear in tuigreet.

- [ ] **V4 — T3 Code, `opencode-desktop`, and `dux-shell`:**
  1. Live check passed with `/run/current-system/sw/bin/agy` 1.6.2 in T3 Code and `ai-usagebar`. Providers `openai`, `antigravity` and `opencode-go` reported READY. The unused `anthropic` provider was isolated and did not affect them.
  2. Launch `opencode-desktop` from the GUI and confirm it starts without missing-library errors.
  3. Temporarily stop `obar` (to avoid the `org.freedesktop.Notifications` clash), then test `dms run`; restore `obar` afterwards.

- [ ] **V5 — Battery, EasyEffects, firmware, Docker:**
  1. Reboot, then confirm `cat /sys/class/power_supply/BAT0/charge_control_end_threshold` reports `60`.
  2. Suspend and resume, then confirm the threshold is still `60`.
  3. Confirm EasyEffects idle CPU is ~`0%` when not launched (autostart disabled); package remains available on demand.
  4. Run `fwupdmgr get-devices` and confirm devices are detected.
  5. Run `docker ps` and confirm Docker starts on demand via socket activation rather than at boot.

- [ ] **V6 — Recording smoothness comparison:** Run a 20-second controlled 1080p60 capture of identical desktop animations with (a) OpenScreen, (b) OBS PipeWire, and (c) `gpu-screen-recorder` KMS; compare raw smoothness and decide whether OpenScreen stays.

**After V2–V6 pass and the user confirms:** remove the `--password-store=basic` wrappers for Brave Origin and T3, enable automatic system-wide `nh clean --keep 5` once generation `78` no longer needs protection, and complete Section 5 below before merging `refactor/simplify-modernise` into `main`.

---

## 5. Final Docs & Agent-Context Update TODO (Run Once Everything Is Verified)

- [ ] **Update [README.md](/etc/nixos/README.md)** for yourself and other NixOS users:
  - Accurate overview of hardware, dual-compositor setup (Niri + Sway via `greetd`/`tuigreet` + compositor-scoped portals), `obar` (bar + notifications), `Vicinae` (launcher + text/image clipboard), `Fuzzel` (kept for 5 dmenu scripts), `Seahorse` ("Passwords and Keys"), and `dux-shell` (`dms`).
  - Document the LUKS → `pam_fde_boot_pw` (`fde_user_guard`) → `Login` keyring flow, live-editable `mkOutOfStoreSymlink` workflow for Niri/Sway, Go + TUI dev toolchain + repo `devShell`, prebuilt `opencode-desktop` & `ai-usagebar` update instructions, battery 60% hwdb setup, and `systemd-boot` rollback instructions.
- [ ] **Create `AGENTS.md`** in `/etc/nixos` so future AI agents immediately know the repo's invariants and don't break things:
  - Safety rules (never run switch/boot/test/reboot or touch `hardware-configuration.nix`/LUKS/bootloader without approval; keep `users.mutableUsers = true`; never delete known-good rollback generations).
  - Architecture & non-obvious invariants: `obar` owns `org.freedesktop.Notifications` (clashes with `dms run`); `pam_succeed_if` guard must stay immediately before `pam_fde_boot_pw` (`[success=ignore default=1]`); `fuzzel` is required by 5 dmenu scripts; `toofan` is user-built locally (keep `Alt+T` binds, don't install via Nix); `opencode-desktop` uses prebuilt `.deb` symlinked to `pkgs.opencode` + `passthru.nixLdLibraries`; `ai-usagebar` uses pinned release binary + `pkgs.antigravity-cli`; `rebuild-nix` uses `git add -N .` for flakes; `hardware.nix` overrides UPower's default battery hwdb.
  - Link to repeatable performance/closure checks in [NIXOS-PERFORMANCE.md](/etc/nixos/NIXOS-PERFORMANCE.md).
- [ ] **Clean up tracking file:** Once merged to `main`, archive or remove completed scratch sections from [NIXOS-REVIEW-PLAN.md](/etc/nixos/NIXOS-REVIEW-PLAN.md) so the repo stays lean.
