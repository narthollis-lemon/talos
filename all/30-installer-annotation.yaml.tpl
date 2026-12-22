{{- if semverCompare ">= 1.14.0-0" (.Node.RuntimeData.TalosVersion | default .TalosVersion) }}
apiVersion: v1alpha1
kind: KubeNodeConfig
annotations:
  installerUrl: factory.talos.dev/metal-installer/{{ .Node.ResolvedSchematicID }}:v{{ .TalosVersion }}
{{- else }}
machine:
  nodeAnnotations:
    installerUrl: factory.talos.dev/metal-installer/{{ .Node.ResolvedSchematicID }}:v{{ .TalosVersion }}
{{- end }}
