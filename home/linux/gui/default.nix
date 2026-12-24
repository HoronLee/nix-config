{ ... }:
{
  imports = [
    ./packages.nix
    ./alma-desktop.nix
    ./magpie.nix
    ./obs.nix
    ./wayvnc.nix
    ../tui/yazi.nix
  ];
}
