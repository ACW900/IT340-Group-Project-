# GameAtlas: Front End VM

**Branch `frontend`**: one of four machine branches. See also [`backend`](../../tree/backend) · [`database`](../../tree/database) · [`logger`](../../tree/logger) · [`master`](../../tree/master) (overview).

The front end is the only machine users visit. It serves the website with **nginx** and passes every `/api/` request to the back end, so the browser only ever talks to one address.

```
 Browser ──HTTP :80──▶ FRONT END (nginx) ──/api/*──▶ BACK END 192.168.199.132:3000
                         └─ serves /var/www/gameatlas (HTML/CSS/JS)
 Browser ──HTTPS──▶ CheapShark API (deal data is fetched directly by the page)
```

## Machine

| | |
|---|---|
| VMware name | FrontEnd (`Ubuntu 64-bit (2).vmx`) |
| Hostname | `frontend-VMware-Virtual-Platform` |
| OS | Ubuntu 64-bit (Ubuntu 25.10 desktop ISO) |
| CPU / RAM | 2 vCPU · 4 GB |
| Network | VMware NAT (VMnet8), interface `ens33`, DHCP via netplan + NetworkManager |
| IP | **192.168.199.131** |
| Login user | `frontend` |

## What runs on it

| Software | Role |
|---|---|
| **nginx** | Web server on port 80, plus reverse proxy for `/api/` |
| **ufw** | Firewall (enabled) |

## Configuration

### nginx site: [`nginx/gameatlas`](nginx/gameatlas)
Lives at `/etc/nginx/sites-available/gameatlas` and is symlinked into `sites-enabled/`. The default site isn't enabled.

```nginx
server {
    listen 80;
    server_name _;
    root /var/www/gameatlas;
    index index.html;

    location / {
        try_files $uri $uri/ =404;
    }

    location /api/ {
        proxy_pass http://192.168.199.132:3000;      # back-end VM
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }
}
```

### Website files
- `IT340-Website/` in this branch is exactly what was deployed to `/var/www/gameatlas` (`index`, `login`, `register`, `verify` pages + CSS).
- A clone of this repo also sits at `/home/frontend/IT340-Group-Project-`. The site files were copied from it into `/var/www/gameatlas`.

### Firewall (ufw, enabled)

| Rule | Why |
|---|---|
| Allow **80** from anywhere | Users load the site |
| Allow **all traffic from 192.168.199.132** | Responses and traffic from the back end |

## How the pages work
- Every page sets `const BACKEND = 'http://192.168.199.131'` and calls `${BACKEND}/api/...`, which is this machine. nginx forwards those calls to the back end.
- **Deals and search:** the browser calls the CheapShark API directly. The back end caches deal lists in MongoDB through `/api/cache/deals` for an hour.
- **Login and register:** the password is hashed in the browser with **CryptoJS SHA-256** plus a fixed salt before it's sent.
- **Session:** after login, the user object is stored in `localStorage` as `ga_user`. Its ID is used for the wishlist calls.
- **Email verification:** the emailed link opens `verify.html?token=...`, which calls `/api/verify`.

## How it was set up
See [`setup.sh`](setup.sh). It's reconstructed from the machine's config, because this VM kept no shell history.

1. `sudo apt install nginx`
2. Clone this repo and copy `IT340-Website/*` to `/var/www/gameatlas`.
3. Create `/etc/nginx/sites-available/gameatlas`, symlink it into `sites-enabled`, and disable the default site.
4. Run `nginx -t`, then `systemctl reload nginx`.
5. Firewall: `ufw allow 80`, `ufw allow from 192.168.199.132`, then `ufw enable`.

## Check it's working
- `curl -I http://192.168.199.131`: should return `200 OK` from nginx.
- `curl http://192.168.199.131/api/cache/deals`: proves the proxy reaches the back end.

## Notes
- **The IP is a DHCP lease.** It's hard-coded in the pages and in the back end's CORS setting. If the VM gets a new IP, update both, or reserve `.131` in VMware's DHCP.
- **There's no HTTPS.** The site is plain HTTP on the private NAT network.
