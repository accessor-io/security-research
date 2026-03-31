#!/bin/bash
# Quick WiFi Device Scanner using nmap

echo "📶 WiFi Connected Devices"
echo "=========================="

# Get WiFi network
WIFI=$(networksetup -getairportnetwork en0 2>/dev/null | cut -d: -f2 | xargs)
[ -z "$WIFI" ] && WIFI=$(networksetup -getairportnetwork en1 2>/dev/null | cut -d: -f2 | xargs)
echo "Network: $WIFI"
echo ""

# Get local IP and network
LOCAL_IP=$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null)
NETWORK=$(echo $LOCAL_IP | cut -d. -f1-3).0/24

echo "Scanning network: $NETWORK"
echo ""

# Quick nmap scan
nmap -sn $NETWORK 2>/dev/null | grep -E "Nmap scan report|MAC Address" | paste - - | \
awk '{print $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, $18, $19, $20}' | \
while read line; do
    if [[ $line =~ ^[0-9] ]]; then
        IP=$(echo $line | awk '{print $1}')
        MAC=$(echo $line | grep -oE '([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}')
        VENDOR=$(echo $line | sed "s/$IP//" | sed "s/$MAC//" | xargs)
        echo "IP: $IP"
        [ ! -z "$MAC" ] && echo "  MAC: $MAC"
        [ ! -z "$VENDOR" ] && echo "  Vendor: $VENDOR"
        echo ""
    fi
done

