#!/bin/bash
# Quick WiFi Device Scanner using reputable pentesting tools

echo "🔐 WiFi Network Security Scan"
echo "============================="
echo ""

# Get WiFi network
WIFI=$(networksetup -getairportnetwork en0 2>/dev/null | cut -d: -f2 | xargs)
[ -z "$WIFI" ] && WIFI=$(networksetup -getairportnetwork en1 2>/dev/null | cut -d: -f2 | xargs)
echo "📶 Network: $WIFI"
echo ""

# Get network range
LOCAL_IP=$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null)
if [ -z "$LOCAL_IP" ]; then
    echo "❌ Could not determine IP address"
    exit 1
fi

NETWORK=$(echo $LOCAL_IP | cut -d. -f1-3).0/24
echo "🌐 Network Range: $NETWORK"
echo ""

# Method 1: Quick ARP scan
echo "Method 1: ARP Scan (Fast)"
echo "-------------------------"
arp-scan --local --quiet 2>/dev/null | grep -E "^[0-9]" | while read line; do
    IP=$(echo $line | awk '{print $1}')
    MAC=$(echo $line | awk '{print $2}')
    VENDOR=$(echo $line | cut -d' ' -f3-)
    echo "  $IP | $MAC | $VENDOR"
done

echo ""
echo "Method 2: Nmap Host Discovery"
echo "------------------------------"
nmap -sn $NETWORK 2>/dev/null | grep -E "Nmap scan report|MAC Address" | \
while IFS= read -r line; do
    if [[ $line =~ "Nmap scan report" ]]; then
        IP=$(echo $line | grep -oE '([0-9]{1,3}\.){3}[0-9]{1,3}')
        echo "  Host: $IP"
    elif [[ $line =~ "MAC Address" ]]; then
        MAC=$(echo $line | grep -oE '([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}')
        VENDOR=$(echo $line | sed 's/.*MAC Address: //' | cut -d' ' -f2-)
        echo "    MAC: $MAC"
        [ ! -z "$VENDOR" ] && echo "    Vendor: $VENDOR"
    fi
done

echo ""
echo "✅ Scan Complete"

