{ config, pkgs, ... }:
{
  home.packages = with pkgs; [
    cocoapods
    macism
    pngpaste
    xcodegen

    # 让 Codex 的 hook 通过 Nix 用户 profile 找到 mise 管理的 RTK。
    (linkFarm "rtk-mise-shim" [
      {
        name = "bin/rtk";
        path = "${config.xdg.dataHome}/mise/shims/rtk";
      }
    ])
  ];
}
