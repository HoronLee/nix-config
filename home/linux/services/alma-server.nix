{
  config,
  lib,
  pkgs,
  ...
}:
let
  installDir = "${config.xdg.dataHome}/alma-server";
  # 只安装一次。官方启动器从数据目录选择更新版本，启动失败时自行回退。
  bootstrap = pkgs.writeShellApplication {
    name = "install-alma-server";
    runtimeInputs = with pkgs; [
      coreutils
      curl
      jq
      gnutar
      gzip
    ];
    text = ''
      dest=${lib.escapeShellArg installDir}
      if [[ -x "$dest/bin/alma-server" ]]; then
        exit 0
      fi

      mkdir -p "$(dirname "$dest")"
      stage=$(mktemp -d "$dest.XXXXXXXX")
      trap 'rm -rf -- "$stage"' EXIT
      cd "$stage"
      curl -fsSL --proto '=https' https://updates.alma.now/latest-server.json -o release.json
      read -r url hash < <(jq -er '
        (.tag_name | ltrimstr("v")) as $v
        | .assets[] | select(.name == "alma-server-\($v)-linux-x64.tar.gz")
        | [.browser_download_url, (.digest | capture("^sha256:(?<hex>[0-9a-f]{64})$").hex)]
        | @tsv' release.json)
      curl -fsSL --proto '=https' "$url" -o server.tar.gz
      echo "$hash  server.tar.gz" | sha256sum -c -
      mkdir server
      tar -xzf server.tar.gz --strip-components=1 -C server
      test -x server/bin/alma-server
      mv -T server "$dest"
    '';
  };
in
{
  home.sessionPath = [ "${installDir}/bin" ];

  systemd.user.services.alma-server = {
    Unit = {
      Description = "Alma Server";
      Wants = [ "network-online.target" ];
      After = [ "network-online.target" ];
    };
    Service = {
      ExecStartPre = lib.getExe bootstrap;
      ExecStart = "${installDir}/bin/alma-server";
      Environment = [
        "ALMA_TOOL_APPROVAL=ask"
        "ALMA_AUTO_UPDATE=install"
        "ALMA_BROWSER_PATH=${config.home.sessionVariables.AGENT_BROWSER_EXECUTABLE_PATH}"
      ];
      TimeoutStartSec = "10min";
      Restart = "on-failure";
      RestartSec = 30;
    };
    Install.WantedBy = [ "default.target" ];
  };
}
