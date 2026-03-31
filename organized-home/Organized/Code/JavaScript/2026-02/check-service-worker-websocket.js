// Check if service worker is handling WebSocket or socket connections

console.log('%c🔍 CHECKING SERVICE WORKER FOR WEBSOCKET', 'color: #0ff; font-size: 16px; font-weight: bold; background: #000; padding: 10px;');

// Check if service worker is registered
if ('serviceWorker' in navigator) {
  console.log('✅ Service Worker API available');
  
  navigator.serviceWorker.getRegistrations().then(registrations => {
    console.log(`Found ${registrations.length} service worker registration(s)`);
    
    registrations.forEach((registration, i) => {
      console.log(`\nService Worker ${i + 1}:`);
      console.log('  Scope:', registration.scope);
      console.log('  Active:', registration.active ? registration.active.scriptURL : 'none');
      console.log('  Installing:', registration.installing ? registration.installing.scriptURL : 'none');
      console.log('  Waiting:', registration.waiting ? registration.waiting.scriptURL : 'none');
      
      // Check if it's the bc.game service worker
      if (registration.active && registration.active.scriptURL.includes('service-worker')) {
        console.log('%c  ⚠️ BC.GAME SERVICE WORKER FOUND!', 'color: #ff0; font-weight: bold;');
        console.log('  URL:', registration.active.scriptURL);
      }
    });
  }).catch(err => {
    console.error('Error getting service workers:', err);
  });
  
  // Listen for messages from service worker
  navigator.serviceWorker.addEventListener('message', event => {
    console.log('%c📨 Message from Service Worker:', 'color: #0f0; font-weight: bold;', event.data);
    if (event.data && (event.data.url && (event.data.url.includes('socket') || event.data.url.includes('/g/cm')))) {
      console.log('%c🎯 SOCKET-RELATED MESSAGE FROM SW!', 'color: #ff0; font-size: 14px; font-weight: bold;', event.data);
    }
  });
  
  console.log('✅ Listening for messages from service worker');
  
} else {
  console.log('❌ Service Worker API not available');
}

// Override service worker registration to intercept
const originalRegister = navigator.serviceWorker.register;
navigator.serviceWorker.register = function(...args) {
  console.log('%c📝 Service Worker Registration:', 'color: #0ff; font-weight: bold;', args[0]);
  const registration = originalRegister.apply(this, args);
  registration.then(reg => {
    console.log('  Registered:', reg.scope);
    if (reg.active) {
      console.log('  Active SW:', reg.active.scriptURL);
    }
  });
  return registration;
};

// Check for iframes that might have WebSocket
console.log('\n%c🔍 CHECKING IFRAMES:', 'color: #ff0; font-weight: bold;');
const iframes = document.querySelectorAll('iframe');
console.log(`Found ${iframes.length} iframes`);
iframes.forEach((iframe, i) => {
  try {
    const src = iframe.src || iframe.getAttribute('src') || 'no src';
    console.log(`  Iframe ${i}:`, src.substring(0, 100));
    
    // Try to access iframe content (may fail due to cross-origin)
    try {
      const iframeDoc = iframe.contentDocument || iframe.contentWindow.document;
      console.log(`    ↳ Can access iframe content`);
      
      // Check for WebSocket in iframe
      const iframeWs = iframeDoc.defaultView?.WebSocket;
      if (iframeWs) {
        console.log(`    ↳ ⚠️ Iframe has WebSocket API!`);
      }
    } catch(e) {
      console.log(`    ↳ Cross-origin iframe (cannot access content)`);
    }
  } catch(e) {
    console.log(`  Iframe ${i}: [error accessing]`);
  }
});

// Check for Shared Workers or Web Workers
console.log('\n%c🔍 CHECKING WORKERS:', 'color: #ff0; font-weight: bold;');
if (typeof SharedWorker !== 'undefined') {
  console.log('✅ SharedWorker API available');
} else {
  console.log('❌ SharedWorker API not available');
}

if (typeof Worker !== 'undefined') {
  console.log('✅ Web Worker API available');
} else {
  console.log('❌ Web Worker API not available');
}

// Monitor fetch requests that might be intercepted by service worker
const originalFetch = window.fetch;
window.fetch = function(...args) {
  const url = args[0];
  if (typeof url === 'string' && (url.includes('socketv4') || url.includes('/g/cm') || url.includes('/api/game/crash'))) {
    console.log('%c📡 FETCH (may be intercepted by SW):', 'color: #0f0; font-weight: bold;', url);
  }
  return originalFetch.apply(this, args);
};

console.log('✅ Monitoring fetch requests (service worker may intercept)');

// Check if WebSocket is being created in a different way
console.log('\n%c💡 NOTES:', 'color: #0ff; font-weight: bold;');
console.log('1. Service workers typically do NOT handle WebSocket connections directly');
console.log('2. WebSocket connections are usually created in the main thread or iframes');
console.log('3. The service worker might intercept API calls but not WebSocket');
console.log('4. Check Network tab → WS filter for actual WebSocket connections');
console.log('5. WebSocket might be in an iframe or game module');

