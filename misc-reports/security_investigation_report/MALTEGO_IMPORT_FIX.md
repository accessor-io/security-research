# Maltego Import Fix - Alternative Methods

Since the MTGX file import is having issues, here are alternative ways to get your data into Maltego:

## Method 1: CSV Import (Easiest)

1. In Maltego, go to: **File → Import → CSV Import**
2. Navigate to: `maltego_data_export.csv`
3. Map the columns:
   - Entity Type → Maltego Entity Type
   - Value → Entity Value
   - Properties → Additional Fields

## Method 2: Manual Entity Creation (Most Reliable)

### Step 1: Add All Entities

In Maltego, click "Add Entity" and create:

**People:**
- Makayla Allisa Fennell (Person)
- Michael Albert Fennell (Person)
- Miriam A Scott (Person)
- Jeff Scott (Person)
- Thomas Albert Fennell (Person)
- Karen Scott (Person)
- Bert Scott (Person)
- David Scott (Person)
- Michael Scott (Person)
- Sean Scott (Person)

**IP Addresses:**
- 73.15.155.38 (IPv4Address)
- 98.51.0.114 (IPv4Address)
- 12.202.180.221 (IPv4Address)
- 174.202.102.205 (IPv4Address)
- 66.51.117.186 (IPv4Address)
- 45.85.129.205 (IPv4Address)

**Phone Numbers:**
- 415-799-1189 (PhoneNumber)
- 831-295-8951 (PhoneNumber)

**Locations:**
- 2304 Warfield Wy C, San Jose CA 95122 (Location)
- 765 Geary Street, San Francisco CA (Location)
- American Canyon CA (Location)
- San Francisco CA (Location)
- San Jose CA (Location)

**Organizations:**
- American Canyon Police Department (Organization)
- Comcast (Organization)
- Shadow Gaming (Organization)
- Servers.com (Organization)
- Bandwidth.com (Organization)
- Verizon (Organization)

**Court Cases:**
- Case 21CR000362 (Document)
- Case CIVDS1827287 (Document)
- Case CRL003916 (Document)

**Email:**
- timbeasley620@gmail.com (EmailAddress)

### Step 2: Add Relationships

For each relationship below:
1. Select the source entity
2. Right-click → "Add Relationship"
3. Select relationship type
4. Connect to target entity

**Key Relationships:**
- Makayla Allisa Fennell → Name Change → Michael Albert Fennell
- Makayla Allisa Fennell → Address → 2304 Warfield Wy C, San Jose CA
- Makayla Allisa Fennell → Defendant → Case 21CR000362
- Michael Albert Fennell → Petitioner → Case CIVDS1827287
- Jeff Scott → Officer → Case 21CR000362
- Jeff Scott → Employee → American Canyon Police Department
- Miriam A Scott → Associated Phone → 415-799-1189
- 415-799-1189 → Location → San Francisco CA
- 73.15.155.38 → Location → San Francisco CA
- 73.15.155.38 → ISP → Comcast
- 98.51.0.114 → Location → San Jose CA
- 98.51.0.114 → ISP → Comcast
- Jeff Scott → Possible Family → Miriam A Scott (INVESTIGATION TARGET)

## Method 3: Use Transform Scripts

1. Copy transform scripts to: `~/.maltego/transforms/`
2. Start with seed entity: "Makayla Allisa Fennell"
3. Right-click → Run Transform → Select appropriate transform
4. Transforms will add related entities

## Method 4: Python Console

1. In Maltego: View → Python Console
2. Copy entities from `maltego_build_graph.py`
3. Paste and execute in console

## Quick Start Entities (Minimum Set)

If you want to start with just the key entities:

1. **Makayla Allisa Fennell** (Person) - Primary suspect
2. **Michael Albert Fennell** (Person) - Original name
3. **Miriam A Scott** (Person) - Investigation target
4. **Jeff Scott** (Person) - Police officer
5. **73.15.155.38** (IPv4Address) - Attack IP
6. **98.51.0.114** (IPv4Address) - Attack IP
7. **415-799-1189** (PhoneNumber) - Investigation phone
8. **2304 Warfield Wy C, San Jose CA** (Location) - Fennell address
9. **Case 21CR000362** (Document) - Napa case
10. **American Canyon Police Department** (Organization)

Then add relationships between them.

## Troubleshooting

If CSV import doesn't work:
- Check that CSV file is properly formatted
- Try opening CSV in Excel first to verify
- Make sure entity types match Maltego's standard types

If manual creation is too slow:
- Start with seed entity
- Use transforms to expand
- Add relationships manually

The CSV file has all the data - you can reference it while manually creating entities.

