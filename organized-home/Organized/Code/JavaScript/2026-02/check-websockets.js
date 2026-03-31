// Paste this into console to check for existing WebSocket connections

(function() {
  console.log('%c🔍 Checking for WebSocket connections...', 'color: #0ff; font-size: 14px; font-weight: bold;');
  
  // Check Network tab info (if available)
  if (window.performance && window.performance.getEntriesByType) {
    const resources = window.performance.getEntriesByType('resource');
    const wsResources = resources.filter(r => r.name.includes('socketv4') || r.name.includes('/g/cm'));
    console.log('Resources with socket:', wsResources);
  }
  
  // Try to find WebSocket instances
  console.log('Checking window for WebSocket references...');
  
  // Look for any WebSocket-related objects
  const socketKeys = Object.keys(window).filter(k => 
    k.toLowerCase().includes('socket') || 
    k.toLowerCase().includes('ws') ||
    k.toLowerCase().includes('websocket')
  );
  console.log('Socket-related keys in window:', socketKeys);
  
  // Check if there's a way to list active WebSocket connections
  console.log('\n%c💡 Tips:', 'color: #ff0; font-weight: bold;');
  console.log('1. Navigate to: https://bc.game/game/crash');
  console.log('2. Wait for the game to fully load');
  console.log('3. Check Network tab → Filter by "WS"');
  console.log('4. Refresh the page to capture new connections');
  console.log('5. The WebSocket might connect after the game initializes');
  
  // Check localStorage for socket info
  console.log('\nChecking localStorage for socket configuration...');
  for (let i = 0; i < localStorage.length; i++) {
    const key = localStorage.key(i);
    const val = localStorage.getItem(key);
    if (key.includes('socket') || key.includes('game') || (val && (val.includes('socketv4') || val.includes('/g/cm')))) {
      console.log(`Found in localStorage: ${key} = ${val.substring(0, 200)}`);
    }
  }
})();

