#!/bin/bash
# change docker lib to another location with larger storage

usage="
USAGE: $0: <new_docker_path>

Example:

$0 /media/storage/data/docker
"

if [ "$1" == "" ];then
    echo "$usage"
    exit 1
fi
new_docker_path=$1


# Build the new daemon.json before stopping docker, so a failure here leaves
# docker running. Write to a temp file: piping into `tee` on the same file
# can truncate daemon.json before jq has read it.
tmpjson=$(mktemp)
trap 'rm -f "$tmpjson"' EXIT
# read the current config in one privileged step, so a sudo failure aborts
# instead of being taken for a missing file (which would drop its settings)
if ! current_json=$(sudo sh -c 'if [ -s /etc/docker/daemon.json ]; then cat /etc/docker/daemon.json; else echo "{}"; fi'); then
    echo "Failed to read /etc/docker/daemon.json; nothing was changed" >&2
    exit 1
fi
# -s -e: the file must hold exactly one JSON object
if ! printf '%s\n' "$current_json" | jq -e -s --arg p "$new_docker_path" \
        'if length == 1 and (.[0] | type) == "object" then .[0] + {"data-root": $p} else error("daemon.json is not a single JSON object") end' \
        > "$tmpjson" || [ ! -s "$tmpjson" ]; then
    echo "Failed to build the new /etc/docker/daemon.json; nothing was changed" >&2
    exit 1
fi

sudo systemctl stop docker.service
sudo systemctl stop docker.socket

if [ ! -d "$new_docker_path" ];then
    sudo mkdir -p "$new_docker_path"
fi

sudo mkdir -p /etc/docker
cat "$tmpjson"
# Replace daemon.json atomically in one privileged step: write a temp file
# next to the real target (following a symlink), give it the owner and mode
# of the existing file (0644 for a new one), then rename it into place.
# A failed write leaves the original untouched.
if ! sudo sh -c '
    set -e
    target=$(readlink -f /etc/docker/daemon.json)
    tmp=$(mktemp "$(dirname "$target")/.daemon.json.XXXXXX")
    trap "rm -f \"$tmp\"" EXIT
    cat > "$tmp"
    if [ -e "$target" ]; then
        chown --reference="$target" "$tmp"
        chmod --reference="$target" "$tmp"
    else
        chmod 0644 "$tmp"
    fi
    mv -f "$tmp" "$target"
    trap - EXIT
' < "$tmpjson"; then
    echo "Failed to write /etc/docker/daemon.json; it is unchanged, restarting docker" >&2
    sudo systemctl start docker
    exit 1
fi

sudo rsync -aqxP /var/lib/docker/ "$new_docker_path"/

sudo systemctl daemon-reload
sudo systemctl start docker
