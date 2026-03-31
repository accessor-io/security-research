# Fix Proxy Authentication Issue

## The Problem
You're seeing a proxy authentication dialog asking for username/password for:
`https://ip-162-243-147-129.lazerpenguin.com:8080`

## Solution: Remove Proxy and Use Alternative

### Step 1: Cancel the Proxy Dialog
- Click "Cancel" on the authentication dialog

### Step 2: Disable Proxy in Chrome
1. In Chrome, go to: `chrome://settings/system`
2. Click "Open your computer's proxy settings"
3. In System Preferences, uncheck any proxy options
4. Or manually: System Preferences → Network → Advanced → Proxies → Uncheck all

### Step 3: Use Better Method for bc.game

**Option A: VPN Extension (Recommended)**
1. Install Hola VPN or UrbanVPN from Chrome Web Store
2. Connect to Ukraine
3. Visit bc.game

**Option B: DevTools Location Override**
1. Run: `~/open_bc_game.sh`
2. Set location in DevTools Sensors tab
3. No proxy/VPN needed

**Option C: Free Proxy Without Auth**
- Search for "free Ukraine proxy list no authentication"
- Use a proxy that doesn't require login

## Quick Fix Command
To disable proxy via command line:
```bash
networksetup -setwebproxystate "Wi-Fi" off
networksetup -setsecurewebproxystate "Wi-Fi" off
networksetup -setsocksfirewallproxystate "Wi-Fi" off
```

Replace "Wi-Fi" with your network interface name if different.
