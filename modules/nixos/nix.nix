{pkgs, ...}: {
  # nix-ld: lets prebuilt (non-Nix) dynamic binaries run on NixOS.
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      wayland
      libxkbcommon
      libGL
      fontconfig
      libx11
      libxcb
      libxcursor
      libxrandr
      libxi
      stdenv.cc.cc.lib
      zlib
      openssl
    ];
  };

  nix = {
    settings = {
      experimental-features = ["nix-command" "flakes"];
      trusted-users = ["root" "vyrx"];
      auto-optimise-store = true;
      extra-substituters = ["https://noctalia.cachix.org"];
      extra-trusted-public-keys = ["noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="];
    };
    # Home Manager runs nh clean user weekly. System generations are separate.
  };
}
