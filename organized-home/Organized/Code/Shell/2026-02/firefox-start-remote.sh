#!/bin/bash
# Script to start Firefox with remote debugging enabled

echo "Starting Firefox with remote debugging on port 9222..."
echo "After Firefox starts:"
echo "1. Navigate to https://bc.game and log in"
echo "2. Go to https://bc.game/game/crash"
echo "3. In another terminal, run: node connect-to-firefox.js"

# macOS
if [ -d "/Applications/Firefox.app" ]; then
    /Applications/Firefox.app/Contents/MacOS/firefox --start-debugger-server=9222 "$@"
# Linux
elif command -v firefox &> /dev/null; then
    firefox --start-debugger-server=9222 "$@"
else
    echo "Firefox not found. Please start Firefox manually with:"
    echo "  firefox --start-debugger-server=9222"
fi
