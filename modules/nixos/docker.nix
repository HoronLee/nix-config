{ pkgs, ... }:
{
  virtualisation.docker = {
    enable = true;
    enableOnBoot = true;
    # 定期清理超过 7 天未使用的容器镜像与 BuildKit 构建缓存（默认不触碰数据卷）。
    autoPrune = {
      enable = true;
      dates = "weekly";
      persistent = true;
      flags = [
        "--all"
        "--filter=until=168h"
      ];
    };
  };

  users.users.horonlee.extraGroups = [ "docker" ];

  environment.systemPackages = with pkgs; [
    docker-compose
    docker-buildx
  ];

  # Docker CLI 只搜索内置插件目录；Nix 包把 compose/buildx 放在 libexec。
  environment.sessionVariables.DOCKER_CLI_PLUGIN_EXTRA_DIRS = "${pkgs.docker-compose}/libexec/docker/cli-plugins:${pkgs.docker-buildx}/libexec/docker/cli-plugins";

  # 放行 Docker 默认桥与 Compose 自定义桥访问宿主机端口（如本地网关回连开发服务）。
  networking.firewall.extraInputRules = ''
    iifname { "docker0", "br-*" } accept
  '';
}
