{...}: {
  networking.hostName = "nixos-btw";
  networking.networkmanager.enable = true;

  # KDE Connect — open firewall ports for device pairing
  programs.kdeconnect.enable = true;
  networking.firewall.allowedTCPPorts = [ 53317 3773 ]; # 3773: T3 Code
  networking.firewall.allowedUDPPorts = [53317];
}
