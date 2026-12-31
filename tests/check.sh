#!/usr/bin/env bash
# check.sh   Render what each environment would run, then build the image and test it.
set -euo pipefail
cd "$(dirname "$0")/.."
service=mimir
releases=https://github.com/platform-factory/platform-blueprints/releases/download
fail() { echo "$1" >&2; exit 1; }

for folder in sharednp sharedprd; do
  target=k8s/$folder/$service
  # Argo CD would also run a chart or template committed here, wherever it came from.
  [[ "$(git ls-files "k8s/$folder")" == "$target/Chart.yaml"$'\n'"$target/values.yaml" ]] ||
    fail "k8s/$folder must hold only $service/Chart.yaml and $service/values.yaml in Git"
  # Helm ignores any other top-level setting without a warning.
  if ! grep -q '^workload:$' "$target/values.yaml" || grep -qvE '^(workload:$| |#|$)' "$target/values.yaml"; then
    fail "$target/values.yaml: start with 'workload:' at the left margin and put every setting under it"
  fi
  # Helm prints one line per chart: name, version, address, and "ok" once it is downloaded.
  chart=$(helm dependency list "$target" --max-col-width 0 | awk 'NR > 1 && NF')
  read -r name version address status <<< "$chart"
  [[ "$chart" != *$'\n'* && "$name" == workload && "$address" == "$releases/workload-$version" ]] ||
    fail "$target/Chart.yaml must use only the workload chart, from $releases/workload-VERSION"
  if [[ "$status" != ok ]]; then helm dependency update "$target" >/dev/null; fi
  # The chart itself refuses a tag that no release made. "unpublished" runs nothing.
  helm template "$service" "$target" --namespace observe >/dev/null
  grep -qE "^    repository: us-central1-docker\.pkg\.dev/[a-z0-9-]+/workloads/$service$" "$target/values.yaml" ||
    fail "$target/values.yaml must name this service's own image"
  # The platform makes one bucket for each service and names it after the environment and the domain.
  grep -qE "^    BUCKET: [a-z0-9-]+-$folder-observe-$service$" "$target/values.yaml" ||
    fail "$target/values.yaml: BUCKET must end in $folder-observe-$service"
  grep -q '^bucket:$' "resources/$folder/storage.yaml" || fail "resources/$folder/storage.yaml must ask for the bucket"
  echo "ok   $folder"
done

# For the reviewer to read. A difference is not a failure.
for file in "k8s/%/$service/Chart.yaml" "k8s/%/$service/values.yaml" "resources/%/storage.yaml"; do
  echo "Differences between shared-nonprod and shared-prod in ${file/\%/ENVIRONMENT}:"
  diff "${file/\%/sharednp}" "${file/\%/sharedprd}" || [[ $? -eq 1 ]]
done

docker build --quiet --tag "$service:check" . >/dev/null
bash tests/image.sh "$service:check"
