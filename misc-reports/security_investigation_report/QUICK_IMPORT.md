# Quick Maltego Import - Step by Step

Since automated import isn't working, here's the fastest way to get your data into Maltego:

## Method 1: Python Console (Fastest if it works)

1. In Maltego: **View → Python Console**
2. Open file: `maltego_console_commands.txt`
3. Copy the entire contents
4. Paste into Python console
5. Press Enter
6. All entities will be created automatically

## Method 2: Manual Quick Import (10 minutes)

### Phase 1: Create Core Entities (5 min)

Click "Add Entity" and create these 10 entities:

1. **Person**: Makayla Allisa Fennell
2. **Person**: Michael Albert Fennell  
3. **Person**: Miriam A Scott
4. **Person**: Jeff Scott
5. **IPv4Address**: 73.15.155.38
6. **IPv4Address**: 98.51.0.114
7. **PhoneNumber**: 415-799-1189
8. **Location**: 2304 Warfield Wy C, San Jose CA 95122
9. **Document**: Case 21CR000362
10. **Organization**: American Canyon Police Department

### Phase 2: Add Key Relationships (2 min)

1. Select **Makayla Allisa Fennell** → Right-click → Add Relationship → Select **Michael Albert Fennell** → Label: "Name Change"
2. Select **Makayla Allisa Fennell** → Add Relationship → **2304 Warfield Wy C** → Label: "Address"
3. Select **Makayla Allisa Fennell** → Add Relationship → **Case 21CR000362** → Label: "Defendant"
4. Select **Jeff Scott** → Add Relationship → **Case 21CR000362** → Label: "Officer"
5. Select **Jeff Scott** → Add Relationship → **American Canyon Police Department** → Label: "Employee"
6. Select **Miriam A Scott** → Add Relationship → **415-799-1189** → Label: "Associated Phone"
7. Select **73.15.155.38** → Add Relationship → **San Francisco CA** (create if needed) → Label: "Location"
8. Select **Jeff Scott** → Add Relationship → **Miriam A Scott** → Label: "Possible Family" (INVESTIGATION TARGET)

### Phase 3: Expand as Needed (3 min)

Add remaining entities from the full list when needed:
- More IPs: 12.202.180.221, 174.202.102.205, etc.
- More people: Scott family members
- More locations: San Francisco, American Canyon
- More organizations: Comcast, Verizon, etc.

## Method 3: Use Transforms to Expand

1. Start with **Makayla Allisa Fennell** as seed entity
2. Right-click → Run Transform → Select transform
3. Transforms will add related entities automatically
4. Repeat for other seed entities

## Tips

- **Color code entities**: Right-click entity → Change Color (People=Blue, IPs=Red, Locations=Green)
- **Use search**: Press Ctrl+F to find entities quickly
- **Group related entities**: Select multiple → Right-click → Group
- **Add notes**: Double-click entity → Add notes in properties panel

## File Reference

All data is in: `maltego_data_export.csv`
- Open in Excel/TextEdit to reference while creating entities
- Each row is one entity with properties

The core 10 entities above will give you the main investigation structure. Expand from there as needed!


