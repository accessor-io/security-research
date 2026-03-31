-- Automated script to open Chrome with DevTools and configure location for bc.game
tell application "Google Chrome"
    activate
    delay 1
    
    -- Open bc.game in a new tab
    tell window 1
        make new tab with properties {URL:"https://bc.game"}
    end tell
    
    delay 2
    
    -- Open DevTools
    tell application "System Events"
        tell process "Google Chrome"
            keystroke "i" using {option down, command down}
        end tell
    end tell
    
    delay 2
    
    -- Display instructions for Sensors tab
    display dialog "Chrome is opening bc.game with DevTools.

Now follow these steps:
1. In DevTools, click the three dots (⋮) menu
2. Select 'More tools' → 'Sensors'
3. Under 'Location', select 'Kiev, Ukraine' or enter:
   Latitude: 50.4501
   Longitude: 30.5234
4. Keep DevTools open and refresh the page

The proxy has been disabled, so you won't see the authentication dialog anymore." buttons {"OK"} default button "OK"
end tell
