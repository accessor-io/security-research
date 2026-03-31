// Example: How to configure Firefox to use a Brazilian proxy server
// 
// If you have a VPS/server in Brazil with IP address: YOUR_BRAZIL_SERVER_IP
// And you set up a proxy on port: YOUR_PROXY_PORT (e.g., 1080 for SOCKS5, 8080 for HTTP)
//
// Add these lines to your user.js file:

// For SOCKS5 proxy (recommended):
// user_pref("network.proxy.type", 1);
// user_pref("network.proxy.socks", "YOUR_BRAZIL_SERVER_IP");
// user_pref("network.proxy.socks_port", YOUR_PROXY_PORT);
// user_pref("network.proxy.socks_version", 5);
// user_pref("network.proxy.socks_remote_dns", true);

// For HTTP proxy:
// user_pref("network.proxy.type", 1);
// user_pref("network.proxy.http", "YOUR_BRAZIL_SERVER_IP");
// user_pref("network.proxy.http_port", YOUR_PROXY_PORT);
// user_pref("network.proxy.ssl", "YOUR_BRAZIL_SERVER_IP");
// user_pref("network.proxy.ssl_port", YOUR_PROXY_PORT);

// Example with actual values (replace with your server):
// user_pref("network.proxy.type", 1);
// user_pref("network.proxy.socks", "200.123.45.67");
// user_pref("network.proxy.socks_port", 1080);
// user_pref("network.proxy.socks_version", 5);
// user_pref("network.proxy.socks_remote_dns", true);
