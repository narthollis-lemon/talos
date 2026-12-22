# Every node finds the API through the control plane nodes in topf.yaml.
machine:
  network:
    extraHostEntries:
{{- range .Nodes }}
{{- if eq .Role "control-plane" }}
      - ip: {{ .IP }}
        aliases:
          - moya.lemon.narthollis.net
          - oidc.moya.lemon.narthollis.net
{{- end }}
{{- end }}
---
apiVersion: v1alpha1
kind: ResolverConfig
searchDomains:
  disableDefault: true
