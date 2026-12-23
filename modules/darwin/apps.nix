{ config, lib, ... }:
{
  imports = [ ../common/apps.nix ];
  config = lib.mkMerge [
    # 第三方 cask 来源；cleanup = "check" 会检查 tap 是否在 Brewfile 中。
    {
      homebrew.taps = [
        "nyakang/nyaterm"
        # leaf 的第三方 tap；需显式声明，cleanup = "check" 才认。
        "deepanshumishraa/tap"
      ];
    }
    # brew formula 形式的 CLI 工具与运行依赖。
    {
      homebrew.brews = [
        "mole"
        # GitNexus / LadybugDB 的 macOS 预编译库依赖 Homebrew OpenSSL。
        "openssl@3"
        # 终端 PDF/Markdown/Office 阅读与 diff/PR 审阅；nixpkgs 无包，用第三方 tap 全名避免撞 core 的同名 formula。
        "deepanshumishraa/tap/leaf"
      ];
    }
    {
      homebrew.casks = [
        # nixpkgs 的 orbstack 只从 dmg 解包 App，不安装 privileged helper；使用官方 cask。
        "orbstack"
        # 官方 Standalone .pkg 含 System Extension 与 auto_updates，nixpkgs 的 tailscale-gui 版本落后。
        "tailscale-app"
        # Karabiner 已停用：Hyper 键与 hyper 快捷键改由 Tinycast 提供。
        # 配置保留在 home/darwin/input/karabiner，需要时取消注释即可恢复。
        # "karabiner-elements"
        # Telegram 的 nixpkg 版本明显落后，使用官方 cask。
        "telegram"
        # 鼠须管；nixpkgs 没有可用的 Squirrel Darwin 包。
        "squirrel-app"
        # nixpkgs 版本落后且上游 auto_updates，使用官方 cask。
        "keycastr"
        "betterdisplay"
        "stats"
        "rustdesk"
        # nixpkgs 只有 0.10.3-beta，官方 cask 是 0.12.8 且上游 auto_updates。
        "tinycast"
        # nixpkgs 的 vscode 在 macOS 保留自动更新，会原地改写 store；使用官方 cask。
        "visual-studio-code"
        # 使用官方签名的 Zed，避免本地网络授权无法匹配；配置仍由 Home Manager 管理。
        "zed"
        # 以下应用没有可用的 Darwin nixpkg，保留官方 cask。
        "ardia"
        "motrix"
        "nyaterm"
        "apifox"
        "another-redis-desktop-manager"
        "background-music"
        "tigervnc-viewer"
      ];
    }
    # 以下软件在 nixpkgs 只支持 Linux；macOS 使用官方 cask，由 my.apps 统一开关。
    (lib.mkIf config.my.apps.clash-verge.enable {
      homebrew.casks = [ "clash-verge-rev" ];
    })
    (lib.mkIf config.my.apps.obs.enable {
      homebrew.casks = [ "obs" ];
    })
  ];
}
