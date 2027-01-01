# Upgrade notes

What we learned on each Talos upgrade, and what to watch for on the next ones.
This repo is public: keep secrets and security weaknesses out of here.

## Progress

Latest patch of each minor, one minor at a time.

| Talos | Status |
| --- | --- |
| 1.11.6 | Done 2026-12-22 |
| 1.12.12 | Done 2026-12-22 |
| 1.13.14 | Done 2026-12-22 |
| 1.14.8 | Done 2026-12-23 |

| Kubernetes | Status |
| --- | --- |
| 1.35.12 | Done 2026-12-23 |
| 1.36.8 | Done 2026-12-23 |
| 1.37 | Waiting for a Cilium release tested on it: 1.20 stops at 1.36 |

Check for newer patches before starting a hop.

## Every hop

1. Read the release notes and the config diff CI posts on the pull request.
2. Merge, pull, then `./healthcheck.sh healthcheck moya manual`.
3. `topf upgrade`, using `--nodes-filter`: raspberrypi-4b, then rockpi-5b, then
   the g2 nodes, then the g4 nodes. Don't move on until the health check passes.
4. `topf apply --dry-run`, then `topf apply`. Always after the upgrade: the old
   version may not know the new config fields. The dry run says whether it will
   reboot. Those reboots don't drain the node, so expect short outages.
5. Update this file.

What to expect:

- CephFS pauses briefly when the node with the active metadata servers drains.
- Pods may sit in `Pending` while a g4 node is down, as the others run short of
  CPU requests. They should clear once it is back.
- RBD volumes can take a few minutes to move, with `Multi-Attach` warnings.
- A reboot without a drain can leave dozens of failed `cilium-operator` pods. It
  tolerates nodes that aren't ready, so it keeps being sent back to the one
  shutting down. Harmless; delete them afterwards.
- raspberrypi-4b may briefly report disk pressure as pods move to it. It deletes
  old images and recovers, but takes no new pods for about 5 minutes. Wait for
  that before draining a g4 node.
- Draining rockpi-5b can send most of its pods to raspberrypi-4b, whose SD card
  is slow. They took about 9 minutes to start. Wait for them before draining a g4
  node.
- `kubectl` fails for up to a minute if the API server restarts on the node that
  holds the virtual IP, as when applying to it. The address only moves if the
  node, etcd or the kubelet stops. Use another node until then:
  `kubectl --server https://<node IP> --tls-server-name moya.lemon.narthollis.net`
- `KubeClientCertificateExpiration` can fire after a g4 node is upgraded, from a
  short-lived client certificate. It clears by itself.
- raspberrypi-4b may log `hw csum failure` once per boot. The packet is fine:
  see this [Cilium issue][csum].
- Don't use `--delete-if-eviction-fails` on the g4 nodes. It bypasses the
  disruption budgets that protect Ceph.

## 1.11.6

From 1.11.3 (raspberrypi-4b was on 1.11.5). No problems.

- Added `healthcheck.sh`, so topf waits for etcd, Kubernetes and Ceph between
  nodes.
- Gave the Ceph metadata servers a required anti-affinity (not in this repo).
  Nothing had been keeping each pair on separate nodes.
- Spegel was already crash looping on every node: it needs containerd 2.2, and
  Talos 1.11 has 2.1.

## 1.12.12

From 1.11.6. No problems, and the Rock 5B booted first time on kernel 6.18.49.

- `topf apply` rebooted every node, because Talos dropped `rbac`,
  `stableHostname` and `apidCheckExtKeyUsage` from the config. The first and
  last are now always on, and `HostnameConfig` replaces `stableHostname`. The
  names stayed the same.
- containerd 2.2 fixed Spegel. The first upgraded node wasn't ready until a
  second one gave it a peer.
- `grubUseUKICmdline: false` on the ARM boards. The new default takes the kernel
  arguments from the image, which lacks the ones the board overlays add:
  `kexec_load_disabled=1`, and on the Rock 5B its serial console and
  `cma=128MB`.

## 1.13.14

From 1.12.12. No problems, and the Rock 5B booted first time on kernel 6.18.68.

- `topf apply` only changed the installer version, and rebooted nothing.
- Nodes with Ceph RBD volumes can [hang while shutting down][rbd-hang]. Ours
  didn't. 1.13.14 puts a time limit on the step suspected of causing it.
- Bootstrap manifests, including our `extraManifests`, moved to server-side
  apply. When a node boots, Talos only creates missing ones and records the rest
  in an inventory; it doesn't update them.

## 1.14.8

From 1.13.14. No problems. Not 1.14.9: it came out on the day we planned this,
fixes nothing we need, and makes containerd wait for a new step at boot.

- Most settings move to new config documents, and Talos rejects a config that
  has both forms. topf renders each node for the version it runs, so the patches
  held both during the upgrade.
- `topf apply` no longer reboots nodes. It restarted containerd once, and the
  control plane pods on the g4 nodes.
- The ARM boards' boot arguments are now in `schematic.yaml.tpl`. With
  `UnattendedInstallConfig`, Talos ignores `grubUseUKICmdline: false` and only
  uses the arguments in the image. Listing any `console` replaces the default
  ones, so list them all. The next Talos upgrade is the first to boot with them,
  so check `/proc/cmdline` on raspberrypi-4b before going on. To check an image:
  `https://factory.talos.dev/image/<schematic>/v<version>/cmdline-metal-arm64`
- Two new defaults are off, to keep things as they were: workload isolation, and
  the API server's health probes, which need anonymous access.
- A weekly filesystem trim is on.
- etcd went from 3.6 to 3.7, which may not be possible to undo. We took a
  snapshot first.
- etcd metrics moved from port 2379 to 2383. We didn't collect them then; now
  Prometheus uses port 2381, from `control-plane/20-etcd.yaml`.
- etcd and the API server require TLS 1.3. Check old clients.
- 1.14.0 sometimes started SD card nodes in [maintenance mode][sdcard]. Ours
  started normally.

## After Talos

- Try workload isolation on one node. The Ceph RBD plugin uses the host's
  process namespace, so test mounting volumes.

## Kubernetes

1. Check that any feature gate set in this repo still exists in the new version:
   components don't start with an unknown gate. None are set now. Apply any
   change to every node, workers included, before upgrading.
2. `talosctl -n 192.168.174.220 upgrade-k8s --to <version> --dry-run`
3. Take an etcd snapshot. It contains secrets, so keep it out of this repo.
4. Run the upgrade without `--dry-run`. One node is enough: it finds the rest.
5. Set `kubernetesVersion` in `topf.yaml`. Don't run `topf apply` before that is
   merged and pulled, as it would put the old version back.

The upgrade also updates CoreDNS and our `extraManifests`.

### Extra manifests

kubelet-serving-cert-approver is pinned in `control-plane/30-manifests.yaml`, and
Renovate opens pull requests for new versions. After merging one:

1. `topf apply --dry-run`, then `topf apply`, to give the nodes the new URL.
2. `talosctl -n 192.168.174.220 upgrade-k8s --to <current version> --dry-run`,
   then again without `--dry-run`. Talos only updates existing manifests during
   this command, so it is needed even when Kubernetes stays the same. It also
   deletes the resources of any manifest that was removed from the config.

metrics-server is in the argo repo.

Each new API server may fail once or twice with `address already in use` while
the old one lets go of port 443. It recovers by itself.

### 1.35.12

From 1.34.1. No problems. `UserNamespacesPodSecurityStandards` was removed, so
both user namespace gates were dropped first.

### 1.36.8

From 1.35.12. No problems, and no config changes needed.

## Good to know

- raspberrypi-4b gets its node name, `drd214`, from DHCP. Without that it would
  join as `talos-6jj-33w`, leaving the old node behind.
- topf does the upgrades itself. `talosctl` is only used by `healthcheck.sh`,
  and 1.14.8 works against 1.11 nodes.

[rbd-hang]: https://github.com/siderolabs/talos/issues/13934
[csum]: https://github.com/cilium/cilium/issues/50133
[sdcard]: https://github.com/siderolabs/talos/issues/14359
