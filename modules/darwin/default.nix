{ pkgs, ... }:
let
  # 使用 CERNET MirrorZ 动态调度站加速 Homebrew 本体、JSON API 与 Bottle 下载。
  homebrewMirrorEnv = {
    HOMEBREW_BREW_GIT_REMOTE = "https://mirrors.cernet.edu.cn/homebrew/brew.git";
    HOMEBREW_API_DOMAIN = "https://mirrors.cernet.edu.cn/homebrew-bottles/api";
    HOMEBREW_BOTTLE_DOMAIN = "https://mirrors.cernet.edu.cn/homebrew-bottles";
  };
in
{
  imports = [
    ../common/home-manager.nix
    ../common/nix.nix
    ./apps.nix
  ];
  # 由 nix-darwin 初始化 Fish 环境，避免 macOS 登录时重排 Nix PATH。
  programs.fish.enable = true;
  environment.shells = [ pkgs.fish ];
  # 注入系统环境变量，使 Fish/Zsh/Bash 手动调用 brew 时统一走镜像。
  environment.variables = homebrewMirrorEnv;
  # sudo 的密码提示走 PAM，与具体 shell 无关：开启后 fish 里的 sudo 直接弹指纹。
  security.pam.services.sudo_local = {
    touchIdAuth = true;
    # tmux 中的 sudo 会脱离登录 bootstrap session，重新挂回后指纹才可用。
    reattach = true;
  };
  # 所有 Darwin 主机统一使用已有 Homebrew；Nix 重建不升级 brew 包。
  homebrew = {
    enable = true;
    enableFishIntegration = true;
    onActivation = {
      autoUpdate = false;
      upgrade = false;
      cleanup = "check";
      # 激活阶段的 brew bundle 在 sudo 下执行，不继承 shell 变量，需显式传入镜像环境变量。
      extraEnv = homebrewMirrorEnv;
    };
  };
}
