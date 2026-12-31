{
  config,
  lib,
  ...
}: {
  # Start the clients only when a socket connection wakes MPD.
  systemd.user.services.mpd-mpris = {
    Install.WantedBy = lib.mkForce ["mpd.service"];
    Unit = {
      After = ["mpd.service"];
      BindsTo = ["mpd.service"];
    };
  };

  services.mpd = {
    enable = true;

    musicDirectory = "${config.home.homeDirectory}/Music/mpd";
    playlistDirectory = "${config.home.homeDirectory}/Music/Playlists";

    network = {
      listenAddress = "127.0.0.1";
      startWhenNeeded = true;
    };

    extraConfig = ''
      auto_update "yes"
      restore_paused "yes"
      max_output_buffer_size "16384"

      audio_output {
        type "pulse"
        name "pulse audio"
      }

      # FIFO output for cava-style visualizers
      audio_output {
        type   "fifo"
        name   "cava_fifo"
        path   "/tmp/mpd.fifo"
        format "44100:16:2"
      }
    '';
  };

  # MPRIS bridge, so media keys / playerctl / any MPRIS-aware widget can
  # see and control MPD. Points at the services.mpd instance above.
  services.mpd-mpris = {
    enable = true;
  };

  # Home Manager already orders this after the local MPD service.
  systemd.user.services.mpdscribble = {
    Install.WantedBy = lib.mkForce ["mpd.service"];
    Unit.BindsTo = ["mpd.service"];
  };

  services.mpdscribble = {
    enable = true;

    endpoints."last.fm" = {
      username = "Amit-69";
      passwordFile = "${config.home.homeDirectory}/.config/mpdscribble/lastfm-password";
    };
  };

  programs.rmpc = {
    enable = true;
    config = builtins.readFile ./files/rmpc/config.ron;
  };

  xdg.configFile = {
    "rmpc/themes/theme.ron".source = ./files/rmpc/themes/theme.ron;
    "rmpc/fetch-lyrics" = {
      source = ./files/rmpc/fetch-lyrics;
      executable = true;
    };
  };
}
