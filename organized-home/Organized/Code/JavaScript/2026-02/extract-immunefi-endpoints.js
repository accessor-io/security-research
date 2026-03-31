#!/usr/bin/env node
/**
 * Extract Web Application Endpoints from Immunefi Bug Bounty Programs
 * 
 * This script extracts web application endpoints/domains from Immunefi scope pages
 * Run in browser console on https://immunefi.com/bug-bounty/?filter=programType%3DWebsites%2Band%2BApplications
 */

(function() {
  console.log('%c🔍 Immunefi Endpoint Extractor', 'color: #0f0; font-size: 16px; font-weight: bold;');
  
  const results = [];
  
  // Function to extract endpoints from a scope page
  function extractFromPage() {
    const pageData = {
      url: window.location.href,
      project: document.querySelector('h1')?.textContent?.trim() || 'Unknown',
      domains: [],
      endpoints: [],
      webApps: []
    };
    
    // Extract domains from links
    const links = Array.from(document.querySelectorAll('a[href^="http"]'));
    links.forEach(link => {
      try {
        const url = new URL(link.href);
        const hostname = url.hostname;
        
        // Filter out Immunefi and social media
        if (!hostname.includes('immunefi.com') && 
            !hostname.includes('twitter.com') && 
            !hostname.includes('discord.gg') &&
            !hostname.includes('github.com') &&
            !hostname.includes('medium.com')) {
          
          if (!pageData.domains.includes(hostname)) {
            pageData.domains.push(hostname);
          }
          
          // Extract path as potential endpoint
          if (url.pathname && url.pathname !== '/') {
            pageData.endpoints.push({
              url: hostname + url.pathname,
              full: url.href
            });
          }
        }
      } catch(e) {}
    });
    
    // Look for "Websites and Applications" section
    const pageText = document.body.innerText;
    const webAppMatches = pageText.match(/Websites and Applications[^]*?(?:\n|$)/gi);
    if (webAppMatches) {
      webAppMatches.forEach(match => {
        // Extract domain-like patterns
        const domainPattern = /(?:https?:\/\/)?([a-zA-Z0-9][a-zA-Z0-9-]{1,61}[a-zA-Z0-9]?\.[a-zA-Z]{2,})/g;
        let domainMatch;
        while ((domainMatch = domainPattern.exec(match)) !== null) {
          const domain = domainMatch[1];
          if (!domain.includes('immunefi') && !pageData.domains.includes(domain)) {
            pageData.domains.push(domain);
          }
        }
      });
    }
    
    // Look in tables for asset names
    const tables = Array.from(document.querySelectorAll('table'));
    tables.forEach(table => {
      const rows = Array.from(table.querySelectorAll('tr'));
      rows.forEach(row => {
        const cells = Array.from(row.querySelectorAll('td, th'));
        const rowText = cells.map(c => c.textContent?.trim()).join(' ');
        
        if (rowText.toLowerCase().includes('websites and applications') ||
            rowText.toLowerCase().includes('web & app') ||
            rowText.toLowerCase().includes('web application')) {
          
          // Try to extract domain from row
          const domainPattern = /(?:https?:\/\/)?([a-zA-Z0-9][a-zA-Z0-9-]{1,61}[a-zA-Z0-9]?\.[a-zA-Z]{2,})/g;
          let domainMatch;
          while ((domainMatch = domainPattern.exec(rowText)) !== null) {
            const domain = domainMatch[1];
            if (!domain.includes('immunefi') && !pageData.domains.includes(domain)) {
              pageData.domains.push(domain);
            }
          }
          
          pageData.webApps.push(rowText);
        }
      });
    });
    
    return pageData;
  }
  
  // Extract current page
  const currentPage = extractFromPage();
  results.push(currentPage);
  
  console.log('Current page data:', currentPage);
  
  // Store in window for export
  window.immunefiEndpoints = results;
  window.exportImmunefiEndpoints = function() {
    const json = JSON.stringify(results, null, 2);
    console.log('%c📋 JSON Output:', 'color: #0ff; font-weight: bold;');
    console.log(json);
    
    // Create download
    const blob = new Blob([json], { type: 'application/json' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = `immunefi-endpoints-${Date.now()}.json`;
    a.click();
    URL.revokeObjectURL(url);
    
    return json;
  };
  
  console.log('%c✅ Extraction complete!', 'color: #0f0; font-weight: bold;');
  console.log('Run: exportImmunefiEndpoints() to get JSON');
  console.log('Data stored in: window.immunefiEndpoints');
  
  return results;
})();

