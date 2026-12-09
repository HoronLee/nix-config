let
  pkgs = import ./locked-nixpkgs.nix { };
  packages = import ./local-packages.nix { };
  packageNames = builtins.attrNames packages;
  versionedNames = builtins.concatStringsSep "|" (
    builtins.attrNames (removeAttrs packages [ "grammar-model" ])
  );
in
pkgs.writeShellApplication {
  name = "update-package";
  runtimeInputs = [
    pkgs.coreutils
    pkgs.curl
    pkgs.flock
    pkgs.gh
    pkgs.jq
    pkgs.nix-update
  ];
  text = ''
    usage() {
      printf '%s\n' \
        '用法：just update-package  # 更新所有本地包并检查 Rime 模型' \
        '      just update-package {${versionedNames}} [版本]' \
        '      just update-package grammar-model  # 单独检查 Rime 模型'
    }

    github_latest_release() {
      local endpoint="repos/$1/releases/latest" attempt response status
      local -a request
      if timeout --kill-after=1s 15s gh auth token --hostname github.com --no-refresh >/dev/null 2>&1; then
        request=(gh api --hostname github.com "$endpoint")
      else
        request=(curl --disable --fail --silent --show-error --location
          --header 'Accept: application/vnd.github+json' "https://api.github.com/$endpoint")
      fi

      # A failed request can leave partial JSON on stdout. Only return a successful response.
      for attempt in 1 2 3; do
        if response=$(timeout --kill-after=1s 15s "''${request[@]}"); then
          printf '%s\n' "$response"
          return 0
        else
          status=$?
        fi
        printf '%s 查询 %s 失败（第 %s/3 次，退出码 %s）。\n' \
          "''${request[0]}" "$endpoint" "$attempt" "$status" >&2
        if [[ $attempt != 3 ]]; then
          printf '%s 秒后重试。\n' "$attempt" >&2
          sleep "$attempt"
        fi
      done
      return "$status"
    }

    latest_version() {
      local url=$1 repo tag
      if [[ ! $url =~ ^https://github\.com/([A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+)/releases/download/ ]]; then
        printf '%s 无法从下载地址识别 GitHub 发布仓库：%s\n' "$package" "$url" >&2
        return 1
      fi
      repo=''${BASH_REMATCH[1]}
      if ! tag=$(github_latest_release "$repo" \
        | jq -er 'select(.draft == false and .prerelease == false) | .tag_name'); then
        printf '%s 无法查询 %s 的最新正式版。\n' "$package" "$repo" >&2
        return 1
      fi
      if [[ ! $tag =~ ^v([0-9]+\.[0-9]+\.[0-9]+)$ ]]; then
        printf '%s 的最新正式版标签格式不受支持：%s\n' "$package" "$tag" >&2
        return 1
      fi
      printf '%s\n' "''${BASH_REMATCH[1]}"
    }

    if [[ $# == 0 ]]; then
      status=0
      # Each child keeps errexit active even though the parent checks its status.
      for package in ${pkgs.lib.escapeShellArgs packageNames}; do
        printf '\n==> %s\n' "$package"
        "$0" "$package" || {
          printf '%s：更新失败（退出码 %s）。\n' "$package" "$?" >&2
          status=1
        }
      done
      exit "$status"
    fi

    if [[ $# == 1 && ( $1 == --help || $1 == -h ) ]]; then
      usage
      exit 0
    fi

    package=$1
    case "$package" in
      ${versionedNames})
        if [[ $# -gt 2 || ( $# == 2 && ! $2 =~ ^[0-9][0-9A-Za-z.+_-]*$ ) ]]; then
          usage >&2
          exit 2
        fi
        version=''${2-}
        target="pkgs/$package/default.nix"
        ;;
      grammar-model)
        [[ $# == 1 ]] || { usage >&2; exit 2; }
        target=home/common/im/rime/grammar-model.json
        ;;
      *) usage >&2; exit 2 ;;
    esac

    # Work on copies and publish the pin only after its single-package build passes.
    stage=$(mktemp -d "$(dirname "$target")/.update-package.XXXXXXXX")
    trap 'rm -rf -- "$stage"' EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM
    mkdir -p "$stage/tools" "$stage/$(dirname "$target")"
    cp -- flake.lock "$stage/"
    cp -- tools/{locked-nixpkgs,local-packages}.nix "$stage/tools/"
    cp -p -- "$target" "$stage/original"
    cp -p -- "$stage/original" "$stage/$target"
    if [[ $package == grammar-model ]]; then
      cp -- "''${target%.json}.nix" "$stage/$(dirname "$target")/"
    fi

    (
      cd "$stage"
      if [[ $package == grammar-model ]]; then
        url=$(jq -er .url "$target")
        current_hash=$(jq -er .hash "$target")
        hash=$(nix store prefetch-file --refresh --json "$url" | jq -er .hash)
        if [[ $hash != "$current_hash" ]]; then
          jq --arg hash "$hash" '.hash = $hash' original > "$target"
        fi
      else
        current=$(nix eval --raw -f ./tools/local-packages.nix "$package.version")
        if [[ -z $version ]]; then
          url=$(nix eval --raw -f ./tools/local-packages.nix "$package.src.url")
          version=$(latest_version "$url")
          printf '%s 的最新正式版为 %s。\n' "$package" "$version"
        fi
        update_version=$version
        if [[ $current == "$version" ]]; then
          update_version=skip
        fi
        nix-update --file ./tools/local-packages.nix --src-only \
          --override-filename "$target" --version "$update_version" "$package"
        [[ $(nix eval --raw -f ./tools/local-packages.nix "$package.version") == "$version" ]]
      fi
      nix build --no-link --print-out-paths -f ./tools/local-packages.nix "$package"
    )

    # Serialize publication by other updater runs without leaving a lock file.
    exec 9< "$(dirname "$target")"
    flock -x 9
    if ! cmp -s -- "$stage/original" "$target"; then
      echo "更新期间 $target 已发生变化，保留当前文件。" >&2
      exit 1
    fi
    if cmp -s -- "$stage/$target" "$target"; then
      if [[ $package == grammar-model ]]; then
        printf '%s：模型内容未变化，构建通过，哈希无需修改。\n' "$package"
      else
        printf '%s：构建通过，pin 无需修改。\n' "$package"
      fi
    else
      mv -fT -- "$stage/$target" "$target"
      if [[ $package == grammar-model ]]; then
        printf '%s：模型内容已变化，构建通过，已更新 %s 中的哈希。\n' "$package" "$target"
      else
        printf '%s：构建通过，已写回 %s。\n' "$package" "$target"
      fi
    fi
  '';
}
