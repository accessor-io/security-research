# Add Investigation Data to Your Existing Graph

You already have a graph with many entities. Here's how to add the investigation-specific entities:

## Quick Method: Python Console

1. In Maltego: **View → Python Console**
2. Open file: `add_to_existing_graph.py`
3. Copy the `add_investigation_entities()` function code
4. Paste into console and run

## Manual Method: Add These Key Entities

Since you already have IPs and locations, add these **investigation-specific entities**:

### PEOPLE (Most Important)
1. **Person**: Makayla Allisa Fennell
   - Properties: Aliases = "Michael Albert Fennell", Location = "San Jose CA"
   
2. **Person**: Michael Albert Fennell
   - Properties: Aliases = "Makayla Allisa Fennell"
   
3. **Person**: Miriam A Scott
   - Properties: Age = "49", Location = "Westminster CA"
   - **NOTE**: This is an INVESTIGATION TARGET
   
4. **Person**: Jeff Scott
   - Properties: Occupation = "Police Officer", Department = "American Canyon PD"

### COURT CASES
5. **Document**: Case 21CR000362
   - Properties: Court = "Napa County Superior", Type = "Criminal", Date = "2021-02-11"
   
6. **Document**: Case CIVDS1827287
   - Properties: Type = "Name Change", From = "Michael Albert Fennell", To = "Makayla Allisa Fennell"

### KEY LOCATIONS (if not already present)
7. **Location**: 2304 Warfield Wy C, San Jose CA 95122
   - This is Fennell's confirmed address from court records

8. **Location**: American Canyon CA
   - This is where the case occurred

### ORGANIZATIONS
9. **Organization**: American Canyon Police Department
   - Jeff Scott's department

## Key Relationships to Connect

After adding entities, connect them:

1. **Makayla Allisa Fennell** → Name Change → **Michael Albert Fennell**
2. **Makayla Allisa Fennell** → Address → **2304 Warfield Wy C, San Jose CA**
3. **Makayla Allisa Fennell** → Defendant → **Case 21CR000362**
4. **Michael Albert Fennell** → Petitioner → **Case CIVDS1827287**
5. **Jeff Scott** → Officer → **Case 21CR000362**
6. **Jeff Scott** → Employee → **American Canyon Police Department**
7. **Miriam A Scott** → Associated Phone → **415-799-1189** (if phone exists in graph)
8. **Jeff Scott** → Possible Family → **Miriam A Scott** ⚠️ **INVESTIGATION TARGET**

## Check Your Existing Graph

Your graph already has:
- 204 IPv4Address entities
- 14 Location entities  
- 6 PhoneNumber entities
- 9 EmailAddress entities

**Check if these already exist:**
- IP: 73.15.155.38
- IP: 98.51.0.114
- Phone: 415-799-1189
- Location: San Francisco CA
- Location: San Jose CA

If they exist, just connect them to the new investigation entities!

## Priority Entities

If you only add a few, add these **5 most important**:

1. Makayla Allisa Fennell (Person)
2. Miriam A Scott (Person) 
3. Jeff Scott (Person)
4. Case 21CR000362 (Document)
5. 2304 Warfield Wy C, San Jose CA (Location)

Then connect:
- Makayla → Case 21CR000362 (Defendant)
- Jeff Scott → Case 21CR000362 (Officer)
- Makayla → 2304 Warfield Wy (Address)
- Jeff Scott → Miriam A Scott (Possible Family)

This gives you the core investigation structure!


