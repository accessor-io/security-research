// Extract game data from Socket.IO messages

console.log('%c🎮 EXTRACTING GAME DATA', 'color: #0ff; font-size: 16px; font-weight: bold; background: #000; padding: 10px;');

if (typeof window.getSocketIOLog !== 'function') {
  console.error('❌ Socket.IO monitor not active! Paste the monitor code first.');
  return;
}

const log = window.getSocketIOLog();
console.log(`Total messages captured: ${log.length}`);

if (log.length === 0) {
  console.log('⚠️ No messages captured yet. Wait for game activity.');
  return;
}

// Find all game data
const gameData = log.filter(m => m.type === 'game-data');
const connections = log.filter(m => m.type === 'connect');
const allMessages = log.filter(m => m.type === 'message' || m.type === 'game-data');

console.log('\n%c📊 SUMMARY:', 'color: #0ff; font-weight: bold;');
console.log(`  Connections: ${connections.length}`);
console.log(`  Total messages: ${allMessages.length}`);
console.log(`  Game data messages: ${gameData.length}`);

if (gameData.length > 0) {
  console.log('\n%c🎮 GAME DATA FOUND:', 'color: #ff0; font-size: 14px; font-weight: bold;');
  gameData.forEach((msg, i) => {
    console.group(`Game Data Message ${i + 1}:`);
    console.log('Time:', msg.time);
    console.log('Packet Type:', msg.packetType);
    console.log('Data:', msg.data);
    
    // Extract specific game fields
    if (msg.data) {
      const d = msg.data;
      if (d.round) console.log('  🎲 Round:', d.round);
      if (d.crash) console.log('  💥 Crash:', d.crash);
      if (d.multiplier) console.log('  📈 Multiplier:', d.multiplier);
      if (d.seed) console.log('  🔑 Seed:', d.seed);
      if (d.hash) console.log('  🔐 Hash:', d.hash);
      if (d.type) console.log('  📋 Type:', d.type);
      if (d.event) console.log('  🎯 Event:', d.event);
      
      // Check nested data
      if (d.data) {
        const nested = d.data;
        if (nested.round || nested.crash || nested.multiplier || nested.seed) {
          console.log('  📦 Nested Data:', nested);
          if (nested.round) console.log('    Round:', nested.round);
          if (nested.crash) console.log('    Crash:', nested.crash);
          if (nested.multiplier) console.log('    Multiplier:', nested.multiplier);
          if (nested.seed) console.log('    Seed:', nested.seed);
        }
      }
    }
    console.groupEnd();
  });
}

// Show all messages
console.log('\n%c📨 ALL MESSAGES:', 'color: #0ff; font-weight: bold;');
allMessages.forEach((msg, i) => {
  console.log(`Message ${i + 1} [${msg.type}]:`, msg.data || msg);
});

// Export to variable
window.gameDataExtracted = {
  total: log.length,
  gameData: gameData,
  connections: connections,
  allMessages: allMessages
};

console.log('\n%c✅ Data exported to: window.gameDataExtracted', 'color: #0f0; font-weight: bold;');
console.log('Access it with: window.gameDataExtracted');

