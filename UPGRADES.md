# Upgrade notes

What we learned on each Talos upgrade, and what to watch for on the next ones.
This repo is public: keep secrets and security weaknesses out of here.

## Progress

Latest patch of each minor, one minor at a time. Kubernetes stays on 1.34.1
until Talos is done; every version below supports it.

| Talos | Status |
| --- | --- |
| 1.11.6 | Done 2026-12-22 |
| 1.12.12 | Done 2026-12-22 |
| 1.13.14 | Done 2026-12-22 |
| 1.14.8 | Next |

Check for newer patches before starting a hop.

## Every hop

1. Read the release notes and the config diff CI posts on the pull request.
2. Merge, pull, then `./healthcheck.sh healthcheck moya manual`.
3. `topf upgrade`, using `--nodes-filter`: raspberrypi-4b, then rockpi-5b, then
   the g4 nodes. Don't move on until the health check passes.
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
- `KubeClientCertificateExpiration` can fire after a g4 node is upgraded, from a
  short-lived client certificate. It clears by itself.
- raspberrypi-4b may log `hw csum failure` once per boot. The packet is fine; see
  this [Cilium issue][csum].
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

- Look for `UnattendedInstallConfig` in the CI diff. When it is present, Talos
  ignores `grubUseUKICmdline: false`, so the ARM boards would lose their kernel
  arguments at the upgrade after that. Fix: put them in `extraKernelArgs` in
  `schematic.yaml.tpl`, and check the image has them, as ARM overlays
  [used to ignore it][sbc-args]:
  `https://factory.talos.dev/image/<schematic>/v<version>/cmdline-metal-arm64`
- etcd metrics move from port 2379 to 2383. Check monitoring and firewalls.
- etcd and the API server require TLS 1.3. Check old clients.
- 1.14.0 sometimes started SD card nodes in [maintenance mode][sdcard]. The fix
  appears to be in 1.14.2.

## After Talos

- Kubernetes 1.34 to 1.37, one minor at a time. Before each, check that the
  `UserNamespacesSupport` and `UserNamespacesPodSecurityStandards` feature gates
  in this repo still exist: components don't start with an unknown gate.

## Good to know

- raspberrypi-4b gets its node name, `drd214`, from DHCP. Without that it would
  join as `talos-6jj-33w`, leaving the old node behind.
- topf does the upgrades itself. `talosctl` is only used by `healthcheck.sh`,
  and 1.14.8 works against 1.11 nodes.

[rock5t]: https://github.com/siderolabs/sbc-rockchip/issues/112
[rbd-hang]: https://github.com/siderolabs/talos/issues/13934
[csum]: https://github.com/cilium/cilium/issues/50133
[sbc-args]: https://github.com/siderolabs/sbc-rockchip/issues/101
[sdcard]: https://github.com/siderolabs/talos/issues/14359
