# V2bX VLESS + Reality Deployment Kit

A clean, production-ready deployment toolkit and sanitized **VLESS + Reality (`xtls-rprx-vision`)** configuration kit for **[V2bX](https://github.com/wyx2685/V2bX)** (`v0.4.0`, Xray Core) paired with **Xboard / V2Board**.

Built for both **ARM64 (`aarch64`, e.g. Oracle Cloud Ampere)** and **x86_64** Ubuntu/Debian servers, with native Xboard `/api/v1/server/UniProxy/alive` online device reporting enabled out of the box.

---

## Highlights

- **Fixes Xboard `0 / ∞` Online Devices**: Legacy `XrayR` never implemented Xboard's `POST /api/v1/server/UniProxy/alive` endpoint. V2bX natively reports active client IPs per reporting interval (`DeviceOnlineMinTraffic: 20` KB) even on unlimited-device (`∞`) plans.
- **Zero-Breakage Routing Defaults**: Replaces V2bX's bundled sample `route.json` (which contains a placeholder `socks5-warp` `127.0.0.1:40000` rule and IPv6 Netflix redirect) with a clean, direct `IPv4_out` + private-IP `block` ruleset.
- **Privacy & Disk Safe**: Sets Xray `AccessPath: "none"` so per-connection browsing destinations are never spammed to `journald` or disk.
- **Panel-Driven Reality Hot Reload**: V2bX pulls VLESS + Reality (`server_name`, `private_key`, `short_id`, `flow`) directly from Xboard's `UniProxy/config` endpoint — no duplicate Reality keys in local `config.json`.
- **Safe XrayR Migration**: `install.sh --migrate-xrayr` preserves `/etc/XrayR` intact as a rollback backup while cleanly stopping `XrayR.service` and switching to `V2bX.service`.

---

## Repository Structure

```text
v2bx-vless-reality/
├── config/
│   ├── config.example.json               # Production V2bX config (Xray core + alive reporting)
│   ├── route.json                        # Clean routing rules (blocks private IPs/domains only)
│   ├── custom_outbound.json              # Direct IPv4 freedom + blackhole outbound
│   └── dns.json                          # Clean DNS config
├── examples/
│   ├── v2bx-multi-node.example.json      # Multi-node V2bX config example (multiple NodeIDs)
│   ├── xboard-vless-reality-node.example.json  # Matching Xboard panel VLESS+Reality node JSON
│   ├── vless-reality-client.example.yaml # Sanitized Clash / Mihomo client proxy snippet
│   └── vless-reality-uri.example.txt     # Sanitized VLESS+Reality share URI template
├── systemd/
│   └── V2bX.service                      # Hardened systemd unit (LimitNOFILE=999999)
├── scripts/
│   └── gen-reality-keys.sh               # Generate fresh X25519 Reality keypair + ShortId
├── docker-compose.example.yaml           # Optional Docker Compose host-network deployment
├── install.sh                            # Auto-arch (arm64/amd64) installer & XrayR migrator
└── LICENSE
```

---

## Quick Start (Bare-Metal / Systemd — Recommended)

### 1. Clone and install V2bX

```bash
git clone https://github.com/YMH0417/v2bx-vless-reality.git
cd v2bx-vless-reality

# Fresh install (auto-detects arm64-v8a or amd64)
sudo bash install.sh

# Or migrate cleanly from existing XrayR (keeps /etc/XrayR as backup)
sudo bash install.sh --migrate-xrayr
```

### 2. Edit `/etc/V2bX/config.json`

Copy `config/config.example.json` to `/etc/V2bX/config.json` (if not already created by `install.sh`) and update the 3 panel fields:

```json
"ApiHost": "https://panel.example.com",
"ApiKey": "REPLACE_WITH_YOUR_XBOARD_SERVER_TOKEN",
"NodeID": 1
```

### 3. Configure the matching VLESS + Reality Node in Xboard

Generate a fresh Reality X25519 keypair and ShortId on the node:

```bash
bash scripts/gen-reality-keys.sh
```

Then create/configure your VLESS node in **Xboard Admin → Node Management** matching [`examples/xboard-vless-reality-node.example.json`](./examples/xboard-vless-reality-node.example.json):

| Xboard Field | Sample Value | Notes |
| :--- | :--- | :--- |
| **Protocol** | `vless` | With `xtls-rprx-vision` flow |
| **Connection / Server Port** | `38443` | Ensure TCP `38443` is open in firewall / OCI Security List |
| **Security / TLS** | `Reality` (`tls: 2`) | No domain certificate required |
| **Dest / Server Name (SNI)** | `www.example.com` (`443`) | Pick a fast TLS 1.3 + H2 target near the node region |
| **Private Key / Public Key** | *(from `gen-reality-keys.sh`)* | Never reuse sample placeholders |
| **Short ID** | `a1b2c3d4` | 1–16 hex chars (`openssl rand -hex 4`) |

### 4. Start & verify

```bash
sudo systemctl enable --now V2bX
sudo systemctl status V2bX --no-pager
sudo ss -tlnp | grep 38443
sudo journalctl -u V2bX -f
```

Within one reporting interval (~60s) of active client traffic, you should see:

```text
level=info msg="Added N new users" tag="[https://panel.example.com]-vless:1"
level=info msg="Report X users traffic" tag="[https://panel.example.com]-vless:1"
level=info msg="Total X online users, Y Reported" tag="[https://panel.example.com]-vless:1"
```

---

## Docker Deployment (Optional)

```bash
sudo mkdir -p /etc/V2bX
sudo cp config/config.example.json /etc/V2bX/config.json
sudo cp config/route.json config/custom_outbound.json config/dns.json /etc/V2bX/
# Edit /etc/V2bX/config.json with your ApiHost, ApiKey, NodeID
cp docker-compose.example.yaml docker-compose.yaml
docker compose up -d
```

---

## Tuning Online Device Reporting

- **`DeviceOnlineMinTraffic`** (KB, default `20` in this kit): Connections generating less than `20 KB` during a 60s window (e.g. latency probes / keep-alives) are excluded from active device counts, while real browsing sessions immediately appear in Xboard Admin (`1 / ∞`, `2 / ∞`, etc.).
- **`AccessPath: "none"`**: Disables per-request Xray access logging while keeping V2bX service status & reporting logs visible in `journalctl -u V2bX`.

---

## License

Released under the [MIT License](./LICENSE). V2bX itself is developed and maintained by [wyx2685/V2bX](https://github.com/wyx2685/V2bX).
