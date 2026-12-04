{ pkgs, ... }:
{
  # Enable networking
  networking.networkmanager.enable = true;
  networking.nftables = {
    enable = true;
    # 避免重载防火墙时清空 Docker / k3s / Mihomo 动态维护的规则表。
    flushRuleset = false;
  };
  # 兼容 Docker 网桥、k3s CNI 路由与 TUN 代理。
  networking.firewall.checkReversePath = "loose";
  # 系统时区。
  time.timeZone = "Asia/Shanghai";
  # Select internationalisation properties.
  i18n.defaultLocale = "zh_CN.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "zh_CN.UTF-8";
    LC_IDENTIFICATION = "zh_CN.UTF-8";
    LC_MEASUREMENT = "zh_CN.UTF-8";
    LC_MONETARY = "zh_CN.UTF-8";
    LC_NAME = "zh_CN.UTF-8";
    LC_NUMERIC = "zh_CN.UTF-8";
    LC_PAPER = "zh_CN.UTF-8";
    LC_TELEPHONE = "zh_CN.UTF-8";
    LC_TIME = "zh_CN.UTF-8";
  };
  # 启用可再分发硬件固件与微码更新。
  hardware.enableRedistributableFirmware = true;
  programs.nix-ld.enable = true;
  # 系统级软件包。
  environment.systemPackages = with pkgs; [
    # Flakes 通过 git 命令拉取其依赖项，所以必须先安装好 git
    git
    neovim
    wget
    curl
    gnumake
    just
  ];
  # 系统账户使用基础 Neovim，个人配置由 Home Manager 管理。
  environment.variables.EDITOR = "nvim";
}
