#!/usr/bin/env python3
"""
Add Investigation Entities to Existing Maltego Graph
This script adds the investigation-specific entities to your existing graph
"""

# Since you already have a graph, we need to add the investigation entities
# Run this in Maltego Python Console or use as transform

from MaltegoTransform import *

def add_investigation_entities():
    """Add investigation-specific entities to existing graph"""
    
    mt = MaltegoTransform()
    
    print("Adding investigation entities to your existing graph...")
    
    # PEOPLE - These are the key investigation entities
    makayla = mt.addEntity("maltego.Person", "Makayla Allisa Fennell")
    makayla.addProperty("person.aliases", "Aliases", "loose", "Michael Albert Fennell")
    makayla.addProperty("person.location", "Location", "loose", "San Jose CA")
    makayla.addProperty("person.notes", "Notes", "loose", "Primary suspect - name changed 2018")
    
    michael = mt.addEntity("maltego.Person", "Michael Albert Fennell")
    michael.addProperty("person.aliases", "Aliases", "loose", "Makayla Allisa Fennell")
    michael.addProperty("person.notes", "Notes", "loose", "Original name - changed to Makayla in 2018")
    
    miriam = mt.addEntity("maltego.Person", "Miriam A Scott")
    miriam.addProperty("person.age", "Age", "loose", "49")
    miriam.addProperty("person.location", "Location", "loose", "Westminster CA")
    miriam.addProperty("person.notes", "Notes", "loose", "Found via phone 415-799-1189 - INVESTIGATION TARGET")
    
    jeff = mt.addEntity("maltego.Person", "Jeff Scott")
    jeff.addProperty("person.occupation", "Occupation", "loose", "Police Officer")
    jeff.addProperty("person.department", "Department", "loose", "American Canyon Police Department")
    jeff.addProperty("person.notes", "Notes", "loose", "Officer in Fennell case 2021")
    
    # SCOTT FAMILY
    karen = mt.addEntity("maltego.Person", "Karen Scott")
    bert = mt.addEntity("maltego.Person", "Bert Scott")
    david = mt.addEntity("maltego.Person", "David Scott")
    michael_scott = mt.addEntity("maltego.Person", "Michael Scott")
    sean = mt.addEntity("maltego.Person", "Sean Scott")
    thomas = mt.addEntity("maltego.Person", "Thomas Albert Fennell")
    
    # KEY IP ADDRESSES (check if already exist first)
    ip1 = mt.addEntity("maltego.IPv4Address", "73.15.155.38")
    ip1.addProperty("ipaddress.isp", "ISP", "loose", "Comcast")
    ip1.addProperty("ipaddress.location", "Location", "loose", "San Francisco CA")
    ip1.addProperty("ipaddress.notes", "Notes", "loose", "Attack IP - Bay Area")
    
    ip2 = mt.addEntity("maltego.IPv4Address", "98.51.0.114")
    ip2.addProperty("ipaddress.isp", "ISP", "loose", "Comcast")
    ip2.addProperty("ipaddress.location", "Location", "loose", "San Jose CA")
    ip2.addProperty("ipaddress.notes", "Notes", "loose", "Attack IP - Bay Area Mobile")
    
    ip3 = mt.addEntity("maltego.IPv4Address", "174.202.102.205")
    ip3.addProperty("ipaddress.isp", "ISP", "loose", "Verizon")
    ip3.addProperty("ipaddress.location", "Location", "loose", "Indianapolis IN")
    ip3.addProperty("ipaddress.notes", "Notes", "loose", "Attack IP - Instacart fraud")
    
    # PHONE NUMBERS
    phone1 = mt.addEntity("maltego.PhoneNumber", "415-799-1189")
    phone1.addProperty("phonenumber.carrier", "Carrier", "loose", "Bandwidth.com")
    phone1.addProperty("phonenumber.location", "Location", "loose", "San Francisco CA")
    phone1.addProperty("phonenumber.notes", "Notes", "loose", "Associated with Miriam Scott")
    
    phone2 = mt.addEntity("maltego.PhoneNumber", "831-295-8951")
    phone2.addProperty("phonenumber.carrier", "Carrier", "loose", "Bandwidth.com")
    
    # KEY LOCATIONS
    loc1 = mt.addEntity("maltego.Location", "2304 Warfield Wy C, San Jose CA 95122")
    loc1.addProperty("location.county", "County", "loose", "Santa Clara")
    loc1.addProperty("location.notes", "Notes", "loose", "Fennell address from court case 2021")
    
    loc2 = mt.addEntity("maltego.Location", "765 Geary Street, San Francisco CA")
    loc2.addProperty("location.notes", "Notes", "loose", "Suspected address")
    
    loc3 = mt.addEntity("maltego.Location", "American Canyon CA")
    loc3.addProperty("location.notes", "Notes", "loose", "Fennell case location - Jeff Scott's department")
    
    # ORGANIZATIONS
    org1 = mt.addEntity("maltego.Organization", "American Canyon Police Department")
    org1.addProperty("organization.location", "Location", "loose", "American Canyon CA")
    org1.addProperty("organization.notes", "Notes", "loose", "Jeff Scott's department - Fennell case 2021")
    
    org2 = mt.addEntity("maltego.Organization", "Comcast")
    org2.addProperty("organization.type", "Type", "loose", "ISP")
    org2.addProperty("organization.notes", "Notes", "loose", "Primary ISP for attack IPs")
    
    # COURT CASES
    case1 = mt.addEntity("maltego.Document", "Case 21CR000362")
    case1.addProperty("document.court", "Court", "loose", "Napa County Superior")
    case1.addProperty("document.type", "Type", "loose", "Criminal")
    case1.addProperty("document.date", "Date", "loose", "2021-02-11")
    case1.addProperty("document.defendant", "Defendant", "loose", "Makayla Allisa Fennell")
    case1.addProperty("document.officer", "Officer", "loose", "Jeff Scott")
    
    case2 = mt.addEntity("maltego.Document", "Case CIVDS1827287")
    case2.addProperty("document.court", "Court", "loose", "San Bernardino Superior")
    case2.addProperty("document.type", "Type", "loose", "Name Change")
    case2.addProperty("document.date", "Date", "loose", "2018-10-18")
    case2.addProperty("document.from", "From", "loose", "Michael Albert Fennell")
    case2.addProperty("document.to", "To", "loose", "Makayla Allisa Fennell")
    
    # EMAIL
    email1 = mt.addEntity("maltego.EmailAddress", "timbeasley620@gmail.com")
    email1.addProperty("email.usage", "Usage", "loose", "Instacart fraud")
    email1.addProperty("email.identity", "Identity", "loose", "Fake (Timothy Beasley)")
    
    print("Investigation entities added!")
    print("\nKEY RELATIONSHIPS TO ADD MANUALLY:")
    print("- Makayla Allisa Fennell → Name Change → Michael Albert Fennell")
    print("- Makayla Allisa Fennell → Address → 2304 Warfield Wy C, San Jose CA")
    print("- Makayla Allisa Fennell → Defendant → Case 21CR000362")
    print("- Jeff Scott → Officer → Case 21CR000362")
    print("- Jeff Scott → Employee → American Canyon Police Department")
    print("- Miriam A Scott → Phone → 415-799-1189")
    print("- 73.15.155.38 → Location → San Francisco CA")
    print("- 98.51.0.114 → Location → San Jose CA")
    print("- Jeff Scott → Possible Family → Miriam A Scott (INVESTIGATION TARGET)")
    
    return mt

if __name__ == "__main__":
    try:
        transform = add_investigation_entities()
        transform.returnOutput()
    except Exception as e:
        print(f"Error: {e}")
        print("\nIf running outside Maltego, add entities manually using the entity list.")


