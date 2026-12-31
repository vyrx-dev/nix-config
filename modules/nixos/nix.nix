{pkgs, ...}: {
  programs.nh = {
    enable = true;
    flake = "/etc/nixos";
    clean = {
      enable = true;
      extraArgs = "--keep 5 --keep-since 7d";
    };
  };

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
    ] ++ pkgs.opencode-desktop.passthru.nixLdLibraries;
  };

  nix = {
    settings = {
      experimental-features = ["nix-command" "flakes"];
      trusted-users = ["root" "vyrx"];
      auto-optimise-store = true;
    };
  };
}
