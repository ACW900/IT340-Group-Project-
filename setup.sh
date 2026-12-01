#!/usr/bin/env bash
# GameAtlas LOGGER VM (192.168.199.134): central rsyslog server for the back end.
# Reconstructed from the VM's config files (this VM kept no shell history).
set -euo pipefail

sudo apt update && sudo apt install -y rsyslog git
git clone -b logger https://github.com/ACW900/IT340-Group-Project-.git ~/gameatlas-logger

# rsyslog: listen on 514 (UDP+TCP), route GameAtlas messages to their own file
sudo cp ~/gameatlas-logger/config/rsyslog.conf /etc/rsyslog.conf
sudo cp ~/gameatlas-logger/config/rsyslog.d/gameatlas.conf /etc/rsyslog.d/gameatlas.conf
sudo rsyslogd -N1                     # validate config
sudo systemctl restart rsyslog

# Firewall: the back end sends syslog here
sudo ufw allow from 192.168.199.132 to any port 514
sudo ufw allow 514/udp                # present on the VM (added while testing)
sudo ufw enable
sudo ufw status

# Test (run on the BACK END):  logger -n 192.168.199.134 -P 514 -d -p local0.info "test message"
# Then here:                   tail -f /var/log/gameatlas.log
