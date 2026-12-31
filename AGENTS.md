# Working in /etc/nixos

Build without activation. Run `git add -N .` for new flake files, then use the checks in [README.md](README.md). See [NIXOS-PERFORMANCE.md](NIXOS-PERFORMANCE.md) for repeatable build and closure measurements.

- Get explicit approval before any switch, boot, test activation, reboot, or change to `hardware-configuration.nix`, LUKS or the bootloader. Never delete known-good rollback generations or commit secrets.
- Keep `users.mutableUsers = true` (the default) so password changes persist. In `modules/nixos/greeter.nix`, keep the greetd session rule `fde_user_guard` (pam_succeed_if, `[success=ignore default=1]`) immediately before `fde_boot_pw`. A failed match skips exactly one rule.
- Niri and Sway configs are live symlinks. Both use obar for `org.freedesktop.Notifications`. Running `dms run` alongside it conflicts. Keep EasyEffects on demand with no autostart service.
- Niri uses Vicinae. Sway uses Fuzzel and cliphist. Five dmenu scripts also need Fuzzel (beats, fuzzel-emoji, power-profile-menu, powermenu and set-wallpaper).
- Keep Alt+T and window rules for locally built Toofan. Do not add `pkgs.toofan`. Keep Android emulator bindings in both compositors even when the SDK emulator is absent.
- Keep the official prebuilt OpenCode Desktop .deb, its CLI symlink to `pkgs.opencode` and `passthru.nixLdLibraries` in `modules/nixos/nix.nix`. Avoid the upstream source build of `pkgs.opencode-desktop`. Keep ai-usagebar on its pinned release binary with `pkgs.antigravity-cli`.
- `modules/nixos/fingerprint.nix` has an `enabled = true` toggle at the top controlling fprintd, PAM and hyprlock fingerprint. It keeps `services.fprintd.enablePam = false` so only `sudo` and `polkit-1` use `pam_fprintd` (`timeout=5`, `max-tries=3`), with explicit `fprintAuth = false` on `greetd`, `login`, `su`, `passwd`, `hyprlock`, `swaylock` and `sshd`. `hyprlock` uses native D-Bus fingerprint via `osConfig.services.fprintd.enable`; `swaylock` is retained as fallback until confirmed.
- In `modules/nixos/hardware.nix`, preserve the UPower hwdb override (`CHARGE_LIMIT=_,60`), wheel write access to `BAT0/charge_control_end_threshold` for obar’s 60/80/100 presets, and save/restore of the active preset across suspend.
