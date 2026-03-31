// Simple script to extract OHLC data from Detrade chart
// Run directly in browser console on detrade.com page

// Method 1: Direct access to iframe chart data
function extractDetradeChartData() {
    const iframe = document.querySelector('iframe[src*="chart-iframe"]');
    if (!iframe) {
        console.error('Chart iframe not found');
        return null;
    }

    try {
        const iframeDoc = iframe.contentDocument || iframe.contentWindow.document;
        const chartContainer = iframeDoc.getElementById('chart-container');
        
        // Access ChartIQ instance
        if (!chartContainer || !chartContainer.stxx) {
            console.error('Chart not initialized yet');
            return null;
        }

        const stxx = chartContainer.stxx;
        const dataSegment = stxx.chart.dataSegment || [];
        
        // Convert to standard OHLC format
        const ohlcData = dataSegment
            .filter(q => q)
            .map(quote => ({
                date: new Date(quote.DT),
                timestamp: quote.DT instanceof Date ? quote.DT.getTime() : new Date(quote.DT).getTime(),
                open: quote.Open ? (quote.Open / 1000).toFixed(3) : null,
                high: quote.High ? (quote.High / 1000).toFixed(3) : null,
                low: quote.Low ? (quote.Low / 1000).toFixed(3) : null,
                close: quote.Close ? (quote.Close / 1000).toFixed(3) : null,
                volume: quote.Volume || 0
            }));

        console.log(`Extracted ${ohlcData.length} data points`);
        return ohlcData;
    } catch (error) {
        console.error('Cross-origin error. Chart iframe may be from different domain.');
        console.error('Error:', error);
        return null;
    }
}

// Method 2: Use postMessage to request data (requires modification to chart iframe)
function requestChartDataViaPostMessage() {
    const iframe = document.querySelector('iframe[src*="chart-iframe"]');
    if (!iframe) return Promise.reject('Iframe not found');

    return new Promise((resolve, reject) => {
        const timeout = setTimeout(() => {
            window.removeEventListener('message', handler);
            reject('Timeout');
        }, 5000);

        const handler = (event) => {
            if (event.source === iframe.contentWindow) {
                try {
                    const msg = JSON.parse(event.data);
                    if (msg.type === 'chart-data-response') {
                        clearTimeout(timeout);
                        window.removeEventListener('message', handler);
                        resolve(msg.data);
                    }
                } catch (e) {}
            }
        };

        window.addEventListener('message', handler);
        iframe.contentWindow.postMessage(
            JSON.stringify({ type: 'get-chart-data' }),
            '*'
        );
    });
}

// Method 3: Listen for data when chart loads
function interceptChartData() {
    const originalPostMessage = window.postMessage;
    
    window.addEventListener('message', (event) => {
        // Listen for messages from chart iframe
        if (event.data && typeof event.data === 'string') {
            try {
                const msg = JSON.parse(event.data);
                
                // The chart sends 'initial' type with payload containing quotes
                if (msg.type === 'initial' && msg.payload && msg.payload.quotes) {
                    console.log('Intercepted initial chart data:', msg.payload.quotes);
                    
                    // Convert from ChartIQ format (values are already multiplied by 1000)
                    const ohlcData = msg.payload.quotes.map(q => ({
                        date: new Date(q.DT),
                        timestamp: new Date(q.DT).getTime(),
                        open: q.Open ? q.Open / 1000 : null,
                        high: q.High ? q.High / 1000 : null,
                        low: q.Low ? q.Low / 1000 : null,
                        close: q.Close ? q.Close / 1000 : null,
                        volume: q.Volume || 0
                    }));
                    
                    // Store in global variable
                    window.detradeChartData = ohlcData;
                    console.log('Stored chart data in window.detradeChartData');
                }
            } catch (e) {}
        }
    });
}

// Usage:
console.log('Detrade Chart Data Extractor');
console.log('Run one of these commands:');
console.log('  1. extractDetradeChartData() - Extract current chart data');
console.log('  2. interceptChartData() - Start intercepting chart data messages');
console.log('  3. requestChartDataViaPostMessage().then(console.log) - Request via postMessage');

// Auto-start interception
interceptChartData();
console.log('Data interception started. Chart data will be stored in window.detradeChartData');

