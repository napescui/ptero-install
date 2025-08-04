#!/bin/bash

# Usage: bash install_wings.sh <panel_url> <token>
PANEL_URL=$1
TOKEN=$2

if [ -z "$PANEL_URL" ] || [ -z "$TOKEN" ]; then
  echo "Usage: bash install_wings.sh <panel_url> <token>"
  exit 1
fi

# Update & install deps
apt update -y && apt upgrade -y
apt install -y curl wget sudo gnupg

# Install Docker
curl -sSL https://get.docker.com | bash
systemctl enable --now docker

# Install wings
curl -sSL https://get.pterodactyl.io/wings.sh | bash

# Create config dir
mkdir -p /etc/pterodactyl

# Request config file from panel
curl -s -H "Authorization: Bearer $TOKEN" "$PANEL_URL/api/client/servers/install" -o /etc/pterodactyl/config.yml

# Start wings
nohup wings >/var/log/wings.log 2>&1 &

clear
ip=$(hostname -I | awk '{print $1}')
echo "✅ Wings berhasil diinstal di VPS $ip dan terkoneksi ke Panel: $PANEL_URL"
echo "Log: /var/log/wings.log"
