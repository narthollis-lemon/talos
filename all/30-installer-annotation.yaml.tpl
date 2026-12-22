apiVersion: v1alpha1
kind: KubeNodeConfig
annotations:
  installerUrl: factory.talos.dev/metal-installer/{{ .Node.ResolvedSchematicID }}:v{{ .TalosVersion }}
