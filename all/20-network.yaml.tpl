# Every node finds the API through the control plane nodes in topf.yaml.
machine:
  network:
{{- if not (semverCompare ">= 1.14.0-0" (.Node.RuntimeData.TalosVersion | default .TalosVersion)) }}
    disableSearchDomain: true
{{- end }}
    extraHostEntries:
{{- range .Nodes }}
{{- if eq .Role "control-plane" }}
      - ip: {{ .IP }}
        aliases:
          - moya.lemon.narthollis.net
          - oidc.moya.lemon.narthollis.net
{{- end }}
{{- end }}
{{- if semverCompare ">= 1.14.0-0" (.Node.RuntimeData.TalosVersion | default .TalosVersion) }}
---
apiVersion: v1alpha1
kind: ResolverConfig
searchDomains:
  disableDefault: true
{{- end }}
