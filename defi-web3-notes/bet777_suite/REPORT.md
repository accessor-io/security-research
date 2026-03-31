# netool Full Suite Report: bet777.eu

**Target:** bet777.eu  
**Date:** 2026-03-10  
**Output dir:** `/Users/acc/misc/bet777_suite` + `/Users/acc/misc/ipv6_investigation_results`

---

## 1. DNS Lookup
- **IPv4:** 104.21.74.10, 172.67.152.172
- **IPv6:** 2606:4700:3034::6815:4a0a, 2606:4700:3035::ac43:98ac
- **CDN:** Cloudflare (jermaine.ns.cloudflare.com, carla.ns.cloudflare.com)

## 2. WHOIS (Domain)
- **Registrar:** Key-Systems GmbH
- **Nameservers:** jermaine.ns.cloudflare.com, carla.ns.cloudflare.com
- **TLD:** .eu (EURid)
- **Registrant:** NOT DISCLOSED (visit eurid.eu)

## 3. Ping
- **Target IP:** 104.21.74.10
- **Result:** 4/4 packets, 0% loss
- **RTT:** min 20.5ms, avg 28.6ms, max 33.9ms

## 4. Traceroute (14 hops)
```
 1  ncm1100.mynetworksettings.com (192.168.1.1)
 2-10  Verizon/Alter.net backbone
11-13  Cloudflare edge (172.68.x.x)
14  104.21.74.10 (bet777.eu)
```

## 5. Port Scan
- **Open ports:** 80 (HTTP), 443 (HTTPS), 8080 (HTTP-Alt)

## 6. HTTP Check (via curl)
- **URL:** https://bet777.eu
- **Status:** HTTP/2 200
- **Server:** cloudflare
- **Content-Type:** text/html
- **cf-ray:** 9da612189b002b10-SJC (San Jose)

## 7. Investigate (104.21.74.10)
- **Geolocation:** Toronto, ON, Canada (Cloudflare edge)
- **ISP/Org:** Cloudflare, Inc. (AS13335)
- **WHOIS:** CLOUDFLARENET 104.16.0.0/12
- **Abuse:** abuse@cloudflare.com

## 8. Commands with netool bugs (requests not defined)
- `http-check` – failed
- `check-urls` – failed  
- `enumerate` – failed
- `fingerprint` – may have timed out

## Summary
| Check      | Status |
|-----------|--------|
| DNS       | ✓      |
| WHOIS     | ✓      |
| Ping      | ✓      |
| Traceroute| ✓      |
| Port Scan | ✓      |
| HTTP      | ✓ (curl) |
| Investigate | ✓    |
| Geolocation | ✓ (via investigate) |

**Infrastructure:** bet777.eu is behind Cloudflare CDN. Origin obscured. Open ports 80, 443, 8080. Low latency (~28ms avg).
