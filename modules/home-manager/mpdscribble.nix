{config, lib, ...}: {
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
}
