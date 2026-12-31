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
          ready_message = "touch sensor";
          present_message = "verifying...";
          retry_delay = 150;
        };
      };

      background = [{
        monitor = "";
        path = "";
        color = "rgba(10, 10, 12, 1.0)";
      }];

      image = [{
        monitor = "";
        path = "${../../assets/robot.png}";
        size = 136;
        rounding = -1;
        border_size = 1;
        border_color = "rgba(255, 255, 255, 0.14)";
        position = "0, 185";
        halign = "center";
        valign = "center";
      }];

      label = [
        {
          monitor = "";
          text = "$TIME";
          font_family = "JetBrainsMono Nerd Font";
          font_size = 56;
          color = "rgba(235, 235, 240, 0.96)";
          position = "0, 58";
          halign = "center";
          valign = "center";
        }
        {
          monitor = "";
          text = "cmd[update:60000] ${pkgs.coreutils}/bin/date '+%a %Y-%m-%d  //  vyrx@nixos-btw'";
          font_family = "JetBrainsMono Nerd Font";
          font_size = 12;
          color = "rgba(155, 160, 170, 0.78)";
          position = "0, 8";
          halign = "center";
          valign = "center";
        }
      ] ++ lib.optional fingerprint {
        monitor = "";
        text = "󰈷  $FPRINTPROMPT";
        font_family = "JetBrainsMono Nerd Font";
        font_size = 12;
        color = "rgba(180, 185, 195, 0.72)";
        position = "0, -104";
        halign = "center";
        valign = "center";
      };

      input-field = [{
        monitor = "";
        size = "260, 40";
        position = "0, -56";
        halign = "center";
        valign = "center";
        rounding = 6;
        outline_thickness = 1;
        outer_color = "rgba(255, 255, 255, 0.20)";
        inner_color = "rgba(18, 18, 22, 1.0)";
        check_color = "rgba(120, 220, 150, 0.85)";
        fail_color = "rgba(225, 65, 75, 0.90)";
        font_color = "rgba(235, 235, 240, 0.95)";
        font_family = "JetBrainsMono Nerd Font";
        placeholder_text = "passphrase";
        fail_text = "denied ($ATTEMPTS)";
        dots_center = true;
        dots_size = 0.22;
        dots_spacing = 0.25;
        fade_on_empty = false;
      }];
    };
  };
}
