#!/usr/bin/env bash
set -e

DRY_RUN=${DRY_RUN:-false}
AUTO_RECOMMENDED=${AUTO_RECOMMENDED:-false}

echo "Setting up Docker..."
$DRY_RUN && echo "[Dry-run] would install Docker CE and Docker Compose"

if ! $DRY_RUN; then
  apt update
  apt install -y ca-certificates curl gnupg lsb-release
  mkdir -p /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
  echo \
    "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
    | tee /etc/apt/sources.list.d/docker.list > /dev/null
  apt update
  apt install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
fi

echo "Docker setup complete. This is only the barebottom, and you'll have to install anything else by yourself."