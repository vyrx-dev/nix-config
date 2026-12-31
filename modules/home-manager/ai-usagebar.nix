{ config, pkgs, lib, ... }:
let
  home = config.home.homeDirectory;

  # Upstream ships both Linux tools together. Bump version and hash together.
  usagebar = pkgs.stdenvNoCC.mkDerivation (final: {
    pname = "ai-usagebar";
    version = "1.64.0";
    src = pkgs.fetchurl {
      url = "https://github.com/akitaonrails/ai-usagebar/releases/download/v${final.version}/ai-usagebar-linux-x86_64.tar.gz";
      hash = "sha256-WcQ0l+IZcdi3d/fuwGjsgDhVWumdjNzdU3eAWZS1Zlw=";
    };
    sourceRoot = ".";
    nativeBuildInputs = [pkgs.autoPatchelfHook pkgs.makeWrapper];
    buildInputs = [pkgs.stdenv.cc.cc.lib];
    dontStrip = true;
    installPhase = ''
      runHook preInstall
      for program in ai-usagebar ai-usagebar-tui; do
        install -Dm755 "$program" "$out/bin/$program"
        wrapProgram "$out/bin/$program" --prefix PATH : ${lib.makeBinPath [pkgs.procps pkgs.xdg-utils]}
      done
      install -Dm644 config.example.toml "$out/share/ai-usagebar/config.example.toml"
      install -Dm644 README.md "$out/share/doc/ai-usagebar/README.md"
      install -Dm644 LICENSE "$out/share/licenses/ai-usagebar/LICENSE"
      runHook postInstall
    '';
    meta = {
      platforms = ["x86_64-linux"];
      license = lib.licenses.mit;
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      mainProgram = "ai-usagebar";
    };
  });

  # agy 1.5.x keeps its Google sign-in here...
  agyLogin = "${home}/.gemini/jetski-standalone-oauth-token";
  # ...but ai-usagebar still reads the sign-in from the older name below.
  agyLoginLegacy = "${home}/.gemini/antigravity-cli/antigravity-oauth-token";

  syncAgyLogin = pkgs.writeShellScript "sync-agy-login" ''
    ${pkgs.coreutils}/bin/install -D -p -m 600 ${agyLogin} ${agyLoginLegacy}
  '';
in
{
  home.packages = [usagebar];

  xdg.configFile."ai-usagebar/config.toml".text = ''
    # AI Usage Bar
    [antigravity]
    enabled = true
    agy_binary = "${pkgs.antigravity-cli}/bin/agy"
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
