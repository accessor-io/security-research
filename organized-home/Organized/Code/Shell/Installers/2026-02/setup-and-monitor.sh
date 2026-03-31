#!/bin/bash
echo "Setting up Firefox remote debugging and monitoring..."
echo ""

# Check if Firefox remote debugging is accessible
if curl -s http://localhost:9222/json/version > /dev/null 2>&1; then
    echo "✅ Firefox remote debugging is active!"
    echo "Injecting monitor..."
    node inject-monitor-remote.js
else
    echo "❌ Firefox remote debugging not active"
    echo ""
    echo "TO ENABLE:"
    echo "1. Close ALL Firefox windows"
    echo "2. Run this command:"
    echo "   /Applications/Firefox.app/Contents/MacOS/firefox --start-debugger-server=9222"
    echo ""
    echo "3. Log into bc.game in that Firefox"
    echo "4. Run this script again: ./setup-and-monitor.sh"
    echo ""
    echo "OR just paste this in the Firefox console manually:"
    cat final-working-monitor.js
fi

