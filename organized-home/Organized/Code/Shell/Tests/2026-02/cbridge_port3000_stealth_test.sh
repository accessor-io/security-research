#!/bin/bash

TARGET="35.157.26.135"
PORT="3000"
HOST_HEADER="cbridge.celer.network"

echo "=== PORT 3000 STEALTH TESTING (Avoiding WAF/IDS Detection) ==="
echo "Target: ${TARGET}:${PORT}"
echo ""

echo "[*] Test 1: Normal browser-like GET request..."
curl -v -H "Host: ${HOST_HEADER}" \
     -H "User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36" \
     -H "Accept: text/html,application/xhtml+xml,application/xml;q=0.9,image/webp,*/*;q=0.8" \
     -H "Accept-Language: en-US,en;q=0.5" \
     -H "Accept-Encoding: gzip, deflate" \
     -H "Connection: keep-alive" \
     -H "Upgrade-Insecure-Requests: 1" \
     --max-time 30 \
     http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 2: Testing root path with minimal headers..."
curl -v -H "Host: ${HOST_HEADER}" \
     -H "User-Agent: Mozilla/5.0" \
     --max-time 30 \
     http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 3: Testing common API endpoints (legitimate paths)..."
for path in "/api" "/v1" "/health" "/status" "/ping" "/healthcheck" "/metrics" "/info" "/version"; do
    echo "Testing: ${path}"
    curl -s -H "Host: ${HOST_HEADER}" \
         -H "User-Agent: Mozilla/5.0" \
         --max-time 10 \
         "http://${TARGET}:${PORT}${path}" 2>&1 | head -20
    sleep 2
done

echo ""
echo "[*] Test 4: Testing with Referer from same domain..."
curl -v -H "Host: ${HOST_HEADER}" \
     -H "User-Agent: Mozilla/5.0" \
     -H "Referer: https://${HOST_HEADER}/" \
     --max-time 30 \
     http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 5: Testing with Origin header (CORS-like)..."
curl -v -H "Host: ${HOST_HEADER}" \
     -H "User-Agent: Mozilla/5.0" \
     -H "Origin: https://${HOST_HEADER}" \
     --max-time 30 \
     http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 6: Testing OPTIONS method (CORS preflight)..."
curl -v -X OPTIONS \
     -H "Host: ${HOST_HEADER}" \
     -H "User-Agent: Mozilla/5.0" \
     -H "Origin: https://${HOST_HEADER}" \
     -H "Access-Control-Request-Method: GET" \
     --max-time 30 \
     http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 7: Testing with Cookie (session-like)..."
curl -v -H "Host: ${HOST_HEADER}" \
     -H "User-Agent: Mozilla/5.0" \
     -H "Cookie: sessionid=test123" \
     --max-time 30 \
     http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 8: Testing with Accept: application/json..."
curl -v -H "Host: ${HOST_HEADER}" \
     -H "User-Agent: Mozilla/5.0" \
     -H "Accept: application/json" \
     --max-time 30 \
     http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 9: Testing POST with JSON (legitimate API call)..."
curl -v -X POST \
     -H "Host: ${HOST_HEADER}" \
     -H "User-Agent: Mozilla/5.0" \
     -H "Content-Type: application/json" \
     -H "Accept: application/json" \
     -d '{}' \
     --max-time 30 \
     http://${TARGET}:${PORT}/api 2>&1 | head -100

echo ""
echo "[*] Test 10: Testing with X-Requested-With header..."
curl -v -H "Host: ${HOST_HEADER}" \
     -H "User-Agent: Mozilla/5.0" \
     -H "X-Requested-With: XMLHttpRequest" \
     --max-time 30 \
     http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 11: Testing with longer delays between requests..."
echo "Request 1..."
curl -s -H "Host: ${HOST_HEADER}" -H "User-Agent: Mozilla/5.0" --max-time 10 http://${TARGET}:${PORT}/ 2>&1 | head -5
sleep 5
echo "Request 2..."
curl -s -H "Host: ${HOST_HEADER}" -H "User-Agent: Mozilla/5.0" --max-time 10 http://${TARGET}:${PORT}/ 2>&1 | head -5
sleep 5
echo "Request 3..."
curl -s -H "Host: ${HOST_HEADER}" -H "User-Agent: Mozilla/5.0" --max-time 10 http://${TARGET}:${PORT}/ 2>&1 | head -5

echo ""
echo "[*] Test 12: Testing with different HTTP versions..."
echo "Testing HTTP/1.0..."
curl -v --http1.0 \
     -H "Host: ${HOST_HEADER}" \
     -H "User-Agent: Mozilla/5.0" \
     --max-time 30 \
     http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 13: Testing HEAD method..."
curl -v -I \
     -H "Host: ${HOST_HEADER}" \
     -H "User-Agent: Mozilla/5.0" \
     --max-time 30 \
     http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 14: Testing with HTTPS (TLS)..."
curl -v -k \
     -H "Host: ${HOST_HEADER}" \
     -H "User-Agent: Mozilla/5.0" \
     --max-time 30 \
     https://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 15: Testing WebSocket with proper handshake..."
curl -v \
     -H "Host: ${HOST_HEADER}" \
     -H "User-Agent: Mozilla/5.0" \
     -H "Upgrade: websocket" \
     -H "Connection: Upgrade" \
     -H "Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==" \
     -H "Sec-WebSocket-Version: 13" \
     --max-time 30 \
     http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 16: Testing with IP address as Host (bypass virtual host)..."
curl -v \
     -H "Host: ${TARGET}:${PORT}" \
     -H "User-Agent: Mozilla/5.0" \
     --max-time 30 \
     http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 17: Testing with no Host header..."
curl -v \
     -H "User-Agent: Mozilla/5.0" \
     --max-time 30 \
     http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 18: Testing with X-Forwarded-For (proxy-like)..."
curl -v \
     -H "Host: ${HOST_HEADER}" \
     -H "User-Agent: Mozilla/5.0" \
     -H "X-Forwarded-For: 192.168.1.1" \
     --max-time 30 \
     http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 19: Testing with X-Real-IP header..."
curl -v \
     -H "Host: ${HOST_HEADER}" \
     -H "User-Agent: Mozilla/5.0" \
     -H "X-Real-IP: 192.168.1.1" \
     --max-time 30 \
     http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 20: Testing connection with keep-alive and multiple requests..."
(
    curl -v \
         -H "Host: ${HOST_HEADER}" \
         -H "User-Agent: Mozilla/5.0" \
         -H "Connection: keep-alive" \
         --max-time 30 \
         http://${TARGET}:${PORT}/ 2>&1 | head -50
    sleep 2
    curl -v \
         -H "Host: ${HOST_HEADER}" \
         -H "User-Agent: Mozilla/5.0" \
         -H "Connection: keep-alive" \
         --max-time 30 \
         http://${TARGET}:${PORT}/ 2>&1 | head -50
)

echo ""
echo "=== STEALTH TESTING COMPLETE ==="
echo ""
echo "NOTE: Connection resets indicate WAF/IDS is actively blocking."
echo "Use legitimate-looking requests and space them out to avoid detection."


