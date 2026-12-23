{
  nixpkgs,
  home-manager,
  catppuccin,
  rex,
  sops-nix,
  overlays ? [ ],
}:
{
  system,
  hostModule,
  username,
  homeModule,
}:
nixpkgs.lib.nixosSystem {
  inherit system;
  modules = [
    hostModule
    (
      { ... }:
      {
        nixpkgs.overlays = overlays;
      }
    )
    sops-nix.nixosModules.sops
    home-manager.nixosModules.home-manager
    {
      home-manager.sharedModules = [
        catppuccin.homeModules.catppuccin
        rex.homeManagerModules.default
      ];
      home-manager.extraSpecialArgs = {
        mylib = import ../lib;
      };
      home-manager.users.${username} = homeModule;
    }
  ];
}
