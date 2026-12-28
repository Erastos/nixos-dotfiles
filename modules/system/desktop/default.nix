{ lib, ... }: {
  imports = [
    ./plasma.nix
    ./niri.nix
    ./sway.nix
    ./steam.nix
  ];

  options.netscape.system.desktop = {
    plasma.enable = lib.mkEnableOption "KDE Plasma 6 desktop";
    sway.enable   = lib.mkEnableOption "Sway compositor";
    niri.enable   = lib.mkEnableOption "niri scrollable tiling compositor";
    niri.xwaylandPrimaryOutput = lib.mkOption {
      type = lib.types.nullOr lib.types.nonEmptyStr;
      default = null;
      example = "DP-2";
      description = "Preferred X11 primary output in Niri. Null keeps the initial primary output.";
    };
    steam.enable  = lib.mkEnableOption "Steam gaming platform";
  };
}
