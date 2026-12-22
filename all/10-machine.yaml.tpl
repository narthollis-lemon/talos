{{- if semverCompare ">= 1.14.0-0" (.Node.RuntimeData.TalosVersion | default .TalosVersion) }}
machine:
  certSANs:
    - 192.168.174.210
  sysctls:
    user.max_user_namespaces: "11255"
---
apiVersion: v1alpha1
kind: ResolverConfig
hostDNS:
  enabled: false
  forwardKubeDNSToHost: false
---
# Talos 1.14 turns this on in new configs. It moves containerd, the kubelet and
# all pods into their own namespace, so try it separately from an upgrade.
apiVersion: v1alpha1
kind: SecurityProfileConfig
workloadIsolation: false
{{- else }}
machine:
  certSANs:
    - 192.168.174.210
  features:
    hostDNS:
      enabled: false
      forwardKubeDNSToHost:
        $patch: delete
  sysctls:
    user.max_user_namespaces: "11255"
{{- end }}
