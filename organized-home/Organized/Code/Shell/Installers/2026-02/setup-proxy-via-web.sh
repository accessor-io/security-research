#!/bin/bash
# Helper script to set up proxy after VM is created via web console
# Run this AFTER you've created the VM and opened firewall port 1080

echo "GCP Proxy Setup Helper"
echo "======================"
echo ""
echo "This script helps configure Firefox after you've set up the GCP VM."
echo ""
echo "Prerequisites:"
echo "  1. VM created in GCP (southamerica-east1 region)"
echo "  2. Proxy installed on VM (via SSH in web console)"
echo "  3. Firewall rule created (port 1080 open)"
echo "  4. External IP address from GCP console"
echo ""

read -p "Do you have the external IP address? (y/n): " HAS_IP

if [ "$HAS_IP" != "y" ]; then
    echo ""
    echo "Please:"
    echo "  1. Go to: https://console.cloud.google.com/compute/instances"
    echo "  2. Find your VM and copy the External IP"
    echo "  3. Run this script again"
    exit 1
fi

echo ""
read -p "Enter the external IP address: " EXTERNAL_IP
read -p "Enter proxy port (default 1080): " PROXY_PORT
PROXY_PORT=${PROXY_PORT:-1080}

echo ""
echo "Configuring Firefox to use proxy: $EXTERNAL_IP:$PROXY_PORT"
echo ""

# Find Firefox profiles
PROFILE_DIR="$HOME/Library/Application Support/Firefox/Profiles"
PROFILES=$(find "$PROFILE_DIR" -name "user.js" -type f 2>/dev/null)

if [ -z "$PROFILES" ]; then
    echo "No Firefox profiles found!"
    exit 1
fi

# Update each profile
echo "$PROFILES" | while read -r profile; do
    echo "Updating: $profile"
    
    # Remove old proxy settings
    sed -i '' '/network.proxy.type/d' "$profile" 2>/dev/null
    sed -i '' '/network.proxy.socks/d' "$profile" 2>/dev/null
    sed -i '' '/network.proxy.http/d' "$profile" 2>/dev/null
    sed -i '' '/network.proxy.ssl/d' "$profile" 2>/dev/null
    sed -i '' '/Brazilian proxy configuration/d' "$profile" 2>/dev/null
    sed -i '' '/GCP proxy configuration/d' "$profile" 2>/dev/null
    
    # Add new proxy settings
    cat >> "$profile" << EOF

// GCP proxy configuration - SOCKS5
user_pref("network.proxy.type", 1);
user_pref("network.proxy.socks", "$EXTERNAL_IP");
user_pref("network.proxy.socks_port", $PROXY_PORT);
user_pref("network.proxy.socks_version", 5);
user_pref("network.proxy.socks_remote_dns", true);
user_pref("network.proxy.http", "");
user_pref("network.proxy.http_port", 0);
user_pref("network.proxy.ssl", "");
user_pref("network.proxy.ssl_port", 0);
EOF
    
    echo "  ✓ Updated"
done

echo ""
echo "=========================================="
echo "Configuration Complete!"
echo "=========================================="
echo ""
echo "Next steps:"
echo "  1. Restart Firefox completely"
echo "  2. Visit https://bc.game"
echo "  3. Check your IP at https://whatismyipaddress.com"
echo ""
echo "To disable proxy later, edit user.js and set:"
echo "  user_pref(\"network.proxy.type\", 0);"
echo ""
