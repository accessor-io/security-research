#!/bin/bash

echo "=== PORT 3000 VERBOSE PROTOCOL TESTING ==="
echo "Target: 35.157.26.135:3000"
echo ""

test_protocol() {
    local name="$1"
    local payload="$2"
    echo "[*] Testing: $name"
    echo "Payload: $(echo -n "$payload" | xxd -p | head -c 80)..."
    
    result=$(echo -e "$payload" | nc -w 5 -v 35.157.26.135 3000 2>&1)
    
    if [ -z "$result" ] || echo "$result" | grep -q "Connection refused\|No route to host"; then
        echo "Result: Connection failed or no response"
    else
        echo "Result:"
        echo "$result" | head -20
    fi
    echo "---"
    sleep 1
}

echo "[*] Testing HTTP/1.0 minimal..."
test_protocol "HTTP/1.0" "GET / HTTP/1.0\r\n\r\n"

echo "[*] Testing HTTP/1.1 with Host..."
test_protocol "HTTP/1.1 Host" "GET / HTTP/1.1\r\nHost: cbridge.celer.network\r\n\r\n"

echo "[*] Testing HTTP/1.1 Connection close..."
test_protocol "HTTP/1.1 Close" "GET / HTTP/1.1\r\nHost: cbridge.celer.network\r\nConnection: close\r\n\r\n"

echo "[*] Testing HTTP POST..."
test_protocol "HTTP POST" "POST / HTTP/1.1\r\nHost: cbridge.celer.network\r\nContent-Length: 0\r\n\r\n"

echo "[*] Testing HTTP OPTIONS..."
test_protocol "HTTP OPTIONS" "OPTIONS / HTTP/1.1\r\nHost: cbridge.celer.network\r\n\r\n"

echo "[*] Testing HTTP HEAD..."
test_protocol "HTTP HEAD" "HEAD / HTTP/1.1\r\nHost: cbridge.celer.network\r\n\r\n"

echo "[*] Testing no Host header..."
test_protocol "No Host" "GET / HTTP/1.1\r\n\r\n"

echo "[*] Testing raw connection - waiting 10 seconds..."
{
    echo -e "GET / HTTP/1.1\r\nHost: cbridge.celer.network\r\n\r\n"
    sleep 10
} | nc -w 15 35.157.26.135 3000 | head -50

echo ""
echo "[*] Testing with telnet (interactive-like)..."
{
    echo -e "GET / HTTP/1.1\r\n"
    echo -e "Host: cbridge.celer.network\r\n"
    echo -e "\r\n"
    sleep 5
} | nc -w 10 35.157.26.135 3000 | head -50

echo ""
echo "[*] Testing connection persistence..."
exec 3<>/dev/tcp/35.157.26.135/3000
echo -e "GET / HTTP/1.1\r\nHost: cbridge.celer.network\r\n\r\n" >&3
timeout 10 cat <&3 | head -50
exec 3<&-
exec 3>&-

echo ""
echo "=== TESTING COMPLETE ==="


