// Paste this entire code into Firefox Console (F12) to monitor WebSocket connections

(function() {
  console.log('%c🔌 WebSocket Monitor Starting...', 'color: #0f0; font-size: 14px; font-weight: bold;');
  
  const OriginalWebSocket = window.WebSocket;
  const messageLog = [];
  let messageCount = 0;
  
  window.WebSocket = function(...args) {
    const ws = new OriginalWebSocket(...args);
    const url = args[0];
    
    console.log('%c🔌 WebSocket Created:', 'color: #0ff; font-weight: bold;', url);
    
    if (url.includes('socketv4.bc.game') || url.includes('/g/cm')) {
      console.log('%c🎯 CRASH GAME SOCKET DETECTED!', 'color: #ff0; font-size: 16px; font-weight: bold; background: #000; padding: 5px;');
      
      ws.addEventListener('open', () => {
        console.log('%c✅ Socket Opened', 'color: #0f0; font-weight: bold;', url);
        messageLog.push({type: 'open', url, time: new Date()});
      });
      
      ws.addEventListener('close', (e) => {
        console.log('%c❌ Socket Closed', 'color: #f00; font-weight: bold;', `Code: ${e.code}, Reason: ${e.reason}`);
        messageLog.push({type: 'close', code: e.code, reason: e.reason, time: new Date()});
      });
      
      ws.addEventListener('error', (e) => {
        console.error('%c❌ Socket Error', 'color: #f00; font-weight: bold;', e);
        messageLog.push({type: 'error', error: e.toString(), time: new Date()});
      });
      
      ws.addEventListener('message', (e) => {
        messageCount++;
        const data = e.data;
        console.group(`%c📨 Message #${messageCount}`, 'color: #0ff; font-weight: bold;');
        console.log('Raw data:', data);
        
        try {
          const parsed = JSON.parse(data);
          console.log('%c📦 Parsed JSON:', 'color: #0f0; font-weight: bold;', parsed);
          
          // Check for game-specific data
          if (parsed.type || parsed.event || parsed.round || parsed.crash || parsed.seed || parsed.multiplier) {
            console.group('%c🎮 GAME DATA DETECTED!', 'color: #ff0; font-size: 14px; font-weight: bold; background: #000; padding: 3px;');
            console.log('Full data:', parsed);
            
            if (parsed.round) console.log('Round:', parsed.round);
            if (parsed.crash) console.log('Crash:', parsed.crash);
            if (parsed.multiplier) console.log('Multiplier:', parsed.multiplier);
            if (parsed.seed) console.log('Seed:', parsed.seed);
            if (parsed.hash) console.log('Hash:', parsed.hash);
            if (parsed.type) console.log('Type:', parsed.type);
            if (parsed.event) console.log('Event:', parsed.event);
            
            console.groupEnd();
            
            messageLog.push({
              type: 'game-data',
              data: parsed,
              time: new Date()
            });
          } else {
            messageLog.push({
              type: 'message',
              data: parsed,
              time: new Date()
            });
          }
        } catch(err) {
          console.log('%c📄 Raw (not JSON):', 'color: #888;', data.substring(0, 200));
          messageLog.push({
            type: 'raw',
            data: data.substring(0, 200),
            time: new Date()
          });
        }
        console.groupEnd();
      });
    } else {
      // Log other WebSocket connections too
      ws.addEventListener('message', (e) => {
        console.log('%c🔵 Other WebSocket:', 'color: #00f;', url, e.data.substring(0, 100));
      });
    }
    
    return ws;
  };
  
  // Create helper functions in global scope
  window.getWebSocketLog = function() {
    console.log('📋 WebSocket Message Log:', messageLog);
    console.log(`Total messages: ${messageCount}`);
    return messageLog;
  };
  
  window.clearWebSocketLog = function() {
    messageLog.length = 0;
    messageCount = 0;
    console.log('🗑️ Log cleared');
  };
  
  window.getLastMessages = function(count = 10) {
    const recent = messageLog.slice(-count);
    console.log(`📋 Last ${count} messages:`, recent);
    return recent;
  };
  
  window.findGameData = function() {
    const gameData = messageLog.filter(m => m.type === 'game-data');
    console.log('🎮 All game data messages:', gameData);
    return gameData;
  };
  
  console.log('%c✅ WebSocket Monitor Active!', 'color: #0f0; font-size: 14px; font-weight: bold;');
  console.log('%cAvailable commands:', 'color: #0ff; font-weight: bold;');
  console.log('  getWebSocketLog() - View all logged messages');
  console.log('  clearWebSocketLog() - Clear the log');
  console.log('  getLastMessages(10) - Get last N messages');
  console.log('  findGameData() - Find all game data messages');
  console.log('');
  console.log('%cRefresh the page to capture new WebSocket connections!', 'color: #ff0; font-weight: bold;');
})();

