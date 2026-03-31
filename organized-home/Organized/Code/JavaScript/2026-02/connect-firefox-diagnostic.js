/**
 * Diagnostic script to test Firefox remote debugging connection
 */

const { firefox } = require('playwright');
const http = require('http');

async function testConnection(port = 9222) {
  console.log(`Testing connection to port ${port}...`);
  
  // First test if the port is listening
  return new Promise((resolve) => {
    const req = http.get(`http://localhost:${port}/json/version`, (res) => {
      let data = '';
      res.on('data', chunk => data += chunk);
      res.on('end', () => {
        console.log(`✅ Port ${port} is responding!`);
        console.log(`Response:`, data);
        resolve(true);
      });
    });
    
    req.on('error', (err) => {
      console.log(`❌ Port ${port} is not accessible: ${err.message}`);
      resolve(false);
    });
    
    req.setTimeout(2000, () => {
      console.log(`❌ Port ${port} connection timeout`);
      req.destroy();
      resolve(false);
    });
  });
}

async function connectToFirefox(port = 9222) {
  try {
    // Test connection first
    const isAccessible = await testConnection(port);
    
    if (!isAccessible) {
      console.log('\n⚠️  Remote debugging is not accessible on port', port);
      console.log('\nTo enable remote debugging in Firefox:');
      console.log('1. Go to about:config');
      console.log('2. Set devtools.debugger.remote-enabled = true');
      console.log('3. Set devtools.debugger.remote-port =', port);
      console.log('4. Restart Firefox');
      console.log('\nOR start Firefox with:');
      console.log(`   firefox --start-debugger-server=${port}`);
      return;
    }
    
    console.log('\nAttempting to connect via Playwright...');
    const browser = await firefox.connectOverCDP(`http://localhost:${port}`);
    
    console.log('✅ Connected! Finding pages...');
    
    const contexts = browser.contexts();
    console.log(`Found ${contexts.length} context(s)`);
    
    let totalPages = 0;
    for (const context of contexts) {
      const pages = context.pages();
      totalPages += pages.length;
      console.log(`  Context has ${pages.length} page(s)`);
      
      for (const page of pages) {
        const url = page.url();
        console.log(`    - ${url}`);
        
        if (url.includes('bc.game')) {
          console.log(`\n🎯 Found bc.game page: ${url}`);
          
          // Inject monitoring
          await page.evaluate(() => {
            const OriginalWebSocket = window.WebSocket;
            window.WebSocket = function(...args) {
              const ws = new OriginalWebSocket(...args);
              const url = args[0];
              
              if (url.includes('socketv4.bc.game')) {
                console.log('🔌 WebSocket connection:', url);
                
                ws.addEventListener('open', () => console.log('✅ Socket opened'));
                ws.addEventListener('close', (e) => console.log('❌ Socket closed', e.code));
                ws.addEventListener('error', (e) => console.error('❌ Socket error', e));
                ws.addEventListener('message', (e) => {
                  console.log('📨 Message:', e.data);
                  try {
                    console.log('📦 Parsed:', JSON.parse(e.data));
                  } catch(e) {}
                });
              }
              return ws;
            };
          });
          
          // Monitor console
          page.on('console', msg => {
            console.log(`[CONSOLE] ${msg.type()}: ${msg.text()}`);
          });
          
          // Monitor network
          page.on('request', req => {
            const url = req.url();
            if (url.includes('socketv4') || url.includes('/g/cm')) {
              console.log(`🌐 REQ: ${req.method()} ${url}`);
            }
          });
          
          page.on('response', async res => {
            const url = res.url();
            if (url.includes('socketv4') || url.includes('/g/cm')) {
              console.log(`📥 RES: ${res.status()} ${url}`);
            }
          });
          
          console.log('✅ Monitoring active! Waiting for WebSocket connections...');
          console.log('Press Ctrl+C to stop.\n');
          
          // Keep running
          process.on('SIGINT', async () => {
            console.log('\nDisconnecting...');
            await browser.close();
            process.exit(0);
          });
          
          // Keep alive
          setInterval(() => {}, 1000);
          
          return;
        }
      }
    }
    
    if (totalPages === 0) {
      console.log('\n⚠️  No pages found. Please open a tab in Firefox.');
    } else {
      console.log('\n⚠️  bc.game page not found. Make sure you have bc.game open in Firefox.');
    }
    
    await browser.close();
    
  } catch (error) {
    console.error('\n❌ Connection error:', error.message);
    console.error('\nTroubleshooting:');
    console.error('1. Make sure Firefox has remote debugging enabled');
    console.error('2. Check if port', port, 'is correct');
    console.error('3. Try: firefox --start-debugger-server=' + port);
  }
}

// Try common ports
async function tryConnect() {
  const ports = [9222, 6000, 9223];
  
  for (const port of ports) {
    console.log(`\n${'='.repeat(50)}`);
    console.log(`Trying port ${port}...`);
    console.log('='.repeat(50));
    
    const connected = await testConnection(port);
    if (connected) {
      await connectToFirefox(port);
      return;
    }
  }
  
  console.log('\n❌ Could not connect to Firefox remote debugging on any port.');
  console.log('\nPlease enable remote debugging:');
  console.log('1. In Firefox: about:config');
  console.log('2. Set: devtools.debugger.remote-enabled = true');
  console.log('3. Set: devtools.debugger.remote-port = 9222');
  console.log('4. Restart Firefox');
}

tryConnect();

