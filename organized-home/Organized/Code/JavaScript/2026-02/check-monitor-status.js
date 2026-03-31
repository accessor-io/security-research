// Quick check if Socket.IO monitor is active and what connections exist

console.log('%c📊 MONITOR STATUS CHECK', 'color: #0ff; font-size: 16px; font-weight: bold; background: #000; padding: 10px;');

// Check if Socket.IO monitor is active
if (typeof window.getSocketIOLog === 'function') {
  console.log('%c✅ Socket.IO Monitor is ACTIVE', 'color: #0f0; font-weight: bold;');
  
  const log = window.getSocketIOLog();
  if (log && log.length > 0) {
    console.log(`%c📨 Found ${log.length} logged messages!`, 'color: #0f0; font-weight: bold;');
    
    const gameData = log.filter(m => m.type === 'game-data');
    if (gameData.length > 0) {
      console.log(`%c🎮 Found ${gameData.length} game data messages!`, 'color: #ff0; font-weight: bold;');
      console.log('Run: findSocketIOGameData() to see them');
    }
    
    const connections = log.filter(m => m.type === 'connect');
    if (connections.length > 0) {
      console.log(`%c🔌 Found ${connections.length} Socket.IO connection(s)`, 'color: #0f0; font-weight: bold;');
      connections.forEach((conn, i) => {
        console.log(`  Connection ${i + 1}:`, conn.url);
      });
    }
  } else {
    console.log('%c⚠️ No Socket.IO messages captured yet', 'color: #ff0; font-weight: bold;');
    console.log('The monitor is waiting for Socket.IO connections...');
  }
} else {
  console.log('%c❌ Socket.IO Monitor NOT active!', 'color: #f00; font-weight: bold;');
  console.log('Please paste the Socket.IO monitor code from: console-socketio-monitor.js');
}

// Check current URL
console.log('\n%c📍 CURRENT PAGE:', 'color: #0ff; font-weight: bold;');
console.log('URL:', window.location.href);

// Check for Socket.IO client library
if (window.io || window.socket || window.socketio) {
  console.log('\n%c🔍 Found Socket.IO client:', 'color: #0f0; font-weight: bold;');
  if (window.io) console.log('  window.io exists');
  if (window.socket) console.log('  window.socket exists');
  if (window.socketio) console.log('  window.socketio exists');
} else {
  console.log('\n%c⚠️ No global Socket.IO client found', 'color: #ff0; font-weight: bold;');
  console.log('Socket.IO might be loaded as a module');
}

// Check Network tab instructions
console.log('\n%c💡 NEXT STEPS:', 'color: #0ff; font-weight: bold;');
console.log('1. Open Network tab → Filter by "WS"');
console.log('2. Look for: socketv4.bc.game/socket.io');
console.log('3. Wait for a game round to start');
console.log('4. The Socket.IO connection might happen when:');
console.log('   - Round begins');
console.log('   - Game initializes');
console.log('   - You place a bet');

