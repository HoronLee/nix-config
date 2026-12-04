{ pkgs, ... }:
{
  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users."horonlee" = {
    isNormalUser = true;
    description = "HoronLee";
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
    shell = pkgs.fish;
    # 用户管理器开机启动并在注销后继续运行，magpie gateway 等用户服务随开机启动。
    linger = true;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHqwD3dxo4rb4XSVcec42OBNjXZq0/au58YV3RwvPBDk horonlee@foxmail.com"
    ];
  };

  programs.fish.enable = true;
}
