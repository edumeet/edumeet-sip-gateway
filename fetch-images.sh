#!/bin/bash
# Loads images of the SIPMediaGW version in SIPMEDIAGW_VERSION from the build server, and tags
# each one <name>:local. Usage: IMAGES_URL=... fetch-images.sh <name>...
# The build server builds them with edumeet-sip-gateway/build_and_publish.sh and writes the
# version it built in current_sip_version.txt. An image whose tag Docker already has is not
# downloaded again: each build has a new tag. The gateway image also says its version in GW_VERSION,
# so a <name>:local with this version gets its tag back.

set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

ref="$(tr -d '[:space:]' < "$repo_dir/SIPMEDIAGW_VERSION")"
missing=()
for name in "$@"; do
    if docker image inspect "edumeet/$name:$ref" >/dev/null 2>&1; then
        echo "$name $ref is already loaded."
    elif docker image inspect -f '{{range .Config.Env}}{{println .}}{{end}}' "$name:local" 2>/dev/null \
        | grep -qx "GW_VERSION=$ref"; then
        docker tag "$name:local" "edumeet/$name:$ref"
        echo "$name $ref is already loaded."
    else
        missing+=("$name")
    fi
done

if [ "${#missing[@]}" -gt 0 ]; then
    : "${IMAGES_URL:?Set IMAGES_URL}"
    built="$(curl -fsSL --max-time 15 "$IMAGES_URL/current_sip_version.txt" | tr -d '[:space:]')" || {
        echo "Cannot read $IMAGES_URL/current_sip_version.txt." >&2
        exit 1
    }
    if [ "$built" != "$ref" ]; then
        echo "The build server has the images of $built, but SIPMEDIAGW_VERSION is $ref." >&2
        echo "Run build_and_publish.sh on the build server, or git pull in $repo_dir." >&2
        exit 1
    fi
    for name in "${missing[@]}"; do
        echo "Loading $name $ref..."
        if ! curl -fsSL "$IMAGES_URL/${name}_${ref}.tar" | docker load; then
            echo "Cannot load $IMAGES_URL/${name}_${ref}.tar." >&2
            exit 1
        fi
    done
fi

for name in "$@"; do
    docker tag "edumeet/$name:$ref" "$name:local"
done
