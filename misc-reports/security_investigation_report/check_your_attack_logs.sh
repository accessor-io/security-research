#!/bin/bash
# Script to help you check YOUR attack logs for Verizon IPs
# You are the VICTIM investigating attacks against you

echo "=========================================="
echo "CHECKING YOUR ATTACK LOGS FOR VERIZON IPs"
echo "=========================================="
echo ""
echo "Phone: 925-393-6490"
echo "Carrier: Verizon Wireless"
echo "Location: Walnut Creek, CA"
echo ""
echo "This script helps you search YOUR logs for attacks"
echo "from Verizon IPs that might match this phone number."
echo ""

# Check if user has log files
echo "Do you have attack log files? (y/n)"
read -r has_logs

if [ "$has_logs" != "y" ]; then
    echo ""
    echo "No logs to check. Focus on:"
    echo "1. Subpoena method (legal, reliable)"
    echo "2. File police report with phone number"
    echo "3. Document all evidence"
    exit 0
fi

echo ""
echo "Enter path to your attack log file(s):"
read -r log_path

if [ ! -f "$log_path" ]; then
    echo "File not found: $log_path"
    exit 1
fi

echo ""
echo "Searching for Verizon IPs..."
echo ""

# Search for Verizon ASNs (common ones)
echo "=== Searching for Verizon ASNs ==="
grep -i "AS701\|AS702\|AS703\|AS704\|AS705" "$log_path" | head -20

echo ""
echo "=== Searching for Verizon IPv6 prefixes ==="
grep -E "2600:|2607:" "$log_path" | head -20

echo ""
echo "=== Searching for Walnut Creek location ==="
grep -i "walnut.creek\|contra.costa\|925" "$log_path" | head -20

echo ""
echo "=== All IP addresses in logs ==="
grep -oE "([0-9]{1,3}\.){3}[0-9]{1,3}" "$log_path" | sort -u | head -20

echo ""
echo "=== IPv6 addresses in logs ==="
grep -oE "([0-9a-fA-F]{0,4}:){7}[0-9a-fA-F]{0,4}" "$log_path" | sort -u | head -20

echo ""
echo "Analysis complete!"
echo ""
echo "Next steps:"
echo "1. Check if any Verizon IPs match attack timestamps"
echo "2. Check geolocation of found IPs"
echo "3. Compare with phone number location (Walnut Creek)"
echo "4. Document findings"
