# Security Assessment Report: bet777.eu / 185.166.216.253

**Date:** 2026-03-10  
**Targets:** bet777.eu, river777.net, 185.166.216.253

---

## Executive Summary

| Severity | Count |
|----------|-------|
| CRITICAL | 4 |
| HIGH | 6 |
| MEDIUM | 4 |

---

## 185.166.216.253 – Origin Server (TheHost LLC, Ukraine)

**Link:** MX record `_dc-mx.fd2297e513ce.bet777.eu` → 185.166.216.253

### Exposed Services & Impact

| Service | Port | Impact |
|---------|------|--------|
| MySQL | 3306 | Database dump, credential theft, data manipulation |
| VestaCP | 8083 | Full hosting control (websites, DBs, users) |
| Telnet | 23 | Unencrypted shell; credentials in plaintext |
| RDP | 3389 | Full desktop access if password is weak |
| SMB | 445 | File access, lateral movement, ransomware |
| PostgreSQL | 5432 | Same as MySQL |
| Origin IP | - | DDoS, direct attacks, no CDN protection |

### Verified

- MySQL 3306: **OPEN** – MySQL 5.7.33 (Ubuntu 16.04)
- VestaCP: **CONFIRMED** – "Powered by VESTA" on default vhost (casinos.kiev.ua)
- Ports 21, 22, 23, 25, 53, 80, 110, 143, 443, 445, 993, 995, 3306, 3389, 5432, 8080: **OPEN**

---

## bet777.eu

| Finding | Severity |
|---------|----------|
| phpMyAdmin exposed at /phpmyadmin | CRITICAL |
| phpMyAdmin 4.5.4.1 (EOL) | HIGH |
| Weak CSP (unsafe-inline, unsafe-eval) | MEDIUM |
| Missing HSTS, X-Frame-Options | MEDIUM |

---

## river777.net

| Finding | Severity |
|---------|----------|
| phpMyAdmin, /pma, /mysql exposed | CRITICAL |
| /admin, /wp-admin, /config.php, /phpinfo.php | HIGH |

---

## Recommendations

1. **MySQL/PostgreSQL:** Bind to 127.0.0.1; firewall block 3306, 5432 from internet
2. **VestaCP:** IP allowlist; VPN; change default ports
3. **Telnet:** Disable; use SSH only
4. **RDP:** IP restrict; strong password; 2FA
5. **SMB:** Block 445 from internet
6. **phpMyAdmin:** IP allowlist; upgrade from 4.5.4.1
7. **Origin IP:** Use Cloudflare for mail; avoid exposing origin in MX
