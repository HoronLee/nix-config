{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.my.frpc;
  tomlFormat = pkgs.formats.toml { };
  useDefaultSops = cfg.tokenFile == null;
  effectiveTokenFile = if useDefaultSops then config.sops.secrets."frp/token".path else cfg.tokenFile;
in
{
  options.my.frpc = {
    enable = lib.mkEnableOption "frpc client";

    tokenFile = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "自定义裸 frp token 文件路径；留空时默认由 sops-nix 从 secrets/frp.yaml 解密。";
    };

    proxies = lib.mkOption {
      type = lib.types.listOf tomlFormat.type;
      default = [ ];
      description = "当前主机暴露的 [[proxies]] 列表。";
    };

    settings = lib.mkOption {
      type = tomlFormat.type;
      default = { };
      description = "额外或覆盖的 frpc TOML 配置。";
    };
  };

  config = lib.mkIf cfg.enable {
    sops.secrets."frp/token" = lib.mkIf useDefaultSops {
      sopsFile = ../../secrets/frp.yaml;
      key = "token";
      restartUnits = [ "frp.service" ];
    };

    services.frp.instances."" = {
      enable = true;
      role = "client";
      settings = lib.mkMerge [
        (
          {
            user = lib.mkDefault config.networking.hostName;
            serverAddr = lib.mkDefault "wrtv4.horon.top";
            serverPort = lib.mkDefault 7000;
            auth = {
              method = lib.mkDefault "token";
              tokenSource = {
                type = lib.mkDefault "file";
                file.path = lib.mkDefault "{{ .Envs.CREDENTIALS_DIRECTORY }}/token";
              };
            };
          }
          // lib.optionalAttrs (cfg.proxies != [ ]) {
            proxies = cfg.proxies;
          }
        )
        cfg.settings
      ];
    };

    systemd.services.frp = {
      unitConfig.ConditionPathExists = effectiveTokenFile;
      serviceConfig.LoadCredential = "token:${effectiveTokenFile}";
    };

    # 仅在手动指定非 /run/secrets 路径时创建父目录，避免改写 sops-nix 的目录权限。
    systemd.tmpfiles.rules =
      lib.mkIf (!useDefaultSops && !(lib.hasPrefix "/run/secrets" effectiveTokenFile))
        [
          "d ${dirOf effectiveTokenFile} 0700 root root -"
        ];
  };
}
