{pkgs, ...}: let
  thresholdFile = "/sys/class/power_supply/BAT0/charge_control_end_threshold";
  thresholdState = "/run/battery-charge-threshold";
  grantWheelWrite = ''
    if [ -e ${thresholdFile} ]; then
      ${pkgs.coreutils}/bin/chgrp wheel ${thresholdFile}
      ${pkgs.coreutils}/bin/chmod g+w ${thresholdFile}
    fi
  '';
in {
  services.fwupd.enable = true;

  services.udev.extraHwdb = ''
    battery:BAT0:*:dmi:*:rnM6500QF:*
     CHARGE_LIMIT=_,60
  '';

  # Preserve whichever preset (60/80/100) was active across suspend/resume.
  powerManagement.powerDownCommands = ''
    if [ -r ${thresholdFile} ]; then
      cat ${thresholdFile} > ${thresholdState}
    fi
  '';

  powerManagement.resumeCommands = ''
    ${grantWheelWrite}
    if [ -w ${thresholdFile} ]; then
      target=60
      if [ -r ${thresholdState} ]; then
        saved=$(cat ${thresholdState})
        case "$saved" in
          60|80|100) target="$saved" ;;
        esac
      fi
      echo "$target" > ${thresholdFile}
    fi
  '';

  systemd.services.battery-charge-threshold = {
    description = "Set default BAT0 charge threshold to 60% and grant wheel write access";
    after = ["upower.service"];
    wants = ["upower.service"];
    wantedBy = ["multi-user.target"];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      ${grantWheelWrite}
      if [ -w ${thresholdFile} ]; then
        echo 60 > ${thresholdFile}
      fi
    '';
  };

  hardware.bluetooth.enable = true;
  hardware.i2c.enable = true; # Required for ddcutil (monitor brightness control)

  # Default BAT0 cap to 60% and let wheel (obar) switch between 60/80/100 via sysfs
  services.udev.extraRules = ''
    ACTION=="add", KERNEL=="BAT0", SUBSYSTEM=="power_supply", ATTR{charge_control_end_threshold}="60"
    SUBSYSTEM=="power_supply", KERNEL=="BAT*", ACTION=="add|change", ATTR{charge_control_end_threshold}=="*", RUN+="${pkgs.coreutils}/bin/chgrp wheel /sys/class/power_supply/%k/charge_control_end_threshold", RUN+="${pkgs.coreutils}/bin/chmod g+w /sys/class/power_supply/%k/charge_control_end_threshold"

    # Allow access to hidraw devices for WebHID (Orbit)
    KERNEL=="hidraw*", SUBSYSTEM=="hidraw", MODE="0660", TAG+="uaccess"
  '';

  services.blueman.enable = true;
  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;
}
