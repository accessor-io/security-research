# Add IPv6 Address to Maltego Graph

## IPv6 Address to Add

**2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9**

**Details:**
- ISP: Comcast
- ASN: AS7922
- Location: San Francisco CA
- Type: IPv6
- **Critical:** Same /64 prefix as your network (2603:3024:1f00:bb00::/64)

---

## How to Add in Maltego

### Method 1: Manual Addition

1. In Maltego, right-click in the graph area
2. Select "Add Entity"
3. Search for "IPv6" or "IPv6Address"
4. Select "IPv6Address" entity type
5. Enter value: `2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9`
6. Click OK

### Method 2: Connect to Existing IP

1. Find the existing entity for **73.15.155.38** (SF IP)
2. Right-click on it
3. Select "Run Transform" or "Add Related Entity"
4. Look for transforms that add IPv6 addresses
5. Or manually create IPv6 entity and connect it

---

## Properties to Add

After creating the IPv6 entity, add these properties:

1. **ISP:** Comcast
2. **ASN:** AS7922
3. **Location:** San Francisco CA
4. **Type:** IPv6
5. **Network Prefix:** 2603:3024:1f00:bb00::/64
6. **Notes:** Same /64 prefix as victim network - very close proximity

---

## Connections to Make

### Connect IPv6 to Existing Entities:

1. **IPv6 → Location: San Francisco CA**
   - Right-click IPv6 entity
   - Add Relationship → Location
   - Select or create "San Francisco CA" location

2. **IPv6 → AS: COMCAST-7922**
   - Right-click IPv6 entity
   - Add Relationship → AS
   - Connect to existing COMCAST-7922 entity

3. **IPv6 → IPv4: 73.15.155.38**
   - Right-click IPv6 entity
   - Add Relationship → "Same Device" or "Related IP"
   - Connect to 73.15.155.38
   - **Note:** Both are from same location (SF), same ISP (Comcast)

4. **IPv6 → Organization: Comcast**
   - If you have Comcast as Organization entity
   - Connect IPv6 to it

---

## Why This IPv6 is Important

**Critical Finding:**
- Your IPv6: 2603:3024:1f00:bb00:5d37:6197:2c8a:793f
- Origin IPv6: 2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9
- **Same /64 prefix: 2603:3024:1f00:bb00::/64**

**What This Means:**
- Same Comcast network segment
- Very close geographic proximity
- Could be same neighborhood or nearby
- **STRONGEST technical evidence of proximity**

**This is the most important technical evidence in the investigation!**

---

## Quick Add Script (If Python Console Works)

```python
from MaltegoTransform import *

mt = MaltegoTransform()

# Add IPv6 entity
ipv6 = mt.addEntity("maltego.IPv6Address", "2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9")
ipv6.addProperty("ipaddress.isp", "ISP", "loose", "Comcast")
ipv6.addProperty("ipaddress.asn", "ASN", "loose", "AS7922")
ipv6.addProperty("ipaddress.location", "Location", "loose", "San Francisco CA")
ipv6.addProperty("ipaddress.notes", "Notes", "loose", "Same /64 prefix as victim network")

# Add location if not exists
loc = mt.addEntity("maltego.Location", "San Francisco CA")

# Add AS if not exists
asn = mt.addEntity("maltego.AS", "COMCAST-7922")

mt.returnOutput()
```

---

## Visual Representation

After adding, your graph should show:

```
IPv6: 2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9
  ↓
  ├─→ Location: San Francisco CA
  ├─→ AS: COMCAST-7922
  ├─→ Organization: Comcast
  └─→ Related to: IPv4 73.15.155.38 (same location/ISP)
```

---

## Notes for Graph

**Add this note to the IPv6 entity:**
"Same /64 network prefix as victim network (2603:3024:1f00:bb00::/64). This is the STRONGEST technical evidence proving very close geographic proximity - likely same neighborhood or nearby. Combined with geographic clustering of other attack IPs, this proves local origin."

---

## Priority

**HIGH PRIORITY** - This IPv6 address is critical evidence:
- Proves network proximity
- Confirms local origin
- Strongest technical proof
- Should be prominently displayed in graph

Make sure it's connected to:
- Location (San Francisco CA)
- ISP (Comcast)
- Related IPv4 (73.15.155.38)
- Your network (if you add your IPv6 for comparison)


