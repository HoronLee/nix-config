# Linux Home

Linux 专属用户配置，分为 core 和 gui 两层。

```text
linux/
├── default.nix        # Linux core：CLI 包、Fontconfig
├── packages.nix       # Linux CLI/诊断/硬件工具
├── services/magpie.nix # Magpie CLI 与常驻网关用户服务
├── tui/yazi.nix       # Yazi 图形剪贴板支持，仅由 gui/ 导入
├── gui/               # Linux GUI 应用、图形剪贴板支持
├── wm/niri/           # Niri 用户配置
├── ws/noctalia/       # Noctalia 用户配置
├── desktops/          # WM + WS 组合
└── im/rime/           # Fcitx5-Rime 静态配置
```

## Niri 的两层

- `modules/nixos/desktop/niri.nix`：系统集成，安装 niri、注册 session、systemd user unit、portal、gnome-keyring。
- `home/linux/wm/niri/`：用户配置，包含 `config.kdl`、`cfg/*.kdl` 和 `xwayland-satellite`。

只启用系统模块会得到默认配置；只启用用户模块不会注册 session。

## 桌面组合

`desktops/niri-noctalia.nix` 只做组合：

- 导入 `../wm/niri` 和 `../ws/noctalia`。
- 追加启动项和桌面快捷键。

新增组合时新建 `desktops/<wm>-<ws>.nix`，再让 profile 指向它。不同主机使用不同 WM 时优先拆 profile，不在同一 profile 里写条件分支。

## GUI

- `gui/packages.nix`：无条件安装的 Linux GUI 包。
- `gui/magpie.nix`：安装 `magpie-app`，`pkgs/magpie/default.nix` 为其 wrapper 设置 `MAGPIE_EXECUTABLE`。
- `gui/obs.nix`：受 `my.apps.obs` 控制。
- `gui/default.nix`：导入 `tui/yazi.nix` 的 Wayland/X11 剪贴板工具；服务器不导入这些设置。

跨平台 GUI 放到 `home/common/gui/`；完整规则见 [`home/README.md`](../README.md#gui-应用放置规则)。

## 服务器

`home/profiles/linux-server.nix` 导入 `core.nix` 和 `linux`，不导入 `gui/`、`wm/`、`ws/`、`desktops/`、`im/`。SSH agent 由 `home/common/ssh.nix` 提供。
服务器和桌面都通过 Fontconfig 加载 `home/common/fonts.nix` 中的字体，供 OMP 等程序在本机渲染含中文的图片。
Linux 登录会话通过 `AGENT_BROWSER_EXECUTABLE_PATH` 和 `PUPPETEER_EXECUTABLE_PATH` 让 agent-browser 和 OMP 的 Chromium 模式复用 Core 提供的 Google Chrome，无需桌面会话。

`linux/services/magpie.nix` 在所有 Linux 主机安装 `magpie-cli` 并启用 `magpie.service`（`magpie-cli serve`）；`users.users.horonlee.linger = true` 让用户管理器随开机启动，SSH 登录前 gateway 已可用。桌面另由 `gui/magpie.nix` 安装 `magpie-app`，是否登录自启托盘由 `magpie-app autostart on|off` 管理（写入 XDG autostart，niri 会拉起 `xdg-desktop-autostart.target`）；打开后连接常驻网关。

## Rex

R430 和 T7810 在各自的 `hosts/x86_64-linux/<主机>/default.nix` 中启用个人服务和内置 Tailscale。沿用各自的节点名和 `~/.local/state/rex`，不要删除登录状态。`linger` 已启用，机器启动后无需先登录 SSH。

从 `rex server install` 迁移时，在每台主机首次切换前保存工作，另开普通 SSH 连接（不要在 Rex 会话中操作）：

1. 执行 `~/.local/bin/rex server uninstall`，停用旧的 `rex.socket` 并移除安装器生成的用户服务。此操作会结束该主机上的 Rex 会话。
2. 将旧的 `~/.local/bin/rex` 移出 PATH，避免覆盖 Home Manager 提供的 CLI。然后按正常流程执行 `nixos-rebuild switch`。
3. 执行 `systemctl --user start rex.service`，用 `rex server status` 核对 Tailscale 域名和 HTTPS 地址。后续更新默认保留运行中的会话，准备好中断会话后再执行 `systemctl --user restart rex.service` 切换版本。
