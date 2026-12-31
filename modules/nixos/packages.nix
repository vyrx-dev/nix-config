{pkgs, lib, inputs, ...}: {
  nixpkgs.config.allowUnfree = true;

  environment.systemPackages = with pkgs; [
    tree-sitter
    # ── Wayland / Desktop ───────────────────────────────────────────────
    swaybg
    dux-shell
    xwayland-satellite
    wl-clipboard
    wl-clip-persist
    cliphist # Sway clipboard history via Fuzzel
    grim
    slurp
    satty
    libnotify
    ddcutil
    glib # gsettings CLI for sway dconf theming
    vicinae
    pamixer
    wtype # fuzzel-emoji script types into the focused window

    # ── Terminal & Shell ─────────────────────────────────────────────────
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

    # ── AI Agents & Assistants ───────────────────────────────────────────
    opencode
    antigravity-cli
    codex
    t3code
    # Select the Login keyring explicitly since Niri and Sway do not advertise GNOME.
    (lib.hiPrio (pkgs.writeShellScriptBin "t3code-desktop" ''
      exec ${pkgs.t3code}/bin/t3code-desktop --password-store=gnome-libsecret "$@"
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
    govulncheck
    gotestsum
    air
    graphviz
    sqlite
    vhs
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
    # Use the same libsecret backend as T3 in both Wayland sessions.
    (lib.hiPrio (pkgs.writeShellScriptBin "brave-origin" ''
      exec ${pkgs.brave-origin}/bin/brave-origin --password-store=gnome-libsecret "$@"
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
    wlsunset
    pavucontrol
    easyeffects
  ];
}
