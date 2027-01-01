{config, lib, pkgs, ...}: let
  # Flip to false to disable all fingerprint support (fprintd and PAM).
  enabled = true;

  # Open-source FocalTech FT9366 (2808:a658) driver by ilyamiro (LGPL-2.1-or-later).
  source = pkgs.fetchFromGitHub {
    owner = "ilyamiro";
    repo = "ft9366-fingerprint";
    rev = "5420cd9b7124e5a70deaae4bffedd969ae4ef91c";
    hash = "sha256-42kQ6ITiI5dY8P85jRlISPPsbOIVUU0DFjNz+GKNHn4=";
  };

  libfprintFt = pkgs.libfprint.overrideAttrs (old: {
    pname = "libfprint-ft9366";

    postPatch =
      (old.postPatch or "")
      + ''
        cp ${source}/driver/ft9366{.c,_script.h,_match.c,_match.h,_pairs.h} \
          libfprint/drivers/

        # Avoid misaligned uint64_t* cast over 44-byte-strided keypoint descriptors.
        substituteInPlace libfprint/drivers/ft9366_match.c \
          --replace-fail \
          'const uint64_t *a = (const uint64_t *) ps->kp[i].desc, *b = (const uint64_t *) pt->kp[j].desc;' \
          'uint64_t a[4], b[4]; memcpy(a, ps->kp[i].desc, sizeof a); memcpy(b, pt->kp[j].desc, sizeof b);'

        substituteInPlace libfprint/meson.build \
          --replace-fail "'nb1010' : files('drivers/nb1010.c')," \
          "'nb1010' : files('drivers/nb1010.c'),
            'ft9366' : files('drivers/ft9366.c'),"

        substituteInPlace meson.build \
          --replace-fail "'nb1010': {}," \
          "'nb1010': {},
            'ft9366': {},"

        sed -i '/\.pid = 0xa658 }/d' libfprint/fprint-list-udev-hwdb.c
        substituteInPlace libfprint/fprint-list-udev-hwdb.c \
          --replace-fail \
          '  /* https://bugs.freedesktop.org/show_bug.cgi?id=66659 */' \
          '  { .vid = 0x2808, .pid = 0xa658 },
          /* https://bugs.freedesktop.org/show_bug.cgi?id=66659 */'

        sed -i '/usb:v2808pA658/d' data/autosuspend.hwdb
      '';
  });

  fprintdPkg = pkgs.fprintd.override {libfprint = libfprintFt;};

  fingerprintPam = {
    fprintAuth = true;
    rules.auth.fprintd.args = ["timeout=5" "max-tries=3"];
  };
in {
  config = lib.mkMerge [
    {
      services.fprintd.enablePam = false;

      security.pam.services = {
        greetd.fprintAuth = false;
        login.fprintAuth = false;
        su.fprintAuth = false;
        passwd.fprintAuth = false;
        swaylock.fprintAuth = false;

        sshd = lib.mkIf config.services.openssh.enable {
          fprintAuth = false;
        };
      };
    }

    (lib.mkIf enabled {
      services.fprintd = {
        enable = true;
        package = fprintdPkg;
      };

      services.udev.extraHwdb = ''
        usb:v2808pA658*
         ID_AUTOSUSPEND=0
      '';

      services.udev.extraRules = ''
        ACTION=="add|change", SUBSYSTEM=="usb", ATTR{idVendor}=="2808", ATTR{idProduct}=="a658", TEST=="power/control", ATTR{power/control}="on"
      '';

      systemd.services.fprintd = {
        wantedBy = ["multi-user.target"];
        serviceConfig = {
          TimeoutStopSec = "3s";
          ExecStart = [
            ""
            "${fprintdPkg}/libexec/fprintd --no-timeout"
          ];
        };
      };

      powerManagement.resumeCommands = ''
        ${pkgs.systemd}/bin/systemctl --no-block try-restart fprintd.service
      '';

      security.pam.services = {
        sudo = fingerprintPam;
        polkit-1 = fingerprintPam;
      };
    })
  ];
}
