// Paste this in console to check for WebSocket or polling patterns

console.log('%c🔍 CHECKING FOR WEBSOCKET OR POLLING', 'color: #0ff; font-size: 16px; font-weight: bold; background: #000; padding: 10px;');

// Check Network tab manually
console.log('%c1. NETWORK TAB CHECK:', 'color: #ff0; font-weight: bold;');
console.log('   - Open Network tab');
console.log('   - Filter by "WS" (WebSocket)');
console.log('   - Do you see any WebSocket connections?');
console.log('   - Look for: socketv4.bc.game');

// Monitor for polling patterns
console.log('\n%c2. CHECKING FOR POLLING:', 'color: #ff0; font-weight: bold;');

// Override fetch and XMLHttpRequest to catch polling
const originalFetch = window.fetch;
const originalXHR = window.XMLHttpRequest;

window.fetch = function(...args) {
  const url = args[0];
  if (typeof url === 'string' && (url.includes('socketv4') || url.includes('/g/cm') || url.includes('/api/game/crash'))) {
    console.log('%c📡 FETCH REQUEST:', 'color: #0f0; font-weight: bold;', url);
  }
  return originalFetch.apply(this, args);
};

window.XMLHttpRequest = function() {
  const xhr = new originalXHR();
  const originalOpen = xhr.open;
  const originalSend = xhr.send;
  
  xhr.open = function(method, url, ...rest) {
    if (url.includes('socketv4') || url.includes('/g/cm') || url.includes('/api/game/crash') || url.includes('/api/game/state')) {
      console.log('%c📡 XHR REQUEST:', 'color: #0f0; font-weight: bold;', method, url);
    }
    return originalOpen.call(this, method, url, ...rest);
  };
  
  return xhr;
};

console.log('✅ Monitoring fetch/XHR for socket/game requests');

// Check for iframes that might have WebSocket
console.log('\n%c3. CHECKING IFRAMES:', 'color: #ff0; font-weight: bold;');
const iframes = document.querySelectorAll('iframe');
console.log(`Found ${iframes.length} iframes`);
iframes.forEach((iframe, i) => {
  try {
    console.log(`  Iframe ${i}:`, iframe.src || iframe.name || 'no src');
  } catch(e) {
    console.log(`  Iframe ${i}: [cannot access - cross-origin]`);
  }
});

// Check for Web Workers that might use WebSocket
console.log('\n%c4. CHECKING WEBSOCKET STATUS:', 'color: #ff0; font-weight: bold;');
if (typeof window.getWebSocketLog === 'function') {
  const log = window.getWebSocketLog();
  console.log(`Monitor active - ${log.length} messages captured`);
  if (log.length === 0) {
    console.log('%c⚠️ No WebSocket connections detected yet', 'color: #ff0; font-weight: bold;');
    console.log('Possible reasons:');
    console.log('  - WebSocket connects when round starts');
    console.log('  - WebSocket is in an iframe (check iframes above)');
    console.log('  - Game uses HTTP polling instead');
    console.log('  - WebSocket connects after user interaction');
  }
} else {
  console.log('⚠️ WebSocket monitor not active - paste the monitor code first');
}

console.log('\n%c💡 NEXT STEPS:', 'color: #0f0; font-weight: bold;');
console.log('1. Wait for a game round to start');
console.log('2. Check Network tab → Filter by "WS"');
console.log('3. Look for repeated requests to /api/game/crash/* (polling)');
console.log('4. Check if game uses iframe for WebSocket connection');

