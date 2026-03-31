#!/bin/bash

TARGET="35.157.26.135"
PORT="3000"
HOST_HEADER="cbridge.celer.network"

echo "=== PORT 3000 ACCESSIBILITY DIAGNOSIS ==="
echo "Target: ${TARGET}:${PORT}"
echo ""

echo "[*] Test 1: Basic TCP connection test..."
if timeout 5 bash -c "echo > /dev/tcp/${TARGET}/${PORT}" 2>/dev/null; then
    echo "SUCCESS: TCP connection to port ${PORT} is possible"
else
    echo "FAILED: Cannot establish TCP connection"
fi

echo ""
echo "[*] Test 2: Port scan with nmap (TCP SYN scan)..."
nmap -Pn -sS -p ${PORT} ${TARGET} 2>&1 | grep -E "(PORT|open|filtered|closed)"

echo ""
echo "[*] Test 3: Testing if port responds to SYN (half-open scan)..."
nmap -Pn -sS -p ${PORT} --max-retries 1 --host-timeout 10s ${TARGET} 2>&1 | grep -E "(PORT|open|filtered|closed)"

echo ""
echo "[*] Test 4: Testing with netcat (raw TCP)..."
echo "Attempting connection (10 second timeout)..."
timeout 10 nc -zv ${TARGET} ${PORT} 2>&1

echo ""
echo "[*] Test 5: Testing if firewall is dropping packets..."
echo "Sending SYN packet and checking for RST..."
timeout 5 hping3 -S -p ${PORT} -c 3 ${TARGET} 2>&1 | head -20

echo ""
echo "[*] Test 6: Testing connection from different source port..."
for src_port in 80 443 8080 12345; do
    echo "Testing with source port ${src_port}..."
    timeout 5 nc -p ${src_port} -w 5 ${TARGET} ${PORT} < /dev/null 2>&1 | head -3
done

echo ""
echo "[*] Test 7: Testing with different IP protocols..."
echo "Testing ICMP (ping) to check if host is reachable..."
ping -c 2 -W 2 ${TARGET} 2>&1 | head -5

echo ""
echo "[*] Test 8: Testing HTTP with minimal request..."
echo -e "GET / HTTP/1.0\r\n\r\n" | timeout 10 nc -w 10 ${TARGET} ${PORT} 2>&1 | head -20

echo ""
echo "[*] Test 9: Testing HTTP/1.1 with just Host header..."
echo -e "GET / HTTP/1.1\r\nHost: ${HOST_HEADER}\r\n\r\n" | timeout 10 nc -w 10 ${TARGET} ${PORT} 2>&1 | head -20

echo ""
echo "[*] Test 10: Testing with telnet (interactive)..."
echo "Testing telnet connection (5 second timeout)..."
timeout 5 telnet ${TARGET} ${PORT} 2>&1 | head -20

echo ""
echo "[*] Test 11: Testing if service requires specific path..."
for path in "/" "/api" "/health" "/status" "/ping" "/v1" "/api/v1"; do
    echo "Testing path: ${path}"
    echo -e "GET ${path} HTTP/1.1\r\nHost: ${HOST_HEADER}\r\n\r\n" | timeout 5 nc -w 5 ${TARGET} ${PORT} 2>&1 | head -5
done

echo ""
echo "[*] Test 12: Testing with different HTTP methods..."
for method in GET POST PUT DELETE OPTIONS HEAD; do
    echo "Testing ${method}..."
    echo -e "${method} / HTTP/1.1\r\nHost: ${HOST_HEADER}\r\n\r\n" | timeout 5 nc -w 5 ${TARGET} ${PORT} 2>&1 | head -3
done

echo ""
echo "[*] Test 13: Testing connection persistence (keep-alive)..."
(
    echo -e "GET / HTTP/1.1\r\nHost: ${HOST_HEADER}\r\nConnection: keep-alive\r\n\r\n"
    sleep 2
    echo -e "GET / HTTP/1.1\r\nHost: ${HOST_HEADER}\r\nConnection: keep-alive\r\n\r\n"
) | timeout 15 nc -w 15 ${TARGET} ${PORT} 2>&1 | head -30

echo ""
echo "[*] Test 14: Testing if service responds after delay..."
echo "Sending request and waiting 30 seconds for response..."
(echo -e "GET / HTTP/1.1\r\nHost: ${HOST_HEADER}\r\n\r\n"; sleep 30) | timeout 35 nc -w 35 ${TARGET} ${PORT} 2>&1 | head -30

echo ""
echo "[*] Test 15: Testing with SSL/TLS..."
echo "Testing HTTPS connection..."
timeout 10 openssl s_client -connect ${TARGET}:${PORT} -servername ${HOST_HEADER} 2>&1 | head -30

echo ""
echo "[*] Test 16: Testing if service requires authentication..."
echo "Testing with Basic Auth (empty)..."
echo -e "GET / HTTP/1.1\r\nHost: ${HOST_HEADER}\r\nAuthorization: Basic \r\n\r\n" | timeout 10 nc -w 10 ${TARGET} ${PORT} 2>&1 | head -20

echo ""
echo "[*] Test 17: Testing with API key in header..."
echo -e "GET / HTTP/1.1\r\nHost: ${HOST_HEADER}\r\nX-API-Key: test\r\n\r\n" | timeout 10 nc -w 10 ${TARGET} ${PORT} 2>&1 | head -20

echo ""
echo "[*] Test 18: Testing if service is rate-limited..."
echo "Sending 5 rapid requests..."
for i in {1..5}; do
    echo "Request $i..."
    echo -e "GET / HTTP/1.1\r\nHost: ${HOST_HEADER}\r\n\r\n" | timeout 3 nc -w 3 ${TARGET} ${PORT} 2>&1 | head -3
    sleep 0.5
done

echo ""
echo "[*] Test 19: Testing connection from localhost (if accessible)..."
if [ "${TARGET}" != "127.0.0.1" ] && [ "${TARGET}" != "localhost" ]; then
    echo "Testing if service requires localhost access..."
    curl -v -H "Host: ${HOST_HEADER}" --max-time 5 http://127.0.0.1:${PORT}/ 2>&1 | head -20
fi

echo ""
echo "[*] Test 20: Testing with different User-Agent strings..."
for ua in "Mozilla/5.0" "curl/7.68.0" "PostmanRuntime/7.26.8" "python-requests/2.28.0"; do
    echo "Testing with User-Agent: ${ua}"
    echo -e "GET / HTTP/1.1\r\nHost: ${HOST_HEADER}\r\nUser-Agent: ${ua}\r\n\r\n" | timeout 5 nc -w 5 ${TARGET} ${PORT} 2>&1 | head -3
done

echo ""
echo "[*] Test 21: Testing if service blocks based on Referer..."
echo -e "GET / HTTP/1.1\r\nHost: ${HOST_HEADER}\r\nReferer: https://cbridge.celer.network/\r\n\r\n" | timeout 10 nc -w 10 ${TARGET} ${PORT} 2>&1 | head -20

echo ""
echo "[*] Test 22: Testing if service requires Origin header..."
echo -e "GET / HTTP/1.1\r\nHost: ${HOST_HEADER}\r\nOrigin: https://cbridge.celer.network\r\n\r\n" | timeout 10 nc -w 10 ${TARGET} ${PORT} 2>&1 | head -20

echo ""
echo "[*] Test 23: Testing WebSocket protocol..."
echo -e "GET / HTTP/1.1\r\nHost: ${HOST_HEADER}\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==\r\nSec-WebSocket-Version: 13\r\n\r\n" | timeout 10 nc -w 10 ${TARGET} ${PORT} 2>&1 | head -20

echo ""
echo "[*] Test 24: Testing if service responds to malformed requests..."
echo "Sending malformed HTTP request..."
echo -e "GET / HTTP/1.1\r\nHost: ${HOST_HEADER}\r\nInvalid-Header-Without-Value\r\n\r\n" | timeout 10 nc -w 10 ${TARGET} ${PORT} 2>&1 | head -20

echo ""
echo "[*] Test 25: Testing connection with TCP flags analysis..."
echo "Checking TCP handshake behavior..."
timeout 5 tcpdump -i any -n -c 10 host ${TARGET} and port ${PORT} 2>&1 &
TCPDUMP_PID=$!
sleep 1
echo -e "GET / HTTP/1.1\r\nHost: ${HOST_HEADER}\r\n\r\n" | timeout 3 nc -w 3 ${TARGET} ${PORT} > /dev/null 2>&1
sleep 2
kill $TCPDUMP_PID 2>/dev/null

echo ""
echo "[*] Test 26: Testing if port is actually listening..."
nmap -Pn -sV -p ${PORT} ${TARGET} 2>&1 | grep -A 10 "PORT\|SERVICE\|VERSION"

echo ""
echo "[*] Test 27: Testing alternative ports (8000, 8080) for comparison..."
for alt_port in 8000 8080; do
    echo "Testing port ${alt_port}..."
    timeout 5 curl -s -H "Host: ${HOST_HEADER}" --max-time 3 http://${TARGET}:${alt_port}/ 2>&1 | head -5
done

echo ""
echo "=== ACCESSIBILITY DIAGNOSIS COMPLETE ==="
echo ""
echo "SUMMARY:"
echo "- If TCP connection succeeds but no HTTP response: Service may require specific conditions"
echo "- If TCP connection fails: Firewall/network blocking"
echo "- If port shows as filtered: Firewall is dropping packets"
echo "- If port shows as closed: Service is not running"
echo "- If all tests timeout: Service may be behind WAF/IDS or rate-limited"


