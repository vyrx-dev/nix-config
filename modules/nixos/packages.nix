{pkgs, lib, inputs, ...}: {
  nixpkgs.config.allowUnfree = true;

  environment.systemPackages = with pkgs; [
    tree-sitter
    # ── Wayland / Desktop ───────────────────────────────────────────────
    swaybg
    swaylock-effects
    kanshi
    xwayland-satellite
    wl-clipboard
    cliphist
    grim
    slurp
    satty
    libnotify
    ddcutil
    glib # gsettings CLI for sway dconf theming
    bibata-cursors
    adwaita-icon-theme
    noctalia
    vicinae
    pamixer # waybar volume right-click uses it
    wtype # fuzzel-emoji script types into the focused window

    # ── Terminal & Shell ─────────────────────────────────────────────────
    tmux
    gum
    fzf
    eza
    feh
    bat
    tree
    fd
    fastfetch
    zoxide
    yazi
    jq
    zip
    unzip
    wiremix
    wifitui

    # ── Editors & IDE ────────────────────────────────────────────────────
    vim
    zed-editor
    nixd
    alejandra
    code-cursor

    # ── AI Agents & Assistants ───────────────────────────────────────────
    opencode
    opencode-desktop
    codex
    t3code
    # greetd auto-login leaves the keyring locked; avoid the libsecret hang.
    (lib.hiPrio (pkgs.writeShellScriptBin "t3code-desktop" ''
      exec ${pkgs.t3code}/bin/t3code-desktop --password-store=basic "$@"
    ''))

    # ── Development Tools ────────────────────────────────────────────────
    github-cli
    usbutils
    gh-dash
    lazygit
    cmake
    gnumake
    gcc
    go
    gopls
    nodejs
    deno
    python3
    lua54Packages.luacheck
    stylua
    lua-language-server
    revive
    gofumpt
    prettier
    eslint_d
    fixjson
    shellcheck
    shfmt
    lazydocker
    gnome-boxes
    clippy
    delve
    golangci-lint
    gotools
    gdb
    ninja
    pkg-config
    sccache
    mold
    bruno
    hyperfine
    tokei
    just
    uv
    ruff
    pyright
    vtsls
    pnpm
    dive
    xh
    grpcurl
    websocat
    pgcli
    delta
    gitleaks
    yq
    ast-grep
    mkcert
    tlrc
    sops
    age
    ssh-to-age

    # ── Rust ─────────────────────────────────────────────────────────────
    rustc
    cargo
    rustfmt
    rust-analyzer

    # ── Media ────────────────────────────────────────────────────────────
    (mpv.override {scripts = [mpvScripts.mpris];})
    yt-dlp
    cliamp
    obs-studio
    gpu-screen-recorder
    imagemagick
    ffmpeg.bin
    ffmpegthumbnailer
    hyprpicker

    # ── Internet & Communication ─────────────────────────────────────────
    brave-origin
    # Same locked-keyring workaround as T3.
    (lib.hiPrio (pkgs.writeShellScriptBin "brave-origin" ''
      exec ${pkgs.brave-origin}/bin/brave-origin --password-store=basic "$@"
    ''))
    # Firefox-based fallback browser, useful if Chromium/Brave breaks.
    inputs.zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.default
    vesktop
    localsend
    telegram-desktop
    zoom-us
    bitwarden-desktop

    # ── Files & Productivity ─────────────────────────────────────────────
    evince
    nautilus
    file-roller
    foliate
    zathura
    obsidian
    anki
    transmission_4-gtk

    # ── Gaming ───────────────────────────────────────────────────────────
    mindustry-wayland
    heroic
    ppsspp
    wine
    lutris
    mangohud
    ludusavi

    # ── System Utilities ─────────────────────────────────────────────────
    btop
    file
    mpc
    playerctl
    ripgrep
    wget
    antigravity-ide
    wlsunset
    pavucontrol
    easyeffects
  ];
}
