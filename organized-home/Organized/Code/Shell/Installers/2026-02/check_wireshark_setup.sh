#!/bin/bash
# check_wireshark_setup.sh
# Checks setup for web3_env_tls_detector.lua on macOS
# Verifies plugin location, log file, TLS, and DNS

# Define paths
LUA_SCRIPT="/Users/acc/.local/lib/wireshark/plugins/web3_env_tls_detector.lua"
ALT_LUA_SCRIPT="/Users/acc/.wireshark/plugins/web3_env_tls_detector.lua"
LOG_FILE="/Users/acc/Library/Application Support/Plugins/wireshark_web3_exposures.log"
SSLKEYLOGFILE="$HOME/sslkeylog.log"
WIRESHARK_PREFS="/Users/acc/Library/Application Support/Wireshark/preferences"

echo "Checking Wireshark setup for web3_env_tls_detector.lua..."

# Check Lua script in plugins directory
echo -n "1. Checking Lua script location... "
if [ -f "$LUA_SCRIPT" ]; then
    echo "OK: Found at $LUA_SCRIPT"
elif [ -f "$ALT_LUA_SCRIPT" ]; then
    echo "OK: Found at $ALT_LUA_SCRIPT"
else
    echo "ERROR: Lua script not found in /Users/acc/.local/lib/wireshark/plugins/ or /Users/acc/.wireshark/plugins/"
    echo "   Fix: Move web3_env_tls_detector.lua to /Users/acc/.local/lib/wireshark/plugins/"
    exit 1
fi

# Check log file directory and permissions
echo -n "2. Checking log file ($LOG_FILE)... "
LOG_DIR=$(dirname "$LOG_FILE")
if [ ! -d "$LOG_DIR" ]; then
    echo "ERROR: Log directory $LOG_DIR does not exist"
    echo "   Fix: Run: mkdir -p $LOG_DIR"
    exit 1
fi
if touch "$LOG_FILE" 2>/dev/null; then
    chmod 666 "$LOG_FILE" 2>/dev/null || echo "Warning: Could not set permissions on $LOG_FILE"
    echo "OK: Log file is writable"
else
    echo "ERROR: Cannot write to $LOG_FILE"
    echo "   Fix: Run: chmod 666 $LOG_FILE"
    exit 1
fi

# Check SSLKEYLOGFILE
echo -n "3. Checking SSLKEYLOGFILE... "
if [ -n "$SSLKEYLOGFILE" ] && [ -f "$SSLKEYLOGFILE" ]; then
    echo "OK: SSLKEYLOGFILE set to $SSLKEYLOGFILE and exists"
else
    echo "ERROR: SSLKEYLOGFILE not set or file missing"
    echo "   Fix: Run: export SSLKEYLOGFILE=~/sslkeylog.log"
    echo "   Ensure browser/client logs keys to ~/sslkeylog.log"
    exit 1
fi

# Check Wireshark TLS preferences
echo -n "4. Checking Wireshark TLS preferences... "
if [ -f "$WIRESHARK_PREFS" ] && grep -q "tls.keylog_file:.*sslkeylog.log" "$WIRESHARK_PREFS"; then
    echo "OK: TLS keylog file configured in Wireshark preferences"
else
    echo "ERROR: TLS keylog file not configured in Wireshark"
    echo "   Fix: Edit > Preferences > Protocols > TLS"
    echo "        Set (Pre)-Master-Secret log filename to ~/sslkeylog.log"
    exit 1
fi

# Check DNS resolution for Web3 endpoint
echo -n "5. Checking DNS resolution (mainnet.infura.io)... "
DNS_TEST=$(nslookup mainnet.infura.io 2>/dev/null | grep -E "Address.*[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+|[0-9a-fA-F:]+")
if [ -n "$DNS_TEST" ]; then
    echo "OK: Resolved mainnet.infura.io to $DNS_TEST"
else
    echo "ERROR: Failed to resolve mainnet.infura.io"
    echo "   Fix: Check DNS settings or network connectivity"
    exit 1
fi

# Check Wireshark version
echo -n "6. Checking Wireshark version... "
WIRESHARK_VERSION=$(wireshark --version 2>/dev/null | head -n 1)
if [ -n "$WIRESHARK_VERSION" ]; then
    echo "OK: $WIRESHARK_VERSION"
else
    echo "ERROR: Wireshark not found or not installed"
    echo "   Fix: Install Wireshark (e.g., via Homebrew: brew install wireshark)"
    exit 1
fi

echo "Setup check complete! All components appear correctly configured."
echo "Next steps:"
echo "1. Start Wireshark and verify plugin: Help > About Wireshark > Plugins"
echo "2. Use capture filter: tcp port 443 or tcp port 8545"
echo "3. Check log file: $LOG_FILE"
