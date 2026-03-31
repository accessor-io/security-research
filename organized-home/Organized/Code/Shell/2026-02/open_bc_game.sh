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
