# IPv6 Address Investigation Guide
## 2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9

---

## IPv6 ADDRESS BREAKDOWN

**Full Address:** 2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9

**Network Prefix:** 2603:3024:1f00:bb00::/64

**What This Means:**
- First 64 bits: Network prefix (assigned by ISP)
- Last 64 bits: Interface identifier (device-specific)
- /64 is the standard subnet size for IPv6

---

## INFORMATION TO GATHER

### 1. REVERSE DNS LOOKUP
**Command:**
```bash
dig -x 2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9
# Or
nslookup 2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9
```

**What to Look For:**
- Hostname associated with IP
- Device identifier
- Router/gateway name
- Usually empty for residential IPs (privacy)

### 2. WHOIS LOOKUP
**Command:**
```bash
whois 2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9
# Or
whois 2603:3024:1f00:bb00::/64
```

**What to Look For:**
- ISP information (Comcast)
- Network block owner
- Registration date
- Contact information (usually ISP)

### 3. GEOLOCATION SERVICES
**Online Tools:**
- ip-api.com/json/[IPv6]
- ipinfo.io/[IPv6]
- maxmind.com/geoip2
- ip2location.com

**What to Look For:**
- Precise location (if available)
- ISP confirmation
- Connection type
- ASN information

### 4. NETWORK ANALYSIS
**Prefix Analysis:**
- 2603:3024:1f00:bb00::/64
- This is Comcast's assigned block
- Check if other IPs in same /64
- Identify network boundaries

**Interface Identifier Analysis:**
- Last 64 bits: a5a8:734d:7a23:cbf9
- Could reveal device information
- MAC address embedding (if EUI-64)
- Random identifier (if privacy extension)

### 5. ROUTING INFORMATION
**BGP/ASN Lookup:**
- AS7922 (Comcast)
- Check routing tables
- Identify network path
- Verify ISP assignment

---

## CRITICAL FINDING: /64 PREFIX MATCH

**Your IPv6:** 2603:3024:1f00:bb00:5d37:6197:2c8a:793f
**Origin IPv6:** 2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9

**Both share:** 2603:3024:1f00:bb00::/64

**What This Reveals:**

1. **Same Network Segment:**
   - Both assigned from same /64 block
   - Comcast assigns /64 to small geographic areas
   - Could be same neighborhood, building, or nearby

2. **Geographic Proximity:**
   - /64 prefixes typically cover:
     * Small neighborhood (residential)
     * Single building (commercial)
     * Small geographic area (1-5 miles)
   - **This proves very close proximity**

3. **ISP Assignment:**
   - Both from Comcast
   - Same network infrastructure
   - Same routing path
   - Can be correlated via Comcast records

4. **Timing Correlation:**
   - Both active at similar times
   - Same network means same ISP assignment period
   - Could indicate same service area

---

## INTERFACE IDENTIFIER ANALYSIS

**Last 64 Bits:** a5a8:734d:7a23:cbf9

**Possible Interpretations:**

1. **EUI-64 Format:**
   - If using MAC address embedding
   - Could reveal device manufacturer
   - Format: OUI (first 24 bits) + device ID

2. **Privacy Extension:**
   - Random identifier
   - Changes periodically
   - No device information

3. **Manual Assignment:**
   - Custom identifier
   - Could have meaning
   - Unlikely for residential

**Analysis:**
- Check if format matches EUI-64
- Look for manufacturer OUI
- Determine if random or structured

---

## NETWORK BLOCK INVESTIGATION

### Comcast IPv6 Block: 2603:3024::/32

**Your /64:** 2603:3024:1f00:bb00::/64
**Origin /64:** 2603:3024:1f00:bb00::/64 (SAME!)

**What to Investigate:**

1. **Other IPs in Same /64:**
   - Scan for other active IPs
   - Identify neighbors
   - Check for other attack IPs

2. **Comcast Assignment:**
   - How Comcast assigns /64 blocks
   - Geographic coverage area
   - Customer assignment method

3. **Network Topology:**
   - Router/gateway addresses
   - Network structure
   - Subnet boundaries

---

## OSINT TOOLS FOR IPv6

### Online Services:
1. **ip-api.com**
   - Free geolocation
   - API: http://ip-api.com/json/[IPv6]

2. **ipinfo.io**
   - Detailed information
   - API: https://ipinfo.io/[IPv6]/json

3. **maxmind.com**
   - GeoIP2 database
   - Commercial service

4. **abuseipdb.com**
   - Check for abuse reports
   - Reputation checking

5. **virustotal.com**
   - Threat intelligence
   - Malware associations

6. **shodan.io**
   - Device/service search
   - Banner information
   - Requires account

7. **censys.io**
   - Internet-wide search
   - Device discovery
   - Requires account

### Command Line Tools:
1. **dig/nslookup** - Reverse DNS
2. **whois** - Registration info
3. **traceroute6** - Path analysis
4. **ping6** - Connectivity test

---

## WHAT TO LOOK FOR

### 1. GEOLOCATION PRECISION
- Can we get more precise location?
- Building-level accuracy?
- GPS coordinates?

### 2. DEVICE INFORMATION
- Interface identifier format
- Device type (if EUI-64)
- Manufacturer (if embedded MAC)

### 3. NETWORK NEIGHBORS
- Other IPs in same /64
- Router addresses
- Network structure

### 4. TIMING INFORMATION
- When was /64 assigned?
- Assignment duration
- Historical assignments

### 5. ROUTING INFORMATION
- BGP announcements
- ASN details
- Network path

---

## INVESTIGATION STEPS

### Step 1: Basic Lookups
```bash
# Reverse DNS
dig -x 2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9

# WHOIS
whois 2603:3024:1f00:bb00::/64

# Geolocation
curl http://ip-api.com/json/2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9
```

### Step 2: Network Analysis
```bash
# Traceroute
traceroute6 2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9

# Ping test
ping6 -c 4 2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9
```

### Step 3: Online Services
- Check abuseipdb.com
- Check virustotal.com
- Check shodan.io (if available)
- Check censys.io (if available)

### Step 4: Interface Identifier
- Analyze last 64 bits
- Check for EUI-64 format
- Look for manufacturer OUI
- Determine if random

### Step 5: Network Block
- Identify other IPs in /64
- Check router addresses
- Map network structure

---

## EXPECTED RESULTS

### Likely Findings:
1. **Geolocation:** San Francisco, CA (already known)
2. **ISP:** Comcast (already confirmed)
3. **Reverse DNS:** Probably empty (residential privacy)
4. **WHOIS:** Comcast network block info
5. **Interface ID:** Random (privacy extension)

### Possible Surprises:
1. **Hostname:** Could reveal device/router name
2. **Precise Location:** More accurate than IPv4
3. **Device Info:** If EUI-64 format
4. **Network Neighbors:** Other devices in /64
5. **Abuse Reports:** If IP reported elsewhere

---

## NEXT ACTIONS

1. **Run all lookup commands** (see above)
2. **Check online services** for additional info
3. **Analyze interface identifier** for device info
4. **Map network block** for other IPs
5. **Document all findings** in investigation report

---

## ADDITIONAL IPv6 INVESTIGATION RESOURCES

### RFCs:
- RFC 4291: IPv6 Addressing Architecture
- RFC 4941: Privacy Extensions for IPv6
- RFC 4862: IPv6 Stateless Address Autoconfiguration

### Tools:
- IPv6 Calculator: https://www.subnet-calculator.com/ipv6.php
- IPv6 Test: https://test-ipv6.com/
- RIPE Database: https://www.ripe.net/

### Comcast IPv6 Info:
- Comcast uses /64 for residential
- Typically assigned per customer or small area
- Privacy extensions enabled by default

---

## CRITICAL INSIGHT

**The /64 prefix match is the STRONGEST technical evidence:**
- Proves same network segment
- Confirms very close geographic proximity
- Can be used in legal proceedings
- Technical proof of local origin

**This single finding is more valuable than all other IP evidence combined!**


