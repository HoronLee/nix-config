# Modules

系统层模块，按平台和职责分组。

```text
modules/
├── common/
│   ├── apps.nix             # 有平台差异的应用开关
│   └── nix.nix              # Linux 与 macOS 共用的 Nix/nixpkgs 设置
├── nixos/
│   ├── system/              # base、nix、user、ssh、sops
│   ├── desktop/             # services、firefox、niri、greeter、input-method
│   ├── apps.nix             # NixOS 侧应用安装
│   ├── docker.nix           # Docker Engine、Compose、Buildx
│   ├── frpc.nix             # 按需启用的 frpc 客户端（my.frpc）
│   ├── server.nix           # 服务器通用项
│   └── server/mihomo/       # Mihomo 服务
└── darwin/
    ├── default.nix          # Darwin 公共入口：Homebrew 策略
    └── apps.nix             # macOS cask 与差异实现
```

## Common

- `nix.nix` 统一开启 `allowUnfree` 和 `nix-command`、`flakes`。
- `auto-allocate-uids`、`configurable-impure-env`、`cache.lantian.pub/lantian`（`nix-cachyos-kernel` 的上游缓存）属于 NixOS 专属设置，留在 `nixos/system/nix.nix`。

## NixOS

- `system/default.nix` 聚合 `common/nix.nix`、`base.nix`、`nix.nix`、`user.nix`、`ssh.nix`、`sops.nix` 与可选的 `frpc.nix`。
- `sops.nix` 统一将 NixOS 解密密钥指向 `/var/lib/sops-nix/key.txt`（全机共用个人 age 私钥，不从 SSH host key 派生）。
- `desktop/default.nix` 聚合桌面服务、Firefox、Niri、输入法和 Magpie 运行支持，并设置 `TERMINAL`；`greeter.nix` 单独导入，服务器不会启动图形登录。
- `desktop/magpie.nix` 追加 Magpie 所需的图形 `nix-ld` 库；公共层只启用基础 `nix-ld`。Linux profile 通过 `home/linux/services/magpie.nix` 安装桌面版或 CLI 并启用网关。
- `apps.nix` 实现需要 NixOS 集成的应用，例如 `programs.steam`。
- `base.nix` 开启可再分发固件；`server.nix` 放服务器通用项（`smartd`），并导入 `server/mihomo`。
- `frpc.nix` 提供 `my.frpc` 选项（默认关闭）；启用后注册 `frp.service`，默认由 `sops-nix` 解密 `secrets/frp.yaml` 并通过 systemd `LoadCredential` 传入（也可用 `my.frpc.tokenFile` 覆盖；文件不存在时自动跳过 unit）。
- `lib/mkNixosHost.nix` 组合系统、`sops-nix` 与 Home Manager；`nix-cachyos-kernel` 和 Magpie 的 overlay 由 `flake.nix` 传入，内核仍由各 host 的 `boot.kernelPackages` 选择。

## Darwin

- `default.nix` 是所有 Darwin 主机共用的入口，导入 `common/nix.nix`，启用系统 Fish 集成和 Homebrew（通过 `environment.variables` 与 `homebrew.onActivation.extraEnv` 统一配置 CERNET 镜像）；activation 不自动更新或升级 brew 包。
- `programs.fish.enable` 负责加载 nix-darwin 系统环境，防止登录 Fish 将 macOS 自带命令排到 Nix profile 前面。Home Manager 管交互设置和用户路径，不补写系统 PATH。
- `apps.nix` 声明 cask；`homebrew.enable` 只调用已有 `brew`，不会安装 Homebrew 本体。
- `nix-homebrew` 未引入；brew 包更新继续手动执行 `brew upgrade`。
- `system.primaryUser` 由 host 提供，Homebrew 默认使用该用户。

## 应用开关

Home Manager 优先：能在 `home/` 用 `home.packages` 或程序模块装好的应用，不放进 `modules/`。`modules/` 只处理需要系统服务、系统扩展、privileged helper 或系统级配置的应用。

`my.apps` 用于需要按主机启用的应用。选项在 `modules/common/apps.nix`，Linux 实现在 `modules/nixos/apps.nix`，macOS 实现在 `modules/darwin/apps.nix`。`clash-verge` 仅适用于 macOS，`flclash-oixcloud` 和 `steam` 仅适用于 NixOS。

```nix
my.apps = {
  ghostty.enable = true;
  obs.enable = true;
};
```

两个平台使用同一个 nix 包时，直接放 `home/common/gui/packages.nix`，不增加开关。完整规则见 [`home/README.md`](../home/README.md#gui-应用放置规则)。

## 新增模块

- 系统服务、用户、启动：`modules/nixos/system/` 或 `modules/nixos/desktop/`。
- 两个平台都需要的基础设置：`modules/common/`，再由两侧入口导入。
- 需要平台差异的应用：在 `modules/common/apps.nix` 加选项，再在两侧实现。
- 只在服务器使用的服务：`modules/nixos/server.nix` 或新建子模块，由 host 显式导入。
