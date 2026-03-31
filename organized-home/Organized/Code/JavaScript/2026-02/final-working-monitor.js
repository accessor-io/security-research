// FINAL WORKING MONITOR - Paste this and refresh

(function() {
  console.log('%c🎮 MONITOR STARTING', 'color: #0f0; font-size: 20px; font-weight: bold;');
  
  const OriginalWebSocket = window.WebSocket;
  let allMessages = [];
  
  window.WebSocket = function(...args) {
    const ws = new OriginalWebSocket(...args);
    const url = args[0];
    
    console.log('WebSocket created:', url);
    
    if (url.includes('socket.io') && url.includes('socketv4.bc.game')) {
      console.log('%c✅ GAME SOCKET FOUND!', 'color: #0f0; font-size: 16px; font-weight: bold; background: #000; padding: 10px;');
      
      ws.addEventListener('open', () => {
        console.log('%c✅ CONNECTED!', 'color: #0f0; font-size: 14px; font-weight: bold;');
      });
      
      ws.addEventListener('message', (e) => {
        allMessages.push({
          raw: e.data,
          time: new Date().toLocaleTimeString()
        });
        
        console.log('%c📨 MESSAGE:', 'color: #0ff; font-weight: bold;', e.data);
        
        // Parse Socket.IO packet
        const data = e.data;
        const packetType = data[0];
        
        if (packetType === '0') {
          console.log('%c📦 PACKET: CONNECT', 'color: #0f0;');
        } else if (packetType === '2') {
          console.log('%c📦 PACKET: EVENT', 'color: #ff0; font-weight: bold;');
          try {
            const payload = JSON.parse(data.substring(1));
            console.log('EVENT DATA:', payload);
            console.log('FULL:', JSON.stringify(payload, null, 2));
            
            // Deep search for game data
            const search = (obj, depth = 0) => {
              if (depth > 10 || !obj) return;
              if (typeof obj === 'object') {
                Object.keys(obj).forEach(key => {
                  const val = obj[key];
                  if (['round', 'crash', 'multiplier', 'seed', 'hash'].includes(key.toLowerCase())) {
                    console.log(`%c🎮 FOUND: ${key} = ${val}`, 'color: #ff0; font-size: 14px; font-weight: bold; background: #000; padding: 5px;');
                  }
                  if (typeof val === 'object') search(val, depth + 1);
                });
              }
            };
            search(payload);
          } catch(e) {
            console.log('Parse error:', e);
          }
        } else if (packetType === '3') {
          console.log('%c📦 PACKET: ACK', 'color: #888;');
        } else if (packetType === '4') {
          console.log('%c📦 PACKET: ERROR', 'color: #f00;');
          try {
            console.log('ERROR:', JSON.parse(data.substring(1)));
          } catch(e) {}
        } else if (packetType === '6') {
          console.log('%c📦 PACKET: NOOP', 'color: #888;');
        } else {
          console.log('%c📦 PACKET TYPE:', packetType, 'color: #888;');
        }
      });
    }
    
    return ws;
  };
  
  window.showAll = function() {
    console.log('=== ALL MESSAGES ===');
    allMessages.forEach((m, i) => {
      console.log(`${i + 1}. [${m.time}]`, m.raw);
    });
    return allMessages;
  };
  
  console.log('%c✅ MONITOR READY - Refresh page now!', 'color: #0f0; font-size: 14px; font-weight: bold;');
  console.log('Run: showAll() to see all messages');
})();

