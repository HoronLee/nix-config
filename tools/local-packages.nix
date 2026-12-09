{
  system ? builtins.currentSystem,
}:
let
  pkgs = import ./locked-nixpkgs.nix {
    inherit system;
    config.allowUnfreePredicate =
      pkg:
      builtins.elem (pkgs.lib.getName pkg) [
        "alma-desktop"
        "alma-server"
      ];
  };
in
# Register versioned packages here. Each lives at pkgs/<name>/default.nix.
builtins.listToAttrs (
  map
    (name: {
      inherit name;
      value = pkgs.callPackage (../pkgs + "/${name}") { };
    })
    [
      "alma-desktop"
      "alma-server"
      "nyaterm"
    ]
)
// {
  grammar-model = import ../home/common/im/rime/grammar-model.nix { inherit pkgs; };
}
