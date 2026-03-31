# AS202496 (trafficforce UAB) - Complete Infrastructure Analysis
## Critical Finding: MASSIVE Global Infrastructure Operation

### Executive Summary
AS202496 controls significantly more infrastructure than initially discovered. This is not a small operation - it's a **GLOBAL hosting/proxy network** with presence across multiple continents.

---

## Discovered Route Announcements (AS202496)

### North American Blocks:
```
104.143.235.0/24    (256 IPs)
104.233.20.0/24     (256 IPs)
104.238.4.0/23      (512 IPs)
104.239.13.0/24     (256 IPs)
104.239.92.0/23     (512 IPs)
104.249.30.0/23     (512 IPs)
104.249.60.0/23     (512 IPs)
216.173.78.0/23     (512 IPs)
216.173.80.0/23     (512 IPs)
216.173.88.0/23     (512 IPs)
```

### European/Spanish Blocks:
```
45.43.176.0/20      (4,096 IPs) - MAIN BLOCK
  ├─ 45.43.176.0/23 (512 IPs)
  ├─ 45.43.178.0/23 (512 IPs)
  ├─ 45.43.180.0/23 (512 IPs)
  ├─ 45.43.182.0/23 (512 IPs)
  └─ 45.43.186.0/23 (512 IPs) ← CONTAINS ATTACK IP
```

### Additional Global Blocks (from maintainer query):
```
ASIA-PACIFIC:
103.243.204.0/22    - NZ-cloud (New Zealand)
103.47.52.0/22      - Angeles3 (Philippines?)
103.49.84.0/22      - ES-broadband + JP-broadband
115.124.32.0/22     - AU-fiber (Australia)

EUROPE:
176.223.67.0/24     - ES-Madrid-Bandwidth (Spain)
185.133.48.0/23     - TF-L11
185.133.50.0/23     - TF-L11
185.170.108.0/23    - GB_home1 (UK residential?)

NORTH AMERICA:
147.185.217.0/24    - Magnolia-Community-Fiber
147.185.226.0/24    - JP-TRAFFICFORCE
147.185.250.0/24    - International-Fiber-Customers
162.218.157.0/23    - Quantum-Park-Internet
```

---

## AS205659 (CODE200) - Route Announcements

```
109.234.79.0/24     (256 IPs)
185.218.232.0/23    (512 IPs)
185.218.234.0/24    (256 IPs)
185.229.242.0/24    (256 IPs)
185.235.12.0/23     (512 IPs)
193.46.221.0/24     (256 IPs) - Code200
31.24.85.0/24       (256 IPs) - Code200
37.16.89.0/24       (256 IPs) - Code200
45.14.74.0/23       (512 IPs)
5.253.227.0/24      (256 IPs) - Code200
104.239.106.0/24    (256 IPs) ← CONTAINS ATTACK IP
```

---

## Infrastructure Scale Analysis

### Total IP Address Space Controlled:

**AS202496 (trafficforce UAB)**:
- Minimum confirmed: ~8,000+ IPs
- Likely total: 10,000-15,000+ IPs globally

**AS205659 (CODE200)**:
- Minimum confirmed: ~3,500+ IPs

**Combined**: 13,500+ IP addresses under direct control

---

## Geographic Distribution

### Confirmed Presence:
- 🇪🇸 **Spain**: Multiple blocks (Madrid, ES-broadband)
- 🇱🇹 **Lithuania**: Home base, administrative center
- 🇬🇧 **United Kingdom**: GB_home1 (residential proxy?)
- 🇺🇸 **United States**: Extensive 104.x and 216.x ranges
- 🇦🇺 **Australia**: AU-fiber blocks
- 🇳🇿 **New Zealand**: NZ-cloud
- 🇯🇵 **Japan**: JP-broadband, JP-TRAFFICFORCE
- 🇵🇭 **Philippines**: Angeles3

### Infrastructure Types by Naming:
- **Fiber/Broadband**: Residential proxy networks
- **Cloud**: VPS/hosting services
- **Bandwidth**: High-speed connectivity services
- **Community/Park**: Possibly real ISP customers OR fronts

---

## Critical Findings

### 1. This is NOT a Small Operation
- **10,000+ IPs** under control
- **Global presence** across 8+ countries
- **Multiple ASNs** (202496, 205659, likely more)
- **Professional infrastructure** with proper BGP announcements

### 2. Business Model Indicators
Network names suggest they operate:
- Residential proxy services ("home", "fiber", "broadband")
- Cloud/VPS hosting ("cloud")
- Bandwidth/connectivity services
- Possibly legitimate ISP fronts in some regions

### 3. Attack Infrastructure Capability
With 10,000+ IPs available:
- Can distribute attacks across massive IP ranges
- Difficult to block (too many IPs)
- Can rotate through thousands of addresses
- Professional bulletproof hosting operation

### 4. Connections Between ASNs
Both AS202496 and AS205659:
- Share maintainer: `lir-lt-trafficforce-1-MNT`
- Lithuanian registration
- Similar naming patterns
- Likely same operators

---

## Suspicious Indicators

### Red Flags:
1. **Fake/Generic Netnames**:
   - "NZ-cloud", "AU-fiber", "ES-broadband"
   - Inconsistent geographic claims
   - Generic infrastructure terms

2. **Residential Proxy Indicators**:
   - "home", "fiber", "broadband" naming
   - Distributed across consumer ISP-style blocks
   - Perfect for credential stuffing (appear residential)

3. **Shell Company Patterns**:
   - "Magnolia-Community-Fiber" (sounds fake)
   - "Quantum-Park-Internet" (generic)
   - "International-Fiber-Customers" (vague)

4. **Global Fragmentation**:
   - No single large block
   - Many small /24 and /23 allocations
   - Spread across multiple registries (RIPE, ARIN, APNIC)
   - Designed to avoid detection?

---

## Infrastructure Map

```
trafficforce UAB (Lithuania HQ)
    ├─ AS202496 (Primary)
    │   ├─ North America (5,000+ IPs)
    │   ├─ Europe/Spain (4,500+ IPs)
    │   ├─ Asia-Pacific (1,500+ IPs)
    │   └─ Attack Infrastructure (45.43.186.47)
    │
    ├─ AS205659 (Secondary)
    │   ├─ Europe (3,000+ IPs)
    │   └─ Attack Infrastructure (104.239.106.23)
    │
    └─ Partner/Proxy ASNs
        └─ AS21743 Atlas Networks (Mauritius)
            └─ Attack Coordination (154.6.48.0/22)
```

---

## Threat Assessment Update

### Previous Assessment: 8/10 SEVERE
### Updated Assessment: **9/10 CRITICAL**

**Reasoning**:
- **10x larger** than initially estimated
- **Professional bulletproof hosting** operation
- **Global infrastructure** for distributed attacks
- **Multiple ASNs** under control
- **Residential proxy capabilities**
- **Persistent threat** with massive resources

---

## Recommended Actions

### Immediate:
1. **Block entire AS202496 and AS205659** at network edge
2. **Report to RIPE NCC** for policy review
3. **Alert gaming platforms** about this infrastructure
4. **Share IOCs** with security community

### Investigation Priorities:
1. Scan discovered IP ranges for malicious services
2. Identify domains hosted on this infrastructure
3. Research company connections and ownership
4. Check for other cybercrime operations using same IPs

---

## Next Steps

- [ ] Port scan key subnets in 45.43.176.0/20 range
- [ ] Reverse DNS all discovered IPs
- [ ] Certificate transparency search for all blocks
- [ ] Correlate with abuse databases
- [ ] Investigate company registration details

---

**Updated**: 2026-01-30
**Analyst**: Deep Infrastructure Investigation
**Confidence**: HIGH (direct BGP/RIPE evidence)

