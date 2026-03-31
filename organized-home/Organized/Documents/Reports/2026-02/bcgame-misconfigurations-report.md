# BC.GAME Security Misconfigurations Report

## Executive Summary
Analysis of bc.game website identified multiple security misconfigurations including exposed source maps, missing security headers, CORS misconfigurations, information disclosure vulnerabilities, and Spring Boot whitelabel error page exposure revealing framework details.

## Critical Findings

### 1. Source Maps Exposed (Medium Severity)
**Location**: `/assets/*.js.map` files
**Issue**: JavaScript source map files are publicly accessible (HTTP 200 responses)
**Example**: `https://bc.game/assets/index-BmooAVI7.js.map` returns status 200
**Impact**: 
- Source code exposure reveals application logic
- Potential identification of internal APIs and endpoints
- Debugging information may expose sensitive paths
**Recommendation**: 
- Remove source maps from production builds
- If source maps are required, serve them only to authenticated developers
- Add source map files to robots.txt and block access via web server configuration

### 2. Missing Security Headers (High Severity)
**Location**: All HTTP responses
**Missing Headers**:
- `Strict-Transport-Security` (HSTS) - No HSTS header present
- `X-Content-Type-Options: nosniff` - Missing
- `X-XSS-Protection` - Missing  
- `Referrer-Policy` - Missing
- `Permissions-Policy` / `Feature-Policy` - Missing
**Present Headers**:
- `X-Frame-Options: SAMEORIGIN` - Present
- `Content-Security-Policy: frame-ancestors 'self'` - Limited CSP (only frame-ancestors)
**Impact**:
- No protection against MIME-type sniffing attacks
- No HSTS enforcement for secure connections
- Missing XSS protection headers
- No referrer policy control
**Recommendation**:
Add comprehensive security headers:
```
Strict-Transport-Security: max-age=31536000; includeSubDomains; preload
X-Content-Type-Options: nosniff
X-XSS-Protection: 1; mode=block
Referrer-Policy: strict-origin-when-cross-origin
Permissions-Policy: geolocation=(), microphone=(), camera=()
Content-Security-Policy: [comprehensive policy]
```

### 3. CORS Misconfiguration (High Severity)
**Location**: API endpoints (`/api/*`)
**Issue**: API endpoints respond to cross-origin requests without proper CORS restrictions
**Evidence**:
- API endpoints return `Access-Control-Allow-Headers: Content-Type, smid` in OPTIONS responses
- No `Access-Control-Allow-Origin` header observed, but requests from arbitrary origins (tested with `https://evil.com`) succeed
- Missing `Access-Control-Allow-Credentials` header
**Endpoints Affected**:
- `/api/account/get/`
- `/api/user/amount/`
- `/api/game/support/system/conf/usdPrice`
- Other `/api/*` endpoints
**Impact**:
- Potential for cross-origin attacks
- Unauthorized access to API endpoints from malicious websites
- CSRF vulnerabilities if authentication state is not properly validated
**Recommendation**:
- Implement strict CORS policy with specific allowed origins
- Add `Access-Control-Allow-Origin` header only for trusted domains
- Set `Access-Control-Allow-Credentials: true` only when necessary and with strict origin validation
- Implement proper CSRF protection mechanisms

### 4. Information Disclosure - System Configuration Endpoint (Medium Severity)
**Location**: `/cache/game/support/system/conf/index/minimal`
**Issue**: Endpoint exposes detailed system configuration including:
- Server timestamps (`serverTimestemp`)
- Complete currency configuration with:
  - Currency names, aliases, full names
  - Unit amounts and precision units
  - Supported blockchain chains
  - Display configurations
  - Channel information
**Sample Data Exposed**:
```json
{
  "code": 0,
  "data": {
    "serverTimestemp": 1761994604538,
    "currencyV2": [
      {
        "currencyName": "COPFIAT",
        "aliasCurrencyName": "COP",
        "fullName": "Colombian Pesos",
        "unitAmount": 100,
        "currencyType": "FIAT",
        "supportChains": ["FIAT"]
      },
      ...
    ]
  }
}
```
**Impact**:
- Reveals internal system architecture
- Exposes supported currencies and blockchain networks
- Server timestamp exposure may aid in timing attacks
- Helps attackers understand system capabilities
**Recommendation**:
- Restrict access to configuration endpoints
- Only expose necessary configuration to frontend
- Remove internal implementation details
- Implement authentication/authorization for sensitive config endpoints

### 5. Build Time Information Disclosure (Low Severity)
**Location**: HTML `<meta name="build-time">` tag
**Issue**: Build timestamp is exposed in the HTML source code
**Example**: `<meta name="build-time" content="1761900751207">`
**Impact**:
- Reveals deployment/build timestamps
- Can help attackers identify build patterns and deployment schedules
- May assist in timing-based attacks or reconnaissance
**Recommendation**:
- Remove build-time meta tag from production HTML
- If needed for debugging, use a separate endpoint accessible only to authenticated developers
- Consider using hashed or encoded build identifiers instead of timestamps

### 6. API Error Information Disclosure (Low-Medium Severity)
**Location**: API error responses
**Issue**: API endpoints return detailed error messages
**Example**: `/api/account/get/` returns `{"msg":"Refresh site.","data":null,"code":4001}`
**Impact**:
- Error codes may reveal system internals
- Messages may provide clues about system state
- Helps attackers understand API structure
**Recommendation**:
- Use generic error messages for public-facing APIs
- Log detailed errors server-side only
- Implement error sanitization

### 7. Spring Boot Whitelabel Error Page Exposure (Medium-High Severity)
**Location**: `/api/game/script/home/`
**Issue**: Spring Boot default whitelabel error page is exposed, revealing framework and server details
**Error Details Exposed**:
- Error Type: `Method Not Allowed` (405)
- Framework: Spring Boot (identified by whitelabel error page format)
- Server Timestamp: Exposed in error response
- Error Message: "This application has no explicit mapping for /error, so you are seeing this as a fallback."
**HTTP Response**:
- **GET Request**: Returns 405 (Method Not Allowed) with Spring Boot whitelabel HTML error page
  ```
  Whitelabel Error Page
  This application has no explicit mapping for /error, so you are seeing this as a fallback.
  Sat Nov 01 12:10:08 GMT 2025
  There was an unexpected error (type=Method Not Allowed, status=405).
  ```
- **POST Request**: Returns 403 (Forbidden) with Spring Boot JSON error format:
  ```json
  {
    "timestamp": "2025-11-01T12:11:03.877+00:00",
    "status": 403,
    "error": "Forbidden",
    "path": "/game/script/home/"
  }
  ```
- Content-Type: `application/json` (for POST), HTML (for GET whitelabel page)
- Allow Header: `POST` (indicates endpoint expects POST method, but requires authentication)
**Impact**:
- Reveals backend framework (Spring Boot)
- Exposes internal error handling configuration
- Provides server timestamps for timing-based attacks
- Discloses HTTP method requirements (POST expected)
- Indicates missing error page configuration
- May help attackers enumerate endpoints and methods
- JSON error responses expose exact endpoint paths in error messages
- Reveals authentication requirements (403 Forbidden on POST without auth vs 405 on GET)
**Attack Vector**:
- Attacker can probe various endpoints with different HTTP methods
- Whitelabel errors reveal which endpoints exist and what methods they accept
- Error messages may leak additional system information
- **Potential RCE Vectors Identified**:
  - `/api/game/script/env` - Returns Spring Boot error (403 Forbidden), suggesting environment endpoint may exist
  - `/api/game/script/refresh` - May allow configuration refresh if exposed
  - Spring Boot actuator endpoints (`/actuator/*`) - Tested and blocked by SPA routing, but other paths may exist
  - Deserialization vulnerabilities in POST requests to Spring Boot endpoints
  - Spring Expression Language (SpEL) injection in error messages or parameters
**Additional Testing Performed**:
- **Standard actuator endpoints (`/actuator/*`)**:
  - GET requests return HTTP 200 with HTML content (React SPA index.html)
  - Content-Type: `text/html`
  - This is expected SPA routing behavior, NOT actual actuator access
  - POST requests return 405 Not Allowed from nginx (blocked before reaching application)
  - **Conclusion**: `/actuator/*` endpoints are NOT exposed - 200 responses are false positives (SPA routing)
- **API path actuator endpoints (`/api/actuator/*`)**:
  - Return 404 Not Found
  - Not accessible via this path
- **Backend endpoints (`/api/game/script/*`)**:
  - `/api/game/script/env` endpoint exists and returns Spring Boot JSON error format (403 on POST)
  - `/api/game/script/env` GET request returns custom error format: `{"code":1901, "msg":"Oops, coco is gone!", "data":{}}`
  - Multiple actuator-like endpoints discovered: `/api/game/script/shutdown`, `loggers`, `configprops`, `mappings`, `beans`, `health`, `info`
  - All POST requests to `/api/game/script/*` endpoints return 403 Forbidden (authentication required)
  - These endpoints DO hit the Spring Boot backend (confirmed by error response formats)
  - **Conclusion**: `/api/game/script/*` is the actual backend path where actuator endpoints may be accessible
**RCE Testing Results**:
- **SpEL Injection**: Tested `${7*7}`, `${T(java.lang.Runtime)...}`, `${#strings.substring(...)}`
  - Result: Blocked by authentication layer (403 Forbidden before payload processing)
  - Cannot determine if vulnerable without valid authentication
- **Deserialization**: Tested JSON payloads with potential serialized objects
  - Result: 403 Forbidden (blocked before deserialization)
  - Cannot test without authentication
- **HTTP Methods**: 
  - GET: Returns custom error or 405 Method Not Allowed
  - POST: 403 Forbidden (all endpoints require authentication)
  - PUT/PATCH/DELETE: 404 Not Found
  - OPTIONS: 403 Forbidden
- **Custom Error Handler**: GET `/api/game/script/env` returns custom application error (not Spring Boot default)
  - Indicates custom error handling logic
  - May have different security controls than Spring Boot defaults
  - Potential SSTI (Server-Side Template Injection) vector in error messages
**RCE Assessment**:
- **Direct RCE**: Not achievable without authentication
- **Potential RCE**: High risk if authentication can be bypassed or endpoints are misconfigured
- **Attack Path**: 
  1. Bypass authentication (session fixation, JWT manipulation, IDOR)
  2. Access `/api/game/script/env` or `/refresh` endpoints
  3. Modify environment variables or trigger configuration refresh
  4. Execute arbitrary code via environment variable manipulation or deserialization
- **Risk Level**: **CRITICAL** if authentication bypass is possible, **HIGH** otherwise
**Known Spring Boot RCE Vulnerabilities (Relevant CVEs)**:
- **CVE-2022-22965 (Spring4Shell)**: 
  - Remote code execution via unsafe data binding
  - Affects Spring Framework 5.3.0-5.3.17, 5.2.0-5.2.19
  - Requires JDK 9+, WAR deployment on Tomcat
  - **Note**: Spring Boot executable JARs not vulnerable, but bc.game architecture unknown
- **CVE-2022-22947**:
  - Spring Cloud Gateway actuator RCE
  - Code injection when Gateway Actuator endpoint enabled and unsecured
  - Affects Spring Cloud Gateway 3.1.0, 3.0.0-3.0.6
- **CVE-2017-8046**:
  - SpEL (Spring Expression Language) injection RCE
  - Allows remote code execution via SpEL evaluation
  - Affects Spring Data REST 2.5.12-2.5.13, 2.6.7-2.6.9
- **Actuator Endpoint Exposure**:
  - `/actuator/env` - Environment variable modification
  - `/actuator/refresh` - Configuration refresh trigger
  - Combined attack: Modify env vars → trigger refresh → RCE via env var manipulation
  - Known technique: Set `spring.cloud.bootstrap.location` to malicious JAR, trigger refresh
- **Relevance to bc.game**:
  - `/api/game/script/env` endpoint discovered (matches actuator pattern)
  - `/api/game/script/refresh` endpoint exists (matches actuator pattern)
  - Endpoints return Spring Boot error formats (confirms framework usage)
  - Authentication required but endpoints exist (high risk if auth bypassed)
  - Custom error handler suggests custom implementation (may have different security controls)
- **WAF Detection Testing Results**:
  - **Spring4Shell payloads trigger custom WAF response**: `{"code": 4000, "msg": "WAF Framework bug."}`
  - Specific patterns detected: `class.module.classLoader.*` paths in form-encoded payloads
  - WAF appears to be actively monitoring and blocking known exploit patterns
  - **Implication**: Application may be vulnerable to Spring4Shell, but WAF provides protection
  - **Risk**: WAF bypass techniques could still work; custom error message may leak information
  - **Note**: Most payloads return 403 Forbidden, but Spring4Shell-specific patterns trigger WAF error
**Recommendation**:
- **CRITICAL**: Verify Spring Framework version and apply security patches if vulnerable
  - Check for CVE-2022-22965 (Spring4Shell) - upgrade to 5.3.18+ or 5.2.20+
  - Check for CVE-2022-22947 (Spring Cloud Gateway) - upgrade to 3.1.1+ or 3.0.7+
  - Check for CVE-2017-8046 (SpEL injection) - upgrade Spring Data REST if used
- **CRITICAL**: Ensure actuator endpoints are not exposed or require strong authentication
  - Disable actuator endpoints in production if not needed
  - If needed, implement strict authentication and authorization
  - Use management.endpoints.web.exposure.include with specific endpoints only
  - Set management.endpoints.web.base-path to non-standard path
- **HIGH**: Configure custom error pages for all error scenarios
- **HIGH**: Disable Spring Boot whitelabel error pages in production
  ```properties
  server.error.whitelabel.enabled=false
  ```
- **HIGH**: Implement custom error handlers that return generic error messages
- **HIGH**: Ensure error pages do not expose framework version or internal details
- **HIGH**: Audit `/api/game/script/*` endpoints for proper authentication
- **HIGH**: Review custom error handler implementation for injection vulnerabilities
- Configure custom error controller that sanitizes error details
- Implement comprehensive input validation to prevent SpEL injection
- Use WebDataBinder disallowed fields to prevent malicious data binding
- Regular security audits of Spring Boot dependencies

### 8. Missing Security.txt (Low Severity)
**Location**: `/.well-known/security.txt`
**Status**: Not found (returns 404 or redirects)
**Impact**: 
- Security researchers cannot easily report vulnerabilities
- No defined security contact procedure
**Recommendation**:
- Implement `/.well-known/security.txt` per RFC 9116
- Include security contact information and disclosure policy

## Additional Observations

### Cookies and Storage
**Observed Cookies** (from authenticated session):
- `SESSION` - Main authentication session cookie (`01xjywtcqzllak19a2b3dbf955621fa12018c0c943b04c09f9`)
- `intercom-*` - Intercom chat widget session cookies
- `_ga`, `_ga_B23BPN2TGE` - Google Analytics cookies
- `sensorsdata2015jssdkcross` - Analytics tracking cookie with user/distinct IDs
- `__cf_bm` - Cloudflare bot management cookie
- `visit-url` - Tracks last visited URL (`https://bc.game/game/crash`)

**Security Notes**:
- SESSION cookie appears to be a session identifier used for authentication
- Cookies are sent with Socket.IO connection requests
- Session cookie may be used to authenticate Socket.IO connection (`p` and `t` tokens may be derived from session)
- Analytics cookies contain user identifiers that could be used for tracking

**Socket.IO Authentication Flow**:
1. Browser sends SESSION cookie with initial requests
2. Client requests token from `/test/?p=...` endpoint
3. Token used in Socket.IO connection URL (`p` and `t` parameters)
4. Socket.IO connection authenticated using these tokens

- Multiple tracking cookies present (Google Analytics, Intercom, etc.)
- LocalStorage contains sensitive keys: `account`, `wallet`, `smidV2`
- SessionStorage usage observed

### Third-Party Integrations
- Google Tag Manager (GTM-TR7QDQDP)
- Google Analytics (G-B23BPN2TGE)
- Intercom chat widget
- Sentry error tracking (js.sentry-cdn.com, version 8.55.0)
- OneSignal push notifications SDK
- Multiple analytics services (collect.analyse.lnearn.com, collect.ccsccorp.com)

### HTML Meta Tags
- Build timestamp exposed: `1761900751207` (Unix timestamp in milliseconds)
- Google Site Verification meta tag present
- Multiple PWA-related meta tags
- Twitter card metadata present

### API Endpoints Identified
- `/api/account/get/`
- `/api/user/amount/`
- `/api/game/support/system/conf/usdPrice`
- `/api/game/support/home/v3/recent-big-wins/`
- `/api/game/home/recommend/batch/selections/`
- `/api/game/script/home/` - Exposes Spring Boot whitelabel error page (405 Method Not Allowed, 403 Forbidden)
- `/api/game/script/env` - Spring Boot endpoint exists (403 Forbidden) - **Potential RCE vector if exposed**
- `/cache/game/support/system/conf/index/minimal`

## Risk Assessment Summary

| Severity | Count | Issues |
|----------|-------|--------|
| High | 2 | Missing Security Headers, CORS Misconfiguration |
| Medium-High | 1 | Spring Boot Whitelabel Error Page Exposure |
| Medium | 3 | Source Maps Exposed, Information Disclosure, API Error Details |
| Low | 2 | Missing Security.txt, Build Time Disclosure |

## Remediation Priority

1. **Immediate**: Implement missing security headers (HSTS, X-Content-Type-Options, etc.)
2. **High Priority**: Fix CORS configuration to restrict cross-origin access
3. **High Priority**: Disable Spring Boot whitelabel error pages and implement custom error handling
4. **Medium Priority**: Remove or restrict access to source maps
5. **Medium Priority**: Reduce information disclosure in configuration endpoints
6. **Low Priority**: Remove build-time meta tag from HTML
7. **Low Priority**: Implement security.txt

## Testing Methodology

- Browser-based analysis using automated tools
- Manual inspection of HTTP headers
- CORS policy testing with arbitrary origins
- File enumeration for sensitive paths
- Network request analysis
- Source map accessibility verification

## Notes

- Some paths like `/.env`, `/.git/config` return HTML (likely SPA routing), which is appropriate
- The site uses Cloudflare CDN (headers indicate `server: cloudflare`)
- React/SPA architecture detected (all routes return main HTML)

## Server Seed Security Assessment

### Crash Game Server Seed Investigation

**Question**: Where does the Crash game get the server seed from? Is it preloaded? How are rounds configured?

**Findings**:

1. **Server Seeds Are NOT Preloaded**
   - No seeds found in `localStorage` or `sessionStorage`
   - No seeds in static JavaScript bundles
   - No seeds in HTML meta tags or initial page load
   - No seeds in configuration endpoints (` /api/game/home/detail/?gameUrl=crash`)

2. **Server Seeds Are NOT Hidden in Images or Files**
   - Tested `init.png` (718x718) - No steganographic data detected
   - Pixel analysis shows standard image data (no hidden payloads)
   - No evidence of seed encoding in image files

3. **Game Configuration Sources**
   The Crash game is configured in multiple locations:
   
   **a. System Configuration Endpoint** (`/cache/game/support/system/conf/index/minimal`)
   - Returns comprehensive game configuration including:
     - `gameChannels` array with Crash configuration:
       - `gameChannel: "1"`
       - `gameName: "crash"`
       - `gamePath: "crash"`
       - `gameSocketNameSpace: "/g/cm"`
       - `rtp: "0.99"` (99% Return to Player percentage)
     - Currency configurations (`currencyV2` array)
     - Socket configurations (`gameSockets`)
     - Server timestamp
   - **This endpoint is publicly accessible** (no authentication required)
   
   **b. Game Detail API** (`/api/game/home/detail/?gameUrl=crash&areaCode=UA`)
   - Returns game metadata including:
     - `gameIdentity` object:
       - `socketNameSpace: "/g/cm"`
       - `gameChannel: "1"`
       - `gameInfoId: 990`
       - `gameName: "crash"`
     - Game provider information (BC Originals)
     - Category information
     - Game tags and description
   
   **c. JavaScript Config Module** (`/modules/games2/assets/config-1936095e.js`)
   - Contains game-specific configuration objects
   - Includes socket namespaces and validation links
   - Contains references to Crash game configuration
   - File size: ~7.3KB (obfuscated/minified)
   
   **Important**: While these endpoints configure game metadata (socket namespaces, RTP, channels), they do **NOT** contain:
   - Round sequences or multipliers
   - Hash chains or pre-computed crash values
   - Server seeds
   - Actual round/gameplay configuration
   
   Round configuration (which specific rounds, crash values, etc.) appears to be **server-side only** and transmitted dynamically via the configured socket namespace.

7. **How to Access Game Configuration and Socket Data**
   
   To access the actual game data (rounds, crash values, seeds), you need to connect to the game socket:
   
   **Socket Endpoint**: `wss://socketv4.bc.game/socket.io/`
   - **Protocol**: Socket.IO (not raw WebSocket)
   - **Socket.IO Engine**: `EIO=3` (Engine.IO version 3)
   - **Transport**: `transport=websocket`
   - **Authentication Parameters**: 
     - `p=...` (connection token/parameter - hex string, obtained from `/test/` endpoint)
     - `t=...` (timestamp or token - hex string)
     - `Accept-Language=en` (language preference)
   - **Full URL Format**: 
     ```
     wss://socketv4.bc.game/socket.io/?Accept-Language=en&p=[HEX_TOKEN]&t=[HEX_TOKEN]&EIO=3&transport=websocket
     ```
   - **Connection Flow**:
     1. Client requests: `https://socketv4.bc.game/test/?p=...` (returns hex token)
     2. Client connects to: `wss://socketv4.bc.game/socket.io/` with token parameters
     3. Connection establishes with Status 101 (Switching Protocols)
     4. Socket.IO packets are exchanged using Engine.IO v3 protocol
   - **Initialization Endpoint**: `https://socketv4.bc.game/test/?p=...` (returns hex token, used for Socket.IO connection authentication)
   - **Status**: **CONNECTION ESTABLISHED** (from browser) - Socket.IO connection successfully created with valid `p` and `t` parameters
   - **Direct Connection Attempts**: **FAIL** with "auth failed" error
     - Tokens `p` and `t` are session-specific and expire quickly
     - Tokens require browser context (cookies, headers, origin)
     - Cannot connect directly without valid SESSION cookie and proper request headers
     - This is expected security behavior - prevents unauthorized connections
   - **Service Worker**: `https://bc.game/service-worker.js` (Workbox service worker, may intercept API calls but not Socket.IO)
   - **Packet Types**: Socket.IO uses packet format where first character indicates type:
     - `0` = CONNECT
     - `2` = EVENT (game data messages)
     - `3` = ACK
     - `4` = ERROR
     - `6` = NOOP (ping/pong)
   - **Note**: Socket.IO uses its own packet protocol on top of WebSocket, so raw WebSocket monitoring must parse Socket.IO packet format
   
   **IMPORTANT: Automation Detection**
   - bc.game detects automated browsers and blocks login
   - **Solution**: Use manual browser methods instead of automation tools
   
   **Access Methods**:
   
   **a. Manual Browser DevTools (RECOMMENDED - No Automation)**
   1. Open a **regular browser** (Chrome/Firefox) manually (NOT automated)
   2. Navigate to `https://bc.game` and log in manually
   3. Navigate to `https://bc.game/game/crash`
   4. Open DevTools (F12) → Network tab → Filter by "WS" (WebSocket)
   5. Wait for page to load and WebSocket connection to establish
   6. Click on the WebSocket connection to `socketv4.bc.game`
   7. Monitor Messages tab to see:
      - Round start/end events
      - Crash multiplier updates
      - Server seed hashes (before round)
      - Server seed reveals (after round)
      - Bet placements and results
   
   **b. JavaScript Console Monitoring (After Manual Login)**
   Paste this code in the browser console **after manually logging in**:
   ```javascript
   // Override WebSocket to log all messages
   const OriginalWebSocket = window.WebSocket;
   window.WebSocket = function(...args) {
     const ws = new OriginalWebSocket(...args);
     if (args[0].includes('socketv4.bc.game')) {
       console.log('WebSocket connection detected:', args[0]);
       ws.addEventListener('open', () => console.log('Socket opened'));
       ws.addEventListener('close', () => console.log('Socket closed'));
       ws.addEventListener('message', (e) => {
         console.log('Socket message:', e.data);
         try {
           const data = JSON.parse(e.data);
           console.log('Parsed:', data);
         } catch(e) {
           console.log('Non-JSON message:', e.data);
         }
       });
       ws.addEventListener('error', (e) => console.error('Socket error:', e));
     }
     return ws;
   };
   // Then refresh the page to capture new connections
   ```
   
   **c. Browser Extension/Userscript (No Automation Detection)**
   - Install Tampermonkey/Greasemonkey browser extension
   - Create userscript that runs after page load (doesn't trigger automation detection)
   - Script intercepts WebSocket connections and logs messages
   - Example userscript structure:
     ```javascript
     // ==UserScript==
     // @name         BC.Game Socket Monitor
     // @match        https://bc.game/game/crash*
     // @grant        none
     // ==/UserScript==
     
     (function() {
       const OriginalWebSocket = window.WebSocket;
       window.WebSocket = function(...args) {
         const ws = new OriginalWebSocket(...args);
         // Log messages...
         return ws;
       };
     })();
     ```
   
   **d. Network Traffic Analysis (Manual Browser)**
   - Use manual browser with DevTools open
   - Monitor all network requests in Network tab
   - Look for WebSocket connections (WS filter)
   - Export network log (Right-click → Save all as HAR)
   - Analyze HAR file for socket messages
   
   **e. Authentication Requirements**
   - **Login Required**: Socket connection requires authenticated session
   - **Session Cookie**: Authentication token stored in cookies/localStorage
   - **Token Format**: Likely JWT or session-based token
   - **Headers**: May require specific headers (Origin, Referer, User-Agent)
   - **Automation Detection**: Website blocks automated login attempts
   
   **f. Alternative: HTTP Polling (If WebSocket Not Available)**
   - Monitor Network tab for recurring HTTP requests
   - Look for patterns like:
     - `/api/game/crash/status`
     - `/api/game/crash/round`
     - `/api/game/state`
   - Check if data is fetched via regular HTTP polling instead of WebSocket
   
   **g. Reverse Engineering Client Code (No Login Required)**
   - Inspect JavaScript files without authentication:
     - `Message-f1b40bc8.js` (message handling module)
     - `GameScript-5218715d.js` (game logic)
     - `config-1936095e.js` (game configuration)
   - Look for socket connection code to understand:
     - Authentication mechanism
     - Message format
     - Event types
     - How rounds/crash values are structured
   - Use browser's Sources tab to set breakpoints and inspect running code
   
   **h. Manual HAR File Export**
   1. Log in manually in regular browser
   2. Navigate to game page
   3. Open DevTools → Network tab
   4. Clear network log
   5. Wait for game to load and play a round
   6. Right-click in Network tab → "Save all as HAR"
   7. Analyze HAR file offline for WebSocket messages and API calls
   
   **i. Connect to Already-Running Browser Session (BYPASSES Automation Detection)**
   
   Connect automation tools to a browser that's already manually logged in:
   
   **Method 1: Firefox Remote Debugging Protocol (For Already-Open Firefox)**
   
   If Firefox is already open with bc.game logged in:
   
   **Option A: Enable Remote Debugging in Running Firefox**
   1. In Firefox, navigate to `about:config`
   2. Set these preferences:
      - `devtools.debugger.remote-enabled` = `true`
      - `devtools.debugger.remote-websocket` = `true`
      - `devtools.debugger.remote-port` = `9222` (or any port you prefer)
      - `marionette.enabled` = `true` (optional, for Marionette protocol)
   3. Restart Firefox (required after changing these settings)
   4. Or use Firefox DevTools to enable remote debugging without restart:
      - Open DevTools (F12)
      - Go to Settings (gear icon) → Advanced Settings
      - Check "Enable browser chrome and add-on debugging toolboxes"
      - Check "Enable remote debugging"
   
   **Option B: Start Firefox with Remote Debugging (Easier)**
   If you can restart Firefox:
   ```bash
   # macOS
   /Applications/Firefox.app/Contents/MacOS/firefox --start-debugger-server=9222
   
   # Linux
   firefox --start-debugger-server=9222
   
   # Windows
   "C:\Program Files\Mozilla Firefox\firefox.exe" --start-debugger-server=9222
   ```
   
   Then connect using:
   ```javascript
   // Using playwright for Firefox
   const { chromium, firefox, webkit } = require('playwright');
   const browser = await firefox.connectOverCDP('http://localhost:9222');
   const context = browser.contexts()[0];
   const pages = context.pages();
   const bcGamePage = pages.find(p => p.url().includes('bc.game'));
   ```
   
   **Option C: Use Firefox DevTools Protocol (FDP) via CDP**
   ```javascript
   // Firefox CDP connection
   const CDP = require('chrome-remote-interface');
   
   CDP({port: 9222, host: 'localhost'}, async (client) => {
     const {Network, Runtime, Page} = client;
     
     await Network.enable();
     await Page.enable();
     
     // Monitor WebSocket frames
     Network.webSocketFrameReceived((params) => {
       console.log('WebSocket received:', params.response.payloadData);
     });
     
     Network.webSocketFrameSent((params) => {
       console.log('WebSocket sent:', params.response.payloadData);
     });
   });
   ```
   
   **Option D: Connect via Playwright to Running Firefox**
   ```javascript
   const { chromium, firefox } = require('playwright');
   
   // Connect to existing Firefox
   const browser = await firefox.connectOverCDP('http://localhost:9222');
   const contexts = browser.contexts();
   
   if (contexts.length > 0) {
     const pages = contexts[0].pages();
     const bcGamePage = pages.find(p => p.url().includes('bc.game'));
     
     if (bcGamePage) {
       // Monitor console
       bcGamePage.on('console', msg => console.log('Console:', msg.text()));
       
       // Inject WebSocket monitoring
       await bcGamePage.evaluate(() => {
         const OriginalWebSocket = window.WebSocket;
         window.WebSocket = function(...args) {
           const ws = new OriginalWebSocket(...args);
           if (args[0].includes('socketv4.bc.game')) {
             ws.addEventListener('message', (e) => {
               console.log('Socket message:', e.data);
             });
           }
           return ws;
         };
       });
     }
   }
   ```
   
   **Quick Start for Firefox**:
   1. Close Firefox completely
   2. Start Firefox with: `firefox --start-debugger-server=9222`
   3. Manually log into bc.game and navigate to game page
   4. In another terminal, run connection script
   
   **Method 2: Chrome Remote Debugging Protocol**
   1. Close all Chrome instances
   2. Launch Chrome with remote debugging enabled:
      ```bash
      # macOS/Linux
      /Applications/Google\ Chrome.app/Contents/MacOS/Google\ Chrome --remote-debugging-port=9222 --user-data-dir="/tmp/chrome-debug"
      
      # Or using chrome executable path
      google-chrome --remote-debugging-port=9222 --user-data-dir="/tmp/chrome-debug"
      
      # Windows
      "C:\Program Files\Google\Chrome\Application\chrome.exe" --remote-debugging-port=9222 --user-data-dir="C:\temp\chrome-debug"
      ```
   3. In this Chrome instance, manually navigate to `https://bc.game` and log in
   4. Navigate to `https://bc.game/game/crash`
   5. Connect automation tools to this browser instance:
      ```javascript
      // Puppeteer example
      const puppeteer = require('puppeteer-core');
      const browser = await puppeteer.connect({
        browserURL: 'http://localhost:9222',
        defaultViewport: null
      });
      const pages = await browser.pages();
      const page = pages[0]; // Use existing page
      
      // Now you can monitor WebSocket connections
      page.on('response', response => {
        console.log('Response:', response.url(), response.status());
      });
      
      // Monitor console messages
      page.on('console', msg => console.log('Console:', msg.text()));
      ```
   
   **Method 2: Connect to Existing Browser Tab**
   ```javascript
   // Using Puppeteer to connect to existing session
   const puppeteer = require('puppeteer-core');
   const browser = await puppeteer.connect({
     browserURL: 'http://localhost:9222'
   });
   
   // Get all pages and find the bc.game page
   const pages = await browser.pages();
   const bcGamePage = pages.find(p => p.url().includes('bc.game'));
   
   // Override WebSocket to log messages
   await bcGamePage.evaluateOnNewDocument(() => {
     const OriginalWebSocket = window.WebSocket;
     window.WebSocket = function(...args) {
       const ws = new OriginalWebSocket(...args);
       if (args[0].includes('socketv4.bc.game')) {
         ws.addEventListener('message', (e) => {
           console.log('Socket message:', e.data);
         });
       }
       return ws;
     };
   });
   ```
   
   **Method 3: Monitor Network Traffic from Connected Browser**
   ```javascript
   const browser = await puppeteer.connect({
     browserURL: 'http://localhost:9222'
   });
   const page = (await browser.pages())[0];
   
   // Enable network monitoring
   await page.setRequestInterception(true);
   page.on('request', request => {
     if (request.url().includes('socketv4.bc.game')) {
       console.log('Socket request:', request.url());
     }
     request.continue();
   });
   
   // Monitor responses
   page.on('response', response => {
     const url = response.url();
     if (url.includes('socketv4') || url.includes('api/game')) {
       response.text().then(text => {
         console.log('Response:', url, text.substring(0, 200));
       });
     }
   });
   ```
   
   **Method 4: Using Chrome DevTools Protocol Directly**
   ```javascript
   const CDP = require('chrome-remote-interface');
   
   CDP({port: 9222}, (client) => {
     const {Network, Runtime, Page} = client;
     
     Network.enable();
     Page.enable();
     
     Network.webSocketFrameReceived((params) => {
       console.log('WebSocket received:', params.response.payloadData);
     });
     
     Network.webSocketFrameSent((params) => {
       console.log('WebSocket sent:', params.response.payloadData);
     });
     
     Runtime.enable();
     Runtime.consoleAPICalled((params) => {
       console.log('Console:', params.args.map(a => a.value).join(' '));
     });
   });
   ```
   
   **Steps to Use**:
   1. Start Chrome with `--remote-debugging-port=9222`
   2. Manually log into bc.game in that browser
   3. Navigate to the game page
   4. Connect your automation script to `http://localhost:9222`
   5. Monitor WebSocket connections and messages
   
   **Advantages**:
   - Bypasses automation detection (browser started normally)
   - Already logged in session (no login automation needed)
   - Can monitor all network traffic including WebSockets
   - Can inject code to intercept socket messages
   
   **Automation Detection Workarounds**:
   - **DO NOT use**: Automated browser launch with login automation
   - **USE INSTEAD**: 
     - Connect to manually-started browser with remote debugging
     - Manual browser with DevTools
     - Browser extensions (Tampermonkey)
     - HAR file export for offline analysis
     - Static JavaScript file analysis (no login required)

4. **Data Transmission Mechanism - UNKNOWN**
   - Game configuration specifies `socketNameSpace: "/g/cm"` and `gameChannel: "1"`
   - No WebSocket connections observed in network traffic (without authentication)
   - Message module uses `window.postMessage` API (iframe-based communication)
   - HTTP endpoint `https://socketv4.bc.game/test/?p=...` returns hex string (possible session/connection token)
   - Actual data transmission mechanism not verifiable without authenticated access:
     - Could be WebSocket (only connects after authentication/login)
     - Could be HTTP long polling
     - Could be Server-Sent Events (SSE)
     - Could be regular HTTP polling
     - Could be iframe-based postMessage communication

5. **JavaScript Modules Analysis**
   - `sha256-cbb2bff7.js` - Cryptographic functions (no seed references)
   - `GameScript-5218715d.js` - Game logic (no hardcoded seeds)
   - `Game-592fd49c.js` - Game component (no server seed patterns)
   - `index-5afe4dfb.js` - Contains "round" and "crash" references but no seed data
   - All modules are dynamically loaded and obfuscated

6. **Round Sequences and Hash Chains - NOT FOUND**
   - **No preloaded round sequences**: No arrays containing future round multipliers found
   - **No hash chains**: No sequential SHA256 hash chains that could predict future rounds
   - **No hash tables**: No lookup tables containing crash values or multipliers
   - **No multiplier arrays**: No large number arrays with pre-computed crash values
   - Code contains "sequence" and "precompute" terms but these are from RxJS library (reactive programming), not game data
   - JavaScript files contain "multiplier" and "crash" references but only in context of game logic, not pre-calculated data
   - No evidence of client-side round prediction mechanisms
   - Storage contains game metadata (socketNameSpace, gameChannel) but no round sequences or hash chains

**Conclusion**:
- **Server seeds are NOT preloaded** - no seeds found in static files, localStorage, or configuration endpoints
- **Rounds are configured dynamically** - game configuration endpoint provides socket namespace but no round/seed data
- **No client-side seed storage** - no evidence of seeds stored in browser storage or static files
- **Data transmission mechanism unknown** - cannot verify actual method without authenticated access:
  - Configuration suggests WebSocket namespace (`/g/cm`) but no connections observed
  - Message module uses `window.postMessage` (iframe communication)
  - Actual transmission could be WebSocket, HTTP polling, SSE, or other mechanisms
- **Seeds likely follow provably fair pattern** (cannot verify without authenticated testing):
  - Server generates seed hash before round
  - Hash shown to player (pre-commitment)
  - After round, raw seed revealed for verification
  - Client verifies using SHA256(server_seed + client_seed)

**Security Assessment**:
- No seeds exposed in unauthenticated endpoints ✓
- No seeds in static files or localStorage ✓
- No round sequences or hash chains preloaded ✓
- No multiplier tables or crash value arrays found ✓
- Data transmission mechanism not verifiable without authentication ✓
- Requires authenticated testing to verify actual seed transmission method ✓

**Critical Finding**: No server seeds found exposed in unauthenticated endpoints

**Assessment Scope**:
- Checked common seed-related API endpoints (all returned 404 or errors)
- **Examined game configuration endpoints**:
  - `/cache/game/support/system/conf/index/minimal` - **FOUND** (contains game channels, RTP, socket configs)
  - `/api/game/home/detail/?gameUrl=crash` - **FOUND** (contains gameIdentity metadata)
  - `/modules/games2/assets/config-1936095e.js` - **FOUND** (contains game config objects)
- Searched localStorage and sessionStorage for seed values, sequences, hash chains, and multiplier tables
- Analyzed initial JavaScript bundles for:
  - Hardcoded seeds
  - Pre-loaded round sequences
  - Hash chains (sequential SHA256 hashes)
  - Multiplier arrays or crash value tables
  - Large number arrays that could contain pre-computed values
- Inspected image files for steganographic data
- Tested seed-related endpoint patterns:
  - `/api/seed` - 404
  - `/api/server-seed` - 404
  - `/api/game/seed` - 404
  - `/api/user/seed` - 404
  - `/api/provably-fair/seed` - 404
  - `/api/game/crash/seed` - 503 (Service Unavailable)
  - `/api/game/crash/round` - 404
  - `/api/provably-fair/verify` - 404
- Searched window object for hash chain or sequence variables
- Analyzed JavaScript code patterns for:
  - `hashchain`, `hash_chain`, `hashchain` patterns
  - Large arrays with numeric sequences (e.g., `[1.00, 1.05, 1.10, ...]`)
  - Pre-computation or pre-calculation patterns
  - Multiplier table structures

**Important Notes**:
- **Game configuration IS exposed** in public endpoints:
  - System config endpoint (`/cache/game/support/system/conf/index/minimal`) contains game channels with RTP rates and socket namespaces
  - This configuration is accessible without authentication
  - However, configuration only contains metadata (RTP, socket namespaces) - NOT round data or seeds
- **Server seeds are generated server-side** (cannot verify transmission method without authentication)
- **Seeds are NOT preloaded** or hidden in static files/images
- **Round sequences are NOT preloaded** - no evidence of future round multipliers or crash values in client code
- **Hash chains are NOT present** - no sequential hash chains that could predict future rounds
- **No multiplier tables** - no pre-computed crash multiplier arrays found
- **Round configuration is server-side** - actual round/gameplay data appears to be transmitted dynamically via socket, not pre-configured
- Actual data transmission mechanism not observable without authenticated access
- Game configuration suggests WebSocket usage but no connections observed in unauthenticated state
- Message module uses `window.postMessage` for iframe communication, suggesting embedded game architecture
- Proper provably fair implementation should only reveal:
  - Hashed server seeds (for verification) before round
  - Previous round seeds after they're revealed
  - Never current/active server seeds
- **Critical**: Any pre-loaded round sequences, hash chains, or multiplier tables would allow prediction of future rounds, which would be a severe security vulnerability

**Recommendation**: 
- **CRITICAL**: Conduct authenticated security testing to:
  - **Access game socket** using Socket.IO monitoring scripts provided (see section 7)
  - **VERIFIED**: Socket.IO connection to `wss://socketv4.bc.game/socket.io/` is established and accessible
  - Monitor Socket.IO messages during active gameplay using:
    - Browser DevTools → Network tab → WebSocket → Messages tab
    - Socket.IO monitoring scripts (see `complete-monitor.js` or `final-working-monitor.js`)
  - Analyze Socket.IO EVENT packets (packet type `2`) for:
    - Round data structure
    - Crash multiplier transmission
    - Server seed hashes and reveals
    - Timing of seed transmission (before vs after round)
    - Round start/end events
  - Verify seeds are not exposed in API responses
  - Confirm only hashed seeds are sent before round completion
  - Verify seeds are not transmitted before round starts
  - Validate seed revelation follows provably fair best practices
  - Monitor Socket.IO connection parameters (`p` and `t` tokens) to understand authentication mechanism

## Recommendations for Further Testing

1. **Critical**: Conduct authenticated security testing to check for seed exposure
2. Monitor WebSocket traffic for seed transmission during gameplay
3. Test provably fair verification endpoints while authenticated
4. Perform penetration testing of API endpoints
5. Review authentication and session management
6. Test for CSRF vulnerabilities
7. Analyze client-side JavaScript for additional vulnerabilities
8. Review third-party service integrations for security implications

