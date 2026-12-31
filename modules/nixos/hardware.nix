{...}: let
  setChargeThreshold = ''
    if [ -w /sys/class/power_supply/BAT0/charge_control_end_threshold ]; then
      echo 60 > /sys/class/power_supply/BAT0/charge_control_end_threshold
    fi
  '';
in {
  services.fwupd.enable = true;

  services.udev.extraHwdb = ''
    battery:BAT0:*:dmi:*:rnM6500QF:*
     CHARGE_LIMIT=_,60
  '';

  powerManagement.resumeCommands = setChargeThreshold;
  systemd.services.battery-charge-threshold = {
    description = "Set BAT0 charge threshold to 60%";
    after = ["upower.service"];
    wants = ["upower.service"];
    wantedBy = ["multi-user.target"];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = setChargeThreshold;
  };

  hardware.bluetooth.enable = true;
  hardware.i2c.enable = true; # Required for ddcutil (monitor brightness control)

  # Cap battery charge at 60% to reduce wear
  services.udev.extraRules = ''
    ACTION=="add", KERNEL=="BAT0", SUBSYSTEM=="power_supply", ATTR{charge_control_end_threshold}="60"

    # Allow access to hidraw devices for WebHID (Orbit)
    KERNEL=="hidraw*", SUBSYSTEM=="hidraw", MODE="0660", TAG+="uaccess"
  '';

  services.blueman.enable = true;
  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;
}
