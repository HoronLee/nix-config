{ ... }:
{
  imports = [
    ./packages.nix
    ./services/magpie.nix
  ];
  # 无桌面会话时，OMP 渲染 SVG 也需要用户字体。
  fonts.fontconfig.enable = true;
  # 文件管理示例，暂不启用。
  # home.file.".config/i3/wallpaper.jpg".source = ./wallpaper.jpg;
  # home.file.".config/i3/scripts" = {
  #   source = ./scripts;
  #   recursive = true;
  #   executable = true;
  # };
  # home.file.".xxx".text = ''
  #   xxx
  # '';
  # X11 DPI 设置示例，暂不启用。
  # xresources.properties = {
  #   "Xcursor.size" = 16;
  #   "Xft.dpi" = 172;
  # };
}
