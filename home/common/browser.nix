{ pkgs, lib, ... }:
let
  chrome = pkgs.google-chrome;
  chromePath = "${chrome}/bin/google-chrome-stable";
in
{
  home.packages = [ chrome ];

  # NixOS 使用 Nix 打包的 Chrome，避免工具下载的通用 Linux 版本缺少动态库。
  home.sessionVariables = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
    AGENT_BROWSER_EXECUTABLE_PATH = chromePath;
    PUPPETEER_EXECUTABLE_PATH = chromePath;
  };
}
