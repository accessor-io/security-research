#!/usr/bin/env python3
"""
Maltego Transform: IP Address Enrichment
Enriches IP addresses with geolocation, ISP, and ASN data
"""

from MaltegoTransform import *
import requests
import ipaddress

def enrich_ip(ip_address):
    """Enrich IP address with geolocation and ISP data"""
    mt = MaltegoTransform()
    
    try:
        # Validate IP
        ip_obj = ipaddress.ip_address(ip_address)
        
        # Use ip-api.com for free geolocation
        api_url = f"http://ip-api.com/json/{ip_address}"
        response = requests.get(api_url, timeout=10)
        
        if response.status_code == 200:
            data = response.json()
            
            if data.get('status') == 'success':
                # Add location entity
                location = f"{data.get('city', '')}, {data.get('regionName', '')} {data.get('zip', '')}"
                location_entity = mt.addEntity("maltego.Location", location)
                location_entity.addProperty("location.country", "Country", "loose", data.get('country', ''))
                location_entity.addProperty("location.city", "City", "loose", data.get('city', ''))
                location_entity.addProperty("location.region", "Region", "loose", data.get('regionName', ''))
                location_entity.addProperty("location.zip", "Zip Code", "loose", data.get('zip', ''))
                location_entity.addProperty("location.latitude", "Latitude", "loose", str(data.get('lat', '')))
                location_entity.addProperty("location.longitude", "Longitude", "loose", str(data.get('lon', '')))
                
                # Add ISP entity
                isp = data.get('isp', '')
                if isp:
                    isp_entity = mt.addEntity("maltego.Organization", isp)
                    isp_entity.addProperty("organization.type", "Type", "loose", "ISP")
                
                # Add ASN entity
                asn = data.get('as', '')
                if asn:
                    asn_entity = mt.addEntity("maltego.ASNumber", asn)
                    asn_entity.addProperty("asn.number", "ASN", "loose", asn.split()[0] if asn else '')
                
                # Add connection type
                connection_type = data.get('mobile', False) and "Mobile" or "Residential"
                mt.addUIMessage(f"Connection Type: {connection_type}", "Informational")
        
        # Check if IP is in known attack list
        known_attack_ips = [
            "73.15.155.38", "98.51.0.114", "12.202.180.221", 
            "174.202.102.205", "112.32.250.170", "66.51.117.186",
            "45.85.129.205", "194.5.3.63"
        ]
        
        if ip_address in known_attack_ips:
            attack_entity = mt.addEntity("maltego.Phrase", "Attack IP")
            attack_entity.addProperty("phrase.text", "Text", "loose", "Known attack IP from investigation")
            
    except ValueError:
        mt.addUIMessage(f"Invalid IP address: {ip_address}", "FatalError")
    except Exception as e:
        mt.addUIMessage(f"Error enriching IP: {str(e)}", "PartialError")
    
    return mt

if __name__ == "__main__":
    import sys
    if len(sys.argv) > 1:
        transform = enrich_ip(sys.argv[1])
        transform.returnOutput()

