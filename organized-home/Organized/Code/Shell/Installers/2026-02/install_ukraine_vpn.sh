#!/bin/bash

# Script to help install Ukraine-capable VPN

echo "=========================================="
echo "Ukraine VPN Setup for bc.game"
echo "=========================================="
echo ""
echo "TunnelBear doesn't support Ukraine. Here are alternatives:"
echo ""
echo "OPTION 1: Hola VPN (Free, supports Ukraine)"
echo "  1. Open Chrome"
echo "  2. Go to: https://chrome.google.com/webstore"
echo "  3. Search: 'Hola VPN'"
echo "  4. Install the extension"
echo "  5. Click the extension icon"
echo "  6. Select Ukraine"
echo "  7. Visit https://bc.game"
echo ""
echo "OPTION 2: UrbanVPN (Free, supports Ukraine)"
echo "  1. Chrome Web Store"
echo "  2. Search: 'UrbanVPN'"
echo "  3. Install and connect to Ukraine"
echo ""
echo "OPTION 3: Use DevTools (No VPN needed)"
echo "  Run: ~/open_bc_game.sh"
echo "  Then set location in DevTools Sensors tab"
echo ""
echo "OPTION 4: Open Chrome Web Store now"
read -p "Open Chrome Web Store for VPN extensions? (y/n): " answer

if [ "$answer" = "y" ] || [ "$answer" = "Y" ]; then
    open "https://chrome.google.com/webstore/search/vpn%20ukraine"
    echo ""
    echo "Chrome Web Store opened. Search for VPN extensions with Ukraine support."
fi

echo ""
echo "Quick access script: ~/open_bc_game.sh"
echo "Full guide: ~/vpn_ukraine_options.md"
