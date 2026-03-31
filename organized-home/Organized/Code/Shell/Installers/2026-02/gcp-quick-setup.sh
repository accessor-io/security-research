#!/bin/bash
# Quick setup script for GCP proxy server
# Run this after creating your GCP VM instance

echo "GCP Proxy Server Quick Setup"
echo "============================="
echo ""

# Check if gcloud is installed
if ! command -v gcloud &> /dev/null; then
    echo "Error: gcloud CLI not found"
    echo "Install it from: https://cloud.google.com/sdk/docs/install"
    exit 1
fi

# Get instance details
read -p "Enter your GCP instance name (default: brazil-proxy): " INSTANCE_NAME
INSTANCE_NAME=${INSTANCE_NAME:-brazil-proxy}

read -p "Enter your GCP zone (default: southamerica-east1-a): " ZONE
ZONE=${ZONE:-southamerica-east1-a}

read -p "Choose proxy type (socks5/http) [default: socks5]: " PROXY_TYPE
PROXY_TYPE=${PROXY_TYPE:-socks5}

echo ""
echo "Setting up $PROXY_TYPE proxy on $INSTANCE_NAME..."

# Create firewall rule
if [ "$PROXY_TYPE" = "socks5" ]; then
    PORT=1080
    RULE_NAME="allow-socks5"
elif [ "$PROXY_TYPE" = "http" ]; then
    PORT=3128
    RULE_NAME="allow-http-proxy"
else
    echo "Invalid proxy type"
    exit 1
fi

echo "Creating firewall rule..."
gcloud compute firewall-rules create $RULE_NAME \
    --allow tcp:$PORT \
    --source-ranges 0.0.0.0/0 \
    --target-tags proxy-server \
    --description "Allow $PROXY_TYPE proxy" 2>/dev/null || echo "Firewall rule may already exist"

# SSH and setup proxy
echo "Setting up proxy server..."
if [ "$PROXY_TYPE" = "socks5" ]; then
    gcloud compute ssh $INSTANCE_NAME --zone=$ZONE --command="
        sudo apt-get update -qq
        sudo apt-get install -y dante-server > /dev/null 2>&1
        echo 'logoutput: /var/log/danted.log
internal: 0.0.0.0 port = 1080
external: eth0
method: username none
user.privileged: root
user.notprivileged: nobody
client pass {
    from: 0.0.0.0/0 to: 0.0.0.0/0
    log: error connect disconnect
}
pass {
    from: 0.0.0.0/0 to: 0.0.0.0/0
    protocol: tcp udp
    log: error connect disconnect
}' | sudo tee /etc/danted.conf > /dev/null
        sudo systemctl enable danted > /dev/null 2>&1
        sudo systemctl restart danted > /dev/null 2>&1
        echo 'Dante SOCKS5 proxy installed and started'
    "
elif [ "$PROXY_TYPE" = "http" ]; then
    gcloud compute ssh $INSTANCE_NAME --zone=$ZONE --command="
        sudo apt-get update -qq
        sudo apt-get install -y squid > /dev/null 2>&1
        echo 'http_port 3128
http_access allow all
forwarded_for off
via off' | sudo tee -a /etc/squid/squid.conf > /dev/null
        sudo systemctl enable squid > /dev/null 2>&1
        sudo systemctl restart squid > /dev/null 2>&1
        echo 'Squid HTTP proxy installed and started'
    "
fi

# Get external IP
echo ""
echo "Getting external IP..."
EXTERNAL_IP=$(gcloud compute instances describe $INSTANCE_NAME \
    --zone=$ZONE \
    --format='get(networkInterfaces[0].accessConfigs[0].natIP)')

echo ""
echo "=========================================="
echo "Setup Complete!"
echo "=========================================="
echo ""
echo "Your proxy server details:"
echo "  Type: $PROXY_TYPE"
echo "  IP: $EXTERNAL_IP"
echo "  Port: $PORT"
echo ""
echo "To configure Firefox, run:"
echo "  ./configure-firefox-proxy.sh"
echo ""
echo "Or manually add to user.js:"
if [ "$PROXY_TYPE" = "socks5" ]; then
    echo "  user_pref(\"network.proxy.type\", 1);"
    echo "  user_pref(\"network.proxy.socks\", \"$EXTERNAL_IP\");"
    echo "  user_pref(\"network.proxy.socks_port\", $PORT);"
    echo "  user_pref(\"network.proxy.socks_version\", 5);"
else
    echo "  user_pref(\"network.proxy.type\", 1);"
    echo "  user_pref(\"network.proxy.http\", \"$EXTERNAL_IP\");"
    echo "  user_pref(\"network.proxy.http_port\", $PORT);"
    echo "  user_pref(\"network.proxy.ssl\", \"$EXTERNAL_IP\");"
    echo "  user_pref(\"network.proxy.ssl_port\", $PORT);"
fi
echo ""
