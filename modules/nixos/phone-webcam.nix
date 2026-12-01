# Phone as a low-latency webcam: CMF Phone 1 (Android 16) --USB--> scrcpy
# camera mode --> v4l2loopback, so Meet/Zoom/Discord/OBS see "Phone Cam" as a
# normal UVC camera (no browser plugin, no portal, no proprietary app).
#
# Why not Android's built-in "Device as webcam" (Android 14+ UVC gadget)?
# Nothing OS does not ship the AOSP Webcam Service for CMF/Phone devices, so
# the native path is unavailable -- scrcpy is the Linux-community default and
# the only way to get 1080p60/manual bitrate on this phone.
#
# USB only: wireless adb adds jitter and battery drain for zero convenience.
{ pkgs, config, lib, ... }:
let
  phoneDev = "/dev/video10";
in {
  boot.kernelModules = ["v4l2loopback"];
  boot.extraModulePackages = [config.boot.kernelPackages.v4l2loopback];

  # The built-in webcam already owns video0/1, so OBS cannot use the nixpkgs
  # default video_nr=1. OBS grabs the lowest-numbered OUTPUT-capable node, so
  # keep its device (video8) below the phone (video10). exclusive_caps=1 is
  # required for Chromium/WebRTC to enumerate the node at all.
  boot.extraModprobeConfig = ''
    options v4l2loopback devices=2 video_nr=8,10 card_label="OBS Cam","Phone Cam" exclusive_caps=1,1 max_buffers=2
  '';

  environment.systemPackages = with pkgs; [
    scrcpy # camera mode since 2.2; nixpkgs ships 5.0.1
    android-tools # adb; udev ACLs come from systemd's stock uaccess rules
    v4l-utils # v4l2-ctl for diagnostics

    (writeShellScriptBin "phonecam" ''
      case "''${1:-toggle}" in
        on | start) systemctl --user start phone-webcam.service ;;
        off | stop) systemctl --user stop phone-webcam.service ;;
        status) systemctl --user status --no-pager phone-webcam.service ;;
        *)
          if systemctl --user is-active --quiet phone-webcam.service; then
            systemctl --user stop phone-webcam.service
          else
            systemctl --user start phone-webcam.service
          fi
          ;;
      esac
    '')
  ];

  # Manual only (no wantedBy): nothing runs until `phonecam` is triggered by
  # the keybind below. scrcpy exits on unplug; the restart then idles on
  # adb wait-for-device instead of spinning.
  systemd.user.services.phone-webcam = {
    description = "Phone camera -> v4l2loopback (Phone Cam)";
    partOf = ["graphical-session.target"];
    after = ["graphical-session.target"];
    serviceConfig = {
      ExecStartPre = "${pkgs.android-tools}/bin/adb wait-for-device";
      # h264 (not h265) is scrcpy's documented lower-latency choice. The sink
      # needs /dev/video10 to exist -- it does not create it. --no-playback
      # avoids an SDL window, --no-audio avoids the phone mic echoing into your
      # speakers; use your headset mic for calls.
      ExecStart = lib.concatStringsSep " " [
        "${pkgs.scrcpy}/bin/scrcpy"
        "--video-source=camera"
        "--camera-facing=back"
        "--camera-size=1920x1080"
        "--camera-fps=30"
        "--video-codec=h264"
        "--video-bit-rate=8M"
        "--v4l2-sink=${phoneDev}"
        "--v4l2-buffer=0"
        "--no-playback"
        "--no-audio"
      ];
      Restart = "always";
      RestartSec = 3;
    };
  };
}
