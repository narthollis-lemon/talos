machine:
  nodeAnnotations:
    installerUrl: factory.talos.dev/metal-installer/{{ .Node.ResolvedSchematicID }}:v{{ .TalosVersion }}
