#!/bin/bash

echo "=== PORT 3000 DEEP INVESTIGATION ==="
echo "Target: 35.157.26.135:3000"
echo ""

echo "[*] Nmap service detection..."
nmap -sV -p 3000 --version-intensity 9 35.157.26.135

echo ""
echo "[*] Nmap HTTP scripts..."
nmap -p 3000 --script http-methods,http-title,http-headers,http-enum,http-robots.txt,http-trace,http-put,http-traceaxd 35.157.26.135

echo ""
echo "[*] Nmap SSL/TLS scripts..."
nmap -p 3000 --script ssl-enum-ciphers,ssl-cert,ssl-version,ssl-heartbleed 35.157.26.135

echo ""
echo "[*] Testing different HTTP methods..."
for method in GET POST PUT DELETE PATCH OPTIONS HEAD PROPFIND PROPPATCH MKCOL COPY MOVE LOCK UNLOCK; do
    echo "Testing $method..."
    curl -v -X $method -H "Host: cbridge.celer.network" --max-time 5 http://35.157.26.135:3000/ 2>&1 | head -20
    echo "---"
done

echo ""
echo "[*] Testing WebSocket upgrade..."
curl -v -H "Host: cbridge.celer.network" -H "Upgrade: websocket" -H "Connection: Upgrade" -H "Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==" -H "Sec-WebSocket-Version: 13" --max-time 5 http://35.157.26.135:3000/ 2>&1 | head -30

echo ""
echo "[*] Testing with different User-Agents..."
for ua in "Mozilla/5.0" "curl/7.68.0" "PostmanRuntime/7.26.8" "node-fetch/2.6.1"; do
    echo "Testing User-Agent: $ua"
    curl -v -H "Host: cbridge.celer.network" -H "User-Agent: $ua" --max-time 5 http://35.157.26.135:3000/ 2>&1 | head -15
    echo "---"
done

echo ""
echo "[*] Testing raw TCP connection..."
echo -e "GET / HTTP/1.0\r\nHost: cbridge.celer.network\r\n\r\n" | nc -w 5 35.157.26.135 3000 | head -20

echo ""
echo "[*] Testing HTTP/1.0 vs HTTP/1.1..."
curl -v --http1.0 -H "Host: cbridge.celer.network" --max-time 5 http://35.157.26.135:3000/ 2>&1 | head -20
curl -v --http1.1 -H "Host: cbridge.celer.network" --max-time 5 http://35.157.26.135:3000/ 2>&1 | head -20

echo ""
echo "[*] Testing connection keep-alive..."
curl -v -H "Host: cbridge.celer.network" -H "Connection: keep-alive" --max-time 5 http://35.157.26.135:3000/ 2>&1 | head -20

echo ""
echo "[*] Testing HTTPS..."
curl -v -k --max-time 5 https://35.157.26.135:3000/ 2>&1 | head -30

echo ""
echo "[*] Testing with IP in Host header..."
curl -v -H "Host: 35.157.26.135:3000" --max-time 5 http://35.157.26.135:3000/ 2>&1 | head -20

echo ""
echo "=== INVESTIGATION COMPLETE ==="


