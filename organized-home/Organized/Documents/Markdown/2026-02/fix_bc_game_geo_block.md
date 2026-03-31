# Fix BC.GAME Geo-Restriction

## Problem
BC.GAME is detecting you're in a restricted area. Your current IP: `2603:3024:1f00:bb00:17e:f8ef:28cb:f201`

## Solutions

### Option 1: Use VPN Extension (Most Reliable)
1. Install **Hola VPN** or **UrbanVPN** from Chrome Web Store
2. Connect to **Ukraine** server
3. Clear cookies: `chrome://settings/clearBrowserData`
4. Visit bc.game again

### Option 2: Fix Proxy Configuration
If you have proxy credentials:
1. Enter username/password when prompted
2. Verify proxy is working: visit https://ipinfo.io
3. Should show Ukraine IP
4. Then visit bc.game

### Option 3: Use Different Proxy/VPN Service
The current proxy might be detected or in a restricted region. Try:
- Free Ukraine proxy lists (search online)
- VPN service with Ukraine servers
- Residential proxy service

### Option 4: DevTools Location + VPN
1. Install VPN extension, connect to Ukraine
2. Open DevTools (Cmd+Option+I)
3. Go to Sensors tab
4. Set Location: Kiev, Ukraine
5. Clear cookies and visit bc.game

## Current Proxy Status
Proxy is enabled: `https://ip-162-243-147-129.lazerpenguin.com:8080`
- If you have credentials, enter them when prompted
- If not, disable proxy and use VPN extension instead
