{ pkgs, ... }:
let
  alma = pkgs.callPackage ../../../pkgs/alma-desktop { };
in
{
  home.packages = [ alma ];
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
