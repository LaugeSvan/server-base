#!/usr/bin/env bash
set -e

DRY_RUN=${DRY_RUN:-false}

echo "Setting up Apache..."
$DRY_RUN && echo "[Dry-run] would install Apache2"

if ! $DRY_RUN; then
  apt update
  apt install -y apache2
  systemctl enable apache2
  systemctl start apache2
fi

echo "Apache setup complete. This is only the barebottom, and you'll have to install anything else by yourself."