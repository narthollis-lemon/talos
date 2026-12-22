{{- if semverCompare ">= 1.14.0-0" (.Node.RuntimeData.TalosVersion | default .TalosVersion) }}
# The login config is in 20-authentication.yaml.tpl.
apiVersion: v1alpha1
kind: KubeAPIServerConfig
apiPort: 443
# The probes are anonymous requests, which 20-authentication.yaml.tpl turns off.
# With them on, the kubelet would keep restarting the API server.
startupProbes: false
certExtraSANs:
  - moya.lemon.narthollis.net
  - oidc.moya.lemon.narthollis.net
  - 192.168.174.210
extraArgs:
  feature-gates: UserNamespacesSupport=true,UserNamespacesPodSecurityStandards=true
  service-account-issuer: https://oidc.moya.lemon.narthollis.net/
  service-account-jwks-uri: https://oidc.moya.lemon.narthollis.net/openid/v1/jwks
{{- else }}
cluster:
  controlPlane:
    localAPIServerPort: 443
  apiServer:
    certSANs:
      - moya.lemon.narthollis.net
      - oidc.moya.lemon.narthollis.net
      - 192.168.174.210
    extraVolumes:
      - hostPath: /var/apiServer/
        mountPath: /etc/config
        readonly: true
    extraArgs:
      authentication-config: /etc/config/auth-configuration.yaml
      feature-gates: UserNamespacesSupport=true,UserNamespacesPodSecurityStandards=true
      service-account-issuer: https://oidc.moya.lemon.narthollis.net/
      service-account-jwks-uri: https://oidc.moya.lemon.narthollis.net/openid/v1/jwks
{{- end }}
