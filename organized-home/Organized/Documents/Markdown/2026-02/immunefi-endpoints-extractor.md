# Immunefi Web Application Endpoint Extractor

## Manual Extraction Process

Since Immunefi's website requires manual navigation, follow these steps:

### Step 1: Navigate to Programs List
Go to: https://immunefi.com/bug-bounty/?filter=programType%3DWebsites%2Band%2BApplications

### Step 2: For Each Program

1. Click "View bounty" on a program
2. Click the "Scope" tab
3. Look for "Websites and Applications" section
4. Extract:
   - Domain names (e.g., app.example.com)
   - Full URLs (e.g., https://api.example.com/v1)
   - Application names that might indicate endpoints

### Step 3: Extract Using Browser Console

Paste this in the browser console while on a scope page:

```javascript
// Extract domains and endpoints from current page
const extract = () => {
  const data = {
    project: document.querySelector('h1')?.textContent?.trim(),
    url: window.location.href,
    domains: [],
    webApps: []
  };
  
  // Get all links
  document.querySelectorAll('a[href^="http"]').forEach(a => {
    try {
      const url = new URL(a.href);
      if (!url.hostname.includes('immunefi.com') && 
          !url.hostname.includes('twitter.com') &&
          !url.hostname.includes('discord.gg') &&
          !url.hostname.includes('github.com')) {
        if (!data.domains.includes(url.hostname)) {
          data.domains.push(url.hostname);
        }
      }
    } catch(e) {}
  });
  
  // Extract from tables
  document.querySelectorAll('table tr').forEach(tr => {
    const text = tr.textContent.toLowerCase();
    if (text.includes('websites and applications') || 
        text.includes('web & app')) {
      data.webApps.push(tr.textContent.trim());
    }
  });
  
  return data;
};

console.log(JSON.stringify(extract(), null, 2));
```

### Step 4: Add to JSON

Copy the output and add to `/Users/acc/immunefi-targets.json`

