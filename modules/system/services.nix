{ config, lib, pkgs, ... }:

let
  cfg = config.netscape.system.services;

  scantpaper = pkgs.scantpaper.overridePythonAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      # Pillow 13 no longer converts 32-bit integer images implicitly when
      # writing PNG. Normalize page images before generating thumbnails or
      # storing them, matching the previous 16-bit grayscale output.
      substituteInPlace scantpaper/page.py \
        --replace-fail \
          $'        if self.resolution and not isinstance(self.resolution, tuple):' \
          $'        if self.image_object.mode == "I":\n            self.image_object = self.image_object.convert("I;16")\n\n        if self.resolution and not isinstance(self.resolution, tuple):' \
        --replace-fail '    "I": 32,' $'    "I": 32,\n    "I;16": 16,'

      # A queued quit is not a completed quit. Wait for sane.exit() before the
      # next frontend test opens the same process-global SANE backend.
      substituteInPlace scantpaper/tests/test_0821_frontend_image_sane.py \
        --replace-fail \
          $'\n    thread.send("quit")\n' \
          $'\n    thread.send("quit")\n    thread.join(timeout=10)\n    assert not thread.is_alive()\n' \
        --replace-fail \
          $'\n        thread.send("quit")\n' \
          $'\n        thread.send("quit")\n        thread.join(timeout=10)\n        assert not thread.is_alive()\n'

      # Keep the assertions, but don't time out rendering 1500 text boxes or
      # running a full OCR pipeline after just two seconds on a busy builder.
      substituteInPlace scantpaper/tests/test_7_canvas.py --replace-fail \
        $'        GLib.timeout_add(2000, mlp.quit)\n        mlp.run()\n\n        # Verify it actually loaded all words' \
        $'        GLib.timeout_add_seconds(20, mlp.quit)\n        mlp.run()\n\n        # Verify it actually loaded all words'
      substituteInPlace scantpaper/tests/test_51_process_chain.py --replace-fail \
        $'    GLib.timeout_add(2000, mlp.quit)  # to prevent it hanging\n    mlp.run()\n\n    assert (\n        asserts == 4' \
        $'    GLib.timeout_add_seconds(20, mlp.quit)\n    mlp.run()\n\n    assert (\n        asserts == 4'
    '';

    # The tests use SANE's simulated scanner. Don't probe or tear down real
    # scanner drivers in the build sandbox; leave the runtime config alone.
    preCheck = (old.preCheck or "") + ''
      export FONTCONFIG_FILE=${pkgs.makeFontsConf { fontDirectories = [ pkgs.dejavu_fonts ]; }}
      export SANE_CONFIG_DIR="$TMPDIR/scantpaper-sane"
      mkdir -p "$SANE_CONFIG_DIR"
      printf 'test\n' > "$SANE_CONFIG_DIR/dll.conf"
      ln -s ${pkgs.sane-backends}/etc/sane.d/test.conf "$SANE_CONFIG_DIR/test.conf"
    '';
  });
in
{
  options.netscape.system.services = {
    printing = {
      enable = lib.mkEnableOption "CUPS printing service" // { default = true; };
    };

    scanning = {
      enable = lib.mkEnableOption "SANE scanning (eSCL) support" // { default = true; };
    };

    podman = {
      enable = lib.mkEnableOption "Podman container runtime" // { default = false; };
    };

    docker = {
      enable = lib.mkEnableOption "Docker container runtime" // { default = false; };
    };

    bluetooth = {
      enable = lib.mkEnableOption "Bluetooth";
    };

    dropbox = {
      enable = lib.mkEnableOption "Dropbox" // { default = true; };
    };
  };

  config = lib.mkMerge [
    # Default services based on host type
    {
      assertions = [
        {
          assertion = !(cfg.docker.enable && cfg.podman.enable);
          message = "Docker and Podman cannot both be enabled. Choose one container runtime.";
        }
      ];
    }

    # CUPS printing
    (lib.mkIf cfg.printing.enable {
      services.printing.enable = true;
      systemd.services.ensure-printers.enable = false;

      hardware.printers.ensurePrinters = [
        {
          name = "Canon_MF650C";
          description = "Canon MF650C Series";
          location = null;
          deviceUri = "ipp://10.0.0.103:631/ipp/print";
          model = "everywhere";
        }
      ];
      hardware.printers.ensureDefaultPrinter = "Canon_MF650C";
    })

    # SANE scanning (eSCL)
    (lib.mkIf cfg.scanning.enable {
      hardware.sane.enable = true;
      hardware.sane.disabledDefaultBackends = [ "escl" ];
      hardware.sane.extraBackends = [
        pkgs.sane-airscan
        (pkgs.writeTextDir "etc/sane.d/airscan.conf" ''
          [devices]
          "Canon_MF650C" = http://10.0.0.103:80/eSCL, escl

          [options]
          discovery = disable
        '')
      ];
      environment.systemPackages = [ scantpaper ];
    })

    # Docker
    (lib.mkIf cfg.docker.enable {
      users.users.netscape.extraGroups = ["docker"];
      virtualisation.docker.enable = true;
    })

    # Podman
    (lib.mkIf cfg.podman.enable {
      virtualisation.podman = {
        enable = true;
        # Create a `docker` alias for podman, to use it as a drop-in replacement
        dockerCompat = true;
        # Required for containers under podman-compose to be able to talk to each other.
        defaultNetwork.settings.dns_enabled = true;
      };
    })

    (lib.mkIf cfg.bluetooth.enable {
      hardware.bluetooth.enable = true;
    })

    (lib.mkIf cfg.dropbox.enable {
      environment.systemPackages = with pkgs; [
        dropbox
        dropbox-cli
      ];

      systemd.user.services.dropbox = {
          name = "dropbox";
          description = "Dropbox File Sync Daemon";
          enable = true;
          wantedBy = [ "default.target" ];
          wants = ["network-online.target"];
          after = ["network-online.target"];

          serviceConfig = {
            Type = "simple";
            ExecStart = "${pkgs.dropbox}/bin/dropbox";
            Restart = "on-failure";
            RestartSec = 5;
            PrivateTmp = true;
            ProtectSystem = "full";
            Nice = 10;
            StandardOutput = "journal";
            StandardError = "journal";
          };
      };
    })
  ];
}
