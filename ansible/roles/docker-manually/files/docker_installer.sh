#!/usr/bin/env bash
# set -euo pipefail

echo "Hello from docker-manually"

sudo apt-get update -y

# Delete Docker desktop if installed

# If you previously had Docker Desktop installed you’ll also need to delete a paths.
rm ~/.docker/contexts >/dev/null 2>&1 || true
rm ~/.docker/features.json >/dev/null 2>&1 || true
# Additionally, you’ll need to sudo rm -rf /var/run/docker* since Docker Desktop adds
# various pid files there that will conflict with Docker starting directly from within WSL.
sudo rm -rf /var/run/docker* >/dev/null 2>&1 || true
sudo rm /usr/local/lib/docker/cli-plugins/docker-* >/dev/null 2>&1 || true

# uninstall all conflicting packages
for pkg in docker.io docker-doc docker-compose docker-compose-v2 podman-docker containerd runc; do sudo apt-get remove $pkg; done

# 1. Set up Docker's apt repository.
# Add Docker's official GPG key:
sudo apt-get update
sudo apt-get install -y ca-certificates curl
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc

# Add the repository to Apt sources:
echo \
	"deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu \
    $(. /etc/os-release && echo "$VERSION_CODENAME") stable" |
	sudo tee /etc/apt/sources.list.d/docker.list >/dev/null
sudo apt-get update

# 2. Install the Docker packages.
echo "Install the Docker packages..."
sudo apt-get install -y \
	docker-ce \
	docker-ce-cli \
	containerd.io \
	docker-buildx-plugin \
	docker-compose-plugin

# 3. Add your local user to docker group so that your local user run docker commands without sudo.
echo "Adding user to docker group..."
sudo usermod -aG docker $USER

# 4. Install docker-compose
echo "Installing docker-compose..."
sudo apt-get install docker-compose -y
