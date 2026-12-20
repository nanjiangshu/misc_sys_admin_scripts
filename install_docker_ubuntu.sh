#!/bin/bash
set -euo pipefail

# This script is used to install docker and docker compose CLI on ubuntu

# get.docker.com installs docker-ce together with the docker-compose-plugin
# package, so `docker compose` comes from apt and is updated with the system.
curl -fsSL https://get.docker.com/ | sh

sudo usermod -aG docker "$USER"

# The old version of this script put a per-user copy in ~/.docker/cli-plugins,
# which takes precedence over the system plugin; warn so it can be removed.
if [ -e ~/.docker/cli-plugins/docker-compose ]; then
  echo "Note: ~/.docker/cli-plugins/docker-compose shadows the system compose plugin;" \
       "remove it to use the one installed by apt." >&2
fi

# `docker compose version` needs no daemon access, so run it as this user
docker compose version
