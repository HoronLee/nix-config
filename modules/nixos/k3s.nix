{ ... }:
{
  services.k3s = {
    enable = true;
    role = "server";
    # 网关尚未选定（Envoy Gateway / APISIX），先禁用预置 Traefik，保留 servicelb / coredns / local-path。
    disable = [ "traefik" ];
    gracefulNodeShutdown.enable = true;
    extraFlags = [
      # 允许 wheel 组（horonlee）免 sudo 读取 kubeconfig。
      "--write-kubeconfig-mode=0640"
      "--write-kubeconfig-group=wheel"
    ];
  };

  # 让 kubectl / helm 默认读取 k3s 生成的 kubeconfig。
  environment.variables.KUBECONFIG = "/etc/rancher/k3s/k3s.yaml";

  networking.firewall = {
    # 6443：Pod 与远程访问 apiserver；80/443：预留给后续部署的网关入口。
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
