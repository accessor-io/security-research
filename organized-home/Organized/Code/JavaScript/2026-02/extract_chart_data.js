// Script to extract precalculated OHLC data from ChartIQ chart iframe
// Works with: detrade.com, bc.game, and other sites using the ChartIQ iframe system
// Run this in the browser console while on the page with the chart loaded

(function() {
    // Find the chart iframe - wait for it to load
    let chartIframe = document.querySelector('iframe[src*="chart-iframe"]');
    
    if (!chartIframe) {
        console.warn('Chart iframe not found immediately. Waiting for it to load...');
        console.log('Looking for iframe with src containing "chart-iframe"');
        // Try to find it with different selectors
        const allIframes = document.querySelectorAll('iframe');
        console.log(`Found ${allIframes.length} iframes on page`);
        allIframes.forEach((iframe, idx) => {
            console.log(`  Iframe ${idx}: src="${iframe.src || iframe.getAttribute('src') || 'no src'}"`);
        });
        
        // Wait for iframe to appear
        const checkInterval = setInterval(() => {
            chartIframe = document.querySelector('iframe[src*="chart-iframe"]');
            if (chartIframe) {
                clearInterval(checkInterval);
                console.log('✓ Chart iframe found!');
                initializeExtractor();
            }
        }, 500);
        
        // Give up after 10 seconds
        setTimeout(() => {
            if (!chartIframe) {
                clearInterval(checkInterval);
                console.error('Chart iframe not found after 10 seconds. Make sure you are on the trading page.');
            }
        }, 10000);
        
        // Return early, initialization will happen when iframe is found
        if (!chartIframe) return;
    }
    
    function initializeExtractor() {

    // Access the iframe's window and ChartIQ instance
    const iframeWindow = chartIframe.contentWindow;
    const iframeSrc = chartIframe.src || chartIframe.getAttribute('src') || '';
    
    // Hook into iframe.contentWindow.postMessage to catch messages sent TO the iframe
    const originalIframePostMessage = iframeWindow.postMessage;
    let postMessageHookActive = false;
    
    function hookIframePostMessage() {
        if (postMessageHookActive) return;
        postMessageHookActive = true;
        
        // Override the iframe's postMessage receiver (we can't do this, but we can listen)
        // Actually, we need to hook the PARENT's call to iframe.contentWindow.postMessage
        // Save reference to original
        Object.defineProperty(chartIframe, 'contentWindow', {
            get: function() {
                const win = iframeWindow;
                if (!win._postMessageHooked) {
                    win._postMessageHooked = true;
                    const original = win.postMessage;
                    win.postMessage = function(message, targetOrigin, transfer) {
                        console.log('📥 Intercepted iframe.postMessage call');
                        // This won't work because we can't intercept this from parent
                        return original.apply(this, arguments);
                    };
                }
                return win;
            },
            configurable: true
        });
    }
    
    // Check if iframe is cross-origin
    let isCrossOrigin = false;
    try {
        // Try to access iframe document - will throw if cross-origin
        const test = iframeWindow.document;
        isCrossOrigin = false;
    } catch (e) {
        isCrossOrigin = true;
        console.warn('Cross-origin iframe detected. Direct access not available.');
        console.log('You need to inject the exporter script into the iframe. See instructions below.');
    }
    
    // Function to extract chart data
    function extractChartData() {
        if (isCrossOrigin) {
            console.error('Cannot access cross-origin iframe directly.');
            console.log('Please use detradeChartExtractor.request() or inject the exporter script.');
            return null;
        }
        
        try {
            // Access ChartIQ's internal data structure
            // The chart instance should be accessible via the iframe's global scope
            const chartContainer = iframeWindow.document.getElementById('chart-container');
            
            if (!chartContainer || !chartContainer.stxx) {
                console.error('Chart instance not found. Chart may not be fully loaded.');
                return null;
            }

            const stxx = chartContainer.stxx;
            const dataSegment = stxx.chart.dataSegment;
            
            if (!dataSegment || dataSegment.length === 0) {
                console.warn('No data available in chart');
                return [];
            }

            // Get current time for future detection
            const now = new Date().getTime();
            
            // Convert ChartIQ data format back to standard OHLC format
            const ohlcData = dataSegment
                .filter(quote => quote) // Filter out empty entries
                .map(quote => {
                    const quoteTime = quote.DT instanceof Date ? quote.DT.getTime() : new Date(quote.DT).getTime();
                    
                    // Check if this is a future tick
                    // ChartIQ may mark future ticks with a futureTick property or by having DT > now
                    const isFutureTick = quote.futureTick === true || 
                                        quote.futureTicks === true ||
                                        quoteTime > now;
                    
                    return {
                        // Convert timestamp
                        DT: quote.DT instanceof Date ? quote.DT.toISOString() : new Date(quote.DT).toISOString(),
                        timestamp: quoteTime,
                        
                        // Divide by 1000 to convert back from ChartIQ's internal format
                        Open: quote.Open ? quote.Open / 1000 : null,
                        High: quote.High ? quote.High / 1000 : null,
                        Low: quote.Low ? quote.Low / 1000 : null,
                        Close: quote.Close ? quote.Close / 1000 : null,
                        Last: quote.Last ? quote.Last / 1000 : null,
                        
                        // Volume (usually not multiplied)
                        Volume: quote.Volume || 0,
                        
                        // Additional ChartIQ fields
                        Bid: quote.Bid ? quote.Bid / 1000 : null,
                        Ask: quote.Ask ? quote.Ask / 1000 : null,
                        
                        // Future tick indicator
                        isFuture: isFutureTick,
                        secondsFromNow: isFutureTick ? Math.round((quoteTime - now) / 1000) : null
                    };
                });

            return ohlcData;
        } catch (error) {
            console.error('Error extracting chart data:', error);
            return null;
        }
    }

    // Method 1: Intercept existing postMessage communication
    let interceptedData = [];
    let messageInterceptor = null;
    let allMessages = [];
    
    function startInterceptingMessages(options = {}) {
        if (messageInterceptor) {
            console.log('Already intercepting. Use stopIntercepting() first to restart.');
            return;
        }
        
        const logAll = options.logAll || false;
        interceptedData = [];
        allMessages = [];
        
        messageInterceptor = (event) => {
            try {
                let message = null;
                if (typeof event.data === 'string') {
                    try {
                        message = JSON.parse(event.data);
                    } catch (e) {
                        // Not JSON, ignore
                        return;
                    }
                } else if (typeof event.data === 'object' && event.data !== null) {
                    message = event.data;
                } else {
                    // Not a message we care about
                    return;
                }
                
                // Debug: Log all messages to see what we're getting
                if (logAll) {
                    console.log('🔍 Raw message event:', {
                        source: event.source === iframeWindow ? 'IFRAME' : 'OTHER',
                        origin: event.origin,
                        data: message
                    });
                }
                
                // Determine message direction (we can't reliably check event.target for cross-origin)
                const isFromIframe = event.source === iframeWindow;
                const direction = isFromIframe ? 'from-iframe' : 'to-iframe';
                
                // Check if this message is related to chart data
                // Based on the chart source code:
                // - Requests FROM iframe: {type:"initial", payload:{symbol, start, end, params}}
                // - Responses TO iframe: {type:"initial", payload:{quotes: [...]}} OR just {quotes: [...]}
                // OR the parent might send: {quotes: [...]} directly (not wrapped)
                const hasQuotes = message.quotes && Array.isArray(message.quotes);
                const hasPayloadQuotes = message.payload && message.payload.quotes && Array.isArray(message.payload.quotes);
                const quotes = hasQuotes ? message.quotes : (hasPayloadQuotes ? message.payload.quotes : null);
                
                // Also check for nested data structures
                const hasDataQuotes = message.data && message.data.quotes && Array.isArray(message.data.quotes);
                const allQuotes = quotes || (hasDataQuotes ? message.data.quotes : null);
                
                // Check if this is a request (from iframe) or response (to iframe)
                const isRequest = isFromIframe && (message.type === 'initial' || message.type === 'pagination');
                const isResponse = !isFromIframe && (
                    message.type === 'initial' || 
                    message.type === 'pagination' ||
                    hasQuotes ||
                    hasPayloadQuotes ||
                    hasDataQuotes
                );
                
                const isChartMessage = isRequest || isResponse || message.type === 'draw' ||
                                      (message.data && Array.isArray(message.data));
                
                if (!isChartMessage) {
                    if (logAll && (message.type || message.quotes || message.payload)) {
                        console.log('⚠️ Not a chart message:', message.type || 'no type', direction);
                    }
                    return;
                }
                
                // Log requests (from iframe) to see what's being asked for
                if (isRequest && logAll) {
                    console.log('📤 Chart request FROM iframe:', {
                        type: message.type,
                        symbol: message.payload?.symbol,
                        timeRange: message.payload ? 
                            `${new Date(message.payload.start).toISOString()} to ${new Date(message.payload.end).toISOString()}` : 
                            'unknown'
                    });
                }
                
                // Use allQuotes which includes nested quotes
                const finalQuotes = allQuotes || quotes;
                
                // Log all messages if requested
                if (logAll || finalQuotes || isRequest) {
                    const logMsg = {
                        direction: direction,
                        type: message.type,
                        isRequest: isRequest,
                        isResponse: isResponse,
                        hasQuotes: !!finalQuotes,
                        quoteCount: finalQuotes ? finalQuotes.length : 0,
                        location: hasQuotes ? 'message.quotes' : 
                                 (hasPayloadQuotes ? 'message.payload.quotes' : 
                                 (hasDataQuotes ? 'message.data.quotes' : 'none')),
                        origin: event.origin
                    };
                    
                    if (isRequest) {
                        logMsg.requestDetails = {
                            symbol: message.payload?.symbol,
                            start: message.payload?.start ? new Date(message.payload.start).toISOString() : null,
                            end: message.payload?.end ? new Date(message.payload.end).toISOString() : null
                        };
                        console.log('📤 REQUEST (waiting for response):', logMsg);
                        console.log('   ⏳ Waiting for parent to send response with quotes...');
                    } else if (finalQuotes) {
                        logMsg.sample = finalQuotes[0];
                        console.log('✅ RESPONSE with quotes:', logMsg);
                    } else {
                        console.log('📨 Intercepted chart message:', logMsg);
                    }
                }
                
                allMessages.push({
                    direction: direction,
                    message: message,
                    timestamp: new Date().toISOString(),
                    origin: event.origin
                });
                
                // Extract quotes if present (data being sent TO the iframe from parent)
                // We only want to capture RESPONSES with quotes, not requests
                if (!isFromIframe && finalQuotes && finalQuotes.length > 0) {
                    const now = new Date().getTime();
                    const processed = finalQuotes.map(quote => {
                        let quoteTime;
                        if (quote.DT) {
                            quoteTime = typeof quote.DT === 'number' ? quote.DT : new Date(quote.DT).getTime();
                        } else if (quote.timestamp) {
                            quoteTime = typeof quote.timestamp === 'number' ? quote.timestamp : new Date(quote.timestamp).getTime();
                        } else {
                            quoteTime = now;
                        }
                        const isFuture = quoteTime > now;
                        
                        // Price scaling: ChartIQ uses values * 1000 internally
                        const scale = 1000;
                        
                        return {
                            DT: quote.DT || new Date(quoteTime).toISOString(),
                            timestamp: quoteTime,
                            Open: quote.Open ? (typeof quote.Open === 'number' ? quote.Open / scale : quote.Open) : null,
                            High: quote.High ? (typeof quote.High === 'number' ? quote.High / scale : quote.High) : null,
                            Low: quote.Low ? (typeof quote.Low === 'number' ? quote.Low / scale : quote.Low) : null,
                            Close: quote.Close ? (typeof quote.Close === 'number' ? quote.Close / scale : quote.Close) : null,
                            Last: quote.Last ? (typeof quote.Last === 'number' ? quote.Last / scale : quote.Last) : null,
                            Volume: quote.Volume || 0,
                            isFuture: isFuture,
                            secondsFromNow: isFuture ? Math.round((quoteTime - now) / 1000) : null
                        };
                    });
                    
                    interceptedData.push(...processed);
                    console.log(`✓ Captured ${processed.length} data points (total: ${interceptedData.length})`);
                }
            } catch (e) {
                // Ignore parsing errors
            }
        };
        
        // Try to hook into iframe.contentWindow.postMessage calls
        // Since we can't directly override iframe.contentWindow, we'll rely on message events
        // But let's also try to intercept by wrapping the iframe reference
        
        // Hook into window.postMessage (won't catch iframe.contentWindow.postMessage, but worth trying)
        const originalPostMessage = window.postMessage;
        const postMessageWrapper = function(message, targetOrigin, transfer) {
            // Only intercept messages being sent TO the iframe
            try {
                let parsedMsg = message;
                if (typeof message === 'string') {
                    try {
                        parsedMsg = JSON.parse(message);
                    } catch (e) {
                        // Not JSON, continue with original
                    }
                }
                
                // Check if this message contains quotes (response to iframe)
                const hasQuotes = parsedMsg && (
                    (parsedMsg.quotes && Array.isArray(parsedMsg.quotes)) ||
                    (parsedMsg.payload && parsedMsg.payload.quotes && Array.isArray(parsedMsg.payload.quotes))
                );
                
                if (hasQuotes) {
                    const quotes = parsedMsg.quotes || (parsedMsg.payload && parsedMsg.payload.quotes);
                    console.log(`📥 Catching postMessage with ${quotes.length} quotes!`);
                    
                    // Process and store immediately
                    const now = new Date().getTime();
                    const processed = quotes.map(quote => {
                        let quoteTime;
                        if (quote.DT) {
                            quoteTime = typeof quote.DT === 'number' ? quote.DT : new Date(quote.DT).getTime();
                        } else if (quote.timestamp) {
                            quoteTime = typeof quote.timestamp === 'number' ? quote.timestamp : new Date(quote.timestamp).getTime();
                        } else {
                            quoteTime = now;
                        }
                        const isFuture = quoteTime > now;
                        const scale = 1000;
                        
                        return {
                            DT: quote.DT || new Date(quoteTime).toISOString(),
                            timestamp: quoteTime,
                            Open: quote.Open ? (typeof quote.Open === 'number' ? quote.Open / scale : quote.Open) : null,
                            High: quote.High ? (typeof quote.High === 'number' ? quote.High / scale : quote.High) : null,
                            Low: quote.Low ? (typeof quote.Low === 'number' ? quote.Low / scale : quote.Low) : null,
                            Close: quote.Close ? (typeof quote.Close === 'number' ? quote.Close / scale : quote.Close) : null,
                            Last: quote.Last ? (typeof quote.Last === 'number' ? quote.Last / scale : quote.Last) : null,
                            Volume: quote.Volume || 0,
                            isFuture: isFuture,
                            secondsFromNow: isFuture ? Math.round((quoteTime - now) / 1000) : null
                        };
                    });
                    
                    interceptedData.push(...processed);
                    console.log(`✓ Captured ${processed.length} data points via postMessage hook (total: ${interceptedData.length})`);
                }
            } catch (e) {
                // Continue with original postMessage
            }
            
            // Always call the original postMessage
            return originalPostMessage.call(this, message, targetOrigin, transfer);
        };
        
        // Try to override window.postMessage (may not work for iframe.contentWindow.postMessage)
        try {
            window.postMessage = postMessageWrapper;
        } catch (e) {
            console.warn('Could not override window.postMessage:', e);
        }
        
        // Also try to proxy the iframe's postMessage by wrapping the iframe element
        // This is a hack but might work
        const iframeProto = Object.getPrototypeOf(chartIframe);
        const originalContentWindowGetter = Object.getOwnPropertyDescriptor(iframeProto, 'contentWindow')?.get;
        
        if (!chartIframe._postMessageProxy) {
            chartIframe._postMessageProxy = true;
            try {
                Object.defineProperty(chartIframe, 'contentWindow', {
                    get: function() {
                        const win = iframeWindow;
                        if (!win._postMessageHook) {
                            win._postMessageHook = true;
                            const originalPM = win.postMessage;
                            // We can't override this, but we can log attempts
                        }
                        return win;
                    },
                    configurable: true
                });
            } catch (e) {
                // May not be configurable
            }
        }
        
        // Also listen for all messages via event listener
        window.addEventListener('message', messageInterceptor, true);
        
        console.log('🔍 Started intercepting postMessage communication.');
        console.log('💡 Scroll/pan the chart or wait for data updates to capture data.');
        console.log('💡 Tip: The chart loads data on page load and when scrolling. Wait a few seconds for initial data.');
        console.log('💡 Iframe origin:', chartIframe.src || 'unknown');
        if (logAll) {
            console.log('📋 Logging ALL messages - check console for details.');
        } else {
            console.log('💡 Tip: Use startIntercepting({ logAll: true }) to see all messages');
        }
        
        // Check current intercepted data
        setTimeout(() => {
            const current = getInterceptedData();
            if (current.length > 0) {
                console.log(`✅ Already have ${current.length} data points captured!`);
            } else {
                console.log('⏰ Waiting for chart data... If nothing appears, try:');
                console.log('   1. Scroll the chart left/right');
                console.log('   2. Wait a few more seconds');
                console.log('   3. Refresh the page and start intercepting immediately');
            }
        }, 3000);
    }
    
    function stopInterceptingMessages() {
        if (messageInterceptor) {
            window.removeEventListener('message', messageInterceptor, true);
            messageInterceptor = null;
        }
        // Restore original postMessage
        if (window.postMessage && window.postMessage !== originalPostMessage) {
            window.postMessage = originalPostMessage;
        }
        console.log('Stopped intercepting messages.');
    }
    
    function getInterceptedData() {
        // Remove duplicates based on timestamp
        const unique = [];
        const seen = new Set();
        interceptedData.forEach(item => {
            const key = `${item.timestamp}_${item.Close}`;
            if (!seen.has(key)) {
                seen.add(key);
                unique.push(item);
            }
        });
        
        return unique.sort((a, b) => a.timestamp - b.timestamp);
    }
    
    function getAllInterceptedMessages() {
        return allMessages;
    }
    
    // Method 2: Request via postMessage (requires exporter script in iframe)
    function requestChartData(timeoutMs = 10000) {
        return new Promise((resolve, reject) => {
            let resolved = false;
            
            // Listen for response
            const messageHandler = (event) => {
                if (resolved) return;
                
                // Check if message is from iframe
                if (event.source !== iframeWindow) return;
                
                if (event.data && typeof event.data === 'string') {
                    try {
                        const message = JSON.parse(event.data);
                        if (message.type === 'chart-data-response' || message.type === 'chart-data') {
                            resolved = true;
                            window.removeEventListener('message', messageHandler);
                            
                            // Process the data to match our format
                            const now = new Date().getTime();
                            const rawData = message.data || message.payload || [];
                            
                            if (!Array.isArray(rawData) || rawData.length === 0) {
                                reject(new Error('No data received from iframe'));
                                return;
                            }
                            
                            const processedData = rawData.map(item => {
                                const quoteTime = new Date(item.DT || item.timestamp).getTime();
                                const isFutureTick = item.isFuture || quoteTime > now;
                                
                                return {
                                    DT: item.DT,
                                    timestamp: item.timestamp || quoteTime,
                                    Open: item.Open,
                                    High: item.High,
                                    Low: item.Low,
                                    Close: item.Close,
                                    Last: item.Last,
                                    Volume: item.Volume || 0,
                                    Bid: item.Bid || null,
                                    Ask: item.Ask || null,
                                    isFuture: isFutureTick,
                                    secondsFromNow: isFutureTick ? Math.round((quoteTime - now) / 1000) : null
                                };
                            });
                            
                            resolve(processedData);
                        }
                    } catch (e) {
                        // Not our message or invalid JSON
                    }
                }
            };

            window.addEventListener('message', messageHandler);

            console.log('📤 Requesting chart data from iframe...');
            console.log('💡 Make sure you have injected chart_data_exporter.js into the iframe console!');
            
            // Request data from iframe
            try {
                chartIframe.contentWindow.postMessage(
                    JSON.stringify({ type: 'get-chart-data' }),
                    '*'
                );
            } catch (e) {
                window.removeEventListener('message', messageHandler);
                reject(new Error(`Cannot send message to iframe: ${e.message}`));
                return;
            }

            // Timeout
            setTimeout(() => {
                if (!resolved) {
                    resolved = true;
                    window.removeEventListener('message', messageHandler);
                    reject(new Error(`Timeout after ${timeoutMs}ms. The exporter script may not be injected, or the iframe is not responding. Try: detradeChartExtractor.spyMessages() to see what messages are being sent.`));
                }
            }, timeoutMs);
        });
    }
    
    // Method 3: Spy on all messages to debug
    function spyMessages(duration = 30000, logAll = true) {
        console.log('🔍 Starting message spy for', duration / 1000, 'seconds...');
        console.log('Interact with the chart (scroll, pan) to see messages.');
        
        const messages = [];
        const handler = (event) => {
            try {
                let data = event.data;
                if (typeof data === 'string') {
                    try {
                        data = JSON.parse(data);
                    } catch (e) {
                        // Keep as string if not JSON
                    }
                }
                
                const isFromIframe = event.source === iframeWindow;
                const isToIframe = event.target === iframeWindow;
                
                const msgInfo = {
                    time: new Date().toISOString(),
                    source: isFromIframe ? 'IFRAME' : 'PARENT',
                    target: isToIframe ? 'IFRAME' : 'PARENT',
                    data: data,
                    hasQuotes: (data && data.quotes && Array.isArray(data.quotes)) || 
                               (data && data.payload && data.payload.quotes && Array.isArray(data.payload.quotes)),
                    quoteCount: (data && data.quotes ? data.quotes.length : 0) || 
                               (data && data.payload && data.payload.quotes ? data.payload.quotes.length : 0)
                };
                
                messages.push(msgInfo);
                
                const quotes = (data && data.quotes) || (data && data.payload && data.payload.quotes);
                
                if (logAll || msgInfo.hasQuotes) {
                    console.log('📨', {
                        from: isFromIframe ? 'IFRAME →' : 'PARENT →',
                        to: isToIframe ? 'IFRAME' : 'PARENT',
                        type: data && data.type ? data.type : 'unknown',
                        hasQuotes: msgInfo.hasQuotes,
                        quoteCount: msgInfo.quoteCount,
                        location: data && data.quotes ? 'data.quotes' : (data && data.payload && data.payload.quotes ? 'data.payload.quotes' : 'none'),
                        data: msgInfo.hasQuotes ? `[${msgInfo.quoteCount} quotes]` : data
                    });
                    
                    if (msgInfo.hasQuotes && quotes) {
                        console.log('  Sample quote:', quotes[0]);
                    }
                }
            } catch (e) {
                // Ignore
            }
        };
        
        window.addEventListener('message', handler, true);
        
        setTimeout(() => {
            window.removeEventListener('message', handler, true);
            const chartMessages = messages.filter(m => m.hasQuotes || (m.data && typeof m.data === 'object' && (m.data.type === 'initial' || m.data.type === 'pagination' || m.data.type === 'draw')));
            console.log('✅ Message spy stopped.');
            console.log(`   Total messages: ${messages.length}`);
            console.log(`   Chart-related messages: ${chartMessages.length}`);
            if (chartMessages.length > 0) {
                console.log('   Chart messages:', chartMessages);
            }
            return messages;
        }, duration);
        
        return { stop: () => window.removeEventListener('message', handler, true) };
    }
    
    // Method 3: Get injection instructions
    function getInjectionInstructions() {
        const instructions = `
╔════════════════════════════════════════════════════════════════╗
║  CROSS-ORIGIN IFRAME DETECTED - INJECTION REQUIRED             ║
╚════════════════════════════════════════════════════════════════╝

To extract data from a cross-origin iframe, you need to inject 
the exporter script into the iframe itself:

1. Open the chart iframe's DevTools:
   - Right-click on the chart area
   - Select "Inspect" or "Inspect Element"
   - OR press F12 and look for the iframe's context

2. If you can't access iframe DevTools directly, use:
   - Chrome: chrome://inspect or DevTools > Sources > Frames > [iframe]
   - Firefox: Use "Select an iframe" in the console

3. Once in the iframe's console, paste and run:
   ${iframeSrc.includes('detrade') ? 'The exporter script from chart_data_exporter.js' : 'The chart_data_exporter.js script'}

4. Then come back to this window and run:
   detradeChartExtractor.request()

Alternatively, you can use the message interception method:
   detradeChartExtractor.startIntercepting()
   // Then scroll/pan the chart to trigger data loading
   detradeChartExtractor.getIntercepted()

Iframe URL: ${iframeSrc}
        `;
        console.log(instructions);
        return instructions;
    }

    // Function to get current symbol
    function getCurrentSymbol() {
        if (isCrossOrigin) return null;
        
        try {
            const chartContainer = iframeWindow.document.getElementById('chart-container');
            if (!chartContainer || !chartContainer.stxx) {
                return null;
            }
            return chartContainer.stxx.chart.symbol || null;
        } catch (error) {
            return null;
        }
    }

    // Function to get data range information
    function getDataRange() {
        if (isCrossOrigin) {
            console.error('Cannot access cross-origin iframe directly.');
            return null;
        }
        
        try {
            const chartContainer = iframeWindow.document.getElementById('chart-container');
            if (!chartContainer || !chartContainer.stxx) {
                return null;
            }

            const stxx = chartContainer.stxx;
            const dataSegment = stxx.chart.dataSegment || [];
            const validData = dataSegment.filter(q => q && q.DT);
            const symbol = getCurrentSymbol();
            const isStonks = symbol === 'STONKS/USD';

            if (validData.length === 0) {
                return { count: 0, range: null, isFull24Hours: false, symbol: symbol };
            }

            const firstDate = new Date(validData[0].DT);
            const lastDate = new Date(validData[validData.length - 1].DT);
            const timeRangeMs = lastDate.getTime() - firstDate.getTime();
            const timeRangeHours = timeRangeMs / (1000 * 60 * 60);
            
            // For STONKS/USD, check if data spans from last reset (00:00 UTC) to now
            let isFull24Hours = false;
            let resetInfo = null;
            
            if (isStonks) {
                // Get today's 00:00 UTC
                const now = new Date();
                const todayUTC = new Date(Date.UTC(
                    now.getUTCFullYear(),
                    now.getUTCMonth(),
                    now.getUTCDate(),
                    0, 0, 0, 0
                ));
                const timeSinceReset = (now.getTime() - todayUTC.getTime()) / (1000 * 60 * 60);
                
                // Check if data starts near reset time (within 1 hour) and covers current day
                const firstDateUTC = new Date(firstDate.toISOString());
                const hoursFromReset = (firstDateUTC.getTime() - todayUTC.getTime()) / (1000 * 60 * 60);
                const isFromReset = hoursFromReset >= -1 && hoursFromReset <= 1;
                
                isFull24Hours = isFromReset && timeRangeHours >= timeSinceReset - 0.1;
                
                resetInfo = {
                    resetTime: todayUTC.toISOString(),
                    hoursSinceReset: timeSinceReset.toFixed(2),
                    dataStartsFromReset: isFromReset,
                    expectedDataPoints: Math.floor(timeSinceReset * 7200) // ~7200 points per hour for 500ms intervals
                };
            } else {
                isFull24Hours = timeRangeHours >= 23.9 && timeRangeHours <= 24.1;
            }

            return {
                count: validData.length,
                symbol: symbol,
                first: firstDate.toISOString(),
                last: lastDate.toISOString(),
                timeRangeMs: timeRangeMs,
                timeRangeHours: timeRangeHours.toFixed(2),
                isFull24Hours: isFull24Hours,
                interval: validData.length > 1 ? 
                    (new Date(validData[1].DT).getTime() - firstDate.getTime()) / 1000 : null,
                resetInfo: resetInfo
            };
        } catch (error) {
            console.error('Error getting data range:', error);
            return null;
        }
    }

    // Function to extract all data with range info
    function extractWithRangeInfo() {
        let data;
        if (isCrossOrigin) {
            // For cross-origin, use intercepted data
            data = getInterceptedData();
            if (!data || data.length === 0) {
                console.warn('No intercepted data available. Use startIntercepting() first.');
                return {
                    data: [],
                    historical: [],
                    future: [],
                    metadata: {
                        count: 0,
                        hasFutureData: false,
                        futureCount: 0,
                        historicalCount: 0,
                        note: 'No data available. Start interception first: detradeChartExtractor.startIntercepting()'
                    },
                    note: 'No intercepted data available'
                };
            }
        } else {
            data = extractChartData();
            if (!data) {
                return {
                    data: [],
                    historical: [],
                    future: [],
                    metadata: { count: 0 },
                    note: 'No data available'
                };
            }
        }
        
        let range = isCrossOrigin ? null : getDataRange(); // Can't get range for cross-origin
        const symbol = range?.symbol || null;
        const isStonks = symbol === 'STONKS/USD';
        
        // Separate historical and future data
        const historical = data ? data.filter(d => !d.isFuture) : [];
        const future = data ? data.filter(d => d.isFuture) : [];
        const now = new Date().getTime();
        
        // Calculate metadata for cross-origin case
        if (isCrossOrigin && data && data.length > 0) {
            const firstDate = new Date(data[0].timestamp);
            const lastDate = new Date(data[data.length - 1].timestamp);
            const timeRangeMs = lastDate.getTime() - firstDate.getTime();
            const timeRangeHours = timeRangeMs / (1000 * 60 * 60);
            
            range = {
                count: data.length,
                symbol: symbol,
                first: firstDate.toISOString(),
                last: lastDate.toISOString(),
                timeRangeMs: timeRangeMs,
                timeRangeHours: timeRangeHours.toFixed(2),
                isFull24Hours: false,
                historicalCount: historical.length,
                futureCount: future.length
            };
        }
        
        let note = '';
        if (!range) {
            note = 'No data available';
        } else if (isStonks) {
            if (range.resetInfo && range.resetInfo.dataStartsFromReset) {
                note = `STONKS/USD data from daily reset (00:00 UTC). ${range.count} points covering ${range.timeRangeHours} hours since reset.`;
            } else {
                note = `STONKS/USD data detected, but doesn't start from daily reset. May need to scroll to beginning.`;
            }
        } else if (range.isFull24Hours) {
            note = 'Full 24-hour dataset loaded';
        } else {
            note = 'Partial data loaded. Scroll/paginate through chart to load more data.';
        }
        
        // Add future data info to note
        if (future.length > 0) {
            const futureTime = new Date(future[future.length - 1].timestamp);
            const futureHours = (futureTime.getTime() - now) / (1000 * 60 * 60);
            note += ` ${future.length} future value(s) detected, extending ${futureHours.toFixed(2)} hours into the future.`;
        }
        
        return {
            data: data,
            historical: historical,
            future: future,
            metadata: {
                ...range,
                hasFutureData: future.length > 0,
                futureCount: future.length,
                historicalCount: historical.length
            },
            note: note
        };
    }

    // Function to inject/create future values from current data
    function injectFutureValues(data, hoursAhead = 24, intervalSeconds = 500) {
        if (!data || data.length === 0) {
            console.warn('No data to create future values from');
            return [];
        }
        
        const now = new Date().getTime();
        const lastPoint = data[data.length - 1];
        const lastPrice = lastPoint.Close || lastPoint.Last || 1000; // Default price
        const lastTimestamp = lastPoint.timestamp;
        
        const futurePoints = [];
        const intervals = (hoursAhead * 3600) / (intervalSeconds / 1000);
        
        for (let i = 1; i <= intervals; i++) {
            const futureTimestamp = lastTimestamp + (i * intervalSeconds);
            if (futureTimestamp <= now + (hoursAhead * 3600 * 1000)) {
                // Create future point - you can customize this logic
                // For now, using the last known price (you might want to extrapolate)
                futurePoints.push({
                    DT: new Date(futureTimestamp).toISOString(),
                    timestamp: futureTimestamp,
                    Open: lastPrice,
                    High: lastPrice * 1.001, // Slight variation
                    Low: lastPrice * 0.999,
                    Close: lastPrice,
                    Last: lastPrice,
                    Volume: 0,
                    isFuture: true,
                    secondsFromNow: Math.round((futureTimestamp - now) / 1000)
                });
            }
        }
        
        return futurePoints;
    }
    
    // Function to force existing data points to have future timestamps
    function forceFutureTimestamps(data, hoursOffset = 24) {
        if (!data || data.length === 0) {
            console.warn('No data to modify');
            return [];
        }
        
        const now = new Date().getTime();
        const offsetMs = hoursOffset * 3600 * 1000;
        
        return data.map(point => {
            const originalTimestamp = point.timestamp || (typeof point.DT === 'number' ? point.DT : new Date(point.DT).getTime());
            const futureTimestamp = originalTimestamp + offsetMs;
            
            return {
                ...point,
                DT: new Date(futureTimestamp).toISOString(),
                timestamp: futureTimestamp,
                isFuture: true,
                secondsFromNow: Math.round((futureTimestamp - now) / 1000),
                originalTimestamp: originalTimestamp // Keep original for reference
            };
        });
    }

    // Function to extract only future values
    function extractFutureOnly() {
        let data;
        if (isCrossOrigin) {
            // For cross-origin, use intercepted data
            data = getInterceptedData();
            if (!data || data.length === 0) {
                console.warn('No intercepted data available. Use startIntercepting() first.');
                return [];
            }
        } else {
            data = extractChartData();
            if (!data) return [];
        }
        return data.filter(d => d.isFuture);
    }

    // Function to extract only historical values
    function extractHistoricalOnly() {
        let data;
        if (isCrossOrigin) {
            // For cross-origin, use intercepted data
            data = getInterceptedData();
            if (!data || data.length === 0) {
                console.warn('No intercepted data available. Use startIntercepting() first.');
                return [];
            }
        } else {
            data = extractChartData();
            if (!data) return [];
        }
        return data.filter(d => !d.isFuture);
    }

    // Export functions
    window.detradeChartExtractor = {
        // Check if iframe is cross-origin
        isCrossOrigin: isCrossOrigin,
        
        // Direct access method (only works if same-origin)
        // For cross-origin: returns intercepted data if available, otherwise null
        // Returns ALL data currently loaded in ChartIQ (includes future ticks if present)
        extract: function() {
            if (isCrossOrigin) {
                const data = getInterceptedData();
                if (!data || data.length === 0) {
                    console.warn('No intercepted data available. Use startIntercepting() first.');
                    return null;
                }
                return data;
            }
            return extractChartData();
        },
        
        // Extract only historical data (past and present)
        // For cross-origin: uses intercepted data if available
        extractHistorical: extractHistoricalOnly,
        
        // Extract only future data (if available)
        // For cross-origin: uses intercepted data if available
        extractFuture: extractFutureOnly,
        
        // Inject/create synthetic future values
        injectFuture: function(hoursAhead = 24, intervalSeconds = 500) {
            const currentData = this.extract();
            if (!currentData || currentData.length === 0) {
                console.warn('No data available. Extract data first.');
                return [];
            }
            return injectFutureValues(currentData, hoursAhead, intervalSeconds);
        },
        
        // Get data with injected future values appended
        extractWithFuture: function(hoursAhead = 24, intervalSeconds = 500) {
            const currentData = this.extract();
            if (!currentData || currentData.length === 0) {
                console.warn('No data available. Extract data first.');
                return currentData;
            }
            const future = injectFutureValues(currentData, hoursAhead, intervalSeconds);
            return [...currentData, ...future];
        },
        
        // Force all current data points to have future timestamps
        forceFutureTimestamps: function(hoursOffset = 24) {
            const currentData = this.extract();
            if (!currentData || currentData.length === 0) {
                console.warn('No data available. Extract data first.');
                return [];
            }
            return forceFutureTimestamps(currentData, hoursOffset);
        },
        
        // Extract with metadata about data range
        extractWithInfo: extractWithRangeInfo,
        
        // Get data range information only
        getRange: getDataRange,
        
        // PostMessage method (requires exporter script injected in iframe)
        request: requestChartData,
        
        // Message interception methods
        startIntercepting: startInterceptingMessages,
        stopIntercepting: stopInterceptingMessages,
        getIntercepted: getInterceptedData,
        getAllMessages: getAllInterceptedMessages,
        
        // Spy on all messages for debugging
        spyMessages: spyMessages,
        
        // Get instructions for cross-origin iframe
        getInstructions: getInjectionInstructions,
        
        // Get current quote only
        getCurrentQuote: function() {
            try {
                const chartContainer = iframeWindow.document.getElementById('chart-container');
                if (chartContainer && chartContainer.stxx) {
                    const current = chartContainer.stxx.currentQuote();
                    if (current) {
                        return {
                            DT: current.DT instanceof Date ? current.DT.toISOString() : new Date(current.DT).toISOString(),
                            timestamp: current.DT instanceof Date ? current.DT.getTime() : new Date(current.DT).getTime(),
                            Open: current.Open ? current.Open / 1000 : null,
                            High: current.High ? current.High / 1000 : null,
                            Low: current.Low ? current.Low / 1000 : null,
                            Close: current.Close ? current.Close / 1000 : null,
                            Last: current.Last ? current.Last / 1000 : null,
                            Volume: current.Volume || 0
                        };
                    }
                }
            } catch (error) {
                console.error('Error getting current quote:', error);
            }
            return null;
        }
    };

    console.log('Chart Data Extractor loaded!');
    console.log('Works with: detrade.com, bc.game, and other sites using ChartIQ iframe');
    console.log('');
    
    if (isCrossOrigin) {
        console.warn('⚠️  CROSS-ORIGIN IFRAME DETECTED');
        console.log('Direct access is blocked. Use one of these methods:');
        console.log('');
        console.log('Method 1 (Easiest): Intercept existing messages');
        console.log('  detradeChartExtractor.startIntercepting() - Start intercepting');
        console.log('  // Scroll/pan the chart to trigger data loading');
        console.log('  detradeChartExtractor.getIntercepted() - Get captured data');
        console.log('');
        console.log('Method 2: Inject exporter script into iframe');
        console.log('  detradeChartExtractor.getInstructions() - Show detailed instructions');
        console.log('  Then: detradeChartExtractor.request() - Request data');
        console.log('');
        console.log('Method 3: Debug what messages are being sent');
        console.log('  detradeChartExtractor.spyMessages(30000) - Spy for 30 seconds');
        console.log('');
    } else {
        console.log('✓ Same-origin iframe detected. Direct access available.');
        console.log('');
        console.log('Usage:');
        console.log('  detradeChartExtractor.extract() - Extract all OHLC data');
        console.log('  detradeChartExtractor.extractHistorical() - Historical data only');
        console.log('  detradeChartExtractor.extractFuture() - Future values only');
        console.log('  detradeChartExtractor.extractWithInfo() - Extract with metadata');
        console.log('  detradeChartExtractor.getRange() - Get data range info');
        console.log('');
    }
    
    console.log('Common functions (work in both cases):');
    console.log('  detradeChartExtractor.request() - Request via postMessage');
    console.log('  detradeChartExtractor.getCurrentQuote() - Get current quote');
    console.log('');
    console.log('IMPORTANT:');
    console.log('- Future values detected if timestamp > current time or futureTick flag set');
    console.log('- For STONKS/USD: Data starts from daily reset (00:00 UTC)');
    console.log('- Scroll/paginate to load more historical data');
    
    // Try to extract immediately if chart is ready
    setTimeout(() => {
        const result = extractWithRangeInfo();
        if (result && result.data && result.data.length > 0) {
            console.log('');
            console.log('=== Data Extraction Results ===');
            console.log(`Symbol: ${result.metadata.symbol || 'Unknown'}`);
            console.log(`Data points: ${result.metadata.count}`);
            console.log(`Time range: ${result.metadata.first} to ${result.metadata.last}`);
            console.log(`Duration: ${result.metadata.timeRangeHours} hours`);
            
            if (result.metadata.symbol === 'STONKS/USD' && result.metadata.resetInfo) {
                console.log(`STONKS/USD Info:`);
                console.log(`  Last reset: ${result.metadata.resetInfo.resetTime}`);
                console.log(`  Hours since reset: ${result.metadata.resetInfo.hoursSinceReset}`);
                console.log(`  Starts from reset: ${result.metadata.resetInfo.dataStartsFromReset}`);
                console.log(`  Expected points: ~${result.metadata.resetInfo.expectedDataPoints}`);
            }
            
            console.log(`Full dataset: ${result.metadata.isFull24Hours ? 'Yes' : 'No'}`);
            console.log(`Historical data points: ${result.metadata.historicalCount || result.metadata.count}`);
            console.log(`Future data points: ${result.metadata.futureCount || 0}`);
            if (result.metadata.hasFutureData) {
                const futureMax = Math.max(...result.future.map(f => f.secondsFromNow));
                console.log(`  Future data extends ${(futureMax / 3600).toFixed(2)} hours ahead`);
            }
            console.log(result.note);
            console.log('');
            console.log('Access data: window.detradeChartExtractor.extract()');
        } else {
            console.log('Chart data not yet available. Try again in a few seconds.');
        }
    }, 2000);

})();

a