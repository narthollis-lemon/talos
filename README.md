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

Secrets live outside this repo, in `~/.private/topf/lemon/secrets.yaml`. Fetch them
from Bitwarden with `./get-talsecrets.sh`. topf reads them through
`secrets-provider.sh`, which fails rather than let topf generate a new set.

```bash
topf render            # write configs to output/, offline (contains secrets)
topf apply --dry-run   # diff against the running nodes
topf apply             # apply, asking for confirmation
topf upgrade           # roll out a Talos version or extension change
```

Upgrade Kubernetes with `talosctl upgrade-k8s`, then update `topf.yaml`.

## Tools

* [topf](https://github.com/postfinance/topf) 0.7 or later (needs node classes)
* [talosctl](https://www.talos.dev/)
* [bw cli](https://bitwarden.com/help/cli/#download-and-install)

## CI

Pull requests get a comment showing how each node's rendered config changes.
It uses throwaway secrets, so the real ones are never given to GitHub. Run it
locally on committed changes with `ci/render-diff.sh [base-ref]`.
