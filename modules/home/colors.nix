{ config, lib, ... }:

let
  cfg = config.netscape.home.colors;

  # Import all colorscheme definitions
  colorschemes = import ./colorschemes { inherit lib; };

  schemeType = lib.types.enum (builtins.attrNames colorschemes);
  terminalScheme = if cfg.terminalScheme == null then config.colors else colorschemes.${cfg.terminalScheme};
in
{
  options.netscape.home.colors = {
    enable = lib.mkEnableOption "color scheme configuration";

    scheme = lib.mkOption {
      type = schemeType;
      default = "burgundy-red";
      description = ''
        Global colorscheme to use across all themed applications.
        Available schemes:
        - burgundy-red: Dark burgundy/red aesthetic (original)
        - blue-matrix: Bright cyan/blue matrix-inspired theme
        - cyberpunk-neon: Vibrant cyberpunk neon theme with pinks and cyans
        - enterprise-2000: Red Hat Bluecurve early-2000s corporate look (light)
        - enterprise-2000-dark: Enterprise 2000 with navy dark surfaces (Tango accents)
        - midnight-prism: Plum-black background, warm ivory text and citrus accents
      '';
    };

    terminalScheme = lib.mkOption {
      type = lib.types.nullOr schemeType;
      default = null;
      description = "Terminal colorscheme. When unset, follow the global colorscheme.";
    };
  };

  # Expose selected colorscheme as config.colors
  options.colors = lib.mkOption {
    type = lib.types.attrs;
    default = colorschemes.${cfg.scheme};
    description = "Currently active color scheme";
  };

  options.terminalColors = lib.mkOption {
    type = lib.types.attrs;
    readOnly = true;
    default = terminalScheme // (terminalScheme.terminal or {});
    description = "Terminal palette with the scheme's terminal overrides applied.";
  };

}
