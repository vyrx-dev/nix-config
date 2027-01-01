{lib, osConfig, pkgs, ...}: let
  fingerprint = osConfig.services.fprintd.enable;

  # Notify systemd (Type=notify) once the session lock is actually granted, so
  # lock-screen can fall back to swaylock if hyprlock fails to start.
  hyprlockPackage = pkgs.hyprlock.overrideAttrs (old: {
    postPatch =
      (old.postPatch or "")
      + ''
        substituteInPlace src/core/hyprlock.cpp \
          --replace-fail '#include <sdbus-c++/sdbus-c++.h>' '#include <sdbus-c++/sdbus-c++.h>
        #include <systemd/sd-daemon.h>' \
          --replace-fail 'm_sLockState.locked = true;' 'm_sLockState.locked = true;
    sd_notify(0, "READY=1");'

        substituteInPlace CMakeLists.txt \
          --replace-fail 'sdbus-c++>=2.0.0' 'sdbus-c++>=2.0.0
  libsystemd'

        # Icon-only fingerprint feedback: show the prompt immediately, add a
        # configurable fail_message, and drop hardcoded English status text.
        patch -p1 < ${./files/hyprlock-fingerprint.patch}
      '';
  });

  wakeDisplays = pkgs.writeShellApplication {
    name = "wake-displays";
    runtimeInputs = [
      osConfig.programs.niri.package
      osConfig.programs.sway.package
    ];
    text = ''
      # Skip waking displays if hyprlock failed to start (e.g. falling back to swaylock).
      [[ "''${SERVICE_RESULT:-success}" == "success" ]] || exit 0

      if [[ -n ''${NIRI_SOCKET:-} ]]; then
        niri msg action power-on-monitors || true
      fi
      if [[ -n ''${SWAYSOCK:-} ]]; then
        swaymsg "output * power on" || true
      fi
    '';
  };

  lockScreen = pkgs.writeShellApplication {
    name = "lock-screen";
    text = ''
      vars=(WAYLAND_DISPLAY XDG_CURRENT_DESKTOP)
      [[ -z ''${SWAYSOCK:-} ]] || vars+=(SWAYSOCK)
      [[ -z ''${NIRI_SOCKET:-} ]] || vars+=(NIRI_SOCKET)

      if ! (systemctl --user import-environment "''${vars[@]}" && systemctl --user start screen-lock.service); then
        if command -v swaylock >/dev/null 2>&1; then
          exec swaylock -f
        fi
        exit 1
      fi
    '';
  };
in {
  home.packages = [lockScreen];

  systemd.user.services.screen-lock = {
    Unit.Description = "Wayland session lock";

    Service = {
      Type = "notify";
      NotifyAccess = "main";
      ExecStart = "${hyprlockPackage}/bin/hyprlock --no-fade-in --grace 0";
      ExecStopPost = "${wakeDisplays}/bin/wake-displays";
      TimeoutStartSec = "3s";
      Restart = "no";
    };
  };

  programs.hyprlock = {
    enable = true;
    package = hyprlockPackage;

    settings = {
      general = {
        hide_cursor = true;
        ignore_empty_input = true;
      };

      animations.enabled = false;

      auth = {
        pam = {
          enabled = true;
          module = "hyprlock";
        };
        fingerprint = {
          enabled = fingerprint;
          ready_message = "<span foreground='##b9b9c3'> 󰈷 </span>";
          present_message = "<span foreground='##78dc96'> 󰈷 </span>";
          fail_message = "<span foreground='##e1555a'> 󰈷 </span>";
          disabled_message = "<span foreground='##e1555a' size='12000'> 󰌾  use password </span>";
          retry_delay = 150;
        };
      };

      background = [{
        monitor = "";
        path = "screenshot";
        color = "rgba(18, 18, 20, 1.0)";
        blur_passes = 2;
        blur_size = 6;
        noise = 0.0117;
        contrast = 0.92;
        brightness = 0.42;
      }];

      image = [{
        monitor = "";
        path = "${../../assets/robot.png}";
        size = 76;
        rounding = -1;
        border_size = 0;
        shadow_passes = 2;
        shadow_size = 8;
        shadow_color = "rgba(0, 0, 0, 0.55)";
        position = "0, -255";
        halign = "center";
        valign = "center";
      }];

      label = [
        {
          monitor = "";
          text = "<b>$TIME</b>";
          font_family = "Inter";
          font_size = 76;
          color = "rgba(242, 242, 245, 0.96)";
          position = "0, 315";
          halign = "center";
          valign = "center";
        }
        {
          monitor = "";
          text = "cmd[update:60000] ${pkgs.coreutils}/bin/date '+%A, %B %-d'";
          font_family = "Inter";
          font_size = 18;
          color = "rgba(225, 225, 230, 0.85)";
          position = "0, 248";
          halign = "center";
          valign = "center";
        }
      ] ++ lib.optional fingerprint {
        monitor = "";
        text = "$FPRINTPROMPT";
        font_family = "JetBrainsMono Nerd Font Propo";
        font_size = 22;
        color = "rgba(185, 185, 195, 1.0)";
        position = "0, -372";
        halign = "center";
        valign = "center";
      };

      input-field = [{
        monitor = "";
        size = "180, 36";
        position = "0, -325";
        halign = "center";
        valign = "center";
        rounding = -1;
        outline_thickness = 2;
        outer_color = "rgba(185, 185, 192, 0.45)";
        inner_color = "rgba(16, 16, 20, 0.84)";
        check_color = "rgba(255, 255, 255, 0.72)";
        fail_color = "rgba(225, 85, 90, 0.85)";
        font_color = "rgba(242, 242, 245, 0.96)";
        font_family = "Inter";
        placeholder_text = "";
        fail_text = "";
        dots_center = true;
        dots_size = 0.24;
        dots_spacing = 0.22;
        dots_rounding = -1;
        fade_on_empty = false;
      }];
    };
  };
}
