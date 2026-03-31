#!/bin/bash

echo "=== PORT 3000 ADVANCED SERVICE IDENTIFICATION ==="
echo "Target: 35.157.26.135:3000"
echo ""

TARGET="35.157.26.135"
PORT="3000"
HOST="cbridge.celer.network"

echo "[*] Step 1: Aggressive nmap service detection..."
nmap -sV -sC -A -p $PORT --script vuln,exploit,auth,brute,http-enum,http-methods,http-title,ssl-enum-ciphers $TARGET

echo ""
echo "[*] Step 2: Testing with extended timeouts (30 seconds)..."
curl -v -H "Host: $HOST" --max-time 30 --connect-timeout 30 http://$TARGET:$PORT/ 2>&1

echo ""
echo "[*] Step 3: Testing raw TCP connection with longer wait..."
(echo -e "GET / HTTP/1.1\r\nHost: $HOST\r\nConnection: close\r\n\r\n"; sleep 10) | nc -w 30 $TARGET $PORT | head -50

echo ""
echo "[*] Step 4: Testing WebSocket with proper handshake..."
WS_KEY=$(echo -n "dGhlIHNhbXBsZSBub25jZQ==" | base64)
(echo -e "GET / HTTP/1.1\r\nHost: $HOST\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: $WS_KEY\r\nSec-WebSocket-Version: 13\r\n\r\n"; sleep 10) | nc -w 30 $TARGET $PORT | head -50

echo ""
echo "[*] Step 5: Testing for GraphQL endpoint..."
curl -v -X POST -H "Host: $HOST" -H "Content-Type: application/json" -d '{"query":"{ __schema { queryType { name } } }"}' --max-time 30 http://$TARGET:$PORT/graphql 2>&1
curl -v -X POST -H "Host: $HOST" -H "Content-Type: application/json" -d '{"query":"{ __schema { queryType { name } } }"}' --max-time 30 http://$TARGET:$PORT/api/graphql 2>&1

echo ""
echo "[*] Step 6: Testing for gRPC protocol..."
echo -ne "\x00\x00\x00\x00\x01\x00\x00\x00\x00" | nc -w 10 $TARGET $PORT | hexdump -C | head -20

echo ""
echo "[*] Step 7: Testing for Redis protocol..."
echo -e "*1\r\n$4\r\nPING\r\n" | nc -w 10 $TARGET $PORT | head -20
echo -e "*2\r\n$3\r\nGET\r\n$3\r\nkey\r\n" | nc -w 10 $TARGET $PORT | head -20

echo ""
echo "[*] Step 8: Testing for MongoDB wire protocol..."
MONGO_PAYLOAD=$(printf '\x3a\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\xd4\x07\x00\x00\x00\x00\x00\x00\x61\x64\x6d\x69\x6e\x2e\x24\x63\x6d\x64\x00\x00\x00\x00\x00\x01\x00\x00\x00\x21\x00\x00\x00\x02\x69\x73\x6d\x61\x73\x74\x65\x72\x00\x01\x00\x00\x00\x00')
echo -ne "$MONGO_PAYLOAD" | nc -w 10 $TARGET $PORT | hexdump -C | head -20

echo ""
echo "[*] Step 9: Testing for MySQL protocol..."
MYSQL_PAYLOAD=$(printf '\x0a\x35\x2e\x37\x2e\x30\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00')
echo -ne "$MYSQL_PAYLOAD" | nc -w 10 $TARGET $PORT | hexdump -C | head -20

echo ""
echo "[*] Step 10: Testing for PostgreSQL protocol..."
PG_PAYLOAD=$(printf '\x00\x00\x00\x08\x04\xd2\x16\x2f')
echo -ne "$PG_PAYLOAD" | nc -w 10 $TARGET $PORT | hexdump -C | head -20

echo ""
echo "[*] Step 11: Testing for Memcached protocol..."
echo -e "version\r\n" | nc -w 10 $TARGET $PORT | head -20
echo -e "stats\r\n" | nc -w 10 $TARGET $PORT | head -20

echo ""
echo "[*] Step 12: Testing for Elasticsearch protocol..."
curl -v -H "Host: $HOST" --max-time 30 http://$TARGET:$PORT/_cluster/health 2>&1
curl -v -H "Host: $HOST" --max-time 30 http://$TARGET:$PORT/_cat 2>&1

echo ""
echo "[*] Step 13: Testing for custom binary protocol (sending various patterns)..."
for pattern in "\x00\x01" "\x01\x00" "\xFF\xFE" "\xFE\xFF" "\x00\x00\x00\x00" "\xFF\xFF\xFF\xFF"; do
    echo -ne "$pattern" | nc -w 5 $TARGET $PORT | hexdump -C | head -5
    sleep 1
done

echo ""
echo "[*] Step 14: Testing for protocol that requires specific initial handshake..."
echo -e "HELLO\r\n" | nc -w 10 $TARGET $PORT | head -20
echo -e "CONNECT\r\n" | nc -w 10 $TARGET $PORT | head -20
echo -e "START\r\n" | nc -w 10 $TARGET $PORT | head -20
echo -e "AUTH\r\n" | nc -w 10 $TARGET $PORT | head -20

echo ""
echo "[*] Step 15: Testing for HTTP/2 with proper preface..."
HTTP2_PREFACE=$(printf 'PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n')
echo -ne "$HTTP2_PREFACE" | nc -w 10 $TARGET $PORT | head -20

echo ""
echo "[*] Step 16: Testing for SOCKS proxy protocol..."
SOCKS_PAYLOAD=$(printf '\x05\x01\x00')
echo -ne "$SOCKS_PAYLOAD" | nc -w 10 $TARGET $PORT | hexdump -C | head -10

echo ""
echo "[*] Step 17: Testing for RPC/XDR protocol..."
RPC_PAYLOAD=$(printf '\x80\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00')
echo -ne "$RPC_PAYLOAD" | nc -w 10 $TARGET $PORT | hexdump -C | head -10

echo ""
echo "[*] Step 18: Testing for custom JSON-RPC protocol..."
curl -v -X POST -H "Host: $HOST" -H "Content-Type: application/json" -d '{"jsonrpc":"2.0","method":"ping","id":1}' --max-time 30 http://$TARGET:$PORT/ 2>&1
curl -v -X POST -H "Host: $HOST" -H "Content-Type: application/json" -d '{"jsonrpc":"2.0","method":"version","id":1}' --max-time 30 http://$TARGET:$PORT/ 2>&1

echo ""
echo "[*] Step 19: Testing for service that requires TLS/SSL..."
openssl s_client -connect $TARGET:$PORT -servername $HOST -showcerts < /dev/null 2>&1 | head -50

echo ""
echo "[*] Step 20: Testing for service that requires specific user-agent..."
curl -v -H "Host: $HOST" -H "User-Agent: cbridge-client/1.0" --max-time 30 http://$TARGET:$PORT/ 2>&1
curl -v -H "Host: $HOST" -H "User-Agent: celer-network" --max-time 30 http://$TARGET:$PORT/ 2>&1

echo ""
echo "[*] Step 21: Testing for service that requires authentication header..."
curl -v -H "Host: $HOST" -H "Authorization: Bearer test" --max-time 30 http://$TARGET:$PORT/ 2>&1
curl -v -H "Host: $HOST" -H "X-API-Key: test" --max-time 30 http://$TARGET:$PORT/ 2>&1

echo ""
echo "[*] Step 22: Testing for service that requires specific path..."
for path in "/api" "/api/v1" "/v1" "/health" "/status" "/ping" "/metrics" "/debug"; do
    curl -v -H "Host: $HOST" --max-time 10 http://$TARGET:$PORT$path 2>&1 | head -20
    sleep 1
done

echo ""
echo "[*] Step 23: Testing for service that requires specific HTTP method..."
for method in "GET" "POST" "PUT" "DELETE" "PATCH" "OPTIONS" "TRACE"; do
    curl -v -X $method -H "Host: $HOST" --max-time 10 http://$TARGET:$PORT/ 2>&1 | head -10
    sleep 1
done

echo ""
echo "[*] Step 24: Testing with telnet for interactive protocol..."
echo -e "\xff\xfb\x01\xff\xfb\x03" | nc -w 10 $TARGET $PORT | hexdump -C | head -10

echo ""
echo "[*] Step 25: Testing for service that might be rate-limited (slow connection)..."
(echo -e "GET / HTTP/1.1\r\nHost: $HOST\r\n"; sleep 2; echo -e "Connection: close\r\n"; sleep 2; echo -e "\r\n") | nc -w 30 $TARGET $PORT | head -50

echo ""
echo "=== ADVANCED SERVICE IDENTIFICATION COMPLETE ==="


