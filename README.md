# GameAtlas: Back End VM

**Branch `backend`**: one of four machine branches. See also [`frontend`](../../tree/frontend) · [`database`](../../tree/database) · [`logger`](../../tree/logger) · [`master`](../../tree/master) (overview).

The back end is the API. It handles sign-up, email verification, login, wishlists and the deal cache. It stores data on the Database VM and sends every log line to the Logger VM.

```
 FRONT END .131 ──/api/* (port 3000)──▶ BACK END (node server.js)
                                          ├──▶ DATABASE 192.168.199.133:27017  (MongoDB, db "gameatlas")
                                          ├──▶ LOGGER   192.168.199.134:514/udp (syslog)
                                          └──▶ Gmail SMTP (verification emails)
```

## Machine

| | |
|---|---|
| VMware name | BackEnd (`Ubuntu 64-bit (3).vmx`) |
| Hostname | `backend-VMware-Virtual-Platform` |
| OS | Ubuntu 64-bit (Ubuntu 25.10 desktop ISO) |
| CPU / RAM | 2 vCPU · 4 GB |
| Network | VMware NAT (VMnet8), interface `ens33`, DHCP |
| IP | **192.168.199.132** |
| Login user | `backend` |

## What runs on it

| Software | Version | Role |
|---|---|---|
| Node.js | 20.x (NodeSource) | Runtime |
| Express | 5.2 | HTTP API on **port 3000** |
| Mongoose | 9.5 | MongoDB client and models |
| validator | 13.15 | Input escaping and email checks |
| cors | 2.8 | Only allows the front end's origin |
| winston + winston-syslog | 3.19 / 2.7 | Logging to the console and to the Logger VM |
| nodemailer | 8.0 | Verification emails over Gmail |
| openssh-server | | Remote access |
| ufw | | Firewall (enabled) |

The project lives in `/home/backend/gameatlas-backend/` (`server.js`, `package.json`, `package-lock.json`, all in this branch). `nodemailer` and `crypto` were installed one folder up, in `/home/backend`, and Node finds them by searching parent folders. If you set it up fresh, run `npm install nodemailer` inside the project instead. `express-mongo-sanitize` is in `package.json` but isn't used: `server.js` has its own sanitizer.

The server was started by hand with `node server.js` in a terminal. There's no systemd service or pm2, so it stops when that terminal closes.

## What `server.js` does

**Middleware**
- **CORS:** only `http://192.168.199.131` (the front end) is allowed.
- **NoSQL-injection filter:** recursively strips `$` from every string in a request body (skipping `email`).
- **Input checks:** `validator.escape` on names and username, plus `validator.isEmail` on emails.

**Models** (MongoDB database `gameatlas`)

| Model | Fields |
|---|---|
| `User` | `fname`, `lname`, `username` (unique), `email` (unique), `password`, `verified`, `verifyToken`, `verifyExpires` |
| `Wishlist` | `userId` → User (unique), `games[]` of `{ gameID, title, thumb }` |
| `Cache` | `key` (unique), `data`, `cachedAt`. Treated as stale after 1 hour |

**Routes**

| Method | Route | Does |
|---|---|---|
| POST | `/api/register` | Creates the account (unverified), makes a 32-byte token valid for 1 hour, and emails `http://192.168.199.131/verify.html?token=...` |
| GET | `/api/verify?token=` | Marks the account verified if the token is valid and not expired |
| POST | `/api/login` | 401 for a wrong email or password, **403 if not verified**, 200 with the user otherwise |
| GET | `/api/wishlist/:userId` | Returns the wishlist |
| POST | `/api/wishlist/:userId/add` | Adds a game |
| DELETE | `/api/wishlist/:userId/remove/:gameID` | Removes a game |
| DELETE | `/api/wishlist/:userId/clear` | Empties the wishlist |
| GET / POST | `/api/cache/:key` | Reads and writes the CheapShark deal cache |

**Logging:** every route logs its outcome to the console and to syslog on the Logger VM (`192.168.199.134:514`, UDP, `app_name: gameatlas`, `facility: local0`, BSD format). Example:
```
[LOGIN] blocked → 403 | user:<id> | username:<name> | reason:unverified | ip:<client>
```
Emails in logs are masked (`f***k@domain`).

**Credentials:** this branch reads `GMAIL_USER` and `GMAIL_APP_PASSWORD` from environment variables. On the VM itself they were typed directly into `server.js`. Never commit them.

## Firewall (ufw, enabled)

| Rule | Why |
|---|---|
| Allow **3000** from **192.168.199.131** | Only the front end can reach the API |
| Allow **27017** from **192.168.199.133** | Added during setup. Not actually needed, because the back end connects *out* to the database |

- Outgoing traffic (to MongoDB, syslog and Gmail) is allowed by ufw's default policy.
- `ufw allow ssh` was run early on, but the final rule set has no port 22 rule. SSH is installed, but the firewall blocks it from other machines.

## How it was set up
From this VM's shell history. The cleaned-up version is in [`setup.sh`](setup.sh).

1. `apt update && apt upgrade`, then install `curl`.
2. Add the NodeSource 20.x repo and install `nodejs`. Check with `node -v` and `npm -v`.
3. `mkdir ~/gameatlas-backend && npm init -y`
4. `npm install express mongoose cors express-mongo-sanitize validator`. Later add `winston winston-syslog`, and `nodemailer crypto` (those two in `~`).
5. Write `server.js` with `nano`, then run `node server.js` and fix errors in a loop.
6. Firewall: `ufw enable`, then allow 3000 from the front end and 27017 from the database.
7. `apt install openssh-server` and `systemctl enable --now ssh`.
8. Test the database with `curl 192.168.199.133:27017`.
9. Test the logger with `logger -n 192.168.199.134 -P 514 -d -p local0.info "test message"`.

## Run it
```bash
cd ~/gameatlas-backend
npm install            # plus: npm install nodemailer
export GMAIL_USER=...  GMAIL_APP_PASSWORD=...
node server.js         # "Server running on port 3000"
```
Start the **Database** and **Logger** VMs first.

## Known limitations
- Passwords are hashed only in the browser (SHA-256, fixed salt) and compared as-is here. There's no server-side bcrypt.
- Wishlist routes trust the `:userId` in the URL. They don't check who's logged in.
- It runs in a terminal, so it doesn't restart on reboot.
- The IPs of the other machines are hard-coded.
