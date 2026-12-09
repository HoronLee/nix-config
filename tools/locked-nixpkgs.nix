args:
let
  lock = builtins.fromJSON (builtins.readFile ../flake.lock);
  source = lock.nodes.${lock.nodes.${lock.root}.inputs.nixpkgs}.locked;
in
import (fetchTree (removeAttrs source [ "lastModified" ])) args
