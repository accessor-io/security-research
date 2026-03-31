#!/bin/bash

# Script to configure Chrome and system for bc.game access

echo "Configuring system for bc.game access..."
echo ""

# 1. Ensure Ukraine locale is set
echo "Setting system locale to Ukraine..."
defaults write -g AppleLocale uk_UA
defaults write -g AppleLanguages -array "uk" "en"

# 2. Chrome preferences - allow location access
echo "Configuring Chrome preferences..."
CHROME_PREFS="$HOME/Library/Application Support/Google/Chrome/Default/Preferences"

if [ -f "$CHROME_PREFS" ]; then
    # Backup preferences
    cp "$CHROME_PREFS" "$CHROME_PREFS.backup.$(date +%s)"
    echo "Backed up Chrome preferences"
fi

# 3. Create Chrome launch script with location override
echo "Creating Chrome launch helper..."
cat > "$HOME/open_bc_game.sh" << 'EOF'
#!/bin/bash
# Open Chrome with DevTools and location override for bc.game

# Check if Chrome is running
if pgrep -x "Google Chrome" > /dev/null; then
    echo "Chrome is already running. Please:"
    echo "1. Open DevTools (Cmd+Option+I)"
    echo "2. Go to Sensors tab"
    echo "3. Set Location to Kiev, Ukraine"
    echo "4. Visit https://bc.game"
else
    # Open Chrome with bc.game
    open -a "Google Chrome" "https://bc.game"
    
    echo ""
    echo "Chrome opened. Now:"
    echo "1. Press Cmd+Option+I to open DevTools"
    echo "2. Click three dots (⋮) → More tools → Sensors"
    echo "3. Set Location to 'Kiev, Ukraine'"
    echo "4. Keep DevTools open and refresh the page"
fi
EOF

chmod +x "$HOME/open_bc_game.sh"

echo ""
echo "=========================================="
echo "Configuration Complete!"
echo "=========================================="
echo ""
echo "Next steps:"
echo ""
echo "1. Run this command to open bc.game:"
echo "   ~/open_bc_game.sh"
echo ""
echo "2. OR manually:"
echo "   - Open Chrome"
echo "   - Press Cmd+Option+I (DevTools)"
echo "   - Go to Sensors tab"
echo "   - Set Location: Kiev, Ukraine (50.4501, 30.5234)"
echo "   - Visit https://bc.game"
echo ""
echo "3. For persistent access, install a VPN:"
echo "   - Install Windscribe or TunnelBear extension"
echo "   - Connect to Ukraine server"
echo "   - Then access bc.game"
echo ""
echo "4. Clear cookies if needed:"
echo "   chrome://settings/clearBrowserData"
echo ""
