{ pkgs, ... }:
{
  imports = [
    ../core.nix
    ../linux
    ../linux/services/alma-server.nix
    (import ../linux/services/magpie.nix pkgs.magpie-cli)
  ];
}
