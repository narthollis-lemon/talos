#!/usr/bin/env bash
# Adds this repo's kubeconfig to KUBECONFIG in every new bash shell. Safe to run again, and needed
# if you move the repo. To undo it, delete the line it adds to ~/.bashrc.
set -euo pipefail

kubeconfig=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)/kubeconfig.yaml
rc=$HOME/.bashrc
marker='# added by setup.bash in the moya talos repo'

printf -v file %q "$kubeconfig"
# shellcheck disable=SC2016 # expanded when the shell starts
printf -v line 'KUBECONFIG=${KUBECONFIG:-$HOME/.kube/config}; case ":$KUBECONFIG:" in *:%s:*) ;; *) KUBECONFIG+=:%s ;; esac; export KUBECONFIG %s' \
  "$file" "$file" "$marker"

touch "$rc"
if grep -qxF -- "$line" "$rc"; then
  echo "$rc is already set up."
else
  others=$(grep -vF -- "$marker" "$rc" || [ $? = 1 ]) # 1 is no lines left; anything else is an error
  # Written in place, in case it's a symlink
  printf '%s\n' ${others:+"$others"} "$line" >"$rc"
  echo "Updated $rc. Open a new shell to use it."
fi
command -v kubectl-oidc_login >/dev/null ||
  echo "kubectl-oidc_login isn't on your PATH yet: https://github.com/int128/kubelogin"
