{ pkgs, ... }:
{
  # 常驻网关；单元名与上游 `magpie daemon` 一致，app 页面能读到它的状态。
  # 不要再用 `magpie daemon install`：它会写同一个用户单元路径。
  home.packages = [ pkgs.magpie-cli ];

  systemd.user.services.magpie = {
    Unit = {
      Description = "magpie gateway";
      Wants = [ "network-online.target" ];
      After = [ "network-online.target" ];
    };
    Service = {
      ExecStart = "${pkgs.magpie-cli}/bin/magpie-cli serve";
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install.WantedBy = [ "default.target" ];
  };
}
