#!/bin/bash

if [ -z "$1" ]; then
    echo "Usage: $0 <target_domain_or_ip> [vhost] [port]"
    echo "Example: $0 lido.fi lido.fi 443"
    echo "Example: $0 192.168.1.100 example.com 80"
    exit 1
fi

TARGET=$1
VHOST=${2:-$1}
PORT=${3:-80}

echo "=========================================="
echo "Lido Web Application Metasploit Testing"
echo "=========================================="
echo "Target: $TARGET"
echo "VHost: $VHOST"
echo "Port: $PORT"
echo ""

TEMP_RC=$(mktemp /tmp/lido_metasploit_XXXXXX.rc)

cat > "$TEMP_RC" <<EOF
workspace -a lido_webapp
workspace lido_webapp

setg RHOSTS $TARGET
setg RPORT $PORT
setg VHOST $VHOST
setg THREADS 20

EOF

cat /Users/acc/lido_webapp_metasploit.rc | grep -v "^setg RHOSTS" | grep -v "^setg RPORT" | grep -v "^setg VHOST" >> "$TEMP_RC"

echo ""
echo "Starting Metasploit with configuration..."
echo "Resource file: $TEMP_RC"
echo ""

msfconsole -r "$TEMP_RC"

echo ""
echo "Cleaning up temporary file..."
rm -f "$TEMP_RC"

echo "Scan complete. Review results in Metasploit:"
echo "  hosts -l"
echo "  services -p $PORT"
echo "  loot"
echo "  creds"
echo "  notes"
