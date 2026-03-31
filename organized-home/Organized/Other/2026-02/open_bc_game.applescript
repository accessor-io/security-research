-- AppleScript to open Chrome with bc.game and instructions for DevTools
tell application "Google Chrome"
    activate
    if (count of windows) = 0 then
        make new window
    end if
    tell window 1
        set URL of active tab to "chrome://settings/content/location"
    end tell
end tell

-- Display instructions
display dialog "Chrome is opening. Follow these steps:

1. Allow location access for bc.game
2. Press Cmd+Option+I to open DevTools
3. Click three dots (⋮) → More tools → Sensors
4. Set Location to 'Kiev, Ukraine'
5. Open a new tab and go to: https://bc.game

Keep DevTools open while using the site." buttons {"OK"} default button "OK"

tell application "Google Chrome"
    tell window 1
        make new tab with properties {URL:"https://bc.game"}
    end tell
end tell
