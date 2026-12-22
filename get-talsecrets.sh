#!/bin/sh
# Fetch the cluster secrets from Bitwarden to where secrets-provider.sh reads
# them. Needs an unlocked vault: export BW_SESSION="$(bw unlock --raw)"
set -eu
umask 077
dir=$HOME/.private/topf/lemon
mkdir -p "$dir"

# Download next to the target first, so a failure can't damage a good copy.
tmp=$(mktemp -d "$dir/.fetch.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
bw get attachment talsecret.sops.yaml --itemid e3848046-bde9-44cb-969f-b2300071b6f6 --output "$tmp/secrets.yaml"
[ -s "$tmp/secrets.yaml" ] || { echo "Bitwarden returned nothing" >&2; exit 1; }
chmod 600 "$tmp/secrets.yaml"
mv "$tmp/secrets.yaml" "$dir/secrets.yaml"
echo "Saved $dir/secrets.yaml"
