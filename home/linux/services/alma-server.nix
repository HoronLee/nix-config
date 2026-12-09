{
  config,
  lib,
  pkgs,
  ...
}:
let
  # 用户单元不会经过登录 shell；展开 home.sessionPath 里的 $HOME。
  path = map (lib.replaceStrings [ "$HOME" ] [ config.home.homeDirectory ]) config.home.sessionPath;
in
{
  home.packages = [ pkgs.alma-server ];

  systemd.user.services.alma-server = {
    Unit = {
      Description = "Alma Server";
      Wants = [ "network-online.target" ];
      After = [ "network-online.target" ];
    };
    Service = {
      ExecStart = "${pkgs.alma-server}/bin/alma-server";
      WorkingDirectory = "${config.home.homeDirectory}/projects";
      Environment = [
        "PATH=${lib.concatStringsSep ":" (path ++ [ "/run/current-system/sw/bin" ])}"
        "ALMA_DATA_DIR=${config.xdg.dataHome}/alma"
        "ALMA_PORT=23001"
        "ALMA_TOOL_APPROVAL=ask"
        "ALMA_AUTO_UPDATE=0"
      ];
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install.WantedBy = [ "default.target" ];
  };
}
