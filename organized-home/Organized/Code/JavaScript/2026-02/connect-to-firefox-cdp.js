/**
 * Connect to Firefox using Chrome DevTools Protocol (CDP)
 * Alternative method using chrome-remote-interface
 * 
 * Install: npm install chrome-remote-interface
 */

const CDP = require('chrome-remote-interface');

async function connectToFirefoxCDP() {
  try {
    console.log('Connecting to Firefox at localhost:9222...');
    
    const client = await CDP({port: 9222, host: 'localhost'});
    const {Network, Runtime, Page, Log} = client;
    
    console.log('Connected to Firefox!');
    
    // Enable domains
    await Network.enable();
    await Page.enable();
    await Runtime.enable();
    await Log.enable();
    
    // Monitor WebSocket frames
    Network.webSocketFrameReceived((params) => {
      const data = params.response.payloadData;
      const url = params.response.requestId;
      console.log('📨 WebSocket received:', data);
      try {
        const parsed = JSON.parse(data);
        console.log('📦 Parsed:', JSON.stringify(parsed, null, 2));
      } catch(e) {
        console.log('📄 Raw:', data.substring(0, 200));
      }
    });
    
    Network.webSocketFrameSent((params) => {
      const data = params.response.payloadData;
      console.log('📤 WebSocket sent:', data);
    });
    
    // Monitor WebSocket connection events
    Network.webSocketCreated((params) => {
      console.log('🔌 WebSocket created:', params.url);
    });
    
    Network.webSocketClosed((params) => {
      console.log('❌ WebSocket closed:', params.requestId);
    });
    
    // Monitor network requests
    Network.requestWillBeSent((params) => {
      const url = params.request.url;
      if (url.includes('socketv4') || url.includes('api/game') || url.includes('/g/cm')) {
        console.log('🌐 Request:', params.request.method, url);
      }
    });
    
    // Monitor responses
    Network.responseReceived((params) => {
      const url = params.response.url;
      if (url.includes('socketv4') || url.includes('api/game') || url.includes('/g/cm')) {
        console.log('📥 Response:', params.response.status, url);
      }
    });
    
    // Monitor console messages
    Runtime.consoleAPICalled((params) => {
      const args = params.args.map(a => {
        if (a.type === 'string') return a.value;
        if (a.type === 'number') return a.value;
        return JSON.stringify(a.value);
      }).join(' ');
      console.log(`[Console ${params.type}]:`, args);
    });
    
    // Monitor logs
    Log.entryAdded((params) => {
      console.log(`[Log ${params.entry.level}]:`, params.entry.text);
    });
    
    console.log('✅ Monitoring active! WebSocket connections and messages will be logged.');
    console.log('Press Ctrl+C to stop...');
    
    // Keep script running
    process.on('SIGINT', async () => {
      console.log('\nDisconnecting...');
      await client.close();
      process.exit(0);
    });
    
  } catch (error) {
    console.error('Error:', error.message);
    console.error('\nMake sure Firefox is running with remote debugging:');
    console.error('  firefox --start-debugger-server=9222');
    process.exit(1);
  }
}

connectToFirefoxCDP();

