// Simple check - paste this in console

console.log('Checking Socket.IO monitor...');

// Check if monitor is active
if (typeof getSocketIOLog === 'function') {
  console.log('✅ Monitor is active!');
  try {
    const messages = getSocketIOLog();
    console.log('Messages found:', messages.length);
    if (messages.length > 0) {
      console.log('Messages:', messages);
    } else {
      console.log('No messages captured yet. Wait for game activity.');
    }
  } catch(e) {
    console.error('Error:', e.message);
  }
} else if (typeof window.getSocketIOLog === 'function') {
  console.log('✅ Monitor is active (window.getSocketIOLog)!');
  try {
    const messages = window.getSocketIOLog();
    console.log('Messages found:', messages.length);
    if (messages.length > 0) {
      console.log('Messages:', messages);
    } else {
      console.log('No messages captured yet. Wait for game activity.');
    }
  } catch(e) {
    console.error('Error:', e.message);
  }
} else {
  console.log('❌ Socket.IO monitor NOT active!');
  console.log('You need to paste the Socket.IO monitor code first.');
  console.log('Check the file: console-socketio-monitor.js');
}

