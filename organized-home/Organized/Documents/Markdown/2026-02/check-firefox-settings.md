# Firefox Remote Debugging Setup

## Current Status
Port 9222 is not accessible. Remote debugging needs to be enabled properly.

## Steps to Enable (VERIFY THESE)

### Option A: Via about:config (Most Reliable)
1. In Firefox, type `about:config` in the address bar
2. Click "Accept the Risk and Continue"
3. Search for: `devtools.debugger.remote-enabled`
   - Should be set to `true` (boolean)
   - If it says `false`, double-click it to toggle to `true`
4. Search for: `devtools.debugger.remote-port`
   - Should be set to `9222` (number)
   - If different, double-click and change to `9222`
5. **IMPORTANT**: Completely close and restart Firefox (not just restart)

### Option B: Via DevTools Settings (May Not Work)
1. Open DevTools (F12)
2. Click gear icon (Settings)
3. Check "Enable browser chrome and add-on debugging toolboxes"
4. Check "Enable remote debugging"
5. Restart Firefox

### Option C: Command Line (If you can restart)
Close Firefox completely, then:
```bash
/Applications/Firefox.app/Contents/MacOS/firefox --start-debugger-server=9222
```

## Verify It's Working

After restarting Firefox, run:
```bash
node test-firefox-debug.js
```

If you see ✅, then remote debugging is enabled correctly.

## Common Issues

1. **Settings not taking effect**: Firefox MUST be restarted after changing about:config
2. **Wrong port**: Make sure `devtools.debugger.remote-port` is exactly `9222`
3. **Multiple Firefox instances**: Close ALL Firefox windows and processes before restarting
4. **Firewall blocking**: Make sure nothing is blocking port 9222

## Alternative: Use Browser Extension Instead

If remote debugging is too difficult, you can use a browser extension:
1. Install Tampermonkey extension
2. Create a userscript that runs on bc.game
3. The userscript can intercept WebSocket connections directly

Let me know when you've restarted Firefox and I'll try connecting again.

