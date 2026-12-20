#!/usr/bin/env bash
# Offline regression tests. All fixtures are synthetic and use an unreachable local endpoint.
set -euo pipefail
umask 077
script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
export KUBECONFIG="$root/ignored-config"
destination=$root/config
passed=0

cat > "$root/valid.yaml" <<'YAML'
# The API version need not be the first line.
kind: Config
apiVersion: v1
clusters:
- name: offline
  cluster:
    server: https://127.0.0.1:1
contexts:
- name: offline
  context:
    cluster: offline
    user: synthetic
current-context: offline
users:
- name: synthetic
  user:
    token: TEST_ONLY_NOT_A_SECRET
YAML
cat > "$root/valid.json" <<'JSON'
{"apiVersion":"v1","kind":"Config","clusters":[{"name":"offline","cluster":{"server":"https://127.0.0.1:1"}}],"contexts":[{"name":"offline","context":{"cluster":"offline","user":"synthetic"}}],"current-context":"offline","users":[{"name":"synthetic","user":{"token":"TEST_ONLY_NOT_A_SECRET"}}]}
JSON
sed 's/current-context: offline/current-context: missing/' "$root/valid.yaml" > "$root/missing-context.yaml"
sed 's/cluster: offline/cluster: missing/' "$root/valid.yaml" > "$root/missing-cluster.yaml"
sed '/server: https:/s|https://127.0.0.1:1|""|' "$root/valid.yaml" > "$root/missing-server.yaml"
printf '%s' 'not a kubeconfig' > "$root/invalid"
printf '%s' 'apiVersion: [' > "$root/malformed"

check_clean() {
  test -z "$(find "$root" -maxdepth 1 -name '.grazyna-kubeconfig.*' -print -quit)"
  ! grep -q 'TEST_ONLY_NOT_A_SECRET' "$root/output"
}
accept() {
  local name=$1 input=$2 expected=$3
  printf old > "$destination"
  chmod 644 "$destination"
  KUBE_CONFIG="$input" bash "$script_dir/configure-kubeconfig.sh" "$destination" > "$root/output" 2>&1
  cmp -- "$expected" "$destination"
  test "$(stat -c '%a' "$destination")" = 600
  check_clean
  printf 'PASS %s\n' "$name"
  passed=$((passed + 1))
}
reject() {
  local name=$1 input=$2
  printf previous > "$destination"
  if KUBE_CONFIG="$input" bash "$script_dir/configure-kubeconfig.sh" "$destination" > "$root/output" 2>&1; then
    printf 'FAIL %s: accepted invalid input\n' "$name" >&2
    exit 1
  fi
  test "$(cat "$destination")" = previous
  check_clean
  printf 'PASS %s\n' "$name"
  passed=$((passed + 1))
}
# Command substitution removes trailing newlines, so fixtures use exact bytes sent as a secret.
for f in valid.yaml valid.json; do
  printf '%s' "$(cat "$root/$f")" > "$root/input-$f"
  accept "raw-$f" "$(cat "$root/input-$f")" "$root/input-$f"
  accept "base64-$f" "$(base64 "$root/input-$f")" "$root/input-$f"
done
reject empty ''
reject malformed "$(cat "$root/malformed")"
reject invalid-base64 '%%%%'
reject base64-invalid-config "$(base64 "$root/invalid")"
reject missing-context "$(cat "$root/missing-context.yaml")"
reject missing-cluster "$(cat "$root/missing-cluster.yaml")"
reject missing-server "$(cat "$root/missing-server.yaml")"
reject base64-missing-context "$(base64 "$root/missing-context.yaml")"
printf 'KUBECONFIG_TESTS=%d/12 PASS\n' "$passed"
