# Cilium replaces Flannel and kube-proxy, which Talos sets up by default.
{{- if semverCompare ">= 1.14.0-0" (.Node.RuntimeData.TalosVersion | default .TalosVersion) }}
apiVersion: v1alpha1
kind: KubeProxyConfig
enabled: false
---
apiVersion: v1alpha1
kind: KubeFlannelCNIConfig
$patch: delete
{{- else }}
# all/10-cluster.yaml.tpl disables both, but Talos still adds an image for
# kube-proxy on control plane nodes, so drop that too.
cluster:
  proxy:
    image:
      $patch: delete
{{- end }}
