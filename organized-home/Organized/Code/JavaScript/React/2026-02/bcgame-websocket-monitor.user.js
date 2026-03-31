// ==UserScript==
// @name         BC.Game WebSocket Monitor
// @namespace    http://tampermonkey.net/
// @version      1.0
// @description  Monitor WebSocket connections on bc.game to see crash game data
// @author       You
// @match        https://bc.game/game/crash*
// @match        https://bc.game/*
// @grant        none
// @run-at       document-start
// ==/UserScript==

(function() {
    'use strict';

    console.log('🔌 BC.Game WebSocket Monitor loaded');

    // Override WebSocket before any connections are made
    const OriginalWebSocket = window.WebSocket;
    
    window.WebSocket = function(...args) {
        const ws = new OriginalWebSocket(...args);
        const url = args[0];
        
        console.log('🔌 WebSocket created:', url);
        
        // Monitor socketv4.bc.game connections (crash game socket)
        if (url.includes('socketv4.bc.game') || url.includes('/g/cm')) {
            console.log('🎯 CRASH GAME SOCKET DETECTED:', url);
            
            // Create a visual indicator
            createMonitorPanel();
            
            ws.addEventListener('open', () => {
                console.log('✅ Socket opened:', url);
                logMessage('✅ Socket opened', url, 'success');
            });
            
            ws.addEventListener('close', (e) => {
                console.log('❌ Socket closed:', e.code, e.reason);
                logMessage('❌ Socket closed', `${e.code}: ${e.reason}`, 'error');
            });
            
            ws.addEventListener('error', (e) => {
                console.error('❌ Socket error:', e);
                logMessage('❌ Socket error', e.toString(), 'error');
            });
            
            ws.addEventListener('message', (e) => {
                const data = e.data;
                console.log('📨 Socket message received:', data);
                
                try {
                    const parsed = JSON.parse(data);
                    console.log('📦 Parsed JSON:', parsed);
                    logMessage('📨 Message', JSON.stringify(parsed, null, 2), 'message');
                    
                    // Look for specific game data
                    if (parsed.type || parsed.event || parsed.round || parsed.crash || parsed.seed) {
                        console.log('🎮 GAME DATA FOUND:', parsed);
                        logMessage('🎮 GAME DATA', JSON.stringify(parsed, null, 2), 'game');
                    }
                } catch(err) {
                    console.log('📄 Raw message (not JSON):', data.substring(0, 200));
                    logMessage('📄 Raw message', data.substring(0, 200), 'raw');
                }
            });
        }
        
        return ws;
    };
    
    // Create a floating monitor panel
    function createMonitorPanel() {
        if (document.getElementById('ws-monitor-panel')) return;
        
        const panel = document.createElement('div');
        panel.id = 'ws-monitor-panel';
        panel.style.cssText = `
            position: fixed;
            top: 10px;
            right: 10px;
            width: 400px;
            max-height: 600px;
            background: rgba(0, 0, 0, 0.9);
            color: #0f0;
            font-family: monospace;
            font-size: 12px;
            padding: 10px;
            border: 2px solid #0f0;
            border-radius: 5px;
            z-index: 999999;
            overflow-y: auto;
            box-shadow: 0 0 20px rgba(0, 255, 0, 0.5);
        `;
        
        const header = document.createElement('div');
        header.textContent = '🔌 WebSocket Monitor';
        header.style.cssText = 'font-weight: bold; margin-bottom: 10px; padding-bottom: 5px; border-bottom: 1px solid #0f0;';
        
        const closeBtn = document.createElement('button');
        closeBtn.textContent = '✕';
        closeBtn.style.cssText = 'float: right; background: #f00; color: #fff; border: none; cursor: pointer; padding: 2px 6px;';
        closeBtn.onclick = () => panel.remove();
        
        const logDiv = document.createElement('div');
        logDiv.id = 'ws-monitor-log';
        logDiv.style.cssText = 'max-height: 550px; overflow-y: auto;';
        
        header.appendChild(closeBtn);
        panel.appendChild(header);
        panel.appendChild(logDiv);
        document.body.appendChild(panel);
    }
    
    // Log messages to the panel
    function logMessage(type, data, category = 'info') {
        const logDiv = document.getElementById('ws-monitor-log');
        if (!logDiv) return;
        
        const entry = document.createElement('div');
        entry.style.cssText = `
            margin: 5px 0;
            padding: 5px;
            border-left: 3px solid ${
                category === 'success' ? '#0f0' :
                category === 'error' ? '#f00' :
                category === 'game' ? '#ff0' :
                category === 'message' ? '#0ff' : '#888'
            };
            word-wrap: break-word;
        `;
        
        const time = new Date().toLocaleTimeString();
        entry.innerHTML = `<strong>[${time}] ${type}:</strong><br><pre style="margin: 5px 0; white-space: pre-wrap;">${escapeHtml(data)}</pre>`;
        
        logDiv.appendChild(entry);
        logDiv.scrollTop = logDiv.scrollHeight;
        
        // Keep only last 100 entries
        while (logDiv.children.length > 100) {
            logDiv.removeChild(logDiv.firstChild);
        }
    }
    
    function escapeHtml(text) {
        const div = document.createElement('div');
        div.textContent = text;
        return div.innerHTML;
    }
    
    console.log('✅ WebSocket monitor ready');
})();

