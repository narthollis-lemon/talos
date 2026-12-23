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
