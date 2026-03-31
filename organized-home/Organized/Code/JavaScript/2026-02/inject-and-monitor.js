// Connect to Firefox and inject Socket.IO monitor

const CDP = require('chrome-remote-interface');

async function injectMonitor() {
  try {
    console.log('🔌 Connecting to Firefox...');
    const client = await CDP({port: 9222, host: 'localhost'});
    const {Runtime, Page} = client;
    
    console.log('✅ Connected! Finding bc.game page...');
    
    await Runtime.enable();
    await Page.enable();
    
    // Get all pages
    const {result} = await Runtime.evaluate({
      expression: `Array.from(window.location.href)`
    });
    
    // Find bc.game page by navigating to it
    const pages = await Page.getResourceTree();
    console.log('Pages available:', pages);
    
    // Inject monitor code
    const monitorCode = `
      (function() {
        console.log('🎮 MONITOR INJECTED!');
        const OriginalWebSocket = window.WebSocket;
        let allMessages = [];
        
        window.WebSocket = function(...args) {
          const ws = new OriginalWebSocket(...args);
          const url = args[0];
          
          if (url.includes('socket.io') && url.includes('socketv4.bc.game')) {
            console.log('✅ GAME SOCKET FOUND!');
            
            ws.addEventListener('message', (e) => {
              allMessages.push({raw: e.data, time: new Date().toLocaleTimeString()});
              console.log('📨 MESSAGE:', e.data);
              
              const data = e.data;
              const packetType = data[0];
              
              if (packetType === '2') {
                console.log('📦 EVENT PACKET');
                try {
                  const payload = JSON.parse(data.substring(1));
                  console.log('EVENT:', JSON.stringify(payload, null, 2));
                  
                  const search = (obj, depth = 0) => {
                    if (depth > 10 || !obj) return;
                    if (typeof obj === 'object') {
                      Object.keys(obj).forEach(key => {
                        const val = obj[key];
                        if (['round', 'crash', 'multiplier', 'seed', 'hash'].includes(key.toLowerCase())) {
                          console.log('🎮 FOUND:', key, '=', val);
                        }
                        if (typeof val === 'object') search(val, depth + 1);
                      });
                    }
                  };
                  search(payload);
                } catch(e) {}
              }
            });
          }
          return ws;
        };
        
        window.showAll = function() {
          console.log('All messages:', allMessages);
          return allMessages;
        };
        
        console.log('✅ Monitor active!');
      })();
    `;
    
    // Inject into all pages
    await Runtime.evaluate({expression: monitorCode});
    console.log('✅ Monitor code injected!');
    
    // Monitor console output
    Runtime.consoleAPICalled((params) => {
      const args = params.args.map(a => {
        if (a.type === 'string') return a.value;
        if (a.type === 'number') return String(a.value);
        return JSON.stringify(a.value);
      }).join(' ');
      console.log(`[Browser Console ${params.type}]:`, args);
    });
    
    console.log('✅ Monitoring active! Watching for Socket.IO messages...');
    console.log('All console messages will be displayed here.');
    
    // Keep alive
    process.on('SIGINT', async () => {
      await client.close();
      process.exit(0);
    });
    
  } catch (error) {
    console.error('❌ Error:', error.message);
    if (error.message.includes('ECONNREFUSED')) {
      console.log('Firefox remote debugging not accessible. Make sure:');
      console.log('1. Firefox is running with: firefox --start-debugger-server=9222');
      console.log('2. You are logged into bc.game');
    }
  }
}

injectMonitor();

