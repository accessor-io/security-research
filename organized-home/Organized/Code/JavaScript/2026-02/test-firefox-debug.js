const http = require('http');

console.log('Testing Firefox remote debugging connection...\n');

function testPort(port) {
  return new Promise((resolve) => {
    const req = http.get(`http://localhost:${port}/json/version`, {timeout: 2000}, (res) => {
      let data = '';
      res.on('data', chunk => data += chunk);
      res.on('end', () => {
        console.log(`✅ Port ${port} is working!`);
        console.log(`Response:`, JSON.parse(data));
        resolve(true);
      });
    });
    
    req.on('error', () => {
      console.log(`❌ Port ${port} is not accessible`);
      resolve(false);
    });
    
    req.on('timeout', () => {
      console.log(`❌ Port ${port} timed out`);
      req.destroy();
      resolve(false);
    });
  });
}

async function main() {
  console.log('Testing port 9222 (default)...');
  const works = await testPort(9222);
  
  if (!works) {
    console.log('\n⚠️  Remote debugging is not enabled or Firefox is using a different port.');
    console.log('\nTo enable:');
    console.log('1. In Firefox, type: about:config');
    console.log('2. Search for: devtools.debugger.remote-enabled');
    console.log('3. Set it to: true');
    console.log('4. Search for: devtools.debugger.remote-port');
    console.log('5. Set it to: 9222');
    console.log('6. RESTART Firefox');
    console.log('\nOr close Firefox and start it with:');
    console.log('   firefox --start-debugger-server=9222');
  } else {
    console.log('\n✅ Ready to connect! Run:');
    console.log('   node connect-firefox-diagnostic.js');
  }
}

main();
