{ config, ... }:
{
  # 本机回环 OCI 镜像仓，供本地 docker build 与 k3s 原生 containerd 共享开发镜像，并定期自动回收悬空层。
  services.dockerRegistry = {
    enable = true;
    listenAddress = "127.0.0.1";
    port = 5000;
    enableDelete = true;
    enableGarbageCollect = true;
  };

  # 允许 k3s 原生 containerd 通过 HTTP 拉取本机回环镜像仓，
  environment.etc."rancher/k3s/registries.yaml".text = ''
    mirrors:
      "localhost:5000":
        endpoint:
          - "http://127.0.0.1:5000"
      "127.0.0.1:5000":
        endpoint:
          - "http://127.0.0.1:5000"
      # Plateau 开发期间放行本地自签 Zot 回环域名的开发期拉取。
      "registry.plateau.localhost":
        endpoint:
          - "https://registry.plateau.localhost"
    configs:
      "registry.plateau.localhost":
        tls:
          insecure_skip_verify: true
  '';

  services.k3s = {
    enable = true;
    role = "server";
    # 使用 Envoy Gateway 作为入口网关，禁用预置 Traefik，保留 servicelb / coredns / local-path。
    disable = [ "traefik" ];
    gracefulNodeShutdown.enable = true;
    extraFlags = [
      # 允许 wheel 组（horonlee）免 sudo 读取 kubeconfig。
      "--write-kubeconfig-mode=0640"
      "--write-kubeconfig-group=wheel"
    ];
    # KEP-1755 标准本地镜像仓发现声明，供 Tilt / ctlptl 等工具自动识别 localhost:5000。
    manifests.local-registry-hosting.content = {
      apiVersion = "v1";
      kind = "ConfigMap";
      metadata = {
        name = "local-registry-hosting";
        namespace = "kube-public";
      };
      data."localRegistryHosting.v1" = ''
        host: "localhost:5000"
        help: "https://kind.sigs.k8s.io/docs/user/local-registry/"
      '';
    };
  };

  # registries.yaml 变更时自动重启 k3s，使内嵌 containerd 重新生成 certs.d 配置。
  systemd.services.k3s.restartTriggers = [
    config.environment.etc."rancher/k3s/registries.yaml".source
  ];

  # 让 kubectl / helm 默认读取 k3s 生成的 kubeconfig。
  environment.variables.KUBECONFIG = "/etc/rancher/k3s/k3s.yaml";

  networking.firewall = {
    # 6443：Pod 与远程访问 apiserver；80/443：Envoy Gateway（经 servicelb）入口。
    allowedTCPPorts = [
      6443
      80
      443
    ];
    # 放行 Pod 与 Flannel 虚拟网卡流量，避免防火墙拦截 CoreDNS 及 ClusterIP。
    trustedInterfaces = [
      "cni0"
      "flannel.1"
    ];
    # 放行 k3s 默认 Pod / Service 网段，后续更换 CNI（Cilium / Calico）或引入 Istio 时仍有效。
    extraInputRules = ''
      ip saddr { 10.42.0.0/16, 10.43.0.0/16 } accept
    '';
  };
}
