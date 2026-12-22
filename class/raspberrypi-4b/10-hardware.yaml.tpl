{{- if semverCompare ">= 1.14.0-0" (.Node.RuntimeData.TalosVersion | default .TalosVersion) }}
apiVersion: v1alpha1
kind: UnattendedInstallConfig
provisioning:
  diskSelector:
    match: disk.transport == "mmc" && !disk.readonly && !disk.cdrom
---
apiVersion: v1alpha1
kind: KubeNodeConfig
annotations:
  model: raspberrypi-4b
{{- else }}
machine:
  install:
    diskSelector:
      type: sd
    # The board's boot arguments come from its overlay and aren't in the UKI, so
    # the default of true would drop them (kexec off, serial console and so on).
    grubUseUKICmdline: false
  nodeAnnotations:
    model: raspberrypi-4b
{{- end }}
