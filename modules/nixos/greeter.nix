{
  config,
  pkgs,
  ...
}: {
  # Prevent accidental hard-shutdown on power button press
  services.logind.settings.Login.HandlePowerKey = "ignore";

  # Autologin skips pam_authenticate(); unlock the keyring with the LUKS passphrase instead.
  security.pam.services.greetd.rules.session.fde_user_guard = {
    order = config.security.pam.services.greetd.rules.session.fde_boot_pw.order - 1;
    control = "[success=ignore default=1]";
    modulePath = "${config.security.pam.package}/lib/security/pam_succeed_if.so";
    args = [ "quiet" "user" "=" "vyrx" ];
  };

  security.pam.services.greetd.rules.session.fde_boot_pw = {
    control = "optional";
    modulePath = "${pkgs.pam_fde_boot_pw}/lib/security/pam_fde_boot_pw.so";
    settings.inject_for = "gkr";
    order = config.security.pam.services.greetd.rules.session.login.order - 100;
  };

  services.greetd = {
    enable = true;
    settings = {
      # Session greetd starts on boot; falls back to the tuigreet default_session.
      initial_session = {
        command = "niri-session";
        user = "vyrx";
      };
      default_session = {
        command = let
          sessions = "${config.services.displayManager.sessionData.desktops}/share/wayland-sessions";
        in "${pkgs.tuigreet}/bin/tuigreet --time --asterisks --remember --remember-user-session --sessions ${sessions}";
        user = "greeter";
      };
    };
  };

  # Writable home for tuigreet to persist --remember / --remember-user state
  users.users.greeter = {
    home = "/var/lib/tuigreet";
    createHome = true;
    extraGroups = ["video"];
  };

  systemd.tmpfiles.rules = [
    # tuigreet stores --remember state here, not in $HOME
    "d /var/cache/tuigreet 0755 greeter greeter -"
  ];
}
