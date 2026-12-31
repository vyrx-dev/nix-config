{ config, pkgs, inputs, ... }:
let
  home = config.home.homeDirectory;

  # agy 1.5.x keeps its Google sign-in here...
  agyLogin = "${home}/.gemini/jetski-standalone-oauth-token";
  # ...but ai-usagebar still reads the sign-in from the older name below.
  agyLoginLegacy = "${home}/.gemini/antigravity-cli/antigravity-oauth-token";

  syncAgyLogin = pkgs.writeShellScript "sync-agy-login" ''
    ${pkgs.coreutils}/bin/install -D -p -m 600 ${agyLogin} ${agyLoginLegacy}
  '';
in
{
  home.packages = [
    inputs.ai-usagebar.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  xdg.configFile."ai-usagebar/config.toml".text = ''
    # AI Usage Bar
    [antigravity]
    enabled = true
    agy_binary = "${home}/.gemini/bin/agy"
    # The running agy no longer publishes the CSRF token the IDE language server
    # needs, so quota is read through the saved Google sign-in instead.
    ide_language_server = false
    oauth_fallback = true

    [opencode-go]
    enabled = true
  '';

  # Mirror agy's sign-in to the path ai-usagebar reads, whenever agy rewrites it.
  # Drop this once ai-usagebar reads jetski-standalone-oauth-token itself.
  systemd.user.services.agy-login-sync = {
    Unit = {
      Description = "Mirror the agy sign-in for ai-usagebar";
      ConditionPathExists = agyLogin;
    };
    Service = {
      Type = "oneshot";
      ExecStart = "${syncAgyLogin}";
    };
    Install.WantedBy = [ "default.target" ];
  };

  systemd.user.paths.agy-login-sync = {
    Unit.Description = "Watch the agy sign-in for changes";
    Path.PathChanged = agyLogin;
    Install.WantedBy = [ "default.target" ];
  };
}
