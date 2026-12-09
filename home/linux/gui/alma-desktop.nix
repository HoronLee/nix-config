{ pkgs, ... }:
let
  alma = pkgs.callPackage ../../../pkgs/alma-desktop { };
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
      ExecStart = "${alma}/bin/alma";
      Environment = [
        "ALMA_DATA_DIR=%h/.local/share/alma"
        "ALMA_PORT=23001"
        "ALMA_TOOL_APPROVAL=ask"
        "ALMA_AUTO_UPDATE=0"
      ];
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
