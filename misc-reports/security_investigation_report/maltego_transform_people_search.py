#!/usr/bin/env python3
"""
Maltego Transform: People Search
Searches for people using various OSINT sources
"""

from MaltegoTransform import *
import requests
import json

def create_transform():
    """Create Maltego transform for people search"""
    mt = MaltegoTransform()
    
    # Get input entity
    person_name = mt.Value
    
    # Search JudyRecords
    try:
        judy_url = f"https://www.judyrecords.com/api/search"
        params = {"q": person_name, "state": "CA"}
        response = requests.get(judy_url, params=params, timeout=10)
        
        if response.status_code == 200:
            data = response.json()
            for case in data.get('cases', [])[:10]:  # Limit to 10 results
                case_entity = mt.addEntity("maltego.CourtCase", case.get('case_number', ''))
                case_entity.addProperty("case.type", "Case Type", "loose", case.get('case_type', ''))
                case_entity.addProperty("case.date", "File Date", "loose", case.get('file_date', ''))
                case_entity.addProperty("case.court", "Court", "loose", case.get('court', ''))
    except Exception as e:
        mt.addUIMessage(f"JudyRecords error: {str(e)}", "PartialError")
    
    # Search That'sThem
    try:
        thatsthem_url = f"https://thatsthem.com/name/{person_name.replace(' ', '-')}/California"
        # Note: That'sThem requires browser automation, this is a placeholder
        mt.addUIMessage("That'sThem requires manual search", "Informational")
    except Exception as e:
        mt.addUIMessage(f"That'sThem error: {str(e)}", "PartialError")
    
    return mt

if __name__ == "__main__":
    transform = create_transform()
    transform.returnOutput()

