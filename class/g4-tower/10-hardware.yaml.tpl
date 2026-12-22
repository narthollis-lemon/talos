{{- if semverCompare ">= 1.14.0-0" (.Node.RuntimeData.TalosVersion | default .TalosVersion) }}
machine:
  network:
    interfaces:
      - deviceSelector:
          driver: igc
        dhcp: true
        vip:
          ip: 192.168.174.210
---
apiVersion: v1alpha1
kind: UnattendedInstallConfig
provisioning:
  diskSelector:
    match: glob("naa.*", disk.wwid) && disk.transport != "" && !disk.rotational && !disk.readonly && !disk.cdrom
---
apiVersion: v1alpha1
kind: KubeNodeConfig
labels:
  narthollis.net/rook-node: "true"
annotations:
  model: hp-elitedesk-800-g4-mini-tower
{{- else }}
machine:
  install:
    diskSelector:
      type: ssd
      wwid: naa.*
  nodeLabels:
    narthollis.net/rook-node: "true"
  nodeAnnotations:
    model: hp-elitedesk-800-g4-mini-tower
  network:
    interfaces:
      - deviceSelector:
          driver: igc
        dhcp: true
        vip:
          ip: 192.168.174.210
{{- end }}
