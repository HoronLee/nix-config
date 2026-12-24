{ ... }:
{
  imports = [
    ./common/agents
    ./common/packages.nix
    ./common/fonts.nix
    ./common/theme.nix
    ./common/cli
    ./common/terminals/rex
    ./common/tui
    ./common/shell.nix
    ./common/ssh.nix
    ./common/editor/nvim
  ];

  home.stateVersion = "26.05";
}
