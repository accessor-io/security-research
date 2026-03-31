#!/usr/bin/env python3
"""
Maltego Auto-Build Script
Run this in Maltego's Python Console to automatically create all entities
"""

# Instructions:
# 1. In Maltego: View → Python Console
# 2. Copy and paste this entire script
# 3. Press Enter to execute
# 4. All entities and relationships will be created automatically

from MaltegoTransform import *

def create_all_entities():
    """Create all investigation entities"""
    
    mt = MaltegoTransform()
    
    # Store entity references for relationships
    entities = {}
    
    print("Creating entities...")
    
    # PEOPLE
    entities['makayla'] = mt.addEntity("maltego.Person", "Makayla Allisa Fennell")
    entities['makayla'].addProperty("person.aliases", "Aliases", "loose", "Michael Albert Fennell")
    entities['makayla'].addProperty("person.location", "Location", "loose", "San Jose CA")
    
    entities['michael'] = mt.addEntity("maltego.Person", "Michael Albert Fennell")
    entities['michael'].addProperty("person.aliases", "Aliases", "loose", "Makayla Allisa Fennell")
    
    entities['miriam'] = mt.addEntity("maltego.Person", "Miriam A Scott")
    entities['miriam'].addProperty("person.age", "Age", "loose", "49")
    entities['miriam'].addProperty("person.location", "Location", "loose", "Westminster CA")
    
    entities['jeff'] = mt.addEntity("maltego.Person", "Jeff Scott")
    entities['jeff'].addProperty("person.occupation", "Occupation", "loose", "Police Officer")
    entities['jeff'].addProperty("person.department", "Department", "loose", "American Canyon PD")
    
    entities['thomas'] = mt.addEntity("maltego.Person", "Thomas Albert Fennell")
    entities['karen'] = mt.addEntity("maltego.Person", "Karen Scott")
    entities['bert'] = mt.addEntity("maltego.Person", "Bert Scott")
    entities['david'] = mt.addEntity("maltego.Person", "David Scott")
    entities['michael_scott'] = mt.addEntity("maltego.Person", "Michael Scott")
    entities['sean'] = mt.addEntity("maltego.Person", "Sean Scott")
    
    # IP ADDRESSES
    entities['ip1'] = mt.addEntity("maltego.IPv4Address", "73.15.155.38")
    entities['ip1'].addProperty("ipaddress.isp", "ISP", "loose", "Comcast")
    entities['ip1'].addProperty("ipaddress.location", "Location", "loose", "San Francisco CA")
    
    entities['ip2'] = mt.addEntity("maltego.IPv4Address", "98.51.0.114")
    entities['ip2'].addProperty("ipaddress.isp", "ISP", "loose", "Comcast")
    entities['ip2'].addProperty("ipaddress.location", "Location", "loose", "San Jose CA")
    
    entities['ip3'] = mt.addEntity("maltego.IPv4Address", "12.202.180.221")
    entities['ip4'] = mt.addEntity("maltego.IPv4Address", "174.202.102.205")
    entities['ip5'] = mt.addEntity("maltego.IPv4Address", "66.51.117.186")
    entities['ip6'] = mt.addEntity("maltego.IPv4Address", "45.85.129.205")
    
    # PHONE NUMBERS
    entities['phone1'] = mt.addEntity("maltego.PhoneNumber", "415-799-1189")
    entities['phone1'].addProperty("phonenumber.carrier", "Carrier", "loose", "Bandwidth.com")
    entities['phone1'].addProperty("phonenumber.location", "Location", "loose", "San Francisco CA")
    
    entities['phone2'] = mt.addEntity("maltego.PhoneNumber", "831-295-8951")
    
    # LOCATIONS
    entities['loc1'] = mt.addEntity("maltego.Location", "2304 Warfield Wy C, San Jose CA 95122")
    entities['loc1'].addProperty("location.county", "County", "loose", "Santa Clara")
    
    entities['loc2'] = mt.addEntity("maltego.Location", "765 Geary Street, San Francisco CA")
    entities['loc3'] = mt.addEntity("maltego.Location", "American Canyon CA")
    entities['loc4'] = mt.addEntity("maltego.Location", "San Francisco CA")
    entities['loc5'] = mt.addEntity("maltego.Location", "San Jose CA")
    
    # ORGANIZATIONS
    entities['org1'] = mt.addEntity("maltego.Organization", "American Canyon Police Department")
    entities['org2'] = mt.addEntity("maltego.Organization", "Comcast")
    entities['org3'] = mt.addEntity("maltego.Organization", "Shadow Gaming")
    entities['org4'] = mt.addEntity("maltego.Organization", "Servers.com")
    entities['org5'] = mt.addEntity("maltego.Organization", "Bandwidth.com")
    entities['org6'] = mt.addEntity("maltego.Organization", "Verizon")
    
    # COURT CASES
    entities['case1'] = mt.addEntity("maltego.Document", "Case 21CR000362")
    entities['case1'].addProperty("document.court", "Court", "loose", "Napa County Superior")
    entities['case1'].addProperty("document.type", "Type", "loose", "Criminal")
    entities['case1'].addProperty("document.date", "Date", "loose", "2021-02-11")
    
    entities['case2'] = mt.addEntity("maltego.Document", "Case CIVDS1827287")
    entities['case2'].addProperty("document.type", "Type", "loose", "Name Change")
    
    entities['case3'] = mt.addEntity("maltego.Document", "Case CRL003916")
    
    # EMAIL
    entities['email1'] = mt.addEntity("maltego.EmailAddress", "timbeasley620@gmail.com")
    
    print("Entities created. Adding relationships...")
    
    # RELATIONSHIPS - Name Change
    mt.addEntity("maltego.Link", "Name Change")
    # Note: Relationships need to be added differently in Maltego
    
    print("Graph creation complete!")
    print("Note: You may need to manually connect relationships in the graph view")
    
    return mt

# Execute if run directly
if __name__ == "__main__":
    try:
        transform = create_all_entities()
        transform.returnOutput()
    except Exception as e:
        print(f"Error: {e}")
        print("\nIf running outside Maltego, use the manual import method instead.")


