#!/usr/bin/env bash
set -e

DRY_RUN=${DRY_RUN:-false}

echo "Setting up PHP..."
$DRY_RUN && echo "[Dry-run] would install PHP and common extensions"

if ! $DRY_RUN; then
  apt update
  apt install -y php php-cli php-mbstring php-curl php-xml php-mysql
fi

echo "PHP setup complete. This is only the barebottom, and you'll have to install anything else by yourself."