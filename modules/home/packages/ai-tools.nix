{ pkgs, ... }: {
  home.packages = [
    pkgs.unstable.opencode
    pkgs.unstable.claude-code
    pkgs.unstable.codex
    pkgs.beads
    pkgs.gastown
  ];
}
