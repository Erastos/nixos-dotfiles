{ config, lib, pkgs, ... }: {
  options.netscape.system.nh.clean.enable =
    lib.mkEnableOption "scheduled Nix store cleanup with nh";

  config = {
    nix.settings = {
      experimental-features = [ "nix-command" "flakes" ];
      max-jobs              = "auto";
      cores                 = 0;
      auto-optimise-store   = true;
    };
    nix.package = pkgs.unstable.lix;
    programs.nh = {
      enable = true;
      clean.enable = config.netscape.system.nh.clean.enable;
      clean.extraArgs = "--keep-since 4d --keep 3";
      flake = "/home/netscape/nixos-dotfiles/";
    };
  };
}
