// Inject monitor into Firefox via remote debugging

const { firefox } = require('playwright');

async function injectMonitor() {
  try {
    console.log('Connecting to Firefox...');
    const browser = await firefox.connectOverCDP('http://localhost:9222');
    
    const contexts = browser.contexts();
    let bcGamePage = null;
    
    for (const context of contexts) {
      const pages = context.pages();
      bcGamePage = pages.find(p => p.url().includes('bc.game'));
      if (bcGamePage) break;
    }
    
    if (!bcGamePage) {
      console.log('No bc.game page found');
      await browser.close();
      return;
    }
    
    console.log('Found page:', bcGamePage.url());
    
    // Inject monitoring code
    await bcGamePage.evaluate(() => {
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
                console.log('EVENT:', payload);
                
                const search = (obj, depth = 0) => {
                  if (depth > 10 || !obj) return;
                  if (typeof obj === 'object') {
                    Object.keys(obj).forEach(key => {
                      const val = obj[key];
                      if (['round', 'crash', 'multiplier', 'seed', 'hash'].includes(key.toLowerCase())) {
                        console.log(`🎮 ${key}:`, val);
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
      
      console.log('✅ Monitor injected!');
    });
    
    console.log('✅ Monitor injected successfully!');
    console.log('Monitoring console output...');
    
    bcGamePage.on('console', msg => {
      console.log(`[Browser] ${msg.text()}`);
    });
    
    // Keep connection alive
    setInterval(() => {}, 1000);
    
  } catch (error) {
    console.error('Error:', error.message);
    console.log('\nMake sure Firefox has remote debugging enabled:');
    console.log('1. Close Firefox');
    console.log('2. Start with: firefox --start-debugger-server=9222');
    console.log('3. Log into bc.game');
    console.log('4. Run this script again');
  }
}

injectMonitor();

