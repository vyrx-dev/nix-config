{
  config,
  lib,
  pkgs,
  ...
}: let
  dir = ./files/scripts;
  # Recursive linking preserves the absolute symlink instead of linking to its store wrapper.
  liveConfig = path: {
    recursive = true;
    source = pkgs.runCommand "live-config" {} ''
      mkdir -p "$out"
      cp -P ${config.lib.file.mkOutOfStoreSymlink path} "$out/${baseNameOf path}"
    '';
  };
in {
  xdg.configFile.niri = liveConfig "/etc/nixos/modules/home-manager/files/niri/config.kdl";
  xdg.configFile.sway = liveConfig "/etc/nixos/modules/home-manager/files/sway/config";

  gtk = {
    enable = true;
    theme = {
      name = "adw-gtk3-dark";
      package = pkgs.adw-gtk3;
    };
    iconTheme = {
      name = "Adwaita";
      package = pkgs.adwaita-icon-theme;
    };
    gtk3.extraConfig.gtk-application-prefer-dark-theme = true;
    gtk4.extraConfig.gtk-application-prefer-dark-theme = true;
  };

  # Make Qt apps follow the GTK theme (covers Qt5 and Qt6 apps on Wayland)
  qt = {
    enable = true;
    platformTheme.name = "gtk3";
    style.name = "adwaita-dark";
  };

  home.pointerCursor = {
    enable = true;
    package = pkgs.bibata-cursors;
    name = "Bibata-Modern-Ice";
    size = 24;
    gtk.enable = true;
    x11.enable = true;
  };

  xdg.userDirs = {
    enable = true;
    createDirectories = true;
  };

  # Not part of the XDG set: MPD's library/playlists, rmpc's lyrics cache, and
  # the scratch dirs used by the sessionX/tmux binds.
  home.activation.createExtraDirs = lib.hm.dag.entryAfter ["linkGeneration"] ''
    run mkdir -p $VERBOSE_ARG \
      "${config.home.homeDirectory}/Music/mpd" \
      "${config.home.homeDirectory}/Music/Playlists" \
      "${config.home.homeDirectory}/Music/lyrics" \
      "${config.home.homeDirectory}/testing"
  '';

  xdg.configFile."autostart/blueman.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Blueman Applet
    Exec=blueman-applet
    Hidden=true
  '';

  systemd.user.services.polkit-gnome-auth-agent = {
    Unit = {
      Description = "Polkit GNOME authentication agent";
      After = ["graphical-session.target"];
      PartOf = ["graphical-session.target"];
    };
    Service = {
      Type = "simple";
      ExecStart = "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
      Restart = "on-failure";
    };
    Install = {
      WantedBy = ["graphical-session.target"];
    };
  };

  # Keep the packaged desktop entry's absolute Exec from bypassing the wrapper.
  xdg.desktopEntries."brave-origin" = {
    name = "Brave Origin";
    exec = "brave-origin %U";
    icon = "brave-origin";
    categories = ["Network" "WebBrowser"];
    settings = {
      StartupWMClass = "brave-origin";
    };
  };

  home.file = builtins.listToAttrs (map (name: {
    name = "Scripts/${name}";
    value = {
      source = dir + "/${name}";
      executable = true;
    };
  }) (builtins.attrNames (builtins.readDir dir)));
}
