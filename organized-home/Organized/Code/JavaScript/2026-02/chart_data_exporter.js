// Inject this script into the chart iframe to expose OHLC data
// This modifies the chart iframe to respond to data requests

(function() {
    // Wait for chart to be initialized
    function waitForChart(callback, maxAttempts = 50) {
        let attempts = 0;
        const checkInterval = setInterval(() => {
            attempts++;
            try {
                const container = document.getElementById('chart-container');
                if (container && container.stxx) {
                    clearInterval(checkInterval);
                    callback(container.stxx);
                } else if (attempts >= maxAttempts) {
                    clearInterval(checkInterval);
                    console.error('Chart initialization timeout');
                }
            } catch (e) {
                if (attempts >= maxAttempts) {
                    clearInterval(checkInterval);
                    console.error('Error checking chart:', e);
                }
            }
        }, 100);
    }

    // Function to extract and format OHLC data
    function getChartData(stxx) {
        const dataSegment = stxx.chart.dataSegment || [];
        const now = new Date().getTime();
        
        return dataSegment
            .filter(q => q && q.DT)
            .map(quote => {
                const quoteTime = quote.DT instanceof Date ? quote.DT.getTime() : new Date(quote.DT).getTime();
                const isFutureTick = quote.futureTick === true || 
                                    quote.futureTicks === true ||
                                    quoteTime > now;
                
                return {
                    // Timestamp
                    DT: quote.DT instanceof Date ? quote.DT.toISOString() : new Date(quote.DT).toISOString(),
                    timestamp: quoteTime,
                    
                    // OHLC values (divide by 1000 to get original values)
                    Open: quote.Open ? quote.Open / 1000 : null,
                    High: quote.High ? quote.High / 1000 : null,
                    Low: quote.Low ? quote.Low / 1000 : null,
                    Close: quote.Close ? quote.Close / 1000 : null,
                    Last: quote.Last ? quote.Last / 1000 : null,
                    
                    // Volume
                    Volume: quote.Volume || 0,
                    
                    // Additional fields
                    Bid: quote.Bid ? quote.Bid / 1000 : null,
                    Ask: quote.Ask ? quote.Ask / 1000 : null,
                    
                    // Future tick indicator
                    isFuture: isFutureTick,
                    secondsFromNow: isFutureTick ? Math.round((quoteTime - now) / 1000) : null
                };
            });
    }

    // Function to get current visible data range
    function getVisibleData(stxx) {
        const dataSegment = stxx.chart.dataSegment || [];
        const firstVisible = stxx.chart.scroll;
        const visibleBars = stxx.chart.maxTicks || 100;
        
        return dataSegment
            .slice(firstVisible, firstVisible + visibleBars)
            .filter(q => q && q.DT)
            .map(quote => ({
                DT: quote.DT instanceof Date ? quote.DT.toISOString() : new Date(quote.DT).toISOString(),
                timestamp: quote.DT instanceof Date ? quote.DT.getTime() : new Date(quote.DT).getTime(),
                Open: quote.Open ? quote.Open / 1000 : null,
                High: quote.High ? quote.High / 1000 : null,
                Low: quote.Low ? quote.Low / 1000 : null,
                Close: quote.Close ? quote.Close / 1000 : null,
                Volume: quote.Volume || 0
            }));
    }

    // Listen for data requests from parent window
    window.addEventListener('message', function(event) {
        try {
            if (typeof event.data === 'string') {
                const message = JSON.parse(event.data);
                
                if (message.type === 'get-chart-data') {
                    waitForChart((stxx) => {
                        const data = getChartData(stxx);
                        window.parent.postMessage(JSON.stringify({
                            type: 'chart-data-response',
                            data: data,
                            count: data.length
                        }), '*');
                    });
                }
                
                if (message.type === 'get-visible-data') {
                    waitForChart((stxx) => {
                        const data = getVisibleData(stxx);
                        window.parent.postMessage(JSON.stringify({
                            type: 'visible-data-response',
                            data: data,
                            count: data.length
                        }), '*');
                    });
                }
                
                if (message.type === 'get-current-quote') {
                    waitForChart((stxx) => {
                        const current = stxx.currentQuote();
                        if (current) {
                            window.parent.postMessage(JSON.stringify({
                                type: 'current-quote-response',
                                data: {
                                    DT: current.DT instanceof Date ? current.DT.toISOString() : new Date(current.DT).toISOString(),
                                    timestamp: current.DT instanceof Date ? current.DT.getTime() : new Date(current.DT).getTime(),
                                    Open: current.Open ? current.Open / 1000 : null,
                                    High: current.High ? current.High / 1000 : null,
                                    Low: current.Low ? current.Low / 1000 : null,
                                    Close: current.Close ? current.Close / 1000 : null,
                                    Last: current.Last ? current.Last / 1000 : null,
                                    Volume: current.Volume || 0
                                }
                            }), '*');
                        }
                    });
                }
            }
        } catch (e) {
            console.error('Error handling message:', e);
        }
    });

    // Expose functions to window for direct access within iframe
    waitForChart((stxx) => {
        window.getChartOHLCData = () => getChartData(stxx);
        window.getVisibleOHLCData = () => getVisibleData(stxx);
        window.getCurrentQuote = () => {
            const current = stxx.currentQuote();
            if (!current) return null;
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
        };
        
        console.log('Chart data export functions available:');
        console.log('  getChartOHLCData() - Get all OHLC data');
        console.log('  getVisibleOHLCData() - Get visible OHLC data');
        console.log('  getCurrentQuote() - Get current quote');
    });

    console.log('Chart data exporter initialized');
})();

