#!/usr/bin/env python3
"""
Maltego Graph Builder Script
Run this in Maltego's Python console or as a transform
"""

# This script can be run in Maltego's Python console
# Or saved as a transform and executed

try:
    from MaltegoTransform import *
    MALTEGO_AVAILABLE = True
except ImportError:
    MALTEGO_AVAILABLE = False
    print("MaltegoTransform not available - this is a reference script")

def build_investigation_graph():
    """Build the complete investigation graph"""
    
    if not MALTEGO_AVAILABLE:
        print("=" * 70)
        print("MALTEGO GRAPH BUILDING INSTRUCTIONS")
        print("=" * 70)
        print("\nTo build this graph in Maltego:")
        print("1. Open Maltego Python console (View → Python Console)")
        print("2. Copy and paste the entity creation code below")
        print("3. Or use the manual import instructions")
        return
    
    mt = MaltegoTransform()
    
    # Create all entities
    entities = {}
    
    # People
    entities['makayla'] = mt.addEntity("maltego.Person", "Makayla Allisa Fennell")
    entities['michael'] = mt.addEntity("maltego.Person", "Michael Albert Fennell")
    entities['miriam'] = mt.addEntity("maltego.Person", "Miriam A Scott")
    entities['jeff'] = mt.addEntity("maltego.Person", "Jeff Scott")
    
    # IPs
    entities['ip1'] = mt.addEntity("maltego.IPv4Address", "73.15.155.38")
    entities['ip2'] = mt.addEntity("maltego.IPv4Address", "98.51.0.114")
    entities['ip3'] = mt.addEntity("maltego.IPv4Address", "174.202.102.205")
    
    # Phones
    entities['phone1'] = mt.addEntity("maltego.PhoneNumber", "415-799-1189")
    entities['phone2'] = mt.addEntity("maltego.PhoneNumber", "831-295-8951")
    
    # Locations
    entities['loc1'] = mt.addEntity("maltego.Location", "2304 Warfield Wy C, San Jose CA 95122")
    entities['loc2'] = mt.addEntity("maltego.Location", "San Francisco CA")
    entities['loc3'] = mt.addEntity("maltego.Location", "American Canyon CA")
    
    # Organizations
    entities['org1'] = mt.addEntity("maltego.Organization", "American Canyon Police Department")
    entities['org2'] = mt.addEntity("maltego.Organization", "Comcast")
    entities['org3'] = mt.addEntity("maltego.Organization", "Verizon")
    
    # Cases
    entities['case1'] = mt.addEntity("maltego.Document", "Case 21CR000362")
    entities['case2'] = mt.addEntity("maltego.Document", "Case CIVDS1827287")
    
    # Email
    entities['email1'] = mt.addEntity("maltego.EmailAddress", "timbeasley620@gmail.com")
    
    return mt

if __name__ == "__main__":
    if MALTEGO_AVAILABLE:
        transform = build_investigation_graph()
        transform.returnOutput()
    else:
        build_investigation_graph()
        print("\n" + "=" * 70)
        print("QUICK MANUAL IMPORT METHOD")
        print("=" * 70)
        print("\n1. In Maltego, click 'Add Entity' button")
        print("2. Select entity type and enter value")
        print("3. Repeat for all entities listed above")
        print("4. Connect entities by selecting source, right-click → Add Relationship")
        print("\nOr try CSV import:")
        print("File → Import → CSV Import → Select maltego_data_export.csv")


