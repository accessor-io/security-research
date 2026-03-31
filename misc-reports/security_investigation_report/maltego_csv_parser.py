#!/usr/bin/env python3
"""
Maltego CSV Parser
Parses the investigation CSV and generates Maltego import commands
"""

import csv
import json
from collections import defaultdict

def parse_csv(filename='maltego_data_export.csv'):
    """Parse the CSV file and organize entities"""
    
    entities = defaultdict(list)
    relationships = []
    
    with open(filename, 'r', encoding='utf-8') as f:
        reader = csv.DictReader(f)
        for row in reader:
            entity_type = row.get('Entity Type', '').strip()
            value = row.get('Value', '').strip()
            properties = row.get('Properties', '').strip()
            notes = row.get('Notes', '').strip()
            
            if entity_type and value:
                entities[entity_type].append({
                    'value': value,
                    'properties': properties,
                    'notes': notes
                })
            
            # Check if this is a relationship
            if 'Relationship' in entity_type or '->' in value:
                relationships.append({
                    'type': entity_type,
                    'value': value,
                    'properties': properties,
                    'notes': notes
                })
    
    return entities, relationships

def generate_import_guide(entities, relationships):
    """Generate a guide for importing into Maltego"""
    
    print("=" * 70)
    print("MALTEGO IMPORT GUIDE")
    print("=" * 70)
    print()
    
    print("ENTITY TYPES TO CREATE:")
    print("-" * 70)
    
    entity_type_mapping = {
        'Person': 'Person',
        'IPAddress': 'IPv4Address',
        'PhoneNumber': 'PhoneNumber',
        'Location': 'Location',
        'CourtCase': 'Document',
        'Organization': 'Organization',
        'EmailAddress': 'EmailAddress',
        'ASNumber': 'ASNumber',
        'Document': 'Document'
    }
    
    for entity_type, items in entities.items():
        if entity_type in ['Relationship']:
            continue
            
        maltego_type = entity_type_mapping.get(entity_type, entity_type)
        print(f"\n{entity_type} ({len(items)} entities) -> Use Maltego type: {maltego_type}")
        print("-" * 70)
        
        for item in items[:10]:  # Show first 10
            print(f"  - {item['value']}")
            if item['properties']:
                print(f"    Properties: {item['properties']}")
        
        if len(items) > 10:
            print(f"  ... and {len(items) - 10} more")
    
    print("\n" + "=" * 70)
    print("RELATIONSHIPS TO CREATE:")
    print("-" * 70)
    
    for rel in relationships[:20]:  # Show first 20
        print(f"\n{rel['value']}")
        if rel['properties']:
            print(f"  Properties: {rel['properties']}")
        if rel['notes']:
            print(f"  Notes: {rel['notes']}")
    
    if len(relationships) > 20:
        print(f"\n... and {len(relationships) - 20} more relationships")
    
    print("\n" + "=" * 70)
    print("IMPORT STEPS:")
    print("-" * 70)
    print("""
1. Open Maltego and create a new graph

2. For each entity type:
   a. Click "Add Entity" button
   b. Select the appropriate entity type
   c. Enter the entity value
   d. Add properties in the entity details panel

3. For relationships:
   a. Select the source entity
   b. Right-click → "Add Relationship"
   c. Select relationship type
   d. Connect to target entity

4. Use the transform scripts to enrich entities:
   - Right-click entity → "Run Transform"
   - Select appropriate transform

5. Color-code entities by type for easier visualization

6. Export graph when complete
""")

def generate_json_export(entities, relationships):
    """Generate JSON export for programmatic import"""
    
    output = {
        'entities': {},
        'relationships': relationships
    }
    
    for entity_type, items in entities.items():
        if entity_type == 'Relationship':
            continue
        output['entities'][entity_type] = items
    
    with open('maltego_entities_parsed.json', 'w') as f:
        json.dump(output, f, indent=2)
    
    print("\nParsed entities saved to: maltego_entities_parsed.json")

if __name__ == "__main__":
    entities, relationships = parse_csv()
    
    print(f"\nParsed {sum(len(v) for v in entities.values())} entities")
    print(f"Found {len(relationships)} relationships\n")
    
    generate_import_guide(entities, relationships)
    generate_json_export(entities, relationships)

