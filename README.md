# GameAtlas: Database VM

**Branch `database`**: one of four machine branches. See also [`frontend`](../../tree/frontend) · [`backend`](../../tree/backend) · [`logger`](../../tree/logger) · [`master`](../../tree/master) (overview).

The database machine runs **MongoDB 7.0** and stores every account, wishlist and cached deal list. Only the back end is allowed to connect to it.

```
 BACK END 192.168.199.132 ──TCP 27017──▶ DATABASE (mongod)  ── db "gameatlas"
 everyone else ─────────────────────────▶ blocked by ufw
```

## Machine

| | |
|---|---|
| VMware name | Database (`Database.vmx`) |
| Hostname | `database-VMware-Virtual-Platform` |
| OS | Ubuntu 64-bit (Ubuntu 25.10 desktop ISO) |
| CPU / RAM | 2 vCPU · 4 GB |
| Network | VMware NAT (VMnet8), interface `ens33`, DHCP |
| IP | **192.168.199.133** |
| Login user | `database` |

## What runs on it

| Software | Role |
|---|---|
| **MongoDB Community 7.0** (`mongodb-org`) | Database server `mongod` on port **27017**, systemd service enabled at boot |
| mongosh | Shell used to inspect and reset data |
| ufw | Firewall (enabled) |

MongoDB was installed from MongoDB's own apt repository: [`config/mongodb-org-7.0.list`](config/mongodb-org-7.0.list), signed with `/usr/share/keyrings/mongodb-server-7.0.gpg`. It uses MongoDB's Ubuntu 22.04 ("jammy") packages, even though the VM runs a newer Ubuntu.

## Configuration: [`config/mongod.conf`](config/mongod.conf)

```yaml
storage:
  dbPath: /var/lib/mongodb
systemLog:
  destination: file
  logAppend: true
  path: /var/log/mongodb/mongod.log
net:
  port: 27017
  bindIp: 0.0.0.0        # changed from 127.0.0.1 so the back-end VM can connect
processManagement:
  timeZoneInfo: /usr/share/zoneinfo
```

`bindIp: 0.0.0.0` makes MongoDB listen on every interface. That's safe here only because the firewall lets just the back end in. No MongoDB user accounts or authentication were set up. The firewall is the access control.

## Firewall (ufw, enabled)

| Rule | Why |
|---|---|
| Allow **27017** from **192.168.199.132** only | The back end is the only client |

SSH was allowed at first, then removed (`ufw delete allow 22/tcp`). This machine accepts nothing except MongoDB traffic from the back end.

## Data

Database **`gameatlas`**. Mongoose creates the collections the first time the back end writes:

| Collection | Holds |
|---|---|
| `users` | Accounts: names, unique username and email, hashed password, `verified`, verification token and expiry |
| `wishlists` | One per user: `userId` + list of `{ gameID, title, thumb }` |
| `caches` | CheapShark deal lists keyed by name, with `cachedAt`. The back end treats them as stale after 1 hour |

While testing, the data was checked and reset in `mongosh` with `use gameatlas`, `db.users.find()`, and `db.users.deleteMany({})` / `db.wishlists.deleteMany({})`.

## How it was set up
From this VM's shell history. The cleaned-up version is in [`setup.sh`](setup.sh).

1. `apt update && apt upgrade`, then install `gnupg` and `curl`.
2. Import MongoDB's signing key into `/usr/share/keyrings/mongodb-server-7.0.gpg` (the `--dearmor` form).
3. Add the `mongodb-org/7.0` jammy repo. A typo (`jamy`) on the first try had to be fixed.
4. `apt install -y mongodb-org`, then `systemctl start` and `enable mongod`.
5. Edit `/etc/mongod.conf` to set `bindIp: 0.0.0.0`, then `systemctl restart mongod`.
6. Firewall: `ufw enable`, `ufw allow from 192.168.199.132 to any port 27017`, then remove the SSH rule.

## Check it's working
- On this VM: `systemctl status mongod` and `mongosh --eval 'db.adminCommand({ping:1})'`.
- From the back end: `curl 192.168.199.133:27017` replies "It looks like you are trying to access MongoDB over HTTP…", which proves it's reachable.

## Notes
- **Start this VM first.** The back end connects at startup.
- **The IP is a DHCP lease, hard-coded in the back end** (`mongodb://192.168.199.133:27017/gameatlas`).
- **No authentication and no TLS.** Fine for an isolated class network, not for production.
