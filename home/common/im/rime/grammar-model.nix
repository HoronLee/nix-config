{ pkgs }:
# 上游 LTS 会覆盖同名资产。用 just update-package grammar-model 刷新固定哈希。
# 应用配置后，在 Fcitx5 或鼠须管中重新部署 Rime。
pkgs.fetchurl (builtins.fromJSON (builtins.readFile ./grammar-model.json))
