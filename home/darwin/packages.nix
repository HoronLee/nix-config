{ pkgs, ... }:
{
  home.packages = with pkgs; [
    cocoapods
    macism
    pngpaste
    xcodegen
  ];
}
