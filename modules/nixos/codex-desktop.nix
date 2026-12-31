# Official OpenAI ChatGPT/Codex desktop app (command: `chatgpt`).
{pkgs, lib, ...}:
let
  # Pin a stable app-id and expose the icon to icon-theme launchers.
  chatgpt = pkgs.chatgpt.overrideAttrs (old: {
    passthru =
      old.passthru
      // {
        launcher = pkgs.writeShellApplication {
          name = "chatgpt-launcher";
          text = ''
            exec ${lib.getExe old.passthru.launcher} --class=chatgpt "$@"
          '';
        };
      };

    postInstall =
      (old.postInstall or "")
      + ''
        for size in 256x256 512x512 1024x1024; do
          install -Dm644 $out/share/pixmaps/chatgpt.png $out/share/icons/hicolor/$size/apps/chatgpt.png
        done
        echo 'StartupWMClass=chatgpt' >> $out/share/applications/chatgpt.desktop
      '';
  });
in {
  environment.systemPackages = [chatgpt];
}
