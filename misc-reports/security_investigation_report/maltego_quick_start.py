#!/usr/bin/env python3
"""
Maltego Quick Start Script
Creates a basic Maltego graph from investigation data
Run this script to generate a graph file that can be imported into Maltego
"""

import json
from datetime import datetime

def create_maltego_graph():
    """Create a Maltego graph structure from investigation data"""
    
    graph = {
        "graph": {
            "nodes": [],
            "edges": []
        },
        "metadata": {
            "title": "Security Investigation - Makayla Fennell Case",
            "created": datetime.now().isoformat(),
            "description": "Investigation into unauthorized access attempts"
        }
    }
    
    # Primary entities
    entities = [
        {
            "id": "person1",
            "type": "Person",
            "value": "Makayla Allisa Fennell",
            "properties": {
                "aliases": "Michael Albert Fennell",
                "dob": "Unknown",
                "location": "San Jose CA"
            }
        },
        {
            "id": "person2",
            "type": "Person",
            "value": "Michael Albert Fennell",
            "properties": {
                "aliases": "Makayla Allisa Fennell",
                "name_change_date": "2018-11-29"
            }
        },
        {
            "id": "person3",
            "type": "Person",
            "value": "Miriam A Scott",
            "properties": {
                "age": "49",
                "location": "Westminster CA"
            }
        },
        {
            "id": "person4",
            "type": "Person",
            "value": "Jeff Scott",
            "properties": {
                "occupation": "Police Officer",
                "department": "American Canyon PD"
            }
        },
        {
            "id": "ip1",
            "type": "IPv4Address",
            "value": "73.15.155.38",
            "properties": {
                "isp": "Comcast",
                "location": "San Francisco CA",
                "type": "Residential"
            }
        },
        {
            "id": "ip2",
            "type": "IPv4Address",
            "value": "98.51.0.114",
            "properties": {
                "isp": "Comcast",
                "location": "San Jose CA",
                "type": "Mobile"
            }
        },
        {
            "id": "ip3",
            "type": "IPv4Address",
            "value": "174.202.102.205",
            "properties": {
                "isp": "Verizon",
                "location": "Indianapolis IN",
                "type": "Mobile"
            }
        },
        {
            "id": "phone1",
            "type": "PhoneNumber",
            "value": "415-799-1189",
            "properties": {
                "carrier": "Bandwidth.com",
                "location": "San Francisco CA",
                "associated": "Miriam Scott"
            }
        },
        {
            "id": "phone2",
            "type": "PhoneNumber",
            "value": "831-295-8951",
            "properties": {
                "carrier": "Bandwidth.com",
                "location": "Salinas CA"
            }
        },
        {
            "id": "loc1",
            "type": "Location",
            "value": "2304 Warfield Wy C, San Jose CA 95122",
            "properties": {
                "county": "Santa Clara",
                "source": "Court case 21CR000362"
            }
        },
        {
            "id": "loc2",
            "type": "Location",
            "value": "765 Geary Street, San Francisco CA",
            "properties": {
                "county": "San Francisco",
                "type": "Suspected"
            }
        },
        {
            "id": "loc3",
            "type": "Location",
            "value": "American Canyon CA",
            "properties": {
                "county": "Napa",
                "significance": "Case location"
            }
        },
        {
            "id": "case1",
            "type": "Document",
            "value": "Case 21CR000362",
            "properties": {
                "court": "Napa County Superior",
                "type": "Criminal",
                "date": "2021-02-11"
            }
        },
        {
            "id": "case2",
            "type": "Document",
            "value": "Case CIVDS1827287",
            "properties": {
                "court": "San Bernardino Superior",
                "type": "Name Change",
                "date": "2018-10-18"
            }
        },
        {
            "id": "org1",
            "type": "Organization",
            "value": "American Canyon Police Department",
            "properties": {
                "location": "American Canyon CA"
            }
        },
        {
            "id": "org2",
            "type": "Organization",
            "value": "Comcast",
            "properties": {
                "type": "ISP",
                "asn": "AS7922"
            }
        }
    ]
    
    # Relationships
    relationships = [
        {"from": "person1", "to": "person2", "type": "Name Change", "date": "2018-11-29"},
        {"from": "person1", "to": "loc1", "type": "Address", "source": "Court case"},
        {"from": "person1", "to": "case1", "type": "Defendant"},
        {"from": "person2", "to": "case2", "type": "Petitioner"},
        {"from": "person4", "to": "case1", "type": "Officer"},
        {"from": "person4", "to": "org1", "type": "Employee"},
        {"from": "person3", "to": "phone1", "type": "Associated"},
        {"from": "phone1", "to": "loc2", "type": "Location"},
        {"from": "ip1", "to": "loc2", "type": "Location"},
        {"from": "ip2", "to": "loc1", "type": "Location"},
        {"from": "ip1", "to": "org2", "type": "ISP"},
        {"from": "ip2", "to": "org2", "type": "ISP"},
        {"from": "person4", "to": "person3", "type": "Possible Family", "evidence": "Same last name"}
    ]
    
    graph["graph"]["nodes"] = entities
    graph["graph"]["edges"] = relationships
    
    return graph

def save_graph_json():
    """Save graph as JSON file"""
    graph = create_maltego_graph()
    
    output_file = "maltego_investigation_graph.json"
    with open(output_file, 'w') as f:
        json.dump(graph, f, indent=2)
    
    print(f"Graph saved to: {output_file}")
    print(f"Total entities: {len(graph['graph']['nodes'])}")
    print(f"Total relationships: {len(graph['graph']['edges'])}")
    
    return output_file

if __name__ == "__main__":
    save_graph_json()
    print("\nTo import into Maltego:")
    print("1. Open Maltego")
    print("2. Create new graph")
    print("3. Manually add entities from maltego_data_export.csv")
    print("4. Or use the transform scripts to enrich entities")

