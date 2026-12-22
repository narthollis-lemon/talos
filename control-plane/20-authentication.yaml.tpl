# Google login for the API server.
{{- if semverCompare ">= 1.14.0-0" (.Node.RuntimeData.TalosVersion | default .TalosVersion) }}
# This replaces the default config, so "anonymous" has to be here: without it
# every path would accept anonymous requests.
apiVersion: v1alpha1
kind: KubeAuthenticationConfig
configuration:
  anonymous:
    enabled: false
  jwt:
    - issuer:
        url: https://accounts.google.com
        audiences:
          - 1050088916791-dj9v42fp35sm9o0fbkkh8tefbl056dgg.apps.googleusercontent.com
        audienceMatchPolicy: MatchAny
      claimValidationRules:
        - expression: 'claims.hd == "narthollis.net"'
          message: the hd claim must be set to example.com
        - expression: "claims.exp - claims.iat <= 86400"
          message: total token lifetime must not exceed 24 hours
      claimMappings:
        username:
          claim: "email"
          prefix: "narthollis.net:"
        uid:
          claim: "sub"
      userValidationRules:
        - expression: "!user.username.startsWith('system:')"
          message: "username cannot used reserved system: prefix"
        - expression: "user.groups.all(group, !group.startsWith('system:'))"
          message: "groups cannot used reserved system: prefix"
{{- else }}
# Anonymous access to /livez, /.well-known/openid-configuration and so on can't
# be configured here on kube 1.33+: Talos sets --anonymous-auth=false and there
# is no way to unset it.
machine:
  files:
    - path: /var/apiServer/auth-configuration.yaml
      op: create
      permissions: 0o644
      content: |
        apiVersion: apiserver.config.k8s.io/v1beta1
        kind: AuthenticationConfiguration
        jwt:
          - issuer:
              url: https://accounts.google.com
              audiences:
                - 1050088916791-dj9v42fp35sm9o0fbkkh8tefbl056dgg.apps.googleusercontent.com
              audienceMatchPolicy: MatchAny
            claimValidationRules:
              - expression: 'claims.hd == "narthollis.net"'
                message: the hd claim must be set to example.com
              - expression: "claims.exp - claims.iat <= 86400"
                message: total token lifetime must not exceed 24 hours
            claimMappings:
              username:
                claim: "email"
                prefix: "narthollis.net:"
              uid:
                claim: "sub"
            userValidationRules:
              - expression: "!user.username.startsWith('system:')"
                message: "username cannot used reserved system: prefix"
              - expression: "user.groups.all(group, !group.startsWith('system:'))"
                message: "groups cannot used reserved system: prefix"
{{- end }}
