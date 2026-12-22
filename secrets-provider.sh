#!/bin/sh
# Called by topf (secretsProvider in topf.yaml) to read the cluster secrets
# straight from Bitwarden, so there is no copy on disk. Never stores any: if they
# can't be read it fails, because topf would otherwise generate a new set for a
# live cluster.
set -eu

if [ "${1:-} ${2:-}" != "secrets get" ]; then
  echo "refusing '$*': this provider only reads secrets" >&2
  exit 1
fi
if [ -z "${BW_SESSION:-}" ]; then
  echo 'Bitwarden is locked, run: export BW_SESSION="$(bw unlock --raw)"' >&2
  exit 1
fi

# --nointeraction: fail rather than prompt, topf is reading our output.
secrets=$(bw --nointeraction get attachment talsecret.sops.yaml \
  --itemid e3848046-bde9-44cb-969f-b2300071b6f6 --raw)
if [ -z "$secrets" ]; then
  echo "Bitwarden returned an empty secrets file" >&2
  exit 1
fi
printf '%s\n' "$secrets"
