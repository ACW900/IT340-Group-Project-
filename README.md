# GameAtlas: Logger VM

**Branch `logger`**: one of four machine branches. See also [`frontend`](../../tree/frontend) · [`backend`](../../tree/backend) · [`database`](../../tree/database) · [`master`](../../tree/master) (overview).

The logger is the central log server. The back end sends a syslog message for every request outcome (register, verify, login, wishlist, errors), and this machine writes them all to one file: **`/var/log/gameatlas.log`**. Logs live on their own machine, so they survive if the back end crashes, and there's one place to look.

```
 BACK END 192.168.199.132 ──syslog UDP 514──▶ LOGGER (rsyslog) ──▶ /var/log/gameatlas.log
   (winston-syslog: app_name "gameatlas", facility local0, BSD format)
```

## Machine

| | |
|---|---|
| VMware name | Logger (`Ubuntu 64-bit (4).vmx`) |
| Hostname | `logger-VMware-Virtual-Platform` |
| OS | Ubuntu 64-bit (Ubuntu 25.10 desktop ISO) |
| CPU / RAM | 2 vCPU · 4 GB |
| Network | VMware NAT (VMnet8), interface `ens33`, DHCP |
| IP | **192.168.199.134** |
| Login user | `logger` |

## What runs on it

| Software | Role |
|---|---|
| **rsyslog** (Ubuntu's built-in syslog daemon) | Listens for remote syslog on **port 514** and writes GameAtlas messages to their own file |
| ufw | Firewall (enabled) |

No extra packages were needed. rsyslog ships with Ubuntu, and the work was all configuration.

## Configuration

### [`config/rsyslog.conf`](config/rsyslog.conf): changes from Ubuntu's default
```conf
# receive remote syslog over UDP and TCP on 514
module(load="imudp")
input(type="imudp" port="514")
$UDPServerAddress 0.0.0.0
$UDPServerRun 514
module(load="imtcp")
input(type="imtcp" port="514")

# anything on facility local0 goes to the GameAtlas log
local0.*    /var/log/gameatlas.log
```
The `imudp`/`imtcp` lines are uncommented. The two legacy `$UDPServer…` lines repeat the UDP listener in the old syntax.

### [`config/rsyslog.d/gameatlas.conf`](config/rsyslog.d/gameatlas.conf)
```conf
if $programname == 'gameatlas' then /var/log/gameatlas.log
& stop
```
This sends messages tagged `gameatlas` (the back end's `app_name`) to the log file, and `& stop` keeps them out of `/var/log/syslog`. The `local0.*` rule above catches anything else on that facility.

## Firewall (ufw, enabled)

| Rule | Why |
|---|---|
| Allow **514** (TCP and UDP) from **192.168.199.132** | The back end sends logs |
| Allow **514/udp** from anywhere | Added while testing. It makes the rule above redundant for UDP |

## What the log looks like
Each line is a syslog header plus the back end's JSON message:
```
2026-05-11T19:37:07-04:00 localhost gameatlas[5959]: {"level":"info","message":"[LOGIN] success → 200 | user:<id> | username:<name> | ip:::ffff:192.168.199.131"}
2026-05-11T15:23:49-04:00 localhost gameatlas[5959]: {"level":"warn","message":"[LOGIN] failed → 401 | email:a***b@<domain> | reason:user_not_found | ip:..."}
```
- Levels are `info` for success, `warn` for failed or blocked logins, and `error` for 500s.
- Emails arrive already masked by the back end.
- The client IP is the front end (`192.168.199.131`), because nginx proxies every request.
- The log on the VM covers May 7–11, 2026 (47 lines) of testing.

## How it was set up
Reconstructed from the VM's config, because this VM kept no shell history. See [`setup.sh`](setup.sh).

1. In `/etc/rsyslog.conf`, enable the `imudp` and `imtcp` modules on port 514 and add the `local0.*` rule.
2. Create `/etc/rsyslog.d/gameatlas.conf` with the `programname` filter.
3. `systemctl restart rsyslog`.
4. Firewall: allow 514 from the back end (plus 514/udp while testing), then `ufw enable`.
5. Test from the back end: `logger -n 192.168.199.134 -P 514 -d -p local0.info "test message"`, then `tail -f /var/log/gameatlas.log` here.

## Notes
- **`/var/log/gameatlas.log` isn't covered by logrotate**, so it grows forever. Add it to `/etc/logrotate.d/rsyslog` if the VM keeps running.
- UDP syslog is fire-and-forget. If this VM is off, log lines are lost, and the back end keeps working.
- Start this VM before the back end so no startup logs are lost.
