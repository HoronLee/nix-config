{ pkgs, ... }:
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
}
