// Diagnostic script to see what messages are being sent
// Run this in the browser console on bc.game

(function() {
    const chartIframe = document.querySelector('iframe[src*="chart-iframe"]');
    if (!chartIframe) {
        console.error('Chart iframe not found');
        return;
    }
    
    const iframeWindow = chartIframe.contentWindow;
    const allMessages = [];
    
    // Hook into postMessage to catch outgoing messages
    const originalPostMessage = window.postMessage;
    window.postMessage = function(message, targetOrigin, transfer) {
        console.log('📤 POSTMESSAGE SENT:', {
            message: typeof message === 'string' ? JSON.parse(message) : message,
            targetOrigin: targetOrigin,
            to: targetOrigin === '*' ? 'ANYONE' : targetOrigin
        });
        return originalPostMessage.call(this, message, targetOrigin, transfer);
    };
    
    // Listen for all incoming messages
    const handler = (event) => {
        try {
            let data = event.data;
            if (typeof data === 'string') {
                try {
                    data = JSON.parse(data);
                } catch (e) {
                    // Keep as string
                }
            }
            
            const msgInfo = {
                time: new Date().toISOString(),
                source: event.source === iframeWindow ? 'IFRAME' : 'OTHER',
                origin: event.origin,
                targetOrigin: event.target === iframeWindow ? 'IFRAME' : 'OTHER',
                data: data,
                hasQuotes: (data && data.quotes) || (data && data.payload && data.payload.quotes),
                fullEvent: {
                    source: event.source,
                    origin: event.origin,
                    lastEventId: event.lastEventId
                }
            };
            
            allMessages.push(msgInfo);
            
            console.log('📨 MESSAGE RECEIVED:', {
                from: msgInfo.source,
                origin: msgInfo.origin,
                type: data && data.type ? data.type : 'unknown',
                hasQuotes: msgInfo.hasQuotes,
                data: data
            });
            
            if (msgInfo.hasQuotes) {
                const quotes = data.quotes || (data.payload && data.payload.quotes);
                console.log(`   ✅ FOUND ${quotes.length} QUOTES!`, quotes[0]);
            }
        } catch (e) {
            console.error('Error handling message:', e);
        }
    };
    
    window.addEventListener('message', handler, true);
    
    console.log('🔍 Message debugger started!');
    console.log('📋 Watching for all postMessage communication');
    console.log('💡 Interact with the chart to see messages');
    
    // Export to window
    window.chartMessageDebugger = {
        messages: allMessages,
        stop: () => {
            window.removeEventListener('message', handler, true);
            window.postMessage = originalPostMessage;
            console.log('Debugger stopped. Total messages:', allMessages.length);
        },
        getMessages: () => allMessages,
        getQuotes: () => {
            const quotes = [];
            allMessages.forEach(msg => {
                if (msg.data && msg.data.quotes) {
                    quotes.push(...msg.data.quotes);
                }
                if (msg.data && msg.data.payload && msg.data.payload.quotes) {
                    quotes.push(...msg.data.payload.quotes);
                }
            });
            return quotes;
        }
    };
    
    setTimeout(() => {
        console.log(`\n📊 Summary after 10 seconds:`);
        console.log(`   Total messages: ${allMessages.length}`);
        const withQuotes = allMessages.filter(m => m.hasQuotes);
        console.log(`   Messages with quotes: ${withQuotes.length}`);
        if (withQuotes.length > 0) {
            console.log('   Messages with quotes:', withQuotes);
        }
    }, 10000);
})();

