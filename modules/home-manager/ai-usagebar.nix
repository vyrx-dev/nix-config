{pkgs, inputs, ...}: {
  home.packages = [
    inputs.ai-usagebar.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  xdg.configFile."ai-usagebar/config.toml".text = ''
    # AI Usage Bar
    [antigravity]
    enabled = true
    agy_binary = "/home/vyrx/.gemini/bin/agy"
    ide_language_server = false

    [opencode-go]
    enabled = true
  '';
}
