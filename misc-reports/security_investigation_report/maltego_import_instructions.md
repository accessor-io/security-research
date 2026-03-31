# Maltego Investigation Setup Instructions

## Overview
This investigation data can be imported into Maltego to visualize relationships between people, IP addresses, phone numbers, locations, and court cases.

## Files Provided

1. **maltego_data_export.csv** - Complete data export with all entities and relationships
2. **maltego_transform_people_search.py** - Transform script for people searches
3. **maltego_transform_ip_enrichment.py** - Transform script for IP address enrichment
4. **maltego_transform_phone_lookup.py** - Transform script for phone number lookups

## Installation Steps

### 1. Install Maltego Transforms

Copy the transform scripts to your Maltego transforms directory:

```bash
# On macOS/Linux
cp maltego_transform_*.py ~/.maltego/transforms/

# On Windows
# Copy to: C:\Users\<YourUsername>\.maltego\transforms\
```

### 2. Make Scripts Executable

```bash
chmod +x ~/.maltego/transforms/maltego_transform_*.py
```

### 3. Install Python Dependencies

```bash
pip3 install requests MaltegoTransform
```

### 4. Import Data into Maltego

#### Option A: Manual Entity Creation (Recommended)

1. Open Maltego
2. Create a new graph
3. For each entity type, add entities manually:
   - **People**: Use "Person" entity type
   - **IP Addresses**: Use "IPv4Address" or "IPv6Address" entity type
   - **Phone Numbers**: Use "PhoneNumber" entity type
   - **Locations**: Use "Location" entity type
   - **Court Cases**: Use "Document" entity type
   - **Organizations**: Use "Organization" entity type

4. Add relationships between entities:
   - Right-click entity → "Add Relationship"
   - Select relationship type
   - Connect to related entity

#### Option B: CSV Import (If Supported)

1. Open Maltego
2. Go to "Import" → "CSV Import"
3. Select `maltego_data_export.csv`
4. Map columns to entity types:
   - Entity Type → Maltego Entity Type
   - Value → Entity Value
   - Properties → Entity Properties

#### Option C: Use Maltego Transforms

1. Start with a seed entity (e.g., "Makayla Allisa Fennell")
2. Right-click → "Run Transform"
3. Select appropriate transform:
   - "People Search" for person entities
   - "IP Enrichment" for IP addresses
   - "Phone Lookup" for phone numbers

## Key Entities to Create

### Primary Suspect
- **Person**: Makayla Allisa Fennell (alias: Michael Albert Fennell)
- **Location**: 2304 Warfield Wy C, San Jose CA 95122
- **Court Cases**: 21CR000362 (Napa), CIVDS1827287 (Name Change)

### Attack IPs
- **73.15.155.38** - San Francisco, Comcast
- **98.51.0.114** - San Jose, Comcast (Mobile)
- **174.202.102.205** - Indianapolis, Verizon (Instacart fraud)

### Phone Numbers
- **415-799-1189** - Associated with Miriam Scott
- **831-295-8951** - Salinas, CA

### Key Locations
- **2304 Warfield Wy C, San Jose CA** - Fennell address
- **765 Geary Street, San Francisco** - Suspected address
- **American Canyon, CA** - Case location

### Scott Family
- **Miriam A Scott** - Age 49, multiple CA locations
- **Jeff Scott** - American Canyon Police Officer
- **Scott Relatives**: Karen, Bert, David, Michael, Sean

## Relationship Mapping

### Name Change Relationship
- Michael Albert Fennell → (Name Change 2018) → Makayla Allisa Fennell

### Address Relationships
- Makayla Allisa Fennell → 2304 Warfield Wy C, San Jose CA
- Miriam A Scott → 817 Magnolia Rd, Marysville CA

### Case Relationships
- Makayla Allisa Fennell → Defendant → Case 21CR000362
- Jeff Scott → Officer → Case 21CR000362
- Jeff Scott → Employee → American Canyon Police Department

### IP Relationships
- 73.15.155.38 → ISP → Comcast (AS7922)
- 73.15.155.38 → Location → San Francisco CA
- 98.51.0.114 → Location → San Jose CA

### Phone Relationships
- 415-799-1189 → Associated → Miriam Scott
- 415-799-1189 → Location → San Francisco CA

### Potential Family Connection
- Jeff Scott → (Possible Family) → Miriam A Scott
- Evidence: Same last name, geographic proximity

## Investigation Workflow

### 1. Start with Primary Suspect
- Create entity: Makayla Allisa Fennell
- Add aliases: Michael Albert Fennell
- Link to name change case

### 2. Add Addresses
- Link to 2304 Warfield Wy C, San Jose CA
- Link to suspected 765 Geary Street, San Francisco

### 3. Add Attack IPs
- Create IP entities for all attack IPs
- Enrich with location and ISP data
- Link to Comcast/Verizon organizations

### 4. Add Court Cases
- Link Fennell to all court cases
- Link Jeff Scott to Napa case
- Link American Canyon PD to case

### 5. Investigate Scott Connection
- Create Miriam A Scott entity
- Create Jeff Scott entity
- Link both to American Canyon location
- Investigate family relationship

### 6. Add Phone Numbers
- Link 415-799-1189 to Miriam Scott
- Investigate connection to Fennell

### 7. Visualize Relationships
- Use Maltego's graph view to see connections
- Look for clusters and patterns
- Identify missing connections

## Custom Transforms

### Creating Custom Transforms

You can create custom transforms for:
- Property record searches
- Business record searches
- Social media searches
- Email address lookups

Example transform structure:
```python
from MaltegoTransform import *

mt = MaltegoTransform()
# Add your logic here
mt.returnOutput()
```

## Tips

1. **Use Entity Colors**: Color-code entities by type for easier visualization
2. **Add Notes**: Use entity notes to store investigation details
3. **Export Graphs**: Export graphs as images for reports
4. **Use Filters**: Filter entities by type to focus on specific relationships
5. **Timeline View**: Use timeline view for chronological analysis

## Data Sources Referenced

- JudyRecords.com - Court records
- That'sThem.com - People search
- Spokeo - People search
- IP-API.com - IP geolocation
- Court records from multiple counties

## Next Steps

1. Import all entities from CSV
2. Verify relationships
3. Add any missing connections
4. Run transforms to enrich data
5. Identify investigation gaps
6. Export graph for reporting

## Support

For Maltego-specific issues, refer to:
- Maltego Documentation: https://docs.maltego.com/
- Maltego Community: https://community.maltego.com/

For investigation-specific questions, refer to the investigation reports in this directory.

