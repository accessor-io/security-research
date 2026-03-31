// COMPLETE SOCKET.IO GAME DATA MONITOR - Just paste this entire code in console

(function() {
  console.log('%c🎮 BC.GAME CRASH MONITOR - ACTIVE', 'color: #0f0; font-size: 18px; font-weight: bold; background: #000; padding: 10px;');
  
  const OriginalWebSocket = window.WebSocket;
  const gameData = [];
  
  window.WebSocket = function(...args) {
    const ws = new OriginalWebSocket(...args);
    const url = args[0];
    
    if (url.includes('socket.io') && url.includes('socketv4.bc.game')) {
      console.log('%c✅ GAME SOCKET CONNECTED!', 'color: #0f0; font-size: 16px; font-weight: bold;');
      
      ws.addEventListener('message', (e) => {
        try {
          const data = e.data;
          const packetType = data[0];
          
          if (packetType === '2' || packetType === '4') { // EVENT or MESSAGE
            try {
              const payload = JSON.parse(data.substring(1));
              
              // Check for game data
              const checkData = (obj, path = '') => {
                if (!obj || typeof obj !== 'object') return;
                
                const keys = ['round', 'crash', 'multiplier', 'seed', 'hash', 'type', 'event', 'game'];
                for (const key of keys) {
                  if (obj[key] !== undefined) {
                    const fullPath = path ? `${path}.${key}` : key;
                    const value = obj[key];
                    
                    console.group(`%c🎮 ${fullPath.toUpperCase()}: ${value}`, 'color: #ff0; font-size: 14px; font-weight: bold; background: #000; padding: 5px;');
                    console.log('Full payload:', payload);
                    console.groupEnd();
                    
                    gameData.push({
                      field: fullPath,
                      value: value,
                      time: new Date(),
                      full: payload
                    });
                  }
                }
                
                if (obj.data) checkData(obj.data, path ? `${path}.data` : 'data');
                if (obj.payload) checkData(obj.payload, path ? `${path}.payload` : 'payload');
              };
              
              checkData(payload);
              
              // Also show all messages for debugging
              console.log('%c📨 Socket.IO Message', 'color: #0ff;', payload);
              
            } catch(parseErr) {
              console.log('Raw packet:', data);
            }
          }
        } catch(err) {
          console.log('Message:', e.data);
        }
      });
    }
    
    return ws;
  };
  
  // Show game data summary every 5 seconds
  setInterval(() => {
    if (gameData.length > 0) {
      console.log('%c📊 GAME DATA CAPTURED:', 'color: #0f0; font-weight: bold;', gameData.length, 'items');
      const latest = gameData.slice(-5);
      latest.forEach(item => {
        console.log(`  ${item.field}:`, item.value);
      });
    }
  }, 5000);
  
  // Export to window for manual inspection
  window.gameData = gameData;
  window.showGameData = function() {
    console.log('=== ALL GAME DATA ===');
    gameData.forEach((item, i) => {
      console.log(`${i + 1}. ${item.field}:`, item.value, `(${item.time.toLocaleTimeString()})`);
    });
    return gameData;
  };
  
  console.log('%c✅ Monitor ready! All game data will be logged automatically.', 'color: #0f0; font-weight: bold;');
  console.log('Run: showGameData() to see all captured data');
})();

