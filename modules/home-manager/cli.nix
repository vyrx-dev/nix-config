{pkgs, ...}: {
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  programs.nh = {
    enable = true;
    flake = "/etc/nixos";
    clean = {
      enable = true;
      extraArgs = ["--keep" "3"];
    };
  };

  home.packages = [pkgs.toofan];

  home.file.".local/share/gh/extensions/gh-notify/gh-notify" = {
    source = pkgs.fetchurl {
      url = "https://raw.githubusercontent.com/meiji163/gh-notify/dff46349970f37c42b1a6fe15e6d62514e848d27/gh-notify";
      hash = "sha256-kp2Ss4F8lJYR1sMZkqpLW2WMdChneOIk5bzwFUIRLLM=";
    };
    executable = true;
  };
}
