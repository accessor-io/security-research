/**
 * Connect to an already-running Chrome browser instance
 * 
 * Prerequisites:
 * 1. Start Chrome with: google-chrome --remote-debugging-port=9222 --user-data-dir="/tmp/chrome-debug"
 * 2. Manually log into bc.game in that browser
 * 3. Navigate to https://bc.game/game/crash
 * 4. Run this script: node connect-to-browser.js
 */

const puppeteer = require('puppeteer-core');

async function connectToBrowser() {
  try {
    // Connect to existing browser
    console.log('Connecting to browser at http://localhost:9222...');
    const browser = await puppeteer.connect({
      browserURL: 'http://localhost:9222',
      defaultViewport: null
    });
    
    console.log('Connected! Finding bc.game page...');
    
    // Get all pages
    const pages = await browser.pages();
    const bcGamePage = pages.find(p => p.url().includes('bc.game'));
    
    if (!bcGamePage) {
      console.log('No bc.game page found. Available pages:');
      pages.forEach((p, i) => console.log(`  ${i}: ${p.url()}`));
      await browser.disconnect();
      return;
    }
    
    console.log(`Found page: ${bcGamePage.url()}`);
    
    // Inject WebSocket monitoring code
    await bcGamePage.evaluateOnNewDocument(() => {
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
      await browser.disconnect();
      process.exit(0);
    });
    
  } catch (error) {
    console.error('Error:', error.message);
    console.error('\nMake sure Chrome is running with:');
    console.error('  google-chrome --remote-debugging-port=9222 --user-data-dir="/tmp/chrome-debug"');
    process.exit(1);
  }
}

connectToBrowser();

