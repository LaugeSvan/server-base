#!/usr/bin/env bash
set -e

# Detect dry-run
DRY_RUN=${DRY_RUN:-false}
AUTO_RECOMMENDED=${AUTO_RECOMMENDED:-false}

echo "Setting up Node.js environment..."
$DRY_RUN && echo "[Dry-run] would install Node.js LTS, npm, yarn"

if ! $DRY_RUN; then
  curl -fsSL https://deb.nodesource.com/setup_lts.x | bash -
  apt install -y nodejs npm yarn
fi

echo "Node.js setup complete. This is only the barebottom, and you'll have to install anything else by yourself."