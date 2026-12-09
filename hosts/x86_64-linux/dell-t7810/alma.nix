{ pkgs, ... }:
let
  alma = pkgs.callPackage ../../../pkgs/alma-desktop { };
in
{
  # Alma 用 dlopen 加载桌面库；GTK、WebKitGTK 4.1 和 libsoup 3 已在桌面层提供。
  programs.nix-ld.libraries = with pkgs; [
    cairo
    pango
    libepoxy
    libsecret
    libayatana-appindicator
    gtk-layer-shell
    stdenv.cc.cc.lib
  ];

  home-manager.users.horonlee = {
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
  };
}
