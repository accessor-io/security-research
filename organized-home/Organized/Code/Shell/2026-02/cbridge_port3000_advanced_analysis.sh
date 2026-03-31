#!/bin/bash

TARGET="35.157.26.135"
PORT="3000"
HOST_HEADER="cbridge.celer.network"

echo "=== PORT 3000 ADVANCED ANALYSIS ==="
echo "Target: ${TARGET}:${PORT}"
echo ""

echo "[*] Test 1: Extended timeout test (60 seconds)..."
curl -v -H "Host: ${HOST_HEADER}" --max-time 60 --connect-timeout 10 http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 2: Testing connection persistence..."
curl -v -H "Host: ${HOST_HEADER}" -H "Connection: keep-alive" --max-time 60 http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 3: Testing with TLS/SSL (HTTPS on port 3000)..."
curl -v -k -H "Host: ${HOST_HEADER}" --max-time 60 https://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 4: Testing with different TLS versions..."
for tls in tls1.0 tls1.1 tls1.2 tls1.3; do
    echo "Testing ${tls}..."
    curl -v -k --${tls} -H "Host: ${HOST_HEADER}" --max-time 30 https://${TARGET}:${PORT}/ 2>&1 | grep -E "(Connected|SSL|error|timeout)" | head -10
done

echo ""
echo "[*] Test 5: Testing raw socket connection with telnet..."
(echo "GET / HTTP/1.1"; echo "Host: ${HOST_HEADER}"; echo ""; sleep 10) | telnet ${TARGET} ${PORT} 2>&1 | head -50

echo ""
echo "[*] Test 6: Testing with netcat and longer wait..."
echo -e "GET / HTTP/1.1\r\nHost: ${HOST_HEADER}\r\nConnection: keep-alive\r\n\r\n" | nc -w 60 -v ${TARGET} ${PORT} 2>&1 | head -50

echo ""
echo "[*] Test 7: Testing for rate limiting (multiple rapid connections)..."
for i in {1..5}; do
    echo "Connection attempt $i..."
    timeout 10 curl -s -H "Host: ${HOST_HEADER}" --max-time 5 http://${TARGET}:${PORT}/ 2>&1 | head -5
    sleep 1
done

echo ""
echo "[*] Test 8: Testing with specific User-Agent (browser-like)..."
curl -v -H "Host: ${HOST_HEADER}" -H "User-Agent: Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36" -H "Accept: text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8" --max-time 60 http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 9: Testing with Referer header..."
curl -v -H "Host: ${HOST_HEADER}" -H "Referer: https://cbridge.celer.network/" --max-time 60 http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 10: Testing with Origin header..."
curl -v -H "Host: ${HOST_HEADER}" -H "Origin: https://cbridge.celer.network" --max-time 60 http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 11: Testing with X-Forwarded-For header..."
curl -v -H "Host: ${HOST_HEADER}" -H "X-Forwarded-For: 127.0.0.1" --max-time 60 http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 12: Testing with X-Real-IP header..."
curl -v -H "Host: ${HOST_HEADER}" -H "X-Real-IP: 127.0.0.1" --max-time 60 http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 13: Testing WebSocket handshake with longer timeout..."
curl -v -H "Host: ${HOST_HEADER}" -H "Upgrade: websocket" -H "Connection: Upgrade" -H "Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==" -H "Sec-WebSocket-Version: 13" --max-time 60 http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 14: Testing for HTTP/2..."
curl -v --http2 -H "Host: ${HOST_HEADER}" --max-time 60 http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 15: Testing with HTTP/3 (QUIC)..."
curl -v --http3 -H "Host: ${HOST_HEADER}" --max-time 60 http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 16: Testing connection with TCP keep-alive..."
curl -v -H "Host: ${HOST_HEADER}" --tcp-nodelay --max-time 60 http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 17: Testing with specific Accept headers..."
curl -v -H "Host: ${HOST_HEADER}" -H "Accept: application/json" --max-time 60 http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 18: Testing with Authorization header (empty)..."
curl -v -H "Host: ${HOST_HEADER}" -H "Authorization: " --max-time 60 http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 19: Testing with Cookie header..."
curl -v -H "Host: ${HOST_HEADER}" -H "Cookie: session=test" --max-time 60 http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 20: Testing POST with Content-Type..."
curl -v -X POST -H "Host: ${HOST_HEADER}" -H "Content-Type: application/json" -d '{}' --max-time 60 http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 21: Testing PUT method..."
curl -v -X PUT -H "Host: ${HOST_HEADER}" -H "Content-Type: application/json" -d '{}' --max-time 60 http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 22: Testing PATCH method..."
curl -v -X PATCH -H "Host: ${HOST_HEADER}" -H "Content-Type: application/json" -d '{}' --max-time 60 http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 23: Testing OPTIONS method..."
curl -v -X OPTIONS -H "Host: ${HOST_HEADER}" --max-time 60 http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 24: Testing TRACE method..."
curl -v -X TRACE -H "Host: ${HOST_HEADER}" --max-time 60 http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 25: Testing CONNECT method..."
curl -v -X CONNECT -H "Host: ${HOST_HEADER}" --max-time 60 http://${TARGET}:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 26: Testing with IPv6 address (if applicable)..."
curl -v -H "Host: ${HOST_HEADER}" --max-time 60 http://[::ffff:${TARGET}]:${PORT}/ 2>&1 | head -100

echo ""
echo "[*] Test 27: Testing with different paths..."
for path in "/api" "/v1" "/api/v1" "/health" "/status" "/ping" "/healthcheck" "/metrics" "/debug" "/admin"; do
    echo "Testing path: ${path}"
    timeout 10 curl -s -H "Host: ${HOST_HEADER}" --max-time 5 "http://${TARGET}:${PORT}${path}" 2>&1 | head -5
done

echo ""
echo "[*] Test 28: Testing connection state with tcpdump analysis..."
echo "Starting tcpdump capture (10 seconds)..."
timeout 10 tcpdump -i any -n -s 0 host ${TARGET} and port ${PORT} 2>&1 &
TCPDUMP_PID=$!
sleep 1
curl -s -H "Host: ${HOST_HEADER}" --max-time 5 http://${TARGET}:${PORT}/ > /dev/null 2>&1
sleep 5
kill $TCPDUMP_PID 2>/dev/null

echo ""
echo "[*] Test 29: Testing with nmap service detection..."
nmap -sV -p ${PORT} --script http-enum,http-methods,http-headers ${TARGET} 2>&1 | head -100

echo ""
echo "[*] Test 30: Testing with masscan (if available)..."
which masscan > /dev/null 2>&1 && masscan -p${PORT} --rate=1000 ${TARGET} 2>&1 | head -20

echo ""
echo "=== ADVANCED ANALYSIS COMPLETE ==="


