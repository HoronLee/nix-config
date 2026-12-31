# 通过 overlay 暴露上游 flake 的 CLI 与桌面包。
{ magpie }:
final: _prev:
let
  system = final.stdenv.hostPlatform.system;
  packages = magpie.packages.${system};
  cli = packages.magpie-cli;
  app = packages.magpie-app;
in
{
  # 复用上游 CLI 和 Bun 环境，避免把 .magpie-cli-wrapped 写入 MCP 配置。
  # Launcher() 只在 profile 中查找名为 magpie 的入口，供升级后继续使用。
  magpie-cli =
    final.runCommand cli.name
      {
        inherit (cli) pname version meta;
        nativeBuildInputs = [ final.makeWrapper ];
      }
      ''
        makeWrapper ${final.lib.getExe cli} "$out/bin/magpie-cli" \
          --set MAGPIE_EXECUTABLE "$out/bin/magpie-cli"
        ln -s magpie-cli "$out/bin/magpie"
      '';

  # 保留上游 App 的 Cachix 缓存，只在外层指定 Launcher() 使用的桌面入口。
  magpie-app = final.symlinkJoin {
    inherit (app) pname version meta;
    paths = [ app ];
    nativeBuildInputs = [ final.makeWrapper ];
    postBuild = ''
      wrapProgram "$out/bin/magpie-app" --set MAGPIE_EXECUTABLE "$out/bin/magpie-app"
      ln -s magpie-app "$out/bin/magpie"
    '';
  };
}
