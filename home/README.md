# Home
用户层配置。`core.nix` 和 `gui.nix` 是两个入口，`profiles/` 把它们与平台层组合成具体主机。
## 入口
| 文件 | 内容 | 用途 |
| --- | --- | --- |
| `core.nix` | CLI、TUI、Neovim、OMP、Google Chrome、字体、主题 | 所有主机 |
| `gui.nix` | `core.nix` + `common/gui` | 桌面和 macOS |
| `linux/default.nix` | Linux CLI 包、Fontconfig | Linux core |
| `linux/gui/` | Linux GUI、Yazi 图形剪贴板支持 | Linux 桌面 |
| `profiles/` | 按主机角色组合 | flake 的 `homeModule` |
## Profiles
| Profile | 导入 | 适用 |
| --- | --- | --- |
| `linux-server.nix` | `core.nix` + `linux` | 无 GUI 服务器 |
| `linux-desktop-niri.nix` | `gui.nix` + `linux` + `linux/gui` + Niri/Noctalia + Rime | Linux 桌面 |
| `darwin.nix` | `gui.nix` + `darwin/packages.nix` + Karabiner + Rime | macOS |
SSH 客户端配置位于 `common/ssh.nix`：Linux 启用 Home Manager 的 systemd `ssh-agent`，macOS 直接使用系统 `launchd` agent 并开启 `UseKeychain`。
## Rex
`core.nix` 显式导入 `common/terminals/rex`，无图形界面的服务器也能加载。三台主机的 `~/.config/rex/init.lua` 都指向 `~/projects/nix-config/home/common/terminals/rex/config/init.lua`。同步后在相应主机执行 `rex config check` 和 `rex config reload`，无需重新构建系统。
macOS 由 Rex.app 提供 CLI 和 Server，Home Manager 只链接配置。Linux 使用官方 Preview 模块，见 [首次迁移](linux/README.md#rex)。
## Neovim 的 Nix 补全
`common/editor/nvim/config/lua/plugins/nix.lua` 从自身真实路径向上寻找 `flake.nix`，解析配置目录的符号链接，不依赖启动目录或固定克隆位置；遇到没有 flake 的 Git 仓库根目录就停止。
按当前平台及短主机名选择 `nixosConfigurations.<host>` 或 `darwinConfigurations.<host>`；Home Manager 选项来自同一主机。主机名应与 flake 属性名一致。主机未注册时不提供主机选项，配置仓库缺失时保留 nixd 默认补全，不选择其他主机替代。
## GUI 应用放置规则
Home Manager 优先于系统模块：能由用户级 `home.packages` 安装的 GUI 不放进 `modules/`。只有需要系统服务、系统扩展或 privileged helper 时才落到系统模块。
优先使用 nixpkgs。只有 nixpkgs 没有 Darwin 支持、版本明显落后，或应用依赖 macOS 系统扩展/后台 helper 时，才使用 Homebrew cask。
| 情况 | 位置 |
| --- | --- |
| 两个平台都有同一个 nix 包 | `common/gui/packages.nix` |
| 只支持当前平台且始终安装的 nix 包 | 该平台 `gui/packages.nix` |
| Darwin 专属 GUI，nix 包有 Darwin 版 | `common/gui/packages.nix`；需要配置时 `darwin/<category>/` |
| Linux 使用 nix 包、macOS 使用 cask，且始终安装 | `home/linux/gui/packages.nix` + `modules/darwin/apps.nix` |
| nixpkg 只支持 Linux，macOS 需要 cask | `my.apps` + `modules/nixos/apps.nix` + `modules/darwin/apps.nix` |
| 只支持 macOS、无可用 nix 包且始终安装 | `modules/darwin/apps.nix` 的 cask |
| 两个平台实现不同，且需要统一开关 | `my.apps` + 两侧实现 |
| 需要选项、override、补丁、额外配置 | 单独 `<app>.nix` |
`modules/common/apps.nix` 只定义 `my.apps` 选项，不负责安装；`modules/darwin/apps.nix` 只把选项映射到 cask；Nix 包不要放在这两个文件里。
`my.apps` 只用于有平台差异或需要按主机启用的应用，例如 `ghostty`、`obs`、仅 macOS 的 `clash-verge` 和仅 NixOS 的 `steam`。
## 放哪里
- 非交互 CLI：`common/cli/`
- 交互式 TUI：`common/tui/`
- 跨平台 GUI：`common/gui/`
- Linux 专属 GUI：`linux/gui/`
- Darwin 专属 GUI：nix 包放 `common/gui/`，需要配置时放 `darwin/<category>/`；cask 放 `modules/darwin/apps.nix`
- Darwin 专属 CLI：`darwin/packages.nix`
- 窗口管理器：`linux/wm/`
- 桌面 Shell：`linux/ws/`
- 输入法：`linux/im/` 与 `darwin/im/`
- 桌面组合：`linux/desktops/`
`common/packages.nix` 放跨平台语言工具、构建工具和常用 CLI，并按用途分组；只提供 Darwin 版本的 CLI 放 `darwin/packages.nix`。
## 自动导入
`mylib.scanPaths ./.` 只读取当前目录的普通 `.nix` 文件，排除 `default.nix`，不递归子目录。
- `cli/`、`tui/`、`terminals/`、`agents/` 使用自动导入。
- `gui/` 使用显式 imports，便于看清文件职责。
- 被当作目录导入的目录需要 `default.nix`；直接导入具体 `.nix` 文件的目录不需要。
`mylib` 由 `lib/mkNixosHost.nix` 和 `lib/mkDarwinHost.nix` 通过 `home-manager.extraSpecialArgs` 传入。
