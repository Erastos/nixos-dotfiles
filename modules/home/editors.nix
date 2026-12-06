{ config, lib, pkgs, ... }:

let
  cfg = config.netscape.home.editors;

  tmuxPalette = {
    catppuccin-mocha = {
      base = "#181825";
      surface = "#313244";
      text = "#cdd6f4";
      muted = "#a6adc8";
      accent = "#b4befe";
      prefix = "#f9e2af";
      onAccent = "#11111b";
    };
    catppuccin-macchiato = {
      base = "#1e2030";
      surface = "#363a4f";
      text = "#cad3f5";
      muted = "#a5adcb";
      accent = "#b7bdf8";
      prefix = "#eed49f";
      onAccent = "#181926";
    };
    catppuccin-frappe = {
      base = "#292c3c";
      surface = "#414559";
      text = "#c6d0f5";
      muted = "#a5adce";
      accent = "#babbf1";
      prefix = "#e5c890";
      onAccent = "#232634";
    };
    catppuccin-latte = {
      base = "#e6e9ef";
      surface = "#ccd0da";
      text = "#4c4f69";
      muted = "#5c5f77";
      accent = "#8839ef";
      prefix = "#d20f39";
      onAccent = "#ffffff";
    };
    dracula = {
      base = "#282a36";
      surface = "#44475a";
      text = "#f8f8f2";
      muted = "#bfc6df";
      accent = "#bd93f9";
      prefix = "#f1fa8c";
      onAccent = "#282a36";
    };
  }.${cfg.tmuxTheme};

  tmuxWindowLabel = " #I #{=/20/…:window_name}#{?window_zoomed_flag, Z,} ";
in
{
  options.netscape.home.editors = {
    enable = lib.mkEnableOption "editor configuration (Neovim and Tmux)" // { default = true; };
    theme = lib.mkOption {
      type = lib.types.str;
      default = "tokyonight";
    };
    tmuxTheme = lib.mkOption {
      type = lib.types.enum [ "catppuccin-mocha" "catppuccin-macchiato" "catppuccin-frappe" "catppuccin-latte" "dracula" ];
      default = "catppuccin-mocha";
      description = "Color palette for the tmux status bar and interface.";
    };
  };

  config = lib.mkIf cfg.enable {
    # Neovim
    programs.zsh.envExtra = ''
      export EDITOR="nvim"
      export NVIM_THEME="${cfg.theme}"
    '';

    programs.neovim = {
      enable = true;
      package = pkgs.unstable.neovim-unwrapped;
      withRuby = false;
      withPython3 = false;
    };

    # HM 26.05 switched from init.vim to init.lua; override so it doesn't
    # clobber the hand-managed config at ~/.config/nvim/init.lua.
    xdg.configFile."nvim/init.lua" = lib.mkForce { enable = false; };

    home.packages = [
      pkgs.nodejs_24
      pkgs.go
      pkgs.tree-sitter
    ];

    # Tmux
    programs.tmux = {
      enable = true;
      prefix = "C-a";
      keyMode = "emacs";
      historyLimit = 10000;
      extraConfig = ''
        # Terminal color support
        set -g default-terminal "tmux-256color"
        set -ga terminal-overrides ",*256col*:RGB"

        # Faster escape (critical for Neovim)
        set -sg escape-time 10

        # Mouse support
        set -g mouse on

        # Reload configuration
        bind R source-file ~/.config/tmux/tmux.conf \; display-message "Config reloaded!"

        # Send C-a to shell when pressed twice
        bind C-a send-keys C-a

        # Split panes using | and - (inherit current path)
        bind | split-window -h -c "#{pane_current_path}"
        bind - split-window -v -c "#{pane_current_path}"
        unbind '"'
        unbind %

        # New window inherits current path
        bind c new-window -c "#{pane_current_path}"

        # Pane navigation
        bind h select-pane -L
        bind l select-pane -R
        bind k select-pane -U
        bind j select-pane -D

        # Pane resizing (repeatable)
        bind -r H resize-pane -L 5
        bind -r J resize-pane -D 5
        bind -r K resize-pane -U 5
        bind -r L resize-pane -R 5

        # Window cycling (repeatable)
        bind -r C-h previous-window
        bind -r C-l next-window

        # Copy mode
        bind -T copy-mode C-u send -X page-up
        bind -T copy-mode C-f send -X page-down
        bind -T copy-mode v send -X begin-selection
        bind -T copy-mode y send -X copy-selection-and-cancel

        # C-u enters copy mode at page-up (no prefix needed)
        bind C-u copy-mode -u

        # fzf popup bindings
        bind f display-popup -E "zsh -i -c tms"
        bind g display-popup -E "zsh -i -c fs"

        # Status bar: session and windows on the left, Git and clock on the right
        set -g status-position bottom
        set -g status-justify left
        set -g status-interval 5
        set -g status-style "bg=${tmuxPalette.base},fg=${tmuxPalette.text}"
        set -g status-left-length 24
        set -g status-right-length 52
        set -g status-left '#[fg=${tmuxPalette.text},bg=${tmuxPalette.surface},bold]#{?client_prefix,#[fg=${tmuxPalette.onAccent}]#[bg=${tmuxPalette.prefix}],} #{=/18/…:session_name} #[default] '
        set -g window-status-separator " "
        set -g window-status-style "fg=${tmuxPalette.muted}"
        set -g window-status-current-style "fg=${tmuxPalette.onAccent},bg=${tmuxPalette.accent},bold"
        set -g window-status-format '${tmuxWindowLabel}'
        set -g window-status-current-format '${tmuxWindowLabel}'
        setw -g automatic-rename on
        set -g status-right '#[fg=${tmuxPalette.accent}]#(git -C #{q:pane_current_path} branch --show-current 2>/dev/null | sed -E "s/^(.{24}).+/\1…/;s/^/ git:/;s/$/ /")#[fg=${tmuxPalette.muted}] %a %b %d #[fg=${tmuxPalette.text},bg=${tmuxPalette.surface},bold] %H:%M '

        # Pane borders, messages, and transient UI
        set -g pane-border-style "fg=${tmuxPalette.surface}"
        set -g pane-active-border-style "fg=${tmuxPalette.accent}"
        set -g message-style "fg=${tmuxPalette.text},bg=${tmuxPalette.surface}"
        set -g message-command-style "fg=${tmuxPalette.text},bg=${tmuxPalette.surface}"
        set -g mode-style "fg=${tmuxPalette.onAccent},bg=${tmuxPalette.accent},bold"
        set -g menu-selected-style "fg=${tmuxPalette.onAccent},bg=${tmuxPalette.accent},bold"
        set -g clock-mode-colour "${tmuxPalette.accent}"
        set -g popup-style "fg=${tmuxPalette.text},bg=${tmuxPalette.base}"
        set -g popup-border-style "fg=${tmuxPalette.surface}"
      '';
    };
  };
}
