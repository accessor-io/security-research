// Quick status check - paste this in console

console.log('%c📊 WEBSOCKET MONITOR STATUS CHECK', 'color: #0ff; font-size: 16px; font-weight: bold; background: #000; padding: 10px;');

// Check if monitor functions exist
if (typeof window.getWebSocketLog === 'function') {
  console.log('✅ Monitor is active');
  
  const log = window.getWebSocketLog();
  if (log && log.length > 0) {
    console.log(`%c📨 Found ${log.length} logged messages!`, 'color: #0f0; font-weight: bold;');
    console.log('Run: findGameData() to see game data');
    console.log('Run: getLastMessages(10) to see recent messages');
  } else {
    console.log('%c⚠️ No WebSocket messages captured yet', 'color: #ff0; font-weight: bold;');
    console.log('Possible reasons:');
    console.log('1. Not on crash game page - go to: https://bc.game/game/crash');
    console.log('2. WebSocket connects after page load - refresh the page');
    console.log('3. Check Network tab → Filter by "WS" to see if WebSocket exists');
  }
} else {
  console.log('%c❌ Monitor not active!', 'color: #f00; font-weight: bold;');
  console.log('Paste the monitor code again from: console-websocket-monitor.js');
}

// Check Network tab info
console.log('\n%c🌐 NETWORK CHECK:', 'color: #0ff; font-weight: bold;');
console.log('1. Open Network tab in DevTools');
console.log('2. Filter by "WS" (WebSocket)');
console.log('3. Look for: socketv4.bc.game or /g/cm');
console.log('4. If you see WebSocket there, refresh page to capture it');

// Check current URL
console.log('\n%c📍 CURRENT PAGE:', 'color: #0ff; font-weight: bold;');
console.log('URL:', window.location.href);
if (!window.location.href.includes('crash')) {
  console.log('%c⚠️ Not on crash game page! Navigate to: https://bc.game/game/crash', 'color: #ff0; font-weight: bold;');
}

