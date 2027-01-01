#!/usr/bin/env bash
# Called by topf (healthcheckProvider in topf.yaml) after each node it changes.
# Waits until Talos, etcd, Kubernetes and Ceph have recovered, so that the next
# node is never taken down while Ceph is still short of a replica. Read only.
#
# Called as: healthcheck.sh healthcheck <clusterName> <nodeName>
# Uses your own talosctl login. For kubectl it has topf make an admin login that
# expires soon after the timeout, so Bitwarden must be unlocked, as for topf itself.
set -euo pipefail

if [ "${1:-}" != healthcheck ]; then
  echo "usage: $0 healthcheck <clusterName> <nodeName>" >&2
  exit 1
fi
cluster=${2:?cluster name missing}
timeout=${TIMEOUT:-1800}

# mktemp makes it readable only by you, and the runtime directory is in memory.
kubeconfig=$(mktemp "${XDG_RUNTIME_DIR:-/tmp}/healthcheck-kubeconfig.XXXXXX")
trap 'rm -f "$kubeconfig"' EXIT
if ! topf kubeconfig --user healthcheck --validity "$((timeout + 300))s" >"$kubeconfig"; then
  echo "couldn't make a temporary kubectl login" >&2
  exit 1
fi
kube=(kubectl --kubeconfig "$kubeconfig" --context "healthcheck@$cluster" --request-timeout=15s)

ips() { # <label selector>
  "${kube[@]}" get nodes -l "$1" -o json | jq -er '
    [.items[].status.addresses | map(select(.type == "InternalIP"))[0].address]
    | if length > 0 then join(",") else error("no nodes match") end'
}

# Covers etcd membership, the control plane and every node being ready.
talos_healthy() {
  local cp workers
  cp=$(ips node-role.kubernetes.io/control-plane) || return 1
  workers=$(ips '!node-role.kubernetes.io/control-plane') || return 1
  timeout 90 talosctl -n "${cp%%,*}" health --wait-timeout 60s \
    --control-plane-nodes "$cp" --worker-nodes "$workers"
}

# Looks at the data rather than at HEALTH_OK, which also covers warnings that
# have nothing to do with it. Scrubbing PGs are active+clean+scrubbing.
ceph_healthy() {
  timeout 30 "${kube[@]}" -n rook-ceph exec deploy/rook-ceph-tools -- \
    ceph --connect-timeout 10 status --format json | jq -e '
      (.quorum_names | length) == .monmap.num_mons
      and .osdmap.num_osds > 0
      and .osdmap.num_up_osds == .osdmap.num_osds
      and .osdmap.num_in_osds == .osdmap.num_osds
      and .pgmap.num_pgs > 0
      and ([.pgmap.pgs_by_state[]
            | select(.state_name | startswith("active+clean")) | .count] | add)
          == .pgmap.num_pgs'
}

deadline=$((SECONDS + timeout))
until out=$(talos_healthy 2>&1) && out=$(ceph_healthy 2>&1); do
  if ((SECONDS >= deadline)); then
    printf 'still not healthy after %s, last check said:\n%s\n' "${3:-the last node}" "$out" >&2
    exit 1
  fi
  sleep "${INTERVAL:-15}"
done
