#!/bin/bash
# stop on the first failure, so a failed download/install/update is not
# reported as success
set -eo pipefail

# Set the location and file name of the Miniconda installer script
MINICONDA_INSTALLER="https://repo.anaconda.com/miniconda/Miniconda3-latest-Linux-$(uname -m).sh"
  
# Set the installation directory
MINICONDA_DIR="$HOME/miniconda3"

# Create a temporary directory and move into it
TMPDIR=$(mktemp -d)
cd $TMPDIR

# Ensures that when the script exits, the temporary directory is deleted
trap 'rm -rf "$TMPDIR"' EXIT

pushd .

# Download the Miniconda installer script
wget "$MINICONDA_INSTALLER" -O miniconda.sh

# Install Miniconda. On a rerun, update the existing installation (-u);
# never use -u on a directory that is not a conda install, since it would
# overwrite it.
if [ -f "$MINICONDA_DIR/bin/conda" ] && [ -x "$MINICONDA_DIR/bin/conda" ] \
        && [ -e "$MINICONDA_DIR/conda-meta/history" ]; then
    bash miniconda.sh -b -u -p "$MINICONDA_DIR"
elif [ -e "$MINICONDA_DIR" ]; then
    echo "$MINICONDA_DIR exists but is not a conda installation; not touching it" >&2
    exit 1
else
    bash miniconda.sh -b -p "$MINICONDA_DIR"
fi

# Add Miniconda to PATH, once
conda_path_line="export PATH=\"$MINICONDA_DIR/bin:\$PATH\""
if ! grep -qxF "$conda_path_line" ~/.bashrc 2>/dev/null; then
  echo "## Add paths for miniconda3" >> ~/.bashrc
  echo "$conda_path_line" >> ~/.bashrc
fi

# `source ~/.bashrc` does not help here: Ubuntu's .bashrc returns early in a
# non-interactive shell, so `conda` was not found. Call it by full path.
"$MINICONDA_DIR/bin/conda" update -n base -y conda

popd

echo "Miniconda installed successfully"