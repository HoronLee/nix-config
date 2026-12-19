{ config, pkgs, ... }:
{
  catppuccin.fish.enable = false;
  catppuccin.starship.enable = false;

  xdg.configFile."fish/themes/catppuccin.theme".source =
    pkgs.runCommand "fish-catppuccin.theme" { }
      ''
        {
          printf '%s\n' '[light]'
          cat "${config.catppuccin.sources.fish}/static/catppuccin-latte.theme"
          printf '%s\n' '[dark]'
          cat "${config.catppuccin.sources.fish}/static/catppuccin-mocha.theme"
          printf '%s\n' '[unknown]'
          cat "${config.catppuccin.sources.fish}/static/catppuccin-mocha.theme"
        } > "$out"
      '';

  programs.fish = {
    enable = true;
    shellAliases = {
      c = "clear";
      gssh = "ghostty +ssh --";
      kssh = "kitty +kitten ssh";
    };
    interactiveShellInit = ''
      fish_vi_key_bindings
      fish_config theme choose catppuccin
      set -g fish_greeting
      mise activate fish | source
    '';
    shellInitLast = ''
      if test -n "$REX_BIN_DIR"
        fish_add_path --path --prepend --move "$REX_BIN_DIR"
      end
    '';
  };

  programs.bash.enable = true;
  programs.starship.enable = true;

  # 统一 sops CLI 读取 age 私钥的路径。
  home.sessionVariables.SOPS_AGE_KEY_FILE = "${config.home.homeDirectory}/.config/sops/age/keys.txt";
}
