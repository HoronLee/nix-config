# 列出可用任务。
default:
    @just --list

# 打印 flake 输出下所有属性名（主机名），每行一个。
list_hosts := 'x: builtins.concatStringsSep "\n" (builtins.attrNames x)'

# 求值所有主机的 toplevel，每行打印 host 与 drvPath。
eval_hosts := 'x: builtins.concatStringsSep "\n" (builtins.attrValues (builtins.mapAttrs (n: v: n + " " + v.config.system.build.toplevel.drvPath) x))'

# 格式化所有 Nix 文件。
fmt:
    nixfmt $(git ls-files '*.nix')

# 列出 NixOS 与 Darwin 的所有主机。
hosts:
    @echo "nixosConfigurations:"
    @nix eval --no-write-lock-file --raw .#nixosConfigurations --apply '{{ list_hosts }}'
    @echo ""
    @echo "darwinConfigurations:"
    @nix eval --no-write-lock-file --raw .#darwinConfigurations --apply '{{ list_hosts }}'
    @echo ""

# 求值 NixOS 与 Darwin 所有主机的 toplevel。
eval:
    @echo "nixosConfigurations:"
    @nix eval --no-write-lock-file --raw .#nixosConfigurations --apply '{{ eval_hosts }}'
    @echo ""
    @echo "darwinConfigurations:"
    @nix eval --no-write-lock-file --raw .#darwinConfigurations --apply '{{ eval_hosts }}'
    @echo ""

# 检查 flake：先求值所有主机，再执行 flake check。
check: eval
    nix flake check --no-build --all-systems --no-write-lock-file

# GitHub 未认证 API 限速 60 次/小时，分支输入靠 API 解析，共享出口 IP 时会 403。
# 令牌从 gh 钥匙串现取；未登录或取不到时退回匿名请求。
[positional-arguments]
update *inputs:
    @token="$(gh auth token 2>/dev/null || true)"; \
      NIX_CONFIG="${token:+access-tokens = github.com=$token}" nix flake update -- "$@"

# 更新全部本地包并检查 Rime 模型，也可指定单个目标或版本。
[positional-arguments]
update-package *args:
    nix run --file ./tools/update-package.nix '' -- "$@"
