{ lib, ... }:
{
  options.my.apps = {
    clash-verge.enable = lib.mkEnableOption "Clash Verge Rev";
    flclash-oixcloud.enable = lib.mkEnableOption "FlClash for oixCloud";
    ghostty.enable = lib.mkEnableOption "Ghostty";
    obs.enable = lib.mkEnableOption "OBS Studio";
    steam.enable = lib.mkEnableOption "Steam";
  };
}
