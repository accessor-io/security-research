# Maltego Investigation Setup - Summary

## Files Created

### 1. Data Files
- **maltego_data_export.csv** - Complete CSV export with all entities and relationships
- **maltego_investigation_graph.json** - JSON graph structure (16 entities, 13 relationships)

### 2. Transform Scripts
- **maltego_transform_people_search.py** - Search for people in OSINT databases
- **maltego_transform_ip_enrichment.py** - Enrich IP addresses with geolocation/ISP data
- **maltego_transform_phone_lookup.py** - Lookup phone number information

### 3. Documentation
- **maltego_import_instructions.md** - Detailed setup and usage instructions
- **MALTEGO_SETUP_SUMMARY.md** - This file

## Quick Start

### Step 1: Install Dependencies
```bash
pip3 install requests MaltegoTransform
```

### Step 2: Copy Transforms to Maltego
```bash
# macOS/Linux
cp maltego_transform_*.py ~/.maltego/transforms/
chmod +x ~/.maltego/transforms/maltego_transform_*.py

# Windows
# Copy to: C:\Users\<YourUsername>\.maltego\transforms\
```

### Step 3: Import Data

**Option A: Manual Import (Recommended)**
1. Open Maltego
2. Create new graph
3. Add entities from `maltego_data_export.csv`:
   - People: Makayla Fennell, Michael Fennell, Miriam Scott, Jeff Scott
   - IPs: 73.15.155.38, 98.51.0.114, 174.202.102.205
   - Phones: 415-799-1189, 831-295-8951
   - Locations: San Jose, San Francisco, American Canyon
   - Cases: 21CR000362, CIVDS1827287
4. Add relationships between entities

**Option B: Use Transforms**
1. Start with seed entity (e.g., "Makayla Allisa Fennell")
2. Right-click → Run Transform → Select appropriate transform
3. Transforms will add related entities automatically

## Key Entities to Investigate

### Primary Suspect Chain
- Makayla Allisa Fennell → (Name Change 2018) → Michael Albert Fennell
- Michael Albert Fennell → (Address) → 2304 Warfield Wy C, San Jose CA
- Makayla Fennell → (Defendant) → Case 21CR000362 (Napa County)

### Attack IP Chain
- 73.15.155.38 → (ISP) → Comcast → (Location) → San Francisco CA
- 98.51.0.114 → (ISP) → Comcast → (Location) → San Jose CA
- Both IPs → (Same ISP) → AS7922

### Scott Family Connection
- Jeff Scott → (Officer) → Case 21CR000362
- Jeff Scott → (Employee) → American Canyon Police Department
- Miriam A Scott → (Phone) → 415-799-1189
- 415-799-1189 → (Location) → San Francisco CA
- **Potential Connection**: Jeff Scott ↔ Miriam A Scott (same last name, geographic proximity)

### Geographic Clustering
- San Francisco: 73.15.155.38, 415-799-1189, 765 Geary Street (suspected)
- San Jose: 98.51.0.114, 2304 Warfield Wy C (confirmed Fennell address)
- American Canyon: Jeff Scott, Case location

## Investigation Workflow

1. **Start with Primary Suspect**
   - Create Makayla Allisa Fennell entity
   - Link to aliases and name change case

2. **Add Attack Evidence**
   - Add all attack IP addresses
   - Enrich with location and ISP data
   - Link to organizations (Comcast, Verizon)

3. **Add Court Records**
   - Link Fennell to all court cases
   - Link Jeff Scott to Napa case
   - Identify connections

4. **Investigate Scott Connection**
   - Create Miriam A Scott and Jeff Scott entities
   - Link to American Canyon location
   - Investigate family relationship

5. **Visualize Relationships**
   - Use graph view to see connections
   - Identify clusters and patterns
   - Find missing links

## Transform Usage

### People Search Transform
- Input: Person name
- Output: Court cases, related people, addresses
- Usage: Right-click person → Run Transform → People Search

### IP Enrichment Transform
- Input: IP address
- Output: Location, ISP, ASN, connection type
- Usage: Right-click IP → Run Transform → IP Enrichment

### Phone Lookup Transform
- Input: Phone number
- Output: Location (area code), associated people
- Usage: Right-click phone → Run Transform → Phone Lookup

## Data Sources

The transforms use:
- **JudyRecords API** - Court records (may require manual search)
- **IP-API.com** - Free IP geolocation
- **That'sThem** - People search (requires browser automation)

## Tips

1. **Color Code Entities**: Use different colors for people, IPs, locations, cases
2. **Add Notes**: Store investigation details in entity notes
3. **Export Graphs**: Save graphs as images for reports
4. **Use Filters**: Filter by entity type to focus on specific relationships
5. **Timeline View**: Use for chronological analysis

## Next Steps

1. Import all entities from CSV
2. Verify and add relationships
3. Run transforms to enrich data
4. Identify investigation gaps
5. Export final graph for reporting

## Files Location

All files are in: `/Users/acc/misc/security_investigation_report/`

- maltego_data_export.csv
- maltego_transform_*.py
- maltego_import_instructions.md
- maltego_investigation_graph.json
- MALTEGO_SETUP_SUMMARY.md

## Support

For Maltego help: https://docs.maltego.com/
For investigation questions: See other reports in this directory

