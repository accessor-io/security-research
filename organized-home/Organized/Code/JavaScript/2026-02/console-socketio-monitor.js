// Socket.IO WebSocket Monitor - Paste this in console

(function() {
  console.log('%c🔌 Socket.IO Monitor Starting...', 'color: #0f0; font-size: 14px; font-weight: bold;');
  
  const OriginalWebSocket = window.WebSocket;
  const messageLog = [];
  let messageCount = 0;
  
  window.WebSocket = function(...args) {
    const ws = new OriginalWebSocket(...args);
    const url = args[0];
    
    // Check if it's Socket.IO connection
    if (url.includes('socket.io') && url.includes('socketv4.bc.game')) {
      console.log('%c🎯 SOCKET.IO CONNECTION DETECTED!', 'color: #ff0; font-size: 16px; font-weight: bold; background: #000; padding: 5px;');
      console.log('%c🔗 Full URL:', 'color: #0ff; font-weight: bold;', url);
      
      // Parse Socket.IO URL parameters
      try {
        const urlObj = new URL(url);
        console.log('  EIO Version:', urlObj.searchParams.get('EIO'));
        console.log('  Transport:', urlObj.searchParams.get('transport'));
        console.log('  Auth param (p):', urlObj.searchParams.get('p'));
        console.log('  Auth param (t):', urlObj.searchParams.get('t'));
      } catch(e) {}
      
      ws.addEventListener('open', () => {
        console.log('%c✅ Socket.IO Connected', 'color: #0f0; font-weight: bold;');
        messageLog.push({type: 'connect', url, time: new Date()});
      });
      
      ws.addEventListener('close', (e) => {
        console.log('%c❌ Socket.IO Closed', 'color: #f00; font-weight: bold;', `Code: ${e.code}, Reason: ${e.reason}`);
        messageLog.push({type: 'disconnect', code: e.code, reason: e.reason, time: new Date()});
      });
      
      ws.addEventListener('error', (e) => {
        console.error('%c❌ Socket.IO Error', 'color: #f00; font-weight: bold;', e);
        messageLog.push({type: 'error', error: e.toString(), time: new Date()});
      });
      
      ws.addEventListener('message', (e) => {
        messageCount++;
        const data = e.data;
        
        console.group(`%c📨 Socket.IO Message #${messageCount}`, 'color: #0ff; font-weight: bold;');
        console.log('Raw data:', data);
        
        // Socket.IO uses a packet format: 
        // Packet types: 0=open, 1=close, 2=ping, 3=pong, 4=message, 5=upgrade, 6=noop
        // Format: [packet type][data]
        
        try {
          // Try to parse Socket.IO packet
          const packetType = data[0];
          const packetTypes = {
            '0': 'CONNECT',
            '1': 'DISCONNECT', 
            '2': 'EVENT',
            '3': 'ACK',
            '4': 'ERROR',
            '5': 'BINARY_EVENT',
            '6': 'BINARY_ACK'
          };
          
          if (packetType && packetTypes[packetType]) {
            console.log('%c📦 Packet Type:', 'color: #0f0; font-weight: bold;', packetTypes[packetType], `(${packetType})`);
            
            // Try to parse the payload (usually JSON after packet type)
            try {
              const payload = JSON.parse(data.substring(1));
              console.log('%c📦 Payload:', 'color: #0f0; font-weight: bold;', payload);
              
              // Check for game data
              if (payload && (payload.round || payload.crash || payload.multiplier || payload.seed || payload.hash || 
                  payload.event || payload.type || payload.data)) {
                console.group('%c🎮 GAME DATA DETECTED!', 'color: #ff0; font-size: 14px; font-weight: bold; background: #000; padding: 3px;');
                console.log('Full payload:', payload);
                
                if (payload.round) console.log('🎲 Round:', payload.round);
                if (payload.crash) console.log('💥 Crash:', payload.crash);
                if (payload.multiplier) console.log('📈 Multiplier:', payload.multiplier);
                if (payload.seed) console.log('🔑 Seed:', payload.seed);
                if (payload.hash) console.log('🔐 Hash:', payload.hash);
                if (payload.type) console.log('📋 Type:', payload.type);
                if (payload.event) console.log('🎯 Event:', payload.event);
                if (payload.data) {
                  console.log('📦 Data:', payload.data);
                  // Check nested data
                  if (payload.data.round || payload.data.crash || payload.data.multiplier || payload.data.seed) {
                    console.log('%c🎮 NESTED GAME DATA!', 'color: #ff0; font-weight: bold;');
                    console.log('  Round:', payload.data.round);
                    console.log('  Crash:', payload.data.crash);
                    console.log('  Multiplier:', payload.data.multiplier);
                    console.log('  Seed:', payload.data.seed);
                  }
                }
                
                console.groupEnd();
                
                messageLog.push({
                  type: 'game-data',
                  packetType: packetTypes[packetType],
                  data: payload,
                  time: new Date()
                });
              } else {
                messageLog.push({
                  type: 'message',
                  packetType: packetTypes[packetType],
                  data: payload,
                  time: new Date()
                });
              }
            } catch(parseErr) {
              console.log('%c📄 Raw payload (not JSON):', 'color: #888;', data.substring(1, 200));
              messageLog.push({
                type: 'raw',
                packetType: packetTypes[packetType],
                data: data.substring(1, 200),
                time: new Date()
              });
            }
          } else {
            // Not Socket.IO packet format, try regular JSON
            const parsed = JSON.parse(data);
            console.log('%c📦 Parsed JSON:', 'color: #0f0; font-weight: bold;', parsed);
            messageLog.push({type: 'message', data: parsed, time: new Date()});
          }
        } catch(err) {
          console.log('%c📄 Raw message (not JSON/packet):', 'color: #888;', data.substring(0, 200));
          messageLog.push({type: 'raw', data: data.substring(0, 200), time: new Date()});
        }
        console.groupEnd();
      });
    } else {
      // Other WebSocket connections
      console.log('%c🔵 Other WebSocket:', 'color: #00f;', url);
    }
    
    return ws;
  };
  
  // Helper functions
  window.getSocketIOLog = function() {
    console.log('📋 Socket.IO Message Log:', messageLog);
    console.log(`Total messages: ${messageCount}`);
    return messageLog;
  };
  
  window.clearSocketIOLog = function() {
    messageLog.length = 0;
    messageCount = 0;
    console.log('🗑️ Log cleared');
  };
  
  window.getLastSocketIOMessages = function(count = 10) {
    const recent = messageLog.slice(-count);
    console.log(`📋 Last ${count} messages:`, recent);
    return recent;
  };
  
  window.findSocketIOGameData = function() {
    const gameData = messageLog.filter(m => m.type === 'game-data');
    console.log('🎮 All game data messages:', gameData);
    return gameData;
  };
  
  console.log('%c✅ Socket.IO Monitor Active!', 'color: #0f0; font-size: 14px; font-weight: bold;');
  console.log('%cAvailable commands:', 'color: #0ff; font-weight: bold;');
  console.log('  getSocketIOLog() - View all logged messages');
  console.log('  clearSocketIOLog() - Clear the log');
  console.log('  getLastSocketIOMessages(10) - Get last N messages');
  console.log('  findSocketIOGameData() - Find all game data messages');
  console.log('');
  console.log('%cRefresh the page to capture Socket.IO connections!', 'color: #ff0; font-weight: bold;');
})();

