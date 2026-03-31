#!/bin/bash

echo "=== PORT 3000 RESPONSE CAPTURE TESTING ==="
echo "Target: 35.157.26.135:3000"
echo "Note: Based on curl analysis, responses may take ~19 seconds"
echo ""

capture_response() {
    local name="$1"
    local payload="$2"
    local timeout="${3:-20}"
    
    echo "[*] Testing: $name (timeout: ${timeout}s)"
    
    # Use perl for timeout since timeout command doesn't exist
    result=$(perl -e '
        use IO::Socket;
        use Time::HiRes qw(time);
        my $sock = IO::Socket::INET->new(
            PeerAddr => "35.157.26.135",
            PeerPort => 3000,
            Proto => "tcp",
            Timeout => 5
        ) or die "Cannot connect: $!";
        
        print $sock "$ARGV[0]";
        shutdown($sock, 1);
        
        my $start = time();
        my $data = "";
        my $buf;
        eval {
            local $SIG{ALRM} = sub { die "timeout" };
            alarm $ARGV[1];
            while (sysread($sock, $buf, 4096)) {
                $data .= $buf;
                last if length($data) > 10000;
            }
            alarm 0;
        };
        close($sock);
        print $data;
    ' "$payload" "$timeout" 2>&1)
    
    if [ -n "$result" ]; then
        echo "Response received (${#result} bytes):"
        echo "$result" | head -100
        echo "---"
    else
        echo "No response received"
        echo "---"
    fi
    sleep 2
}

echo "[*] Test 1: HTTP/1.0 minimal (20s timeout)..."
capture_response "HTTP/1.0" "GET / HTTP/1.0\r\n\r\n" 20

echo "[*] Test 2: HTTP/1.1 with Host header (20s timeout)..."
capture_response "HTTP/1.1 Host" "GET / HTTP/1.1\r\nHost: cbridge.celer.network\r\n\r\n" 20

echo "[*] Test 3: HTTP/1.1 Connection: keep-alive (20s timeout)..."
capture_response "HTTP/1.1 Keep-Alive" "GET / HTTP/1.1\r\nHost: cbridge.celer.network\r\nConnection: keep-alive\r\n\r\n" 20

echo "[*] Test 4: HTTP/1.1 Connection: close (20s timeout)..."
capture_response "HTTP/1.1 Close" "GET / HTTP/1.1\r\nHost: cbridge.celer.network\r\nConnection: close\r\n\r\n" 20

echo "[*] Test 5: HTTP POST (20s timeout)..."
capture_response "HTTP POST" "POST / HTTP/1.1\r\nHost: cbridge.celer.network\r\nContent-Length: 0\r\n\r\n" 20

echo "[*] Test 6: HTTP OPTIONS (20s timeout)..."
capture_response "HTTP OPTIONS" "OPTIONS / HTTP/1.1\r\nHost: cbridge.celer.network\r\n\r\n" 20

echo "[*] Test 7: HTTP HEAD (20s timeout)..."
capture_response "HTTP HEAD" "HEAD / HTTP/1.1\r\nHost: cbridge.celer.network\r\n\r\n" 20

echo "[*] Test 8: No Host header (20s timeout)..."
capture_response "No Host" "GET / HTTP/1.1\r\n\r\n" 20

echo "[*] Test 9: IP as Host (20s timeout)..."
capture_response "IP Host" "GET / HTTP/1.1\r\nHost: 35.157.26.135:3000\r\n\r\n" 20

echo "[*] Test 10: WebSocket upgrade (20s timeout)..."
capture_response "WebSocket" "GET / HTTP/1.1\r\nHost: cbridge.celer.network\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==\r\nSec-WebSocket-Version: 13\r\n\r\n" 20

echo "[*] Test 11: Custom User-Agent (20s timeout)..."
capture_response "Custom UA" "GET / HTTP/1.1\r\nHost: cbridge.celer.network\r\nUser-Agent: Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36\r\n\r\n" 20

echo "[*] Test 12: Authorization header (20s timeout)..."
capture_response "Auth Header" "GET / HTTP/1.1\r\nHost: cbridge.celer.network\r\nAuthorization: Basic YWRtaW46YWRtaW4=\r\n\r\n" 20

echo "[*] Test 13: Long wait test (25s timeout, wait for reset)..."
echo "Sending request and waiting 25 seconds for response or reset..."
{
    echo -e "GET / HTTP/1.1\r\nHost: cbridge.celer.network\r\n\r\n"
    sleep 25
} | nc -w 30 35.157.26.135 3000 2>&1 | head -100

echo ""
echo "=== TESTING COMPLETE ==="


