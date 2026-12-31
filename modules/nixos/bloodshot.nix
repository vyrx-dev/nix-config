{pkgs, lib, ...}:
let
  bloodshot = pkgs.stdenvNoCC.mkDerivation {
    pname = "bloodshot";
    version = "0.1.1";

    src = pkgs.fetchurl {
      url = "https://github.com/anomalyco/bloodshot/releases/download/v0.1.1/bloodshot-0.1.1-linux-x64.tar.gz";
      hash = "sha256-geMYtfzYGxUOEy1KmCgBl5kzyrsnyysX1Tf+UEXeyx8=";
    };

    sourceRoot = ".";

    nativeBuildInputs = with pkgs; [autoPatchelfHook makeBinaryWrapper];

    buildInputs = with pkgs; [
      ffmpeg_8-headless.lib
      wayland
      libxkbcommon
      libxcb
      harfbuzz
      fontconfig
      freetype
      libGLU
      fribidi
      libexif
      cairo
      zlib
      libpng
      libGL
      gcc.cc.lib
    ];

    runtimeDependencies = with pkgs; [vulkan-loader libGL wayland libxkbcommon libxcb];

    dontConfigure = true;
    dontBuild = true;
    dontStrip = true;

    installPhase = ''
      runHook preInstall
      install -Dm755 bloodshot $out/bin/bloodshot
      install -Dm644 LICENSE $out/share/licenses/bloodshot/LICENSE
      install -Dm644 THIRD-PARTY-NOTICES.md $out/share/licenses/bloodshot/THIRD-PARTY-NOTICES.md
      runHook postInstall
    '';

    postFixup = ''
      wrapProgram $out/bin/bloodshot \
        --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath (with pkgs; [vulkan-loader libGL wayland libxkbcommon libxcb fontconfig])} \
        --prefix PATH : ${lib.makeBinPath (with pkgs; [(lib.getBin ffmpeg_8-headless) fontconfig])}
    '';

    meta = {
      description = "Code-first film studio written in Blood";
      homepage = "https://github.com/anomalyco/bloodshot";
      license = lib.licenses.mit;
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      platforms = ["x86_64-linux"];
      mainProgram = "bloodshot";
    };
  };
in {
  environment.systemPackages = [bloodshot];
}
