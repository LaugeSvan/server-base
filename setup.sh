#!/usr/bin/env bash

#                                          _                    
#                                         | |                   
#      ___  ___ _ ____   _____ _ __ ______| |__   __ _ ___  ___ 
#     / __|/ _ \ '__\ \ / / _ \ '__|______| '_ \ / _` / __|/ _ \
#     \__ \  __/ |   \ V /  __/ |         | |_) | (_| \__ \  __/
#     |___/\___|_|    \_/ \___|_|         |_.__/ \__,_|___/\___|
#                                                               
# setup.sh - baseline + species setup
# Maintainer: SalsaCat
# Version: 1.2
# Usage: sudo ./setup.sh [-r] [-d]
#   -r : recommended defaults (non-interactive)
#   -d : dry-run (show what would happen, do not execute)

set -e

### Must be run as root
if [[ $EUID -ne 0 ]]; then
  echo "Please run as root: sudo $0"
  exit 1
fi

### Flags
AUTO_RECOMMENDED=false
DRY_RUN=false

while getopts "rd" opt; do
  case "$opt" in
    r) AUTO_RECOMMENDED=true ;;
    d) DRY_RUN=true ;;
  esac
done

### Logging
LOGFILE="/var/log/setup.log"
exec > >(tee -i "$LOGFILE")
exec 2>&1

echo "Server setup starting..."
$DRY_RUN && echo "(Dry-run mode active: no changes will be made)"

### Prompt helper
ask() {
  local prompt="$1"
  local default="$2"
  local reply

  if $AUTO_RECOMMENDED; then
    [[ "$default" == "Y" ]]
    return
  fi

  if [[ "$default" == "Y" ]]; then
    read -rp "$prompt [Y/n]: " reply
    reply=${reply:-Y}
  else
    read -rp "$prompt [y/N]: " reply
    reply=${reply:-N}
  fi

  [[ "$reply" =~ ^[Yy]$ ]]
}

### Species selection
SPECIES=false
CONTINUE_BASELINE=true

if ask "Do you want to install an extra species module (Node, Docker, Apache, PHP, etc.)?" "y"; then
  SPECIES=true
  echo "Available species:"
  echo "1) Node"
  echo "2) Docker"
  echo "3) Apache"
  echo "4) PHP"
  read -rp "Enter number of species to install: " species_choice

  case "$species_choice" in
    1) SPECIES_FILE="species/node.sh" ;;
    2) SPECIES_FILE="species/docker.sh" ;;
    3) SPECIES_FILE="species/apache.sh" ;;
    4) SPECIES_FILE="species/php.sh" ;;
    *) echo "Invalid choice, skipping species."; SPECIES=false ;;
  esac

  if $SPECIES; then
    ask "Do you want to continue with the baseline setup after species install?" "Y" || CONTINUE_BASELINE=false
  fi
fi

### Run species script if selected
if $SPECIES && [[ -f "$SPECIES_FILE" ]]; then
  echo "Running species setup: $SPECIES_FILE"
  $DRY_RUN && echo "[Dry-run] would execute $SPECIES_FILE" || bash "$SPECIES_FILE"
fi

### Baseline reboot consent
if $CONTINUE_BASELINE; then
  if ! ask "Do you understand and agree that this script will reboot the server when finished?" "Y"; then
    echo "Aborted by user."
    exit 1
  fi
fi

### Apt update and upgrade
RUN_UPDATES=false
if $CONTINUE_BASELINE && ask "Do you want to run apt update and apt upgrade?" "Y"; then
  RUN_UPDATES=true
fi

### Package selection
PACKAGES=()
if $CONTINUE_BASELINE; then
  ask "Install nano?" "Y" && PACKAGES+=("nano")
  ask "Install htop?" "Y" && PACKAGES+=("htop")
  ask "Install tmux?" "Y" && PACKAGES+=("tmux")
  ask "Install curl and wget?" "Y" && PACKAGES+=("curl" "wget")
  ask "Install git?" "Y" && PACKAGES+=("git")
  ask "Install unzip and zip?" "Y" && PACKAGES+=("unzip" "zip")
  ask "Install net-tools?" "y" && PACKAGES+=("net-tools")

  ### OpenSSH
  INSTALL_SSH=false
  ask "Install and configure OpenSSH?" "Y" && INSTALL_SSH=true

  ### Security basics
  INSTALL_SECURITY=false
  ask "Install and configure UFW and fail2ban?" "Y" && INSTALL_SECURITY=true
fi

### Begin baseline setup
if $CONTINUE_BASELINE; then
  if $RUN_UPDATES; then
    $DRY_RUN || { apt update && apt upgrade -y; }
    $DRY_RUN && echo "[Dry-run] apt update && apt upgrade"
  fi

  if [[ ${#PACKAGES[@]} -gt 0 ]]; then
    $DRY_RUN || apt install -y "${PACKAGES[@]}"
    $DRY_RUN && echo "[Dry-run] apt install ${PACKAGES[*]}"
  fi

  ### Quiet login
  $DRY_RUN || touch /root/.hushlogin
  $DRY_RUN || touch /home/*/.hushlogin 2>/dev/null || true
  $DRY_RUN && echo "[Dry-run] touched .hushlogin files"

  ### File limits
  $DRY_RUN || cat <<EOF >/etc/security/limits.d/99-server.conf
* soft nofile 1048576
* hard nofile 1048576
root soft nofile 1048576
root hard nofile 1048576
EOF
  $DRY_RUN && echo "[Dry-run] wrote file limits"

  ### Sysctl tuning
  $DRY_RUN || cat <<EOF >/etc/sysctl.d/99-server.conf
fs.file-max = 2097152
vm.swappiness = 10
net.core.somaxconn = 65535
net.core.netdev_max_backlog = 65535
net.ipv4.tcp_max_syn_backlog = 65535
net.ipv4.tcp_fin_timeout = 15
net.ipv4.tcp_keepalive_time = 600
net.ipv4.tcp_keepalive_intvl = 60
net.ipv4.tcp_keepalive_probes = 5
net.ipv4.ip_local_port_range = 10240 65535
EOF
  $DRY_RUN && echo "[Dry-run] wrote sysctl config"

  $DRY_RUN || sysctl --system
  $DRY_RUN && echo "[Dry-run] sysctl --system"

  ### OpenSSH setup
  if $INSTALL_SSH; then
    $DRY_RUN || apt install -y openssh-server
    $DRY_RUN && echo "[Dry-run] apt install openssh-server"

    if ! $DRY_RUN; then
      sed -i 's/#UseDNS yes/UseDNS no/' /etc/ssh/sshd_config
      sed -i 's/#ClientAliveInterval 0/ClientAliveInterval 300/' /etc/ssh/sshd_config
      sed -i 's/#ClientAliveCountMax 3/ClientAliveCountMax 2/' /etc/ssh/sshd_config
      systemctl enable ssh
      systemctl restart ssh
    else
      echo "[Dry-run] SSH config edits and systemctl enable/restart"
    fi
  fi

  ### Security setup
  if $INSTALL_SECURITY; then
    $DRY_RUN || apt install -y ufw fail2ban unattended-upgrades
    $DRY_RUN && echo "[Dry-run] apt install ufw fail2ban unattended-upgrades"

    if ! $DRY_RUN; then
      ufw allow OpenSSH
      ufw --force enable
      systemctl enable fail2ban
      systemctl start fail2ban
      dpkg-reconfigure -f noninteractive unattended-upgrades
    else
      echo "[Dry-run] UFW/fail2ban/unattended-upgrades configuration"
    fi
  fi

  ### Disable motd spam
  $DRY_RUN || chmod -x /etc/update-motd.d/*
  $DRY_RUN && echo "[Dry-run] disabled MOTD scripts"

  ### Cleanup
  if ! $DRY_RUN; then
    apt autoremove -y
    apt autoclean -y
  else
    echo "[Dry-run] apt autoremove and autoclean"
  fi
fi

echo "Setup complete."
if ! $DRY_RUN && $CONTINUE_BASELINE; then
  echo "Rebooting..."
  sleep 3
  reboot
else
  echo "[Dry-run or skipped baseline] Reboot skipped"
fi