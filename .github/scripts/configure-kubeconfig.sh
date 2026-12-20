#!/usr/bin/env bash
# Validate a trusted deployment secret locally; never contact the cluster here.
set -euo pipefail
umask 077

if [[ $# -ne 1 ]]; then
  echo '::error::Expected a destination kubeconfig path' >&2
  exit 1
fi
if [[ -z ${KUBE_CONFIG:-} ]]; then
  echo '::error::KUBE_CONFIG secret is missing' >&2
  exit 1
fi

secret=$KUBE_CONFIG
unset KUBE_CONFIG

command -v kubectl >/dev/null || { echo '::error::kubectl is required' >&2; exit 1; }
destination=$1
parent=$(dirname -- "$destination")
mkdir -p -m 700 -- "$parent"
work=$(mktemp -d -- "$parent/.grazyna-kubeconfig.XXXXXX")
trap 'rm -rf -- "$work"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
printf '%s' "$secret" > "$work/raw"
unset secret

valid_config() {
  local candidate=$1 server
  # kubectl's config commands parse YAML/JSON without contacting an API server.
  kubectl --kubeconfig "$candidate" config current-context >/dev/null 2>&1 || return 1
  server=$(kubectl --kubeconfig "$candidate" config view --minify \
    -o 'jsonpath={.clusters[0].cluster.server}' 2>/dev/null) || return 1
  [[ -n $server ]]
}

if valid_config "$work/raw"; then
  candidate=$work/raw
elif base64 --decode "$work/raw" > "$work/decoded" 2>/dev/null && valid_config "$work/decoded"; then
  candidate=$work/decoded
else
  echo '::error::KUBE_CONFIG is not a usable raw or base64-encoded kubeconfig with a current context and cluster server' >&2
  exit 1
fi

chmod 600 -- "$candidate"
# Same-directory atomic replacement; invalid input never overwrites an existing file.
mv -fT -- "$candidate" "$destination"
