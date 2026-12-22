{{- if semverCompare ">= 1.14.0-0" (.Node.RuntimeData.TalosVersion | default .TalosVersion) }}
apiVersion: v1alpha1
kind: KubeNetworkConfig
dnsDomain: cluster.local
podSubnets:
  - 10.244.0.0/16
  - 2403:581c:2a42:fe00::/56
serviceSubnets:
  - 10.96.0.0/12
  - fc00:0:0:100::/108
{{- else }}
cluster:
  network:
    dnsDomain: cluster.local
    cni:
      name: none
    podSubnets:
      - 10.244.0.0/16
      - 2403:581c:2a42:fe00::/56
    serviceSubnets:
      - 10.96.0.0/12
      - fc00:0:0:100::/108
  proxy:
    disabled: true
{{- end }}
