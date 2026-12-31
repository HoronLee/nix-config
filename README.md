# Horon's NixOS 配置

用 Nix Flakes 管理 NixOS、nix-darwin 和内嵌 Home Manager。系统层和用户层分开：`hosts/` 管硬件、启动和系统服务，`home/` 管用户环境。

## 主机

| 主机 | 平台 | 入口 | 说明 |
| --- | --- | --- | --- |
| `mbp-m2pro` | nix-darwin aarch64 | `darwinConfigurations.mbp-m2pro` | Apple Silicon，Homebrew cask |
| `dell-r430` | NixOS x86_64 | `nixosConfigurations.dell-r430` | 1U 服务器，UEFI + systemd-boot，默认内核，无 GUI |
| `dell-t7810` | NixOS x86_64 | `nixosConfigurations.dell-t7810` | 桌面工作站，Niri + Noctalia，CachyOS latest 内核 |

`nixos-vm` 已停用：`hosts/x86_64-linux/nixos-vm/` 保留作存档，`flake.nix` 中的入口已注释，不再求值。

## 快速开始

### 新 NixOS 主机

1. 用 UEFI 模式启动安装介质，先装好系统并进入新系统。
2. 开启 flakes。`/etc/nix/nix.conf` 是 Nix store 软链，改写成 root 的用户级配置：

   ```sh
   sudo mkdir -p /root/.config/nix
   printf 'extra-experimental-features = nix-command flakes\n' \
     | sudo tee /root/.config/nix/nix.conf
   ```

   必须用 `extra-` 前缀。写 `experimental-features` 会整条覆盖 `/etc/nix/nix.conf` 的值，把本仓库启用的 `auto-allocate-uids` 挤掉，之后每次真正构建都报 `experimental Nix feature 'auto-allocate-uids' is disabled`。装好系统后这个文件也不再需要（系统 `/etc/nix/nix.conf` 已由 `modules/nixos/system/nix.nix` 提供同样的 feature），可以整个删掉：

   ```sh
   sudo rm /root/.config/nix/nix.conf
   sudo systemctl restart nix-daemon
   ```

3. 克隆仓库并生成硬件配置（先把新机器的公钥加到 GitHub；`--show-hardware-config` 只输出内容，不会覆盖 `/etc/nixos/configuration.nix`）：

   ```sh
   nix-shell -p git
   git clone git@github.com:HoronLee/nix-config.git ~/projects/nix-config
   cd ~/projects/nix-config
   sudo nixos-generate-config --show-hardware-config \
     > hosts/x86_64-linux/<host>/hardware-configuration.nix
   ```

4. 在 host 模块补 bootloader，并在 `flake.nix` 注册 `nixosConfigurations.<host>`。
5. `git add` 硬件配置与 `flake.nix`。flake 只包含 Git 跟踪的文件，漏掉就报路径不存在。
6. 首次切换，在文本终端执行；新配置若停用图形会话，图形终端会连同进程一起被关闭：

   ```sh
   sudo nixos-rebuild switch --flake .#<host>
   ```

7. 重启后主机名与 flake 属性名一致，之后可省略：

   ```sh
   sudo nixos-rebuild switch --flake .
   ```

未装系统时也可以直接安装：`nixos-install --flake .#<host>`。

### 新 macOS 主机

1. 安装 Nix 多用户模式：

   ```sh
   sh <(curl -L https://nixos.org/nix/install)
   ```

   确认 `/etc/nix/nix.conf` 包含：

   ```text
   experimental-features = nix-command flakes
   ```

2. 安装 Homebrew。`homebrew` 模块只在 `/opt/homebrew/bin/brew` 存在时执行，缺失时会跳过整个 brew bundle：

   ```sh
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
   ```

3. 克隆仓库：

   ```sh
   git clone https://github.com/HoronLee/nix-config.git ~/projects/nix-config
   ```

4. 新主机需要改两处：

   - `hosts/aarch64-darwin/<host>/default.nix`：`networking.hostName`、`system.primaryUser`、`users.users.<name>`。
   - `flake.nix`：`darwinConfigurations.<host>` 的 `hostModule`、`username`。

   `home/profiles/darwin.nix` 通常不用改。

5. `git add` 新文件。flake 只读取 Git 跟踪的文件。

6. 首次安装，此时还没有 `darwin-rebuild` 命令：

   ```sh
   sudo nix run nix-darwin -- switch --flake ~/projects/nix-config#mbp-m2pro
   ```

   之后统一用：

   ```sh
   sudo darwin-rebuild switch --flake ~/projects/nix-config#mbp-m2pro
   ```

7. activation 前会执行 `brew bundle`；`cleanup = "none"` 保留未声明的 Homebrew 包，不会自动卸载。需要清理时手动检查 `brew leaves` 和 `brew list --cask`。

### 日常应用

安装完成后已启用 `nh` 并设置 `NH_FLAKE`，任意目录可直接切换（无需 `sudo`）：

```sh
nh os switch            # NixOS（默认匹配本机 hostname）
nh darwin switch        # macOS
```

## 目录

```text
flake.nix                  # 输入、host 输出；含 CachyOS 内核与 sops-nix
.sops.yaml                 # sops 加密规则与 age 公钥
secrets/                   # sops 加密的密文文件（不存明文）
lib/
  mkNixosHost.nix          # NixOS + sops-nix + 内嵌 HM，提供 CachyOS overlay
  mkDarwinHost.nix         # nix-darwin + 内嵌 HM
  scanPaths.nix            # 叶子目录自动导入
hosts/<system>/<host>/     # 机器级系统配置
modules/
  common/apps.nix          # 有平台差异的应用开关
  nixos/system/            # base、nix、user、ssh、sops
  nixos/desktop/           # services、firefox、niri、greeter、input-method
  nixos/apps.nix           # NixOS 侧应用安装
  nixos/server.nix         # 服务器基础模块
  darwin/apps.nix          # macOS cask 安装
home/
  core.nix                 # 无 GUI 的用户层
  gui.nix                  # core + 跨平台 GUI
  common/                  # CLI、TUI、GUI、编辑器、终端
  linux/                   # Linux core、GUI、WM、WS、IM
  darwin/                  # Darwin 专属 CLI、Karabiner、Rime
  profiles/                # 按角色组合 home 模块
```

## 分层规则

- `home/` 是用户层，优先用来装软件和管 dotfiles；`modules/` 是系统层，只放需要 root 或系统集成的配置。
- `hosts/`：硬件、bootloader、hostname、`system.stateVersion`。不放用户 dotfiles。
- `modules/nixos/system/`：所有 NixOS 主机共享的系统基础。
- `modules/nixos/desktop/`：桌面服务、Firefox、Niri、输入法。`greeter.nix` 单独导入，服务器默认不启动图形登录。
- `modules/nixos/apps.nix`：需要 NixOS 系统集成的应用，例如 Steam；`modules/darwin/apps.nix` 负责 macOS cask。
- `home/core.nix`：CLI、TUI、Neovim、字体和主题。服务器也使用这一层。
- `home/gui.nix`：`core.nix` 加上跨平台 GUI，桌面和 macOS 使用。
- `home/linux/default.nix`：Linux 专属 CLI/TUI 和 Fontconfig；`home/linux/gui/`：Linux GUI 应用和 Yazi 图形剪贴板支持。
- `home/profiles/`：把上面的层组合成某类主机。

## 内核

默认使用 NixOS 自带内核。

`flake.nix` 引入了 `nix-cachyos-kernel`，`lib/mkNixosHost.nix` 只注入对应的 overlay，使 `pkgs.cachyosKernels` 可用；它不会自动切换任何主机的内核。

需要 CachyOS 的 host 在自己的模块中声明：

```nix
{ pkgs, ... }:
{
  boot.kernelPackages =
    pkgs.cachyosKernels.linuxPackages-cachyos-latest;
}
```

当前 `dell-t7810` 使用 CachyOS latest：

```nix
boot.kernelPackages =
  pkgs.cachyosKernels.linuxPackages-cachyos-latest;
```

其他 host 不写 `boot.kernelPackages`，继续使用 NixOS 默认内核。

也可以自由选择 NixOS 自带内核：

```nix
boot.kernelPackages = pkgs.linuxPackages_latest;
boot.kernelPackages = pkgs.linuxPackages_zen;
```

注意事项：

- CachyOS 内核当前只支持 `x86_64-linux`。
- `nix-cachyos-kernel` 使用 `release` 分支和 pinned overlay。
- 更新 CachyOS 版本使用：

  ```sh
  nix flake update nix-cachyos-kernel
  ```

验证当前内核：

```sh
nix eval --raw \
  .#nixosConfigurations.dell-t7810.config.boot.kernelPackages.kernel.name
```

运行中的系统：

```sh
uname -r
```

## 桌面与服务器

| Profile | 导入内容 | 用途 |
| --- | --- | --- |
| `linux-server.nix` | `core.nix` + `linux` | 无 GUI 的服务器 |
| `linux-desktop-niri.nix` | `gui.nix` + `linux` + `linux/gui` + Niri/Noctalia + Rime | Linux 桌面 |
| `darwin.nix` | `gui.nix` | macOS |

`linux-server` 仍包含 btop、yazi、OMP 等 TUI 工具，只是不安装 GUI 应用。SSH 客户端配置位于 `home/common/ssh.nix`（Linux 启用 Home Manager `ssh-agent`，macOS 直接使用系统 `launchd` agent 并开启 `UseKeychain`）。

## 新增软件

按 Home Manager → 系统模块 → Homebrew 的顺序选择落点。完整的确认流程、查证命令和文件职责矩阵在 [`.agents/skills/nix-add-software/SKILL.md`](.agents/skills/nix-add-software/SKILL.md)。

让 agent 加载该 skill 并给出软件名、GitHub 仓库或官网链接。它会先确认平台、用途和文件位置，确认后才修改仓库。

需要手动处理时，最少查这两项：

```sh
nix eval --json nixpkgs#<pkg>.meta.platforms
brew info --cask <cask>
```

细节规则见 [`home/README.md`](home/README.md#gui-应用放置规则) 和 [`modules/README.md`](modules/README.md#应用开关)。

## 跨平台应用开关

`ghostty` 和 `obs` 用 `my.apps` 控制。`clash-verge` 仅用于 macOS，`flclash-oixcloud` 和 `steam` 仅用于 NixOS：

```nix
my.apps = {
  ghostty.enable = true;
  obs.enable = true;
};
```

选项定义在 `modules/common/apps.nix`。Linux 和 macOS 的实现分别放在对应平台模块里；统一开关只负责“这台桌面主机装不装这个应用”。像 VS Code、Telegram、Obsidian 这类两个平台都用同一个 nix 包的应用，直接放在 `home/common/gui/packages.nix`，不再经过 `my.apps`。

`dell-t7810` 启用 `my.apps.flclash-oixcloud.enable`，登录桌面后自动启动 FlClash for oixCloud。要让它只在托盘启动，在应用的「常规 → 启动与后台」打开「静默启动」，保持「自启动」和「自动运行」关闭。手动从应用菜单打开时仍显示窗口。

可在应用内登录 oixCloud 获取托管节点，或不登录，直接在「配置 → 添加配置」导入第三方 Clash / Mihomo 订阅。TUN 服务由系统管理，在应用内按需开启虚拟网卡。不要把订阅地址或登录凭据写入 Nix 配置。

## 服务器 Mihomo / ClashTui

服务器通过 `modules/nixos/server/mihomo` 启用 `mihomo.service`。ClashTui 负责订阅和配置，进程、TUN 权限和开机启动由 NixOS 管理。

```sh
sudo clashtui
```

- `2 Files`：添加订阅 URL，选中后写入 `/etc/mihomo/config.yaml`。
- `7 CoreSrvCtl`：启动或重启 `mihomo`。
- 面板：SSH 转发 `9090` 后打开 `http://127.0.0.1:9090/ui`。
- secret 在 `/var/lib/clashtui/mihomo/core_override_config.yaml`，初始为 `CHANGE_ME`。
- 订阅链接需要返回 Clash YAML；base64 订阅先转换。
- 用 `systemctl status mihomo` 查看服务状态。

## 密钥管理（sops-nix）

仓库使用 `sops-nix` + `age` 管理机密配置，全机共用个人 `age` 密钥（`age1pq1...`）。公钥和匹配规则在 `.sops.yaml`，加密文件放在 `secrets/`，私钥只存本地和密码管理器，绝不入库。

### 私钥路径

- **日常编辑（Linux / macOS 统一）**：`~/.config/sops/age/keys.txt`（由 `home/common/shell.nix` 通过 `SOPS_AGE_KEY_FILE` 指定，`chmod 600`）。
- **NixOS 系统自动解密**：`/var/lib/sops-nix/key.txt`（由 `modules/nixos/system/sops.nix` 指定，`root:root 0600`）。

新机器接入时放置私钥：

```sh
# 1. 日常编辑（Linux / macOS）
mkdir -p ~/.config/sops/age && chmod 700 ~/.config/sops/age
# 将密码管理器中的 AGE-SECRET-KEY-PQ-... 写入 ~/.config/sops/age/keys.txt 后：
chmod 600 ~/.config/sops/age/keys.txt

# 2. 需要系统级自动解密的 NixOS 主机
sudo install -d -m 700 /var/lib/sops-nix
sudo install -m 600 ~/.config/sops/age/keys.txt /var/lib/sops-nix/key.txt
```

### 日常使用

```sh
sops secrets/frp.yaml          # 解密编辑已有文件，保存退出自动加密
sops secrets/<name>.yaml       # 按 .sops.yaml 规则新建加密文件
git add secrets/<name>.yaml    # 新增文件必须先 git add，flake 才能读取
sops updatekeys secrets/frp.yaml  # 修改 .sops.yaml 收件人后刷新密文
```

在 NixOS 模块中声明密钥（运行时解密到内存盘 `/run/secrets/...`，不写入 `/nix/store`）：

```nix
sops.secrets."frp/token" = {
  sopsFile = ../../secrets/frp.yaml;
  key = "token";
  restartUnits = [ "frp.service" ];
};
# 服务里通过 config.sops.secrets."frp/token".path 读取解密路径
```

macOS 目前仅安装 `sops` / `age` CLI 用于编辑密文，尚未接入 `darwinModules.sops` 系统级解密。

## 状态版本

- NixOS 的 `system.stateVersion` 使用首次安装的 release。`dell-r430` 和 `dell-t7810` 是 `26.05`，升级 nixpkgs 后不要跟着改。
- nix-darwin 的 `system.stateVersion` 是整数，当前为 `7`。
- Home Manager 的 `home.stateVersion` 在 `home/core.nix`，当前为 `26.05`。

## 硬件配置

`hardware-configuration.nix` 按主机提交到仓库，包含文件系统 UUID、subvol 和内核模块，不含密钥。换磁盘或重装后重新生成并提交。

## 日常命令

构建与切换直接使用 `nh`（`modules/common/nix.nix` 已设 `NH_FLAKE`，任意目录可执行，默认按本机主机名匹配，自动按需提权）：

```sh
nh os build             # NixOS 构建，不应用
nh os switch            # NixOS 构建并应用（常用：-a 确认、-n 预演、-H <host> 指定主机）
nh darwin build         # macOS 构建，不应用
nh darwin switch        # macOS 构建并应用
```

仓库根目录的 `justfile` 提供校验、格式化和更新命令：

```sh
just              # 列出可用任务
just hosts        # 动态列出全部 NixOS、Darwin 主机
just fmt          # 格式化所有 Nix 文件
just eval         # 动态求值全部主机的 toplevel
just check        # 全部主机求值 + 跨平台 flake 检查，不构建
just update       # 更新全部输入，仅明确升级依赖时使用
just update nixpkgs home-manager  # 只更新指定输入
just update magpie                # 更新 Magpie 的 flake input
just update-package               # 更新本地包并检查 Rime 模型，有失败则返回非零
just update-package flclash-oixcloud  # 更新 oixCloud 专版，替代应用内升级
just update-package nyaterm        # 更新单个包到官方最新正式版
just update-package nyaterm 2.1.0  # 更新到指定版本
just update-package grammar-model  # 单独刷新 Rime 模型哈希
```

新增主机后，`hosts`、`eval` 和 `check` 无需更新主机列表，且都不写入 `flake.lock`。

没有 just 时使用原始命令：

```sh
nixfmt $(git ls-files '*.nix')

nix build .#nixosConfigurations.dell-t7810.config.system.build.toplevel --no-link

nix eval --raw \
  .#darwinConfigurations.mbp-m2pro.config.system.build.toplevel.drvPath
```

注册新 host 前先 `git add` 它的 `hardware-configuration.nix`：host 模块首行就 `import ./hardware-configuration.nix`，文件未跟踪时整个 flake 求值失败。

## 更多文档

- [hosts/README.md](hosts/README.md)：新增系统主机
- [modules/README.md](modules/README.md)：系统模块分层
- [home/README.md](home/README.md)：用户层、profile 与应用放置规则
- [home/common/README.md](home/common/README.md)：跨平台用户模块
- [home/linux/README.md](home/linux/README.md)：Linux 桌面、WM、WS、IM
