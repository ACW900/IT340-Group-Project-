#!/usr/bin/env bash
# GameAtlas BACK END VM (192.168.199.132): Node.js/Express API on port 3000.
# Cleaned-up version of the commands in this VM's shell history.
set -euo pipefail

sudo apt update && sudo apt upgrade -y
sudo apt install -y curl git

# Node.js 20 from NodeSource
curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
sudo apt install -y nodejs
node -v && npm -v

# Project (this branch)
git clone -b backend https://github.com/ACW900/IT340-Group-Project-.git ~/gameatlas-backend
cd ~/gameatlas-backend
npm install
npm install nodemailer          # on the original VM this was installed in ~/ instead

# Firewall: only the front end may reach the API
sudo ufw allow from 192.168.199.131 to any port 3000
sudo ufw allow from 192.168.199.133 to any port 27017   # present on the VM; not required
sudo ufw enable
sudo ufw status

# Remote access
sudo apt install -y openssh-server
sudo systemctl enable --now ssh

# Connectivity checks
curl -s 192.168.199.133:27017 || true                                    # MongoDB answers on 27017
logger -n 192.168.199.134 -P 514 -d -p local0.info "gameatlas test"      # appears in /var/log/gameatlas.log on the logger

# Run (set the Gmail credentials first; never commit them)
#   export GMAIL_USER=...  GMAIL_APP_PASSWORD=...
#   node server.js
