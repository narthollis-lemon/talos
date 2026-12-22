# Shared: worker/30-containerd.yaml.tpl is a symlink to this file.
{{- if semverCompare ">= 1.14.0-0" (.Node.RuntimeData.TalosVersion | default .TalosVersion) }}
apiVersion: v1alpha1
kind: CRICustomizationConfig
name: keep-unpacked-layers
content: |
  [plugins."io.containerd.cri.v1.images"]
    discard_unpacked_layers = false
{{- else }}
# It isn't in all/ because it has to come after 20-authentication.yaml.tpl:
# reordering machine.files makes Talos 1.13 reboot the control plane nodes.
machine:
  files:
    - path: /etc/cri/conf.d/20-customization.part
      op: create
      permissions: 0o0
      content: |
        [plugins."io.containerd.cri.v1.images"]
          discard_unpacked_layers = false
{{- end }}
