// Run this in the parent window (detrade.com) console to extract chart OHLC data

(function() {
    const iframe = document.querySelector('iframe[src*="chart-iframe"]');
    
    if (!iframe) {
        console.error('Chart iframe not found');
        return;
    }

    // Store extracted data
    window.detradeOHLCData = null;

    // Listen for responses from chart iframe
    window.addEventListener('message', function(event) {
        if (event.source !== iframe.contentWindow) return;
        
        try {
            const message = JSON.parse(event.data);
            
            if (message.type === 'chart-data-response') {
                window.detradeOHLCData = message.data;
                console.log(`Received ${message.count} data points`);
                console.log('Data stored in window.detradeOHLCData');
                
                // Optionally export as JSON
                const jsonStr = JSON.stringify(message.data, null, 2);
                console.log('JSON format:');
                console.log(jsonStr);
            }
            
            if (message.type === 'visible-data-response') {
                console.log(`Visible data: ${message.count} points`, message.data);
            }
            
            if (message.type === 'current-quote-response') {
                console.log('Current quote:', message.data);
            }
        } catch (e) {
            // Not our message
        }
    });

    // Function to request all chart data
    function requestAllData() {
        iframe.contentWindow.postMessage(
            JSON.stringify({ type: 'get-chart-data' }),
            '*'
        );
        console.log('Requested all chart data...');
    }

    // Function to request visible data only
    function requestVisibleData() {
        iframe.contentWindow.postMessage(
            JSON.stringify({ type: 'get-visible-data' }),
            '*'
        );
        console.log('Requested visible chart data...');
    }

    // Function to request current quote
    function requestCurrentQuote() {
        iframe.contentWindow.postMessage(
            JSON.stringify({ type: 'get-current-quote' }),
            '*'
        );
        console.log('Requested current quote...');
    }

    // Function to export data as CSV
    function exportToCSV() {
        if (!window.detradeOHLCData || window.detradeOHLCData.length === 0) {
            console.error('No data available. Run requestAllData() first.');
            return;
        }

        const headers = ['Date', 'Timestamp', 'Open', 'High', 'Low', 'Close', 'Volume'];
        const rows = window.detradeOHLCData.map(q => [
            q.DT,
            q.timestamp,
            q.Open || '',
            q.High || '',
            q.Low || '',
            q.Close || '',
            q.Volume || 0
        ]);

        const csvContent = [
            headers.join(','),
            ...rows.map(row => row.join(','))
        ].join('\n');

        // Download as file
        const blob = new Blob([csvContent], { type: 'text/csv' });
        const url = window.URL.createObjectURL(blob);
        const a = document.createElement('a');
        a.href = url;
        a.download = `detrade_chart_data_${new Date().getTime()}.csv`;
        a.click();
        window.URL.revokeObjectURL(url);
        
        console.log('CSV exported');
    }

    // Expose functions globally
    window.detradeChartExtractor = {
        requestAll: requestAllData,
        requestVisible: requestVisibleData,
        requestCurrent: requestCurrentQuote,
        exportCSV: exportToCSV,
        getData: () => window.detradeOHLCData
    };

    console.log('Detrade Chart Data Extractor loaded!');
    console.log('Usage:');
    console.log('  detradeChartExtractor.requestAll() - Request all OHLC data');
    console.log('  detradeChartExtractor.requestVisible() - Request visible data only');
    console.log('  detradeChartExtractor.requestCurrent() - Request current quote');
    console.log('  detradeChartExtractor.exportCSV() - Export data as CSV');
    console.log('  detradeChartExtractor.getData() - Get stored data');
    console.log('');
    console.log('Note: The chart iframe needs to be modified to respond to these requests.');
    console.log('See chart_data_exporter.js for the iframe modification code.');

})();

