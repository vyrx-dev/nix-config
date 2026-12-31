{lib, pkgs, ...}: let
  # Rune loads these libraries dynamically. Keep them in RUNPATH like nixpkgs.
  runtimeLibs = with pkgs; [
    alsa-lib dbus fontconfig libGL libx11 libxcb libxcursor libxext
    libxi libxkbcommon libxrandr openssl vulkan-loader wayland
  ];

  desktop = pkgs.stdenvNoCC.mkDerivation (final: {
    pname = "opencode-desktop";
    version = "2.6.7";

    src = pkgs.fetchurl {
      url = "https://github.com/anomalyco/opencode/releases/download/v${final.version}/opencode-desktop-linux-amd64.deb";
      hash = "sha256-8yjzycZlOgNwX14uuWLpgZgYPzMggWq+EzzZyLlLDQ4=";
    };

    nativeBuildInputs = [pkgs.dpkg pkgs.autoPatchelfHook];
    buildInputs = runtimeLibs ++ (with pkgs; [stdenv.cc.cc.lib sqlite zstd]);
    runtimeDependencies = map lib.getLib runtimeLibs;

    dontUnpack = true;
    installPhase = ''
      runHook preInstall
      dpkg-deb -x "$src" .
      mv usr "$out"
      # The Debian launcher would shadow the CLI and points to /usr/bin.
      mv "$out/bin/opencode" "$out/bin/opencode-desktop"
      rm "$out/share/applications/opencode-desktop.desktop"
      substituteInPlace "$out/share/applications/ai.opencode.desktop.desktop" \
        --replace-fail /usr/bin/opencode "$out/bin/opencode-desktop"

      ln -sf ${lib.getExe pkgs.opencode} "$out/share/opencode/opencode-cli"
      echo ${pkgs.opencode.version} > "$out/share/opencode/opencode-cli.version"
      runHook postInstall
    '';

    meta.platforms = ["x86_64-linux"];
  });
in {
  environment.systemPackages = [desktop];
}
