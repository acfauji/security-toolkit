# Security Toolkit

Curated collection of security scripts, one-liners, and utilities for reconnaissance and hardening.

![Python](https://img.shields.io/badge/Python-3.8%2B-3776AB?style=flat-square&logo=python)
![Bash](https://img.shields.io/badge/Bash-4%2B-4EAA25?style=flat-square&logo=gnu-bash)

## 📁 Structure

```
├── recon/                 # Reconnaissance
│   ├── subdomain_enum.py  # Subdomain enum via crt.sh
│   ├── port_scan.sh       # Quick TCP port scan
│   └── http_probe.py      # HTTP/HTTPS status probing
├── hardening/             # Server hardening
│   ├── ssh_hardening.sh   # SSH hardening: key-only, dry-run, reversible
│   └── server_check.sh    # Health & security checklist
├── osint/                 # OSINT automation
│   ├── email_osint.sh     # Email/username public lookups
│   └── metadata_extract.py # EXIF metadata extraction
└── utils/
    └── banner.sh          # Reusable ASCII banner
```

## 🚀 Quick Start

```bash
# Subdomain enumeration
python3 recon/subdomain_enum.py example.com

# Port scan (uses nmap if available)
./recon/port_scan.sh example.com "80,443,8080"

# Probe HTTP/HTTPS
cat hosts.txt | python3 recon/http_probe.py

# SSH hardening — always dry-run first
sudo ./hardening/ssh_hardening.sh --dry-run   # print the config, change nothing
sudo ./hardening/ssh_hardening.sh             # apply: key-only, root by key
sudo ./hardening/ssh_hardening.sh --no-root-login  # stronger: block root entirely
sudo ./hardening/ssh_hardening.sh --undo      # remove and reload
```

### Why `ssh_hardening.sh` is written the way it is

| Decision | Reason |
| --- | --- |
| Writes `/etc/ssh/sshd_config.d/99-hardening.conf` | Drop-ins win over cloud-init defaults and are removed with one flag |
| `PermitRootLogin prohibit-password` by default | A script that silently forbids root has locked operators out of more servers than it secured |
| `--dry-run`, `--no-root-login`, `--undo` | You can inspect, escalate, and reverse without editing files by hand |
| `sshd -t` before reload, reload not restart | A bad config never takes the live service down, and open sessions survive |
| Prints a verification command at the end | Prove access from a **new** terminal before closing the one you have |

## ⚠️ Disclaimer

These tools are for **authorized security research and defensive purposes only**. Always obtain proper authorization before testing any system you do not own. The author is not responsible for misuse.

## 📄 License

MIT
