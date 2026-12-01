#!/usr/bin/env bash
# GameAtlas DATABASE VM (192.168.199.133): MongoDB 7.0 reachable only from the back end.
# Cleaned-up version of the commands in this VM's shell history.
set -euo pipefail

sudo apt update && sudo apt upgrade -y
sudo apt install -y gnupg curl

# MongoDB 7.0 apt repository (jammy build)
curl -fsSL https://www.mongodb.org/static/pgp/server-7.0.asc | sudo gpg -o /usr/share/keyrings/mongodb-server-7.0.gpg --dearmor
echo "deb [ arch=amd64,arm64 signed-by=/usr/share/keyrings/mongodb-server-7.0.gpg ] https://repo.mongodb.org/apt/ubuntu jammy/mongodb-org/7.0 multiverse" \
  | sudo tee /etc/apt/sources.list.d/mongodb-org-7.0.list
sudo apt update
sudo apt install -y mongodb-org

# Listen on all interfaces so the back-end VM can connect (see config/mongod.conf)
sudo sed -i 's/^\(\s*bindIp:\).*/\1 0.0.0.0/' /etc/mongod.conf
sudo systemctl enable --now mongod
sudo systemctl restart mongod
sudo systemctl status mongod --no-pager

# Firewall: only the back end may connect
sudo ufw allow from 192.168.199.132 to any port 27017
sudo ufw enable
sudo ufw status
