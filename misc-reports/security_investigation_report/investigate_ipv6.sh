#!/bin/bash
# IPv6 Investigation Script
# Target: 2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9

IPV6="2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9"
OUTPUT_DIR="ipv6_investigation_results"
mkdir -p "$OUTPUT_DIR"

echo "IPv6 INVESTIGATION SCRIPT"
echo "========================="
echo "Target: $IPV6"
echo "Output: $OUTPUT_DIR/"
echo ""

# 1. Reverse DNS
echo "[1/8] Reverse DNS lookup..."
dig -x "$IPV6" > "$OUTPUT_DIR/reverse_dns.txt" 2>&1
echo "  → Saved to reverse_dns.txt"

# 2. WHOIS
echo "[2/8] WHOIS lookup..."
whois "$IPV6" > "$OUTPUT_DIR/whois.txt" 2>&1
echo "  → Saved to whois.txt"

# 3. ip-api.com
echo "[3/8] ip-api.com geolocation..."
curl -s "http://ip-api.com/json/$IPV6" | python3 -m json.tool > "$OUTPUT_DIR/ipapi.json" 2>&1
echo "  → Saved to ipapi.json"

# 4. ipinfo.io
echo "[4/8] ipinfo.io geolocation..."
curl -s "https://ipinfo.io/$IPV6/json" | python3 -m json.tool > "$OUTPUT_DIR/ipinfo.json" 2>&1
echo "  → Saved to ipinfo.json"

# 5. Ping test
echo "[5/8] Ping6 connectivity test..."
ping6 -c 4 "$IPV6" > "$OUTPUT_DIR/ping6.txt" 2>&1
echo "  → Saved to ping6.txt"

# 6. Traceroute (if available)
if command -v traceroute6 &> /dev/null; then
    echo "[6/8] Traceroute6 path analysis..."
    traceroute6 "$IPV6" > "$OUTPUT_DIR/traceroute6.txt" 2>&1
    echo "  → Saved to traceroute6.txt"
else
    echo "[6/8] Traceroute6 not available (skip)"
fi

# 7. Network analysis
echo "[7/8] Network prefix analysis..."
python3 << 'PYEOF' > "$OUTPUT_DIR/network_analysis.txt"
import ipaddress

ipv6_str = "2603:3024:1f00:bb00:a5a8:734d:7a23:cbf9"
your_ipv6 = "2603:3024:1f00:bb00:5d37:6197:2c8a:793f"

ipv6 = ipaddress.IPv6Address(ipv6_str)
your_ip = ipaddress.IPv6Address(your_ipv6)

origin_net = ipaddress.IPv6Network(f"{ipv6}/64", strict=False)
your_net = ipaddress.IPv6Network(f"{your_ip}/64", strict=False)

print("NETWORK PREFIX ANALYSIS")
print("=" * 60)
print(f"Origin IPv6: {ipv6_str}")
print(f"Your IPv6:     {your_ipv6}")
print(f"\nOrigin /64:  {origin_net}")
print(f"Your /64:      {your_net}")
print(f"\nSame /64:      {origin_net == your_net}")
print(f"\nNetwork block size: 18,446,744,073,709,551,616 addresses")
print("Typical coverage: Small neighborhood or building (1-5 miles)")
PYEOF
echo "  → Saved to network_analysis.txt"

# 8. Summary
echo "[8/8] Generating summary..."
cat > "$OUTPUT_DIR/SUMMARY.txt" << EOF
IPv6 INVESTIGATION SUMMARY
==========================
Target: $IPV6
Date: $(date)

FILES GENERATED:
- reverse_dns.txt: Reverse DNS lookup results
- whois.txt: WHOIS registration information
- ipapi.json: ip-api.com geolocation data
- ipinfo.json: ipinfo.io geolocation data
- ping6.txt: Connectivity test results
- traceroute6.txt: Network path analysis (if available)
- network_analysis.txt: Network prefix analysis
- SUMMARY.txt: This file

ONLINE SERVICES TO CHECK:
1. AbuseIPDB: https://www.abuseipdb.com/check/$IPV6
2. VirusTotal: https://www.virustotal.com/gui/ip-address/$IPV6
3. Shodan: https://www.shodan.io/host/$IPV6 (requires account)
4. Censys: https://search.censys.io/hosts/$IPV6 (requires account)
5. RIPE Database: https://apps.db.ripe.net/db-web-ui/query?searchtext=2603:3024:1f00:bb00::/64

NEXT STEPS:
- Review all generated files
- Check online services manually
- Add findings to Maltego graph
- Document in investigation report
EOF
echo "  → Saved to SUMMARY.txt"

echo ""
echo "Investigation complete!"
echo "Results saved to: $OUTPUT_DIR/"
echo ""
echo "MANUAL CHECKS NEEDED:"
echo "  - AbuseIPDB: https://www.abuseipdb.com/check/$IPV6"
echo "  - VirusTotal: https://www.virustotal.com/gui/ip-address/$IPV6"
echo "  - Shodan: https://www.shodan.io/host/$IPV6"
echo "  - Censys: https://search.censys.io/hosts/$IPV6"


