#!/bin/sh
# Called by topf (secretsProvider in topf.yaml) to read the cluster secrets,
# which are kept outside this repo. Never stores any: if the file is missing it
# fails, because topf would otherwise generate a new set for a live cluster.
set -eu
file=$HOME/.private/topf/lemon/secrets.yaml

case "${1:-} ${2:-}" in
"secrets get")
  if [ ! -s "$file" ]; then
    echo "$file is missing or empty, run ./get-talsecrets.sh" >&2
    exit 1
  fi
  exec cat "$file"
  ;;
*)
  echo "refusing '$*': this provider only reads secrets" >&2
  exit 1
  ;;
esac
