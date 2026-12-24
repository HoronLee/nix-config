{
  config,
  lib,
  pkgs,
  ...
}:
let
  # Sigstore 要求 TLS 1.3，旧版 mise 在 macOS 上默认使用仅支持 TLS 1.2 的 Secure Transport。
  # https://github.com/NixOS/nixpkgs/pull/605148
  mise =
    if pkgs.stdenv.hostPlatform.isDarwin && lib.versionOlder pkgs.mise.version "2026.12.2" then
      pkgs.mise.overrideAttrs (
        final: old: {
          cargoBuildNoDefaultFeatures = true;
          cargoBuildFeatures = [
            "rustls-native-roots"
            "self_update"
            "vfox/vendored-lua"
          ];
          cargoCheckNoDefaultFeatures = true;
          cargoCheckFeatures = final.cargoBuildFeatures;
          cargoTestFlags = lib.remove "--all-features" old.cargoTestFlags;
        }
      )
    else
      pkgs.mise;
in
{
  home.packages = [ mise ];

  # 保留全局配置的可写性，内容通过 Git 同步。
  xdg.configFile."mise/config.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/projects/nix-config/home/common/cli/mise/config.toml";
}
