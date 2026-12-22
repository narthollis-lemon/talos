#!/usr/bin/env bash
# Validate the machine configs at HEAD and print, as Markdown, how they differ
# from a base ref. Both sides are rendered from Git with the same throwaway
# secrets, so the real ones are never needed and never read.
#
# This runs code from HEAD, so read a stranger's branch before running it locally.
#
# Usage: ci/render-diff.sh [base-ref]     (default: main)
set -euo pipefail

base=${1:-main}
cd "$(git rev-parse --show-toplevel)"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

render() { # <ref> <dir>
  mkdir -p "$tmp/$2" "$tmp/$2-out"
  git archive "$1" | tar x -C "$tmp/$2"
  if [ ! -f "$tmp/$2/topf.yaml" ]; then
    echo "$1 has no topf.yaml, treating it as empty" >&2
    return
  fi
  # Swap the real secrets for a throwaway bundle. topf generates it on the first
  # render and the second one reuses it, so secrets never show up in the diff.
  sed -i '/^secrets\(Provider\|Path\):/d' "$tmp/$2/topf.yaml"
  if grep -qi 'secrets\(provider\|path\)' "$tmp/$2/topf.yaml"; then
    echo "can't replace the secrets setting in topf.yaml at $1" >&2
    exit 1
  fi
  printf '\nsecretsPath: %s\n' "$tmp/secrets.yaml" >>"$tmp/$2/topf.yaml"
  # No inherited environment: templates can print variables, and without
  # BW_SESSION the real secrets provider can't read anything.
  env -i PATH="$PATH" HOME="$tmp" \
    topf --confirm=false --topfconfig "$tmp/$2/topf.yaml" render -o "$tmp/$2-out" >&2
  # Fail closed if the configs hold any secrets but the throwaway ones.
  id=$(sed -n 's/^ *id: *//p' "$tmp/secrets.yaml" || true)
  for f in "$tmp/$2-out"/*.yaml; do
    if [ -z "$id" ] || ! grep -qF -- "$id" "$f"; then
      echo "$1 wasn't rendered with the throwaway secrets, not showing a diff" >&2
      exit 1
    fi
  done
}

render HEAD head
for f in "$tmp"/head-out/*.yaml; do
  talosctl validate -m metal --strict -c "$f" >&2
done
render "$base" base

# Nodes with the same diff are reported together.
mkdir "$tmp/diffs"
for f in $(cd "$tmp" && ls base-out head-out | grep '\.yaml$' | sort -u); do
  a=$tmp/base-out/$f b=$tmp/head-out/$f node=${f%.yaml}
  if [ ! -f "$b" ]; then
    echo "Node removed." >"$tmp/d"
  elif [ ! -f "$a" ]; then
    echo "New node." >"$tmp/d"
  elif diff -U3 --label base --label head "$a" "$b" >"$tmp/d"; then
    continue
  fi
  id=$(sha256sum <"$tmp/d" | cut -c1-64)
  cp "$tmp/d" "$tmp/diffs/$id.diff"
  echo "$node" >>"$tmp/diffs/$id.nodes"
done

echo "### Machine config changes"
echo
if [ -z "$(ls "$tmp/diffs")" ]; then
  echo "None. Every node renders the same config as before."
  exit
fi
# GitHub limits a comment to 65536 characters, shared by all the diffs.
budget=60000
for n in "$tmp"/diffs/*.nodes; do
  size=$(wc -c <"${n%.nodes}.diff")
  echo "**$(paste -sd, "$n" | sed 's/,/, /g')**"
  echo
  echo '````diff'
  head -c "$budget" "${n%.nodes}.diff"
  [ "$size" -le "$budget" ] || printf '\n... truncated, run ci/render-diff.sh locally\n'
  echo '````'
  echo
  budget=$((size < budget ? budget - size : 0))
done
echo "Rendered with throwaway secrets. This compares Git with Git: it doesn't show drift on the nodes, or whether applying will reboot them."
