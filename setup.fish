#!/usr/bin/env fish
# Adds this repo's kubeconfig to KUBECONFIG in every new fish shell. Safe to run again, and needed
# if you move the repo. To undo it, delete the file it writes.

set -l kubeconfig (path resolve (status dirname))/kubeconfig.yaml
set -l conf $__fish_config_dir/conf.d/moya-kubeconfig.fish

mkdir -p (path dirname $conf); or exit 1
echo "# Written by setup.fish in the moya talos repo
set -q KUBECONFIG[1]; or set -gx KUBECONFIG \$HOME/.kube/config
contains -- "(string escape -- $kubeconfig)" (string split : -- \$KUBECONFIG)
or set -gx KUBECONFIG \$KUBECONFIG:"(string escape -- $kubeconfig) >$conf
or exit 1

echo "Wrote $conf. Open a new shell to use it."
if grep -qs KUBECONFIG $__fish_config_dir/config.fish
    echo "config.fish also mentions KUBECONFIG. It runs later, so check it doesn't replace the value."
end
type -q kubectl-oidc_login
or echo "kubectl-oidc_login isn't on your PATH yet: https://github.com/int128/kubelogin"
exit 0
