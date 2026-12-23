# hardware-configuration.nix 由装机时的 nixos-generate-config 生成；
# 生成前不要在 flake.nix 中注册此 host。
{ ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../../../modules/nixos/system
    ../../../modules/nixos/docker.nix
    ../../../modules/nixos/k3s.nix
    ../../../modules/nixos/server.nix
  ];
  networking.hostName = "dell-r430";
  home-manager.users.horonlee.services.rex = {
    enable = true;
    tailscale = {
      enable = true;
      hostname = "pe-r430-rex";
    };
  };
  system.stateVersion = "26.05";
  # UEFI + systemd-boot。
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  # 限制启动菜单代次数量及对应的启动分区文件。
  boot.loader.systemd-boot.configurationLimit = 10;
}
