# OpenScreen from the upstream flake (nixpkgs still ships the archived 1.4.0).
{pkgs, inputs, ...}: let
  upstream = inputs.openscreen.packages.${pkgs.stdenv.hostPlatform.system}.openscreen;
  # Upstream disables GPL on the CLI. Match the native helpers' OpenH264
  # build so Nix can reuse its ffmpeg binary for audio decoding too.
  base = upstream.override {
    ffmpeg-headless = pkgs.ffmpeg.override {withOpenh264 = true;};
  };

  # Use the AMD iGPU for VAAPI; the NVIDIA dGPU has no VAAPI encoder.
  # Render node numbers can change between boots, so match by PCI vendor.
  launcher = pkgs.writeShellScriptBin "openscreen" ''
    for dev in /sys/class/drm/renderD*; do
      if [ "$(cat "$dev/device/vendor" 2>/dev/null)" = "0x1002" ]; then
        export OPENSCREEN_LINUX_RENDER_NODE="/dev/dri/''${dev##*/}"
        break
      fi
    done
    exec ${base}/bin/openscreen "$@"
  '';

  package = pkgs.symlinkJoin {
    name = "openscreen-${base.version}";
    paths = [base];
    # Keep upstream's desktop entry and icons, swap in the launcher above.
    postBuild = ''
      rm $out/bin/openscreen
      install -Dm755 ${launcher}/bin/openscreen $out/bin/openscreen
    '';
  };
in {
  imports = [inputs.openscreen.nixosModules.default];

  programs.openscreen = {
    enable = true;
    inherit package;
  };

  # Auto-zoom reads clicks from /dev/input; uaccess grants the active session
  # access without adding the user to the `input` group. This has to be a
  # numbered rule: 73-seat-late.rules applies the ACL, and extraRules land in
  # 99-local.rules, which runs too late.
  services.udev.packages = [
    (pkgs.writeTextDir "lib/udev/rules.d/60-openscreen.rules" ''
      SUBSYSTEM=="input", ENV{ID_INPUT_MOUSE}=="1", TAG+="uaccess"
      SUBSYSTEM=="input", ENV{ID_INPUT_TOUCHPAD}=="1", TAG+="uaccess"
    '')
  ];
}
