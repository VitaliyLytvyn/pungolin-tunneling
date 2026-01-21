#!/usr/bin/env bash
set -euo pipefail

echo "Hello from pangolin-try"

sudo apt-get update -y

# PNGOLIN
# https://docs.pangolin.net/self-host/quick-install

mkdir -p ~/docker/pangolin
cd ~/docker/pangolin/

# Download the installer
# Connect to your server via SSH and download the installer:
curl -fsSL https://static.pangolin.net/get-installer.sh | bash

# sudo ./installer
# Needs to run manually
