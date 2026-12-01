#!/usr/bin/env bash
# GameAtlas FRONT END VM (192.168.199.131): nginx static site + /api reverse proxy.
# Reconstructed from the VM's config files (this VM kept no shell history).
set -euo pipefail

sudo apt update && sudo apt upgrade -y
sudo apt install -y nginx git

# Site files
git clone -b frontend https://github.com/ACW900/IT340-Group-Project-.git ~/IT340-Group-Project-
sudo mkdir -p /var/www/gameatlas
sudo cp ~/IT340-Group-Project-/IT340-Website/* /var/www/gameatlas/

# nginx site (copy of nginx/gameatlas in this branch)
sudo cp ~/IT340-Group-Project-/nginx/gameatlas /etc/nginx/sites-available/gameatlas
sudo ln -sf /etc/nginx/sites-available/gameatlas /etc/nginx/sites-enabled/gameatlas
sudo rm -f /etc/nginx/sites-enabled/default
sudo nginx -t && sudo systemctl reload nginx

# Firewall
sudo ufw allow 80
sudo ufw allow from 192.168.199.132
sudo ufw enable
sudo ufw status
