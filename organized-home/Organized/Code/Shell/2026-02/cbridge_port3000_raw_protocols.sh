#!/bin/bash

echo "=== PORT 3000 RAW PROTOCOL TESTING ==="
echo "Target: 35.157.26.135:3000"
echo ""

echo "[*] Testing raw TCP - sending binary data..."
echo -ne "\x00\x01\x02\x03\x04\x05" | nc -w 3 35.157.26.135 3000 | hexdump -C | head -10

echo ""
echo "[*] Testing raw TCP - sending text commands..."
echo -e "HELLO\r\n" | nc -w 3 35.157.26.135 3000 | head -20
echo -e "PING\r\n" | nc -w 3 35.157.26.135 3000 | head -20
echo -e "STATUS\r\n" | nc -w 3 35.157.26.135 3000 | head -20
echo -e "INFO\r\n" | nc -w 3 35.157.26.135 3000 | head -20

echo ""
echo "[*] Testing HTTP/1.0 with minimal headers..."
echo -e "GET / HTTP/1.0\r\n\r\n" | nc -w 5 35.157.26.135 3000 | head -30

echo ""
echo "[*] Testing HTTP/1.1 with minimal headers..."
echo -e "GET / HTTP/1.1\r\nHost: cbridge.celer.network\r\n\r\n" | nc -w 5 35.157.26.135 3000 | head -30

echo ""
echo "[*] Testing HTTP with Connection: close..."
echo -e "GET / HTTP/1.1\r\nHost: cbridge.celer.network\r\nConnection: close\r\n\r\n" | nc -w 5 35.157.26.135 3000 | head -30

echo ""
echo "[*] Testing HTTP POST with empty body..."
echo -e "POST / HTTP/1.1\r\nHost: cbridge.celer.network\r\nContent-Length: 0\r\n\r\n" | nc -w 5 35.157.26.135 3000 | head -30

echo ""
echo "[*] Testing HTTP OPTIONS..."
echo -e "OPTIONS / HTTP/1.1\r\nHost: cbridge.celer.network\r\n\r\n" | nc -w 5 35.157.26.135 3000 | head -30

echo ""
echo "[*] Testing HTTP HEAD..."
echo -e "HEAD / HTTP/1.1\r\nHost: cbridge.celer.network\r\n\r\n" | nc -w 5 35.157.26.135 3000 | head -30

echo ""
echo "[*] Testing with no Host header..."
echo -e "GET / HTTP/1.1\r\n\r\n" | nc -w 5 35.157.26.135 3000 | head -30

echo ""
echo "[*] Testing with IP as Host..."
echo -e "GET / HTTP/1.1\r\nHost: 35.157.26.135:3000\r\n\r\n" | nc -w 5 35.157.26.135 3000 | head -30

echo ""
echo "[*] Testing HTTP/2 connection preface..."
echo -ne "PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n" | nc -w 3 35.157.26.135 3000 | head -20

echo ""
echo "[*] Testing gRPC connection..."
echo -ne "\x00\x00\x00\x00\x01" | nc -w 3 35.157.26.135 3000 | hexdump -C | head -10

echo ""
echo "[*] Testing Redis protocol..."
echo -e "*1\r\n$4\r\nPING\r\n" | nc -w 3 35.157.26.135 3000 | head -20

echo ""
echo "[*] Testing MongoDB wire protocol..."
echo -ne "\x3a\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\xd4\x07\x00\x00\x00\x00\x00\x00\x61\x64\x6d\x69\x6e\x2e\x24\x63\x6d\x64\x00\x00\x00\x00\x00\x01\x00\x00\x00\x21\x00\x00\x00\x02\x69\x73\x6d\x61\x73\x74\x65\x72\x00\x01\x00\x00\x00\x00" | nc -w 3 35.157.26.135 3000 | hexdump -C | head -10

echo ""
echo "[*] Testing MySQL protocol..."
echo -ne "\x0a\x35\x2e\x37\x2e\x30\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00" | nc -w 3 35.157.26.135 3000 | hexdump -C | head -10

echo ""
echo "[*] Testing SSH protocol..."
echo -ne "SSH-2.0-OpenSSH_7.4\r\n" | nc -w 3 35.157.26.135 3000 | head -20

echo ""
echo "[*] Testing FTP protocol..."
echo -e "USER anonymous\r\n" | nc -w 3 35.157.26.135 3000 | head -20

echo ""
echo "[*] Testing Telnet protocol..."
echo -e "\xff\xfb\x01" | nc -w 3 35.157.26.135 3000 | hexdump -C | head -10

echo ""
echo "[*] Testing with very long timeout (30 seconds)..."
timeout 30 bash -c 'echo -e "GET / HTTP/1.1\r\nHost: cbridge.celer.network\r\n\r\n" | nc -w 30 35.157.26.135 3000' | head -50

echo ""
echo "=== RAW PROTOCOL TESTING COMPLETE ==="


