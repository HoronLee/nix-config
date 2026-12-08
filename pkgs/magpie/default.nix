# 通过 overlay 暴露上游 flake 的 CLI 与桌面包。
{ magpie }:
final: _prev:
let
  system = final.stdenv.hostPlatform.system;
  packages = magpie.packages.${system};
in
{
  magpie-cli = packages.magpie-cli;

  # appdir.Launcher() 在 Nix profile 中查找 magpie，因此由 wrapper
  # 设置 MAGPIE_EXECUTABLE，显式指向 magpie-app 的包装入口。
  magpie-app = packages.magpie-app.overrideAttrs (old: {
    preFixup = (old.preFixup or "") + ''
      gappsWrapperArgs+=(--set MAGPIE_EXECUTABLE "$out/bin/magpie-app")
    '';
  });
}
