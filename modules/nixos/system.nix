{pkgs, ...}: {
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.initrd.luks.devices."luks-44c175f5-b2b4-4be8-b88f-11279ca0150f".device = "/dev/disk/by-uuid/44c175f5-b2b4-4be8-b88f-11279ca0150f";
  # xpad provides the controller driver used by the udev rule in hardware.nix.
  boot.kernelModules = ["xpad"];
  boot.kernelParams = ["usbcore.old_scheme_first=1"];

  time.timeZone = "Asia/Kolkata";
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_IN";
    LC_IDENTIFICATION = "en_IN";
    LC_MEASUREMENT = "en_IN";
    LC_MONETARY = "en_IN";
    LC_NAME = "en_IN";
    LC_NUMERIC = "en_IN";
    LC_PAPER = "en_IN";
    LC_TELEPHONE = "en_IN";
    LC_TIME = "en_IN";
  };

  # Remap CapsLock → Ctrl (hold) / Esc (tap); Esc → CapsLock
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = ["*"];
      settings.main = {
        capslock = "overload(control, esc)";
        escape = "capslock";
        rightshift = "rightshift"; # (keyd keeps RShift distinct)
      };
    };
  };

  programs.fish.enable = true;

  users.users."vyrx" = {
    isNormalUser = true;
    description = "vyrx";
    # i2c: ddcutil; seat/video/render: Wayland + GPU; libvirtd/docker: virtualisation
    extraGroups = ["networkmanager" "wheel" "i2c" "seat" "video" "render" "libvirtd" "docker"];
  };

  users.defaultUserShell = pkgs.fish;

  programs.neovim = {
    enable = true;
    defaultEditor = true;
  };
  environment.variables.SUDO_EDITOR = "nvim";
  # sudo strips the environment, so keep SUDO_EDITOR for `sudo -e`.
  security.sudo.extraConfig = ''
    Defaults env_keep += "SUDO_EDITOR"
  '';

  networking.hostName = "nixos-btw";
  networking.networkmanager.enable = true;

  # KDE Connect — open firewall ports for device pairing
  programs.kdeconnect.enable = true;
  networking.firewall.allowedTCPPorts = [53317 3773]; # 3773: T3 Code
  networking.firewall.allowedUDPPorts = [53317];

  programs.git = {
    enable = true;
    config = {
      user.name = "vyrx";
      user.email = "theamit.969@gmail.com";
      init.defaultBranch = "main";
      pull.rebase = true;
    };
  };
}
