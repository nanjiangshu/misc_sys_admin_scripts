#!/bin/bash
set -euo pipefail

# This script is used to install terraform on ubuntu

sudo apt-get update
sudo apt-get install -y git unzip

# Clone the repository
if [ ! -x ~/.tfenv/bin/tfenv ]; then
  git clone --depth=1 https://github.com/tfutils/tfenv.git ~/.tfenv
fi

# Add tfenv to your PATH so you can run it from anywhere
tfenv_path_line='export PATH="$HOME/.tfenv/bin:$PATH"'
if ! grep -qxF "$tfenv_path_line" ~/.bashrc 2>/dev/null; then
  echo "$tfenv_path_line" >> ~/.bashrc
fi

# `source ~/.bashrc` does nothing here: Ubuntu's .bashrc returns early in a
# non-interactive shell, so tfenv was never on PATH. Set it directly.
export PATH="$HOME/.tfenv/bin:$PATH"


tfenv --version

tfenv install latest
