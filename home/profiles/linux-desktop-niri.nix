{ pkgs, ... }:
{
  imports = [
    ../gui.nix
    ../linux
    ../linux/gui
    (import ../linux/services/magpie.nix pkgs.magpie-app)
    ../linux/desktops/niri-noctalia.nix
    ../linux/im/rime
  ];
}
