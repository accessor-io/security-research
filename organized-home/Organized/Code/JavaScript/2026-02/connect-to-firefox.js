/**
 * Connect to an already-running Firefox browser instance
 * 
 * Prerequisites:
 * 1. Start Firefox with: firefox --start-debugger-server=9222
 * 2. Manually log into bc.game in that browser
 * 3. Navigate to https://bc.game/game/crash
 * 4. Run this script: node connect-to-firefox.js
 * 
 * OR if Firefox is already open:
 * 1. Go to about:config in Firefox
 * 2. Set devtools.debugger.remote-enabled = true
 * 3. Set devtools.debugger.remote-port = 9222
 * 4. Restart Firefox (or enable via DevTools settings)
 */

const { firefox } = require('playwright');

async function connectToFirefox() {
  try {
    console.log('Connecting to Firefox at http://localhost:9222...');
    
    // Connect to existing Firefox via CDP
    const browser = await firefox.connectOverCDP('http://localhost:9222');
    
    console.log('Connected! Finding bc.game page...');
    
    // Get all contexts (Firefox can have multiple contexts)
    const contexts = browser.contexts();
    
    if (contexts.length === 0) {
      console.log('No browser contexts found.');
      await browser.close();
      return;
    }
    
    // Find bc.game page in any context
    let bcGamePage = null;
    for (const context of contexts) {
      const pages = context.pages();
      bcGamePage = pages.find(p => p.url().includes('bc.game'));
      if (bcGamePage) break;
    }
    
    if (!bcGamePage) {
      console.log('No bc.game page found. Available pages:');
      contexts.forEach((ctx, ctxIdx) => {
        ctx.pages().forEach((p, pIdx) => {
          console.log(`  Context ${ctxIdx}, Page ${pIdx}: ${p.url()}`);
        });
      });
      await browser.close();
      return;
    }
    
    console.log(`Found page: ${bcGamePage.url()}`);
    
    // Inject WebSocket monitoring code
    await bcGamePage.evaluate(() => {
      console.log('Injecting WebSocket monitor...');
      
      const OriginalWebSocket = window.WebSocket;
      window.WebSocket = function(...args) {
        const ws = new OriginalWebSocket(...args);
        const url = args[0];
        
        if (url.includes('socketv4.bc.game')) {
          console.log('🔌 WebSocket connection detected:', url);
          
          ws.addEventListener('open', () => {
            console.log('✅ Socket opened:', url);
          });
          
          ws.addEventListener('close', (e) => {
            console.log('❌ Socket closed:', e.code, e.reason);
          });
          
          ws.addEventListener('error', (e) => {
            console.error('❌ Socket error:', e);
          });
          
          ws.addEventListener('message', (e) => {
            console.log('📨 Socket message received:', e.data);
            try {
              const data = JSON.parse(e.data);
              console.log('📦 Parsed JSON:', JSON.stringify(data, null, 2));
            } catch(err) {
              console.log('📄 Raw message (not JSON):', e.data.substring(0, 200));
            }
          });
        }
        
        return ws;
      };
    });
    
    // Monitor console messages
    bcGamePage.on('console', msg => {
      console.log(`[Browser Console] ${msg.type()}: ${msg.text()}`);
    });
    
    // Monitor network requests
    bcGamePage.on('request', request => {
      const url = request.url();
      if (url.includes('socketv4') || url.includes('api/game') || url.includes('/g/cm')) {
        console.log(`🌐 Request: ${request.method()} ${url}`);
      }
    });
    
    // Monitor responses
    bcGamePage.on('response', async response => {
      const url = response.url();
      if (url.includes('socketv4') || url.includes('api/game') || url.includes('/g/cm')) {
        try {
          const text = await response.text();
          console.log(`📥 Response [${response.status()}]: ${url}`);
          if (text.length < 500) {
            console.log(`   Body: ${text}`);
          } else {
            console.log(`   Body (first 500 chars): ${text.substring(0, 500)}`);
          }
        } catch(e) {
          console.log(`📥 Response [${response.status()}]: ${url} (could not read body)`);
        }
      }
    });
    
    console.log('✅ Monitoring active! WebSocket connections and messages will be logged.');
    console.log('Press Ctrl+C to stop...');
    
    // Keep script running
    process.on('SIGINT', async () => {
      console.log('\nDisconnecting...');
      await browser.close();
      process.exit(0);
    });
    
  } catch (error) {
    console.error('Error:', error.message);
    console.error('\nMake sure Firefox is running with remote debugging enabled:');
    console.error('  firefox --start-debugger-server=9222');
    console.error('\nOr enable in about:config:');
    console.error('  devtools.debugger.remote-enabled = true');
    console.error('  devtools.debugger.remote-port = 9222');
    process.exit(1);
  }
}

connectToFirefox();

