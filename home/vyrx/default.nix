{...}: {
  imports = [
    ../../modules/home-manager
  ];

  home = {
    username = "vyrx";
    homeDirectory = "/home/vyrx";
    stateVersion = "26.05";
  };

  programs.home-manager.enable = true;
}
