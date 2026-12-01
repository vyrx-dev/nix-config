# Phone as a low-latency webcam: CMF Phone 1 (Android 16) --USB--> scrcpy
# camera mode --> v4l2loopback, so Meet/Zoom/Discord/OBS see "Phone Cam" as a
# normal UVC camera (no browser plugin, no portal, no proprietary app).
#
# Nothing OS lacks Android's native "Device as webcam" (UVC gadget) support,
# so scrcpy camera mode is the only way to get 1080p with manual bitrate.
# USB only: wireless adb adds jitter and battery drain for zero convenience.
{ pkgs, config, lib, ... }:
let
  phoneDev = "/dev/video10";
in {
  boot.kernelModules = ["v4l2loopback"];
  boot.extraModulePackages = [config.boot.kernelPackages.v4l2loopback];

  # video8 = OBS virtual camera, video10 = phone. The built-in webcam owns
  # video0/1, so OBS cannot use the nixpkgs default video_nr=1 here; OBS grabs
  # the lowest-numbered OUTPUT node, so keep its device below the phone.
  # exclusive_caps=1 is required for Chromium/WebRTC to enumerate the node.
  boot.extraModprobeConfig = ''
    options v4l2loopback devices=2 video_nr=8,10 card_label="OBS Cam","Phone Cam" exclusive_caps=1,1 max_buffers=2
  '';

  environment.systemPackages = with pkgs; [
    scrcpy
    android-tools
    v4l-utils
    psmisc # fuser, used to wait until OBS releases the loopback

    (writeShellScriptBin "phonecam" ''
      stop_all() { systemctl --user stop phone-webcam@front phone-webcam@back 2>/dev/null || true; }

      # Exact match: "inactive" contains the substring "active".
      is_on() {
        local st
        st=$(systemctl --user show -p ActiveState --value "$1" 2>/dev/null)
        [[ "$st" == "active" || "$st" == "activating" ]]
      }

      case "''${1:-toggle}" in
        front | back)
          # Single v4l2 device: stop the other camera before starting this one.
          stop_all
          systemctl --user start --no-block "phone-webcam@$1"
          ;;
        off | stop)
          stop_all
          ;;
        record)
          # Record the camera straight to ~/Videos (Ctrl+C to stop).
          facing="''${2:-back}"
          stop_all
          exec ${scrcpy}/bin/scrcpy \
            --video-source=camera --camera-facing="$facing" \
            --camera-size=1920x1080 --camera-fps=30 \
            --video-codec=h264 --video-bit-rate=20M \
            --no-playback --no-audio \
            --record="$HOME/Videos/phonecam-$(date +%Y-%m-%d_%H-%M-%S).mp4" \
            --record-format=mp4
          ;;
        status)
          systemctl --user status --no-pager phone-webcam@front phone-webcam@back 2>/dev/null || true
          ;;
        *)
          # "activating" counts as on: the unit may be waiting for OBS to
          # release the loopback before scrcpy can attach.
          if is_on phone-webcam@front || is_on phone-webcam@back; then
            stop_all
          else
            systemctl --user start --no-block phone-webcam@back
          fi
          ;;
      esac
    '')
  ];

  # Manual only (no wantedBy): started by `phonecam` (Mod+Alt+C / Mod+Alt+F).
  # `%i` is the camera facing. scrcpy exits on unplug; the restart idles on
  # adb wait-for-device instead of spinning.
  systemd.user.services."phone-webcam@" = {
    description = "Phone %i camera -> v4l2loopback (Phone Cam)";
    partOf = ["graphical-session.target"];
    serviceConfig = {
      # Wait for the phone, then for whoever already has the loopback open
      # (OBS keeps fds on it). scrcpy cannot attach while a consumer holds it.
      ExecStartPre = "${pkgs.bash}/bin/bash -c '${pkgs.android-tools}/bin/adb wait-for-device; while ${pkgs.psmisc}/bin/fuser -s ${phoneDev} 2>/dev/null; do sleep 1; done'";
      # h264 is scrcpy's lower-latency codec; 20M is transparent for 1080p30
      # and still trivial for USB 2.0 (~2.5 MB/s).
      ExecStart = lib.concatStringsSep " " [
        "${pkgs.scrcpy}/bin/scrcpy"
        "--video-source=camera"
        "--camera-facing=%i"
        "--camera-size=1920x1080"
        "--camera-fps=30"
        "--video-codec=h264"
        "--video-bit-rate=20M"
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
