{pkgs, ...}: {
  programs.thunar.enable = true;
  programs.thunar.plugins = [pkgs.thunar-archive-plugin];
  services.gvfs.enable = true;
  services.tumbler.enable = true;
  environment.pathsToLink = ["/share/thumbnailers"];

  xdg.mime.defaultApplications."inode/directory" = "thunar.desktop";
}
