{
  config,
  lib,
  pkgs,
  ...
}:
let
  package = pkgs.callPackage ../../../pkgs/flclash-oixcloud { };
  installRoot = "/usr/local/libexec/flclash-oixcloud";
  user = config.users.users.horonlee;
in
{
  config = lib.mkIf config.my.apps.flclash-oixcloud.enable {
    environment.systemPackages = [
      package
      (pkgs.makeAutostartItem {
        name = "flclash-oixcloud";
        inherit package;
        prependExtraArgs = [ "--silent-launch" ];
      })
    ];

    # 直接启动官方 Helper，不让桌面程序往 /usr/local 和 /etc 安装服务。
    systemd.services.flclash-oixcloud-helper = {
      description = "FlClash for oixCloud TUN helper";
      wantedBy = [ "multi-user.target" ];
      after = [
        "nftables.service"
        "iptables.service"
      ];
      startLimitIntervalSec = 60;
      startLimitBurst = 5;
      serviceConfig = {
        Group = user.group;
        RuntimeDirectory = "flclash-oixcloud";
        # 客户端检查 /ping 返回的真实路径，指向 Nix Store 的符号链接不会通过。
        # 只在服务的挂载命名空间中提供官方布局，不向宿主 /usr 安装文件。
        TemporaryFileSystem = "/usr:ro";
        BindReadOnlyPaths = "${package}/libexec/helper:${installRoot}";
        Restart = "on-failure";
        RestartSec = 5;
      };
      # NixOS 在激活时分配 UID/GID，Helper 按连接方的 UID 授权。
      script = ''
        FLCLASH_HELPER_OWNER_UID=$(id -u ${lib.escapeShellArg user.name})
        FLCLASH_HELPER_OWNER_GID=$(id -g ${lib.escapeShellArg user.name})
        export FLCLASH_HELPER_OWNER_UID FLCLASH_HELPER_OWNER_GID
        exec ${installRoot}/*/FlClashHelperService
      '';
    };
  };
}
