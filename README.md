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

Personal NixOS flake for one laptop (`nixos-btw`, ASUS Vivobook M6500QF, Ryzen 5 5600H + RTX 2050 PRIME offload, user `vyrx`). Niri and Sway share the same Wayland and Home Manager base, selectable from `tuigreet`.

It won't work on your machine as-is—poke around and take whatever is useful.

## Stack

- **Sessions:** Niri (default autologin) and Sway via `greetd` + `tuigreet`, compositor-scoped XDG portals
- **Bar & lock:** `obar` (bar, wallpaper, notifications) · `hyprlock` with native `fprintd` (FT9366 open-source driver)
- **Launchers:** Vicinae on Niri · Fuzzel + `cliphist` on Sway
- **Shell & dev:** Fish, Starship, Tmux, Foot/Kitty, Neovim, Zed, Go toolchain, Docker (socket-activated), `direnv` + `nix-direnv`
- **Secrets & keyring:** `sops-nix` (age) · GNOME Keyring unlocked automatically from LUKS via `pam_fde_boot_pw`

## Layout

```
.
├── flake.nix                    inputs, devShell, and nixos-btw host
├── configuration.nix            host entry point
├── hardware-configuration.nix   disks, LUKS, swap (keep the one your install made)
├── desktops/                    niri, sway, and shared Wayland portals/mimetypes
├── modules/
│   ├── nixos/                   system, hardware, graphics, greeter, fingerprint, packages...
│   └── home-manager/            fish, tmux, hyprlock, kanshi, mpd, scripts...
│       └── files/               dotfiles and scripts (Niri/Sway live-linked for instant reload)
├── home/vyrx/                   Home Manager entry point
├── assets/                      screenshots and lock-screen avatar
└── secrets/                     age-encrypted sops vault
```

Never put plaintext passwords or API tokens in Nix files—the Nix store is world-readable.

## Fresh install

1. Install NixOS and keep your generated `/etc/nixos/hardware-configuration.nix`. Adapt the hostname, user, outputs, and local paths for your machine.
2. Put this repo at `/etc/nixos` (`nh` and the Fish aliases expect it there):

   ```bash
   git clone git@github.com:vyrx-dev/nix-config.git ~/nix-config
   sudo mv /etc/nixos /etc/nixos.generated
   sudo mv ~/nix-config /etc/nixos
   cp /etc/nixos.generated/hardware-configuration.nix /etc/nixos/hardware-configuration.nix
   ```

3. Restore your host SSH/age key before the first switch—see [SOPS.md](SOPS.md#restore-after-a-reinstall).
4. Build and switch:

   ```bash
   cd /etc/nixos
   sudo nixos-rebuild switch --flake .
   ```

5. Verify secrets decrypted ([SOPS.md](SOPS.md#verify-after-the-switch)), enroll a finger with `fprintd-enroll` if using the FT9366 reader, and make sure **Login** is set as the default keyring in Seahorse.

## Everyday

```bash
rebuild-nix                                 # git add -N . && nh os switch
update-nix                                  # same, plus flake input updates
nix flake check --no-build --no-write-lock-file
nix develop                                 # nixfmt, statix, deadnix
sops secrets/secrets.yaml                   # edit secrets
```

- Niri and Sway configs are out-of-store symlinks into `modules/home-manager/files/`, so edits reload immediately without a rebuild (Git handles rollback for those two files).
- Fingerprint support (`sudo`, `polkit-1`, and `hyprlock`) can be turned off with one `enabled = false` toggle at the top of [fingerprint.nix](modules/nixos/fingerprint.nix).
- [opencode-desktop.nix](modules/nixos/opencode-desktop.nix) and [ai-usagebar.nix](modules/home-manager/ai-usagebar.nix) pin upstream release binaries to skip heavy local compiles—bump version and hash together when updating.

good luck.
