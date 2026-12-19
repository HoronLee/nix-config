{ ... }:
{
  # 全机共用个人 age 私钥（由使用者放到 root 只读路径），不从 SSH host key 派生。
  sops.age = {
    keyFile = "/var/lib/sops-nix/key.txt";
    sshKeyPaths = [ ];
  };

  systemd.tmpfiles.rules = [
    "d /var/lib/sops-nix 0700 root root -"
  ];
}
