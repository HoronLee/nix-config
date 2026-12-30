{
  description = "Horon's NixOS flake";
  inputs = {
    # 跟踪 nixos-unstable，具体版本由 flake.lock 锁定。
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    darwin = {
      url = "github:nix-darwin/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nur = {
      url = "github:nix-community/NUR";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    catppuccin = {
      url = "github:catppuccin/nix/main";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    rex = {
      url = "https://pkgs.superlogical.com/rex/nix/preview.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # 固定上游源码的 Magpie 打包，附 magpie.cachix.org 缓存。
    magpie = {
      url = "git+https://github.com/asnk-dev/magpie";
    };
    # CachyOS latest 内核；release 分支带二进制缓存。
    nix-cachyos-kernel = {
      url = "git+https://github.com/xddxdd/nix-cachyos-kernel?ref=release";
    };
    # 基于 age 的声明式密钥管理。
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs =
    {
      nixpkgs,
      home-manager,
      nur,
      catppuccin,
      rex,
      magpie,
      nix-cachyos-kernel,
      darwin,
      sops-nix,
      ...
    }:
    let
      mkNixosHost = import ./lib/mkNixosHost.nix {
        inherit
          nixpkgs
          home-manager
          catppuccin
          rex
          sops-nix
          ;
        overlays = [
          nix-cachyos-kernel.overlays.pinned
          nur.overlays.default
          (import ./pkgs/magpie { inherit magpie; })
        ];
      };
      mkDarwinHost = import ./lib/mkDarwinHost.nix {
        inherit
          home-manager
          darwin
          catppuccin
          rex
          ;
      };
    in
    {
      nixosConfigurations = {
        # nixos-vm 已停用；host 文件保留作存档，入口不再求值。
        # nixos-vm = mkNixosHost {
        #   system = "x86_64-linux";
        #   hostModule = ./hosts/x86_64-linux/nixos-vm;
        #   username = "horonlee";
        #   homeModule = ./home/profiles/linux-desktop-niri.nix;
        # };
        dell-r430 = mkNixosHost {
          system = "x86_64-linux";
          hostModule = ./hosts/x86_64-linux/dell-r430;
          username = "horonlee";
          homeModule = ./home/profiles/linux-server.nix;
        };
        dell-t7810 = mkNixosHost {
          system = "x86_64-linux";
          hostModule = ./hosts/x86_64-linux/dell-t7810;
          username = "horonlee";
          homeModule = ./home/profiles/linux-desktop-niri.nix;
        };
      };
      darwinConfigurations = {
        mbp-m2pro = mkDarwinHost {
          system = "aarch64-darwin";
          hostModule = ./hosts/aarch64-darwin/mbp-m2pro;
          username = "horonlee";
          homeModule = ./home/profiles/darwin.nix;
        };
      };
    };
}
