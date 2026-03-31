#!/bin/bash
# Script to configure Firefox to use a Brazilian proxy server

PROFILE_DIR="$HOME/Library/Application Support/Firefox/Profiles"

echo "Firefox Proxy Configuration Script"
echo "=================================="
echo ""

# Find Firefox profiles
PROFILES=$(find "$PROFILE_DIR" -name "user.js" -type f 2>/dev/null)

if [ -z "$PROFILES" ]; then
    echo "No Firefox profiles found with user.js files"
    exit 1
fi

echo "Found Firefox profiles:"
echo "$PROFILES" | while read -r profile; do
    echo "  - $profile"
done
echo ""

# Get proxy details
read -p "Enter proxy type (socks5/http): " PROXY_TYPE
read -p "Enter proxy server IP or hostname: " PROXY_HOST
read -p "Enter proxy port (e.g., 1080 for SOCKS5, 8080 for HTTP): " PROXY_PORT

if [ "$PROXY_TYPE" = "socks5" ]; then
    PROXY_CONFIG="
// Brazilian proxy configuration - SOCKS5
user_pref(\"network.proxy.type\", 1);
user_pref(\"network.proxy.socks\", \"$PROXY_HOST\");
user_pref(\"network.proxy.socks_port\", $PROXY_PORT);
user_pref(\"network.proxy.socks_version\", 5);
user_pref(\"network.proxy.socks_remote_dns\", true);
user_pref(\"network.proxy.http\", \"\");
user_pref(\"network.proxy.http_port\", 0);
user_pref(\"network.proxy.ssl\", \"\");
user_pref(\"network.proxy.ssl_port\", 0);
"
elif [ "$PROXY_TYPE" = "http" ]; then
    PROXY_CONFIG="
// Brazilian proxy configuration - HTTP
user_pref(\"network.proxy.type\", 1);
user_pref(\"network.proxy.http\", \"$PROXY_HOST\");
user_pref(\"network.proxy.http_port\", $PROXY_PORT);
user_pref(\"network.proxy.ssl\", \"$PROXY_HOST\");
user_pref(\"network.proxy.ssl_port\", $PROXY_PORT);
user_pref(\"network.proxy.socks\", \"\");
user_pref(\"network.proxy.socks_port\", 0);
"
else
    echo "Invalid proxy type. Use 'socks5' or 'http'"
    exit 1
fi

# Update each profile
echo "$PROFILES" | while read -r profile; do
    echo "Updating: $profile"
    
    # Remove old proxy settings if they exist
    sed -i '' '/network.proxy.type/d' "$profile"
    sed -i '' '/network.proxy.socks/d' "$profile"
    sed -i '' '/network.proxy.http/d' "$profile"
    sed -i '' '/network.proxy.ssl/d' "$profile"
    sed -i '' '/Brazilian proxy configuration/d' "$profile"
    
    # Add new proxy settings
    echo "$PROXY_CONFIG" >> "$profile"
    
    echo "  ✓ Updated"
done

echo ""
echo "Configuration complete! Restart Firefox for changes to take effect."
echo ""
echo "To disable proxy later, set network.proxy.type to 0 in user.js"
