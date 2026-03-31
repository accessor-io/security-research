# Accessing bc.game - Configuration Guide

## Current Status
- System locale: Set to Ukraine (uk_UA)
- Website: bc.game is accessible (not blocked)

## Issue
bc.game uses geo-restriction based on your IP address. You need to appear as if you're connecting from an allowed region.

## Solutions

### Option 1: Use VPN (Recommended)
1. Install a VPN extension in Chrome:
   - Windscribe (free tier available)
   - TunnelBear
   - ExpressVPN
   - NordVPN
   - Or any VPN service

2. Connect to a Ukraine server (or another allowed region)

3. Clear Chrome cookies/cache:
   - Go to: `chrome://settings/clearBrowserData`
   - Select "All time"
   - Check "Cookies and other site data"
   - Click "Clear data"

4. Visit: https://bc.game

### Option 2: Use Chrome DevTools Location Override
1. Open Chrome DevTools (F12 or Cmd+Option+I)
2. Click the three dots menu (⋮) → More tools → Sensors
3. Under "Location", select "Kiev, Ukraine" or enter custom coordinates:
   - Latitude: 50.4501
   - Longitude: 30.5234
4. Keep DevTools open while accessing the site
5. Visit: https://bc.game

### Option 3: Use Proxy Service
- Use a web proxy service that routes through Ukraine
- Or configure a SOCKS5 proxy in Chrome

## Additional Chrome Settings

1. **Disable location services blocking:**
   - Go to: `chrome://settings/content/location`
   - Allow location access for bc.game

2. **Clear site data:**
   - Go to: `chrome://settings/siteData`
   - Search for "bc.game"
   - Remove all data for the site

3. **Use Incognito mode:**
   - Cmd+Shift+N (Mac) or Ctrl+Shift+N (Windows)
   - This prevents cookies from previous sessions

## Verification

After setting up VPN/Proxy:
1. Visit: https://ipinfo.io
2. Check if your IP shows Ukraine (or your VPN location)
3. Then try accessing bc.game

## Note
The system locale changes alone won't change your IP address. You need a VPN or proxy service to change your apparent location for geo-restricted websites.
