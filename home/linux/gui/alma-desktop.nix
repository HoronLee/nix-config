{ lib, pkgs, ... }:
let
  alma = pkgs.nur.repos.MCSeekeri.alma;
in
{
  # Alma 在 Wayland 下调用 grim 抓屏、wtype 输入按键和文字。
  home.packages = [
    alma
    pkgs.grim
    pkgs.wtype
  ];
  systemd.user.services.alma-desktop = {
    Unit = {
      Description = "Alma Desktop";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session-pre.target" ];
    };
    Service = {
      ExecStart = lib.getExe alma;
      Environment = [
        "ALMA_PORT=23001"
        "ALMA_TOOL_APPROVAL=ask"
        "ALMA_AUTO_UPDATE=0"
      ];
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
