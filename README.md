# GameAtlas

GameAtlas is a game-deals website with accounts, email verification and a wishlist, built for IT 340 (Spring 2026). It runs as **four Ubuntu virtual machines** in VMware Workstation, one per job. Each machine has its own branch with its code, its config files, a `setup.sh` and a README describing exactly what it does and how it was set up.

```
 Browser
    │  http://192.168.199.131
    ▼
┌──────────────┐  /api/*   ┌──────────────┐  MongoDB   ┌──────────────┐
│  FRONT END   │ ────────▶ │   BACK END   │ ─────────▶ │   DATABASE   │
│ .131  nginx  │           │ .132  :3000  │   :27017   │ .133 MongoDB │
└──────────────┘           └──────┬───────┘            └──────────────┘
                                  │ syslog UDP :514
                                  ▼
                           ┌──────────────┐
                           │    LOGGER    │
                           │ .134 rsyslog │
                           └──────────────┘
   External: CheapShark API (deals, called from the browser) · Gmail SMTP (verification emails)
```

## The machines

| Machine | Branch | IP | Runs | Firewall lets in |
|---|---|---|---|---|
| **Front end** | [`frontend`](../../tree/frontend) | 192.168.199.131 | nginx: static site + `/api/` proxy | port 80 from anyone, everything from the back end |
| **Back end** | [`backend`](../../tree/backend) | 192.168.199.132 | Node 20 + Express 5 API (`server.js`) | port 3000 from the front end only |
| **Database** | [`database`](../../tree/database) | 192.168.199.133 | MongoDB 7.0, db `gameatlas` | port 27017 from the back end only |
| **Logger** | [`logger`](../../tree/logger) | 192.168.199.134 | rsyslog → `/var/log/gameatlas.log` | port 514 from the back end (and UDP 514 from anyone) |

## Shared VM settings

| Setting | Value |
|---|---|
| Hypervisor | VMware Workstation |
| Guest OS | Ubuntu 64-bit (from `ubuntu-25.10-desktop-amd64.iso`) |
| CPU / RAM | 2 vCPU · 4 GB each |
| Network | NAT (VMnet8), `192.168.199.0/24`, gateway and DNS `192.168.199.2`, interface `ens33` |
| IP assignment | VMware DHCP leases (range `.128`–`.254`), hard-coded in the code |
| Firewall | ufw enabled on all four machines |

> **Heads-up:** the IPs are DHCP leases, not reservations. If a VM comes up with a different IP, update the code or reserve the address in VMware's `vmnetdhcp.conf`.

## Start order
**Database → Logger → Back end → Front end**, then browse to `http://192.168.199.131`.

## This branch (`master`)
The combined project as it was developed: the website (`IT340-Website/`) and an earlier `server.js`. The machine branches hold the deployed version of each part:
- `frontend` matches the files served from the front-end VM.
- `backend` matches the `server.js` running on the back-end VM, with the Gmail credentials moved to environment variables.

## Where the VM files are (on the original laptop)

| VM | Config (`.vmx`) | Disk |
|---|---|---|
| FrontEnd | `Documents\Virtual Machines\Ubuntu 64-bit (2)\` | `IT 340\Ubuntu 64-bit (2).vmdk` |
| BackEnd | `Documents\Virtual Machines\Ubuntu 64-bit (3)\` | same folder as config |
| Database | `Documents\Virtual Machines\Database\` | same folder as config |
| Logger | `Documents\Virtual Machines\Ubuntu 64-bit (4)\` | `IT 340\Log.vmdk` |

Disks are never committed (`*.vmdk` is gitignored).

## Known limitations
- Passwords are hashed only in the browser (SHA-256, fixed salt). There's no server-side bcrypt.
- Wishlist routes trust the user ID in the URL.
- Plain HTTP between machines. MongoDB has no authentication (the firewall is the access control).
- The back end runs in a terminal (`node server.js`), not as a service.
- An old Gmail app password exists in early commits. It's revoked and must stay revoked.
