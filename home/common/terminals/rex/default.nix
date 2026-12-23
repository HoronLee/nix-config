{
  config,
  lib,
  pkgs,
  ...
}:
{
  programs.rex = {
    enable = true;
    # macOS 使用 Rex.app 自带的 CLI 和 Server。
    package = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin null;
  };

  # 只链接可写的 Lua 配置，保留各主机自己的 SSH guard 等运行时文件。
  xdg.configFile."rex/init.lua".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/projects/nix-config/home/common/terminals/rex/config/init.lua";
}
