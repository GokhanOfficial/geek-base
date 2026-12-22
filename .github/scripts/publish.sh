#!/usr/bin/env bash
# Copies the tested image (REF, name@digest) to every tag in TAGS (one per line).
# Dated tags are immutable: one that already exists is left alone.
set -euo pipefail

digest=${REF##*@}

tag_exists() {
  local out attempt
  for attempt in 1 2 3; do
    if out=$(docker buildx imagetools inspect "$1" 2>&1); then return 0; fi
    if grep -qi 'not found' <<<"$out"; then return 1; fi
    echo "::warning::could not look up $1 (attempt $attempt): $out" >&2
    sleep $((attempt * ${RETRY_DELAY:-10}))
  done
  # Unknown state: stop instead of risking an overwrite.
  exit 1
}

args=()
while IFS= read -r tag; do
  [ -n "$tag" ] || continue
  if [[ $tag =~ :[0-9.]+-[0-9]{8}-[0-9a-f]+$ ]] && tag_exists "$tag"; then
    echo "::warning::$tag already exists and is immutable; pin $digest to get this build"
    continue
  fi
  args+=(-t "$tag")
done <<<"$TAGS"

for attempt in 1 2 3; do
  if docker buildx imagetools create "${args[@]}" "$REF"; then break; fi
  if [ "$attempt" = 3 ]; then exit 1; fi
  echo "::warning::publish attempt $attempt failed"
  sleep $((attempt * ${RETRY_DELAY:-10}))
done

# What Docker Hub serves must be what was tested.
for ((i = 1; i < ${#args[@]}; i += 2)); do
  published=$(docker buildx imagetools inspect "${args[i]}" --format '{{.Manifest.Digest}}')
  if [ "$published" != "$digest" ]; then
    echo "::error::${args[i]} is $published, tested $digest"
    exit 1
  fi
  echo "${args[i]}@$digest" | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}"
done
