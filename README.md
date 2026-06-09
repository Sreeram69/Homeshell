# Home Server Infrastructure Blueprint

Welcome to your self-hosted home server. This repository contains the configuration, volume bindings, and network layout for your entire dockerized service infrastructure.

### Hardware Specifications (Host Laptop)
- **CPU**: Intel Core i5-8265U @ 1.60GHz (4 Cores / 8 Threads)
- **RAM**: 16 GB DDR4
- **Storage**: 1 TB NVMe SSD (Ubuntu LVM Partition)
- **OS**: Ubuntu 24.04.4 LTS (Noble Numbat)

---

## 1. System Architecture & Traffic Flow

The server is designed using a **hybrid-ingress** architecture to balance external convenience and local high availability.

### External Access (Cloudflare Tunnel - Primary)
- **Flow**: Internet Client $\rightarrow$ `*.homeshell.xyz` (Cloudflare Proxy/WAF) $\rightarrow$ Cloudflare Tunnel Daemon (`cloudflared`) $\rightarrow$ Traefik Reverse Proxy (port 80) $\rightarrow$ Target Docker Service.
- **Benefits**: Completely bypasses CGNAT, hides your public IP, and provides built-in DDoS/SSL edge termination.

### Local LAN Fallback (DuckDNS - Backup)
- **Flow**: Local Client $\rightarrow$ `*.s69.duckdns.org` (resolves to LAN WAN/Private IP) $\rightarrow$ Home Router (Port Forward 443) $\rightarrow$ Traefik (host port 443) $\rightarrow$ Target Docker Service.
- **Benefits**: Local fallback if your domain expires or external network is down. Uses Let's Encrypt `httpResolver` for automated TLS certificates.

### Network Isolation Map
- `proxy_net`: External bridge network. Traefik and all web-facing containers join this network.
- `ram_net`: Internal/external bridge network for shared app-to-app communication.
- `immich_net` / `paperless_net`: Highly isolated internal networks connecting core application containers only to their private PostgreSQL/Redis databases.

---

## 2. Directory Structure

All docker configuration stacks are logically grouped by category under `/home/sreeram/docker/`:

```
/home/sreeram/docker/
├── README.md                  # This master documentation
├── backup_npm.sh              # Nginx Proxy Manager backup script
├── docs/                      # Server documentation & screenshots
│   └── images/                # Glance Home & Feed page previews
├── dashboard/
│   └── homepage/              # Homarr dashboard configuration
├── development/
│   ├── gitea/                 # Gitea Git repository server
│   ├── jenkins/               # Jenkins CI/CD automation server
│   ├── openvscode/            # OpenVSCode server (web IDE)
│   └── n8n/                   # n8n workflow automation engine
├── infra/
│   ├── cloudflared/           # Cloudflare Tunnel ingress agent
│   ├── duckdns/               # DuckDNS dynamic IP updater
│   ├── portainer/             # Portainer Docker management console
│   ├── uptime-kuma/           # Uptime Kuma monitoring service
│   ├── watchtower/            # Watchtower auto-updater for containers
│   └── monitoring/
│       ├── docker-compose.yml # Prometheus, Loki, Grafana, Promtail stacks
│       └── glance/            # Glance homepage dashboard
├── media/
│   ├── jellyfin/              # Jellyfin media streaming server
│   └── transmission/          # Transmission torrent client
├── networking/
│   ├── adguard/               # AdGuard Home local DNS/blocking server
│   └── openspeedtest/         # OpenSpeedTest speed measurement tool
├── nginx-proxy/               # Inactive backup Nginx Proxy Manager setup
└── productivity/
    ├── docmost/               # Docmost documentation platform
    ├── filebrowser/           # FileBrowser file manager
    ├── nextcloud/             # Nextcloud storage suite
    ├── paperless/             # Paperless-ngx document manager
    ├── postiz/                # Postiz social media planner
    └── vaultwarden/           # Vaultwarden password manager (Bitwarden API)
```

---

## 3. Subdomain Registry & Port Catalog

Here is the complete catalogue of all **22 active services** deployed on your server, their subdomains, internal ports, and authentication models:

| Service Name | Primary URL | Backup URL (DuckDNS) | Internal Port | Container Name | Auth Model |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Glance Dashboard** | `https://homeshell.xyz/` | `https://s69.duckdns.org` | `8080` | `glance` | None (Public Dashboard) |
| **Homarr Dashboard** | `https://dashboard.homeshell.xyz` | `https://dashboard.s69.duckdns.org` | `7575` | `homarr` | Application Native |
| **Jellyfin** | `https://jellyfin.homeshell.xyz` | `https://jellyfin.s69.duckdns.org` | `8096` | `jellyfin` | Application Native |
| **Immich** | `https://immich.homeshell.xyz` | `https://immich.s69.duckdns.org` | `2283` | `immich_server` | Application Native |
| **Paperless-ngx** | `https://paperless.homeshell.xyz` | `https://paperless.s69.duckdns.org` | `8000` | `paperless-web` | Application Native |
| **Nextcloud** | `https://nextcloud.homeshell.xyz` | `https://nextcloud.s69.duckdns.org` | `80` | `nextcloud` | Application Native |
| **Vaultwarden** | `https://vault.homeshell.xyz` | `https://vault.s69.duckdns.org` | `3008` | `vaultwarden` | Application Native (Bitwarden) |
| **Outline Wiki** | `https://note.homeshell.xyz` | `https://note.s69.duckdns.org` | `3000` | `outline` | Application Native (OIDC) |
| **Docmost** | `https://docmost.homeshell.xyz` | `https://docmost.s69.duckdns.org` | `3000` | `docmost` | Application Native |
| **FileBrowser** | `https://files.homeshell.xyz` | `https://files.s69.duckdns.org` | `80` | `filebrowser` | Application Native |
| **Postiz** | `https://postiz.homeshell.xyz` | `https://postiz.s69.duckdns.org` | `5000` | `postiz` | Application Native |
| **OpenVSCode** | `https://code.homeshell.xyz` | `https://code.s69.duckdns.org` | `3000` | `openvscode` | Application Native |
| **Jenkins** | `https://jenkins.homeshell.xyz` | `https://jenkins.s69.duckdns.org` | `8080` | `jenkins` | Application Native |
| **n8n** | `https://n8n.homeshell.xyz` | `https://n8n.s69.duckdns.org` | `5678` | `n8n` | Application Native |
| **Gitea** | `https://gitea.homeshell.xyz` | `https://gitea.s69.duckdns.org` | `3000` | `gitea` | Application Native |
| **Dockge** | `https://dockge.homeshell.xyz` | `https://dockge.s69.duckdns.org` | `5001` | `dockge` | Application Native |
| **Pangolin** | `https://pangolin.homeshell.xyz` | `https://pangolin.s69.duckdns.org` | `3002` | `pangolin` | Application Native |
| **Portainer** | `https://portainer.homeshell.xyz` | `https://portainer.s69.duckdns.org` | `9000` | `portainer` | Application Native |
| **Uptime Kuma** | `https://uptime.homeshell.xyz` | `https://uptime.s69.duckdns.org` | `3001` | `uptimekuma` | Application Native |
| **AdGuard Home** | `https://adguard.homeshell.xyz` | `https://adguard.s69.duckdns.org` | `80` | `adguard` | Application Native (Local IP Gated) |
| **Beszel Hub** | `https://beszel.homeshell.xyz` | `https://beszel.s69.duckdns.org` | `8090` | `beszel-hub` | Application Native |
| **OpenSpeedTest** | `https://speed.homeshell.xyz` | `https://speedtest.s69.duckdns.org` | `3000` | `openspeedtest` | None (Public Speed Test) |
| **Traefik Dashboard** | `https://traefik.homeshell.xyz` | `https://traefik.s69.duckdns.org` | `8080` | `traefik` | Traefik Basic Auth |
| **Prometheus** | `https://prometheus.homeshell.xyz` | `https://prometheus.s69.duckdns.org` | `9090` | `prometheus` | Traefik Basic Auth |
| **Loki** | `https://loki.homeshell.xyz` | `https://loki.s69.duckdns.org` | `3100` | `loki` | Traefik Basic Auth |
| **Transmission** | `https://transmission.homeshell.xyz` | `https://transmission.s69.duckdns.org` | `9091` | `transmission` | Application Native |

---

## 4. Operational Playbook

### Standard Startup and Stop Commands
To start any service stack, enter the service folder and run:
```bash
docker compose up -d
```
To stop a service stack:
```bash
docker compose down
```

### backing up Nginx Proxy Manager (Stopped)
To archive your old Nginx Proxy Manager configurations and SSL database:
```bash
sudo ./backup_npm.sh
```

### Docker Storage Cleanup
To prune stopped containers and free up unused image space (safely reclaims gigabytes of disk space):
```bash
docker container prune -f && docker image prune -a -f
```

---

## 5. Dashboard Preview

Here is a preview of your self-hosted server Glance dashboards:

### Glance Home Page (Primary & System Views)
![Glance Home Page View A](docs/images/a.png)
![Glance Home Page View B](docs/images/b.png)

### Glance Feed Page (Service Status & Feeds)
![Glance Feed Page View C](docs/images/c.png)
