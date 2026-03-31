#!/usr/bin/env python3
"""
Create Maltego Graph - Alternative Method
This creates a simple graph file that should work with Maltego
"""

# Since direct MTGX import is having issues, let's create a Python script
# that can be run as a Maltego transform to build the graph

entities_data = [
    # People
    ("Person", "Makayla Allisa Fennell", 100),
    ("Person", "Michael Albert Fennell", 100),
    ("Person", "Miriam A Scott", 80),
    ("Person", "Jeff Scott", 80),
    ("Person", "Thomas Albert Fennell", 60),
    ("Person", "Karen Scott", 50),
    ("Person", "Bert Scott", 50),
    ("Person", "David Scott", 50),
    ("Person", "Michael Scott", 50),
    ("Person", "Sean Scott", 50),
    # IPs
    ("IPv4Address", "73.15.155.38", 90),
    ("IPv4Address", "98.51.0.114", 90),
    ("IPv4Address", "12.202.180.221", 70),
    ("IPv4Address", "174.202.102.205", 85),
    ("IPv4Address", "66.51.117.186", 60),
    ("IPv4Address", "45.85.129.205", 60),
    # Phones
    ("PhoneNumber", "415-799-1189", 80),
    ("PhoneNumber", "831-295-8951", 70),
    # Locations
    ("Location", "2304 Warfield Wy C, San Jose CA 95122", 95),
    ("Location", "765 Geary Street, San Francisco CA", 80),
    ("Location", "American Canyon CA", 85),
    ("Location", "San Francisco CA", 75),
    ("Location", "San Jose CA", 75),
    # Organizations
    ("Organization", "American Canyon Police Department", 80),
    ("Organization", "Comcast", 75),
    ("Organization", "Shadow Gaming", 60),
    ("Organization", "Servers.com", 60),
    ("Organization", "Bandwidth.com", 60),
    ("Organization", "Verizon", 60),
    # Cases
    ("Document", "Case 21CR000362", 90),
    ("Document", "Case CIVDS1827287", 90),
    ("Document", "Case CRL003916", 70),
    # Email
    ("EmailAddress", "timbeasley620@gmail.com", 70),
]

relationships = [
    ("Makayla Allisa Fennell", "Michael Albert Fennell", "Name Change"),
    ("Makayla Allisa Fennell", "2304 Warfield Wy C, San Jose CA 95122", "Address"),
    ("Makayla Allisa Fennell", "Case 21CR000362", "Defendant"),
    ("Michael Albert Fennell", "Case CIVDS1827287", "Petitioner"),
    ("Michael Albert Fennell", "Case CRL003916", "Defendant"),
    ("Jeff Scott", "Case 21CR000362", "Officer"),
    ("Jeff Scott", "American Canyon Police Department", "Employee"),
    ("Miriam A Scott", "415-799-1189", "Associated Phone"),
    ("415-799-1189", "San Francisco CA", "Location"),
    ("73.15.155.38", "San Francisco CA", "Location"),
    ("98.51.0.114", "San Jose CA", "Location"),
    ("73.15.155.38", "Comcast", "ISP"),
    ("98.51.0.114", "Comcast", "ISP"),
    ("174.202.102.205", "Verizon", "ISP"),
    ("66.51.117.186", "Shadow Gaming", "Service Provider"),
    ("45.85.129.205", "Servers.com", "Service Provider"),
    ("415-799-1189", "Bandwidth.com", "Carrier"),
    ("831-295-8951", "Bandwidth.com", "Carrier"),
    ("Miriam A Scott", "Karen Scott", "Relative"),
    ("Miriam A Scott", "Bert Scott", "Relative"),
    ("Miriam A Scott", "David Scott", "Relative"),
    ("Miriam A Scott", "Michael Scott", "Relative"),
    ("Miriam A Scott", "Sean Scott", "Relative"),
    ("Jeff Scott", "Miriam A Scott", "Possible Family"),
    ("174.202.102.205", "timbeasley620@gmail.com", "Used In Attack"),
]

print("MALTEGO MANUAL IMPORT INSTRUCTIONS")
print("=" * 70)
print("\nSince direct MTGX import is having issues, here's how to manually create the graph:")
print("\n1. In Maltego, start with a seed entity (e.g., 'Makayla Allisa Fennell')")
print("2. Add the following entities manually:")
print("\n--- PEOPLE ---")
for entity_type, value, weight in entities_data[:10]:
    print(f"  {entity_type}: {value}")
print("\n--- IP ADDRESSES ---")
for entity_type, value, weight in entities_data[10:16]:
    print(f"  {entity_type}: {value}")
print("\n--- PHONE NUMBERS ---")
for entity_type, value, weight in entities_data[16:18]:
    print(f"  {entity_type}: {value}")
print("\n--- LOCATIONS ---")
for entity_type, value, weight in entities_data[18:23]:
    print(f"  {entity_type}: {value}")
print("\n--- ORGANIZATIONS ---")
for entity_type, value, weight in entities_data[23:29]:
    print(f"  {entity_type}: {value}")
print("\n--- COURT CASES ---")
for entity_type, value, weight in entities_data[29:32]:
    print(f"  {entity_type}: {value}")
print("\n--- EMAIL ---")
for entity_type, value, weight in entities_data[32:]:
    print(f"  {entity_type}: {value}")

print("\n\n--- RELATIONSHIPS TO CREATE ---")
for start, end, rel_type in relationships:
    print(f"  {start} --[{rel_type}]--> {end}")

print("\n\nAlternatively, try importing the CSV file:")
print("File → Import → CSV Import")
print("Select: maltego_data_export.csv")

