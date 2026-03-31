# IPv6 Investigation Tools
## Tools to Get More Information About 2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9

---

## INSTALLED TOOLS (Ready to Use)

### 1. DIG (DNS Lookup)
**Command:**
```bash
# Reverse DNS
dig -x 2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9

# Forward DNS (if you have domain)
dig AAAA example.com
```

**What it reveals:**
- Reverse DNS records
- Hostname associated with IP
- DNS authority information

### 2. WHOIS
**Command:**
```bash
# IPv6 WHOIS
whois 2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9

# Network block WHOIS
whois 2603:3024:1f00:bb00::/64
```

**What it reveals:**
- ISP information
- Network block owner
- Registration dates
- Contact information

### 3. CURL (API Calls)
**Command:**
```bash
# ip-api.com
curl "http://ip-api.com/json/2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9"

# ipinfo.io
curl "https://ipinfo.io/2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9/json"
```

**What it reveals:**
- Geolocation data
- ISP information
- ASN details
- Coordinates

---

## ONLINE SERVICES (Browser-Based)

### 1. AbuseIPDB
**URL:** https://www.abuseipdb.com/check/2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9

**What it reveals:**
- Abuse reports
- Reputation score
- Historical abuse data
- Categories of abuse

**Free tier:** Limited queries per day

### 2. VirusTotal
**URL:** https://www.virustotal.com/gui/ip-address/2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9

**What it reveals:**
- Threat intelligence
- Malware associations
- Historical data
- Community reports

**Free tier:** Available

### 3. Shodan
**URL:** https://www.shodan.io/host/2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9

**What it reveals:**
- Open ports
- Services running
- Device information
- Banners and metadata
- Historical data

**Requires:** Account (free tier available)

### 4. Censys
**URL:** https://search.censys.io/hosts/2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9

**What it reveals:**
- Internet-wide device search
- Open services
- Certificates
- Historical snapshots

**Requires:** Account (free tier available)

### 5. IPinfo.io
**URL:** https://ipinfo.io/2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9

**What it reveals:**
- Detailed geolocation
- ISP information
- ASN details
- Company information

**Free tier:** Limited queries

### 6. MaxMind GeoIP2
**URL:** https://www.maxmind.com/en/geoip2-precision-demo

**What it reveals:**
- Precise geolocation
- ISP information
- Connection type
- Accuracy radius

**Requires:** API key (paid service)

### 7. IP2Location
**URL:** https://www.ip2location.com/demo/2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9

**What it reveals:**
- Geolocation
- ISP information
- Proxy/VPN detection
- Mobile carrier info

**Free tier:** Limited

### 8. RIPE Database
**URL:** https://apps.db.ripe.net/db-web-ui/query?searchtext=2603:3024:1f00:bb00::/64

**What it reveals:**
- Network registration
- Routing information
- ASN details
- Contact information

**Free:** Yes

---

## COMMAND LINE TOOLS (Install if Needed)

### 1. NMAP (Network Scanner)
**Install:**
```bash
brew install nmap  # macOS
```

**Command:**
```bash
# IPv6 port scan (LEGAL WARNING: Only if authorized)
nmap -6 -sS 2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9

# Service detection
nmap -6 -sV 2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9
```

**What it reveals:**
- Open ports
- Services running
- OS detection
- Service versions

**WARNING:** Port scanning may be illegal without authorization

### 2. TRACEROUTE6 (Path Analysis)
**Install:**
```bash
# Usually pre-installed on macOS/Linux
# Or: brew install mtr
```

**Command:**
```bash
traceroute6 2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9
```

**What it reveals:**
- Network path
- Hops to destination
- Latency information
- Routing infrastructure

### 3. PING6 (Connectivity Test)
**Command:**
```bash
ping6 -c 4 2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9
```

**What it reveals:**
- Connectivity status
- Response times
- Packet loss
- Network reachability

### 4. MTR (Continuous Traceroute)
**Install:**
```bash
brew install mtr  # macOS
```

**Command:**
```bash
mtr -6 2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9
```

**What it reveals:**
- Continuous path monitoring
- Real-time latency
- Packet loss tracking
- Network quality

---

## PYTHON TOOLS (Install via pip)

### 1. Shodan CLI
**Install:**
```bash
pip3 install shodan
```

**Command:**
```bash
shodan host 2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9
```

**Requires:** Shodan API key (free tier available)

### 2. Censys Python
**Install:**
```bash
pip3 install censys
```

**Command:**
```python
from censys.search import CensysHosts
c = CensysHosts(api_id="YOUR_ID", api_secret="YOUR_SECRET")
host = c.view("2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9")
```

**Requires:** Censys API credentials

### 3. IPinfo Python
**Install:**
```bash
pip3 install ipinfo
```

**Command:**
```python
import ipinfo
access_token = 'YOUR_TOKEN'
handler = ipinfo.getHandler(access_token)
details = handler.getDetails('2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9')
```

**Requires:** IPinfo API token (free tier available)

---

## SPECIALIZED IPv6 TOOLS

### 1. IPv6 Calculator
**URL:** https://www.subnet-calculator.com/ipv6.php

**What it reveals:**
- Network prefix calculation
- Subnet information
- Address range
- Network boundaries

### 2. IPv6 Test
**URL:** https://test-ipv6.com/

**What it reveals:**
- IPv6 connectivity
- Configuration issues
- DNS resolution
- Network capabilities

### 3. Hurricane Electric BGP Toolkit
**URL:** https://bgp.he.net/

**What it reveals:**
- BGP routing information
- ASN details
- Network announcements
- Routing paths

### 4. RIPE Atlas
**URL:** https://atlas.ripe.net/

**What it reveals:**
- Network measurements
- Traceroute data
- Historical data
- Global network view

---

## AUTOMATED INVESTIGATION SCRIPT

Creating a script to run multiple tools automatically:


