#!/bin/bash

echo "=== PORT 3000 SERVICE IDENTIFICATION & EXPLOIT ATTEMPT ==="
echo "Target: 35.157.26.135:3000"
echo ""

echo "[*] Step 1: Service fingerprinting with nmap..."
nmap -sV -sC -p 3000 --script vuln,exploit,auth,brute 35.157.26.135

echo ""
echo "[*] Step 2: Testing for common port 3000 services..."

echo "[*] Testing Node.js/Express..."
curl -v -H "Host: cbridge.celer.network" --max-time 20 http://35.157.26.135:3000/ 2>&1 | head -50

echo ""
echo "[*] Testing Ruby on Rails..."
curl -v -H "Host: cbridge.celer.network" -H "X-Requested-With: XMLHttpRequest" --max-time 20 http://35.157.26.135:3000/ 2>&1 | head -50

echo ""
echo "[*] Testing Django..."
curl -v -H "Host: cbridge.celer.network" -H "X-CSRFToken: test" --max-time 20 http://35.157.26.135:3000/ 2>&1 | head -50

echo ""
echo "[*] Testing with browser-like User-Agent..."
curl -v -H "Host: cbridge.celer.network" \
     -H "User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36" \
     -H "Accept: text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8" \
     --max-time 30 http://35.157.26.135:3000/ 2>&1 | head -50

echo ""
echo "[*] Testing common API endpoints..."
for endpoint in "/api" "/v1" "/health" "/status" "/ping" "/healthcheck" "/metrics" "/info" "/version"; do
    echo "Testing: ${endpoint}"
    curl -s -H "Host: cbridge.celer.network" \
         -H "User-Agent: Mozilla/5.0" \
         --max-time 10 \
         "http://35.157.26.135:3000${endpoint}" 2>&1 | head -20
    sleep 2
done

echo ""
echo "[*] Testing with Accept: application/json..."
curl -v -H "Host: cbridge.celer.network" \
     -H "User-Agent: Mozilla/5.0" \
     -H "Accept: application/json" \
     --max-time 30 http://35.157.26.135:3000/ 2>&1 | head -50

echo ""
echo "[*] Testing POST with JSON (legitimate API call)..."
curl -v -X POST \
     -H "Host: cbridge.celer.network" \
     -H "User-Agent: Mozilla/5.0" \
     -H "Content-Type: application/json" \
     -H "Accept: application/json" \
     -d '{}' \
     --max-time 30 http://35.157.26.135:3000/api 2>&1 | head -50

echo ""
echo "[*] Testing OPTIONS method (CORS preflight)..."
curl -v -X OPTIONS \
     -H "Host: cbridge.celer.network" \
     -H "User-Agent: Mozilla/5.0" \
     -H "Origin: https://cbridge.celer.network" \
     -H "Access-Control-Request-Method: GET" \
     --max-time 30 http://35.157.26.135:3000/ 2>&1 | head -50

echo ""
echo "[*] Testing HEAD method..."
curl -v -I \
     -H "Host: cbridge.celer.network" \
     -H "User-Agent: Mozilla/5.0" \
     --max-time 30 http://35.157.26.135:3000/ 2>&1 | head -50

echo ""
echo "[*] Testing with Referer header..."
curl -v -H "Host: cbridge.celer.network" \
     -H "User-Agent: Mozilla/5.0" \
     -H "Referer: https://cbridge.celer.network/" \
     --max-time 30 http://35.157.26.135:3000/ 2>&1 | head -50

echo ""
echo "[*] Testing with Origin header..."
curl -v -H "Host: cbridge.celer.network" \
     -H "User-Agent: Mozilla/5.0" \
     -H "Origin: https://cbridge.celer.network" \
     --max-time 30 http://35.157.26.135:3000/ 2>&1 | head -50

echo ""
echo "[*] Testing WebSocket upgrade..."
curl -v -H "Host: cbridge.celer.network" \
     -H "User-Agent: Mozilla/5.0" \
     -H "Upgrade: websocket" \
     -H "Connection: Upgrade" \
     -H "Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==" \
     -H "Sec-WebSocket-Version: 13" \
     --max-time 30 http://35.157.26.135:3000/ 2>&1 | head -50

echo ""
echo "[*] Testing HTTPS (TLS)..."
curl -v -k \
     -H "Host: cbridge.celer.network" \
     -H "User-Agent: Mozilla/5.0" \
     --max-time 30 https://35.157.26.135:3000/ 2>&1 | head -50

echo ""
echo "=== SERVICE IDENTIFICATION COMPLETE ==="

