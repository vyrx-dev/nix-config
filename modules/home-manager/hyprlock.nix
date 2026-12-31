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
      ExecStart = "${hyprlockPackage}/bin/hyprlock --grace 0";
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
          ready_message = "Touch the fingerprint sensor";
          present_message = "Scanning…";
          retry_delay = 250;
        };
      };

      background = [{
        monitor = "";
        path = "screenshot";
        blur_passes = 3;
        blur_size = 8;
        brightness = 0.7;
      }];

      label = [
        {
          monitor = "";
          text = "$TIME";
          font_family = "Inter";
          font_size = 82;
          color = "rgba(ffffffff)";
          position = "0, 160";
          halign = "center";
          valign = "center";
        }
        {
          monitor = "";
          text = "cmd[update:60000] ${pkgs.coreutils}/bin/date '+%A, %B %-d'";
          font_family = "Inter";
          font_size = 19;
          color = "rgba(ffffffdd)";
          position = "0, 90";
          halign = "center";
          valign = "center";
        }
      ] ++ lib.optional fingerprint {
        monitor = "";
        text = "󰈷  $FPRINTPROMPT";
        font_family = "JetBrainsMono Nerd Font";
        font_size = 13;
        color = "rgba(ffffffdd)";
        position = "0, -115";
        halign = "center";
        valign = "center";
      };

      input-field = [{
        monitor = "";
        size = "280, 48";
        position = "0, -55";
        halign = "center";
        valign = "center";
        rounding = 24;
        outline_thickness = 1;
        outer_color = "rgba(ffffff55)";
        inner_color = "rgba(18181888)";
        font_color = "rgba(ffffffff)";
        font_family = "Inter";
        placeholder_text = "Password";
        dots_center = true;
        fade_on_empty = false;
      }];
    };
  };
}
