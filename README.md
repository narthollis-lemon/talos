# Moya Talos Config Repo

Machine config for the moya cluster, managed with [topf](https://postfinance.github.io/topf/).

## Layout

| Path | Applies to |
| --- | --- |
| `topf.yaml` | Inventory: versions, and one line per node |
| `schematic.yaml.tpl` | Talos image extensions, picked by class |
| `all/` | Every node |
| `control-plane/`, `worker/` | Nodes with that role |
| `class/<class>/` | One hardware type |

Patches merge in that order, later ones winning. There is no per-node config:
to add a node, add a line to `topf.yaml` and give it a class.

Hostnames are not set here. Control plane VIP is 192.168.174.210.

## Usage

topf reads the cluster secrets straight from Bitwarden through
`secrets-provider.sh`, so unlock the vault first. If they can't be read, it fails
rather than let topf generate a new set.

```bash
export BW_SESSION="$(bw unlock --raw)"

topf render            # write configs to output/, offline (contains secrets)
topf apply --dry-run   # diff against the running nodes
topf apply             # apply, asking for confirmation
topf upgrade           # roll out a Talos version or extension change
```

Upgrade Talos one minor version at a time, going to the latest patch of each.
Before the first node, run `./healthcheck.sh healthcheck moya manual`; topf runs
it again after every node it changes and stops if etcd or Ceph don't recover.
Keep [UPGRADES.md](UPGRADES.md) up to date as you go.

Upgrade Kubernetes with `talosctl upgrade-k8s`, then update `topf.yaml`.

## kubectl

`kubeconfig.yaml` has no credentials. Its two contexts sign in with Kanidm:

| Context | Access | Lasts |
| --- | --- | --- |
| `moya` | Read-only without secrets, even for admins | Until unused for 7 days |
| `moya-admin` | Full | About 30 minutes |

1. Install [kubelogin](https://github.com/int128/kubelogin) as `kubectl-oidc_login`
   somewhere on your `PATH`.
2. Add the file in this repo to `KUBECONFIG`, after what's already there or the
   standard location. Run one of these from the top of this repo, only once. It
   applies to new shells too.

   fish:

   ```fish
   set -q KUBECONFIG; or set -Ux KUBECONFIG "$HOME/.kube/config"
   set -Ux KUBECONFIG "$KUBECONFIG:$PWD/kubeconfig.yaml"
   ```

   bash:

   ```bash
   echo "export KUBECONFIG=\"${KUBECONFIG:-$HOME/.kube/config}:$PWD/kubeconfig.yaml\"" >> ~/.bashrc
   source ~/.bashrc
   ```

   Keep your own file first: `kubectl` saves changes such as the current context
   there, rather than in the file in Git. Then make the read-only context the default:

   ```bash
   kubectl config use-context moya
   ```

3. Check both with `kubectl auth whoami` and
   `kubectl --context moya-admin auth whoami`.

People, groups and what each group can do are in the argo repo
(`infra/kanidm`, `infra/kubectl-login`). Keep an `admin@moya` login as well: it
works when Kanidm is down, and `healthcheck.sh` uses it.

## Tools

* [topf](https://github.com/postfinance/topf) 0.7 or later (needs node classes)
* [talosctl](https://www.talos.dev/)
* kubectl (with an `admin@moya` context) and jq, for `healthcheck.sh`
* [bw cli](https://bitwarden.com/help/cli/#download-and-install)

## Renovate

Renovate opens pull requests for the cert approver and CI tools. New Talos
and Kubernetes versions are only listed on its dashboard issue, because those
upgrades are planned with [UPGRADES.md](UPGRADES.md).

## CI

Pull requests get a comment showing how each node's rendered config changes.
It uses throwaway secrets, so the real ones are never given to GitHub. Run it
locally on committed changes with `ci/render-diff.sh [base-ref]`.
