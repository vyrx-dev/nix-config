# nixos-btw

<table>
  <tr>
    <td width="50%"><a href="assets/sway.png"><img src="assets/sway.png" alt="Sway desktop" width="100%"></a></td>
    <td width="50%"><a href="assets/niri.png"><img src="assets/niri.png" alt="Niri desktop" width="100%"></a></td>
  </tr>
  <tr>
    <td align="center"><b>Sway</b></td>
    <td align="center"><b>Niri</b></td>
  </tr>
</table>
This flake configures one ASUS Vivobook M6500QF for `vyrx`. It uses a Ryzen 5 5600H with AMD integrated graphics and an NVIDIA RTX 2050 for PRIME offload.

## Where to edit

- [configuration.nix](configuration.nix) ties the host together. [flake.nix](flake.nix) pins inputs through the lockfile and integrates Home Manager.
- [desktops/](desktops/) configures Wayland sessions and shared desktop services. Portals are scoped by compositor. Niri uses GNOME portals and Sway uses wlr for capture and GTK for other requests.
- [modules/nixos/](modules/nixos/) holds system packages, login, hardware and services. [modules/home-manager/](modules/home-manager/) holds user programs, dotfiles and scripts.

On another machine, keep your generated hardware configuration and adapt users, outputs and local paths. Follow [SOPS.md](SOPS.md) to restore keys before activation. Never put plaintext secrets in the Nix store.

## Login and desktops

After LUKS unlock, greetd starts Niri automatically. Its PAM session checks for `vyrx` with `pam_succeed_if` before `pam_fde_boot_pw` passes the boot password to GNOME Keyring. Use Seahorse (Passwords and Keys) to make **Login** the default. Its password must match the disk passphrase for automatic unlock and the account password for manual login. Brave Origin and T3 explicitly use `gnome-libsecret` in both sessions.

Log out to choose Niri or Sway in tuigreet. Niri uses Vicinae for launching and clipboard history. Sway uses Fuzzel and cliphist. Both start a local build at `/home/vyrx/testing/obar/obar` for the bar, wallpaper and notifications (`org.freedesktop.Notifications`). Super+Shift+Space toggles the bar and Super+Ctrl+O switches between obar and opill. To try dux-shell manually, stop obar first, run `dms run`, then exit it and restart obar.

Home Manager uses `mkOutOfStoreSymlink` for [Niri](modules/home-manager/files/niri/config.kdl) and [Sway](modules/home-manager/files/sway/config). Niri watches edits. Run `swaymsg reload` in Sway. A system rollback leaves these files at the checked-out revision.

## Everyday work

From `/etc/nixos`, check the flake and build without activating it.

```sh
git add -N .
nix flake check --no-build --no-write-lock-file
nix build .#nixosConfigurations.nixos-btw.config.system.build.toplevel --no-link --print-out-paths
```

The Fish aliases `rebuild-nix` and `update-nix` run `git -C /etc/nixos add -N .` to expose new files without staging their contents. They then run `nh os switch` and `nh os switch --update`, respectively. NixOS sets `NH_FLAKE=/etc/nixos`.

Use `nix develop` for nixfmt, statix and deadnix. System packages include Go, gopls, Delve, gofumpt, golangci-lint, govulncheck, gotestsum, Air and VHS for terminal demos.

- Select 60%, 80% or 100% in obar. Boot defaults to 60% and resume restores the selected limit.
- For rollback, select a known-good generation in systemd-boot. Weekly `nh clean all --keep 5 --keep-since 7d` retains at least five generations and those from the last week. It does not permanently protect a particular generation.

## Updating binary packages

Update the release version and SHA-256 together, rebuild and check the installed executables.

- [OpenCode Desktop](modules/nixos/opencode-desktop.nix) unpacks the official amd64 .deb. Check the desktop entry and bundled CLI path when the layout changes. The CLI links to `pkgs.opencode`. Keep dynamically loaded libraries available through [nix-ld](modules/nixos/nix.nix).
- [ai-usagebar](modules/home-manager/ai-usagebar.nix) installs the GUI and TUI from the Linux x86_64 release archive. Check both binaries and the sign-in path used with `pkgs.antigravity-cli` before retiring the compatibility mirror.
