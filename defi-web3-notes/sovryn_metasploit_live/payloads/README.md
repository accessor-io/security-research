Payload Collection for sovryn.app Security Testing
===================================================

This directory contains organized payload collections based on security findings from the sovryn.app penetration testing engagement.

TARGET INFORMATION:
------------------
- Main Domain: sovryn.app
- IP Addresses: 104.26.0.181, 172.67.68.94, 104.26.1.181 (Cloudflare CDN)
- Infrastructure: Cloudflare + Netlify Edge
- Discovered Subdomains: stay.sovryn.app, origins.sovryn.app, bos-origins.sovryn.app, forum.sovryn.app
- Apache Tomcat: Port 8080 (/admin/j_security_check - 403 Forbidden)
- Apache UserDir: Multiple user directories discovered

PAYLOAD FILES:
--------------

1. sql_injection_payloads.txt
   - Basic SQL injection payloads
   - Union-based SQL injection
   - Blind SQL injection (Boolean and Time-based)
   - Error-based SQL injection
   - Stacked queries
   - Encoded payloads
   - Metasploit module-specific payloads

2. path_traversal_payloads.txt
   - Basic path traversal payloads
   - Windows and Linux/Unix specific paths
   - Encoded and double-encoded payloads
   - Unicode encoded payloads
   - Null byte injection
   - Apache UserDir traversal payloads

3. webdav_payloads.txt
   - WebDAV method exploitation (OPTIONS, PROPFIND, PUT, MKCOL, DELETE, etc.)
   - File upload payloads (PHP, JSP shells)
   - Directory creation payloads
   - CURL commands for testing
   - Metasploit module payloads

4. tomcat_payloads.txt
   - Apache Tomcat Manager App exploitation
   - Default credentials list
   - WAR file deployment
   - JSP webshells
   - CVE-specific payloads (CVE-2017-12615, CVE-2019-0232, CVE-2020-1938)
   - Metasploit Tomcat modules

5. ssrf_payloads.txt
   - Basic SSRF payloads (localhost, internal IPs)
   - Cloud metadata endpoints (AWS, Azure, GCP)
   - File protocol exploitation
   - Gopher, Dict, LDAP protocols
   - Encoded and double-encoded payloads
   - IPv6 and alternative IP formats
   - Cloudflare-specific bypasses

6. xss_payloads.txt
   - Basic XSS payloads
   - Encoded XSS payloads
   - Event handler payloads
   - Polyglot payloads
   - DOM-based XSS
   - Stored XSS with cookie theft
   - Filter bypass techniques

7. command_injection_payloads.txt
   - Basic command injection (Unix/Linux)
   - Windows command injection
   - Blind command injection
   - Out-of-band exfiltration
   - Reverse shell payloads (multiple languages)
   - Encoded payloads

8. apache_userdir_payloads.txt
   - Testing URLs for discovered user directories
   - Path traversal from user directories
   - File enumeration payloads
   - Based on apache_enum.txt findings

9. subdomain_takeover_payloads.txt
   - CNAME testing for discovered subdomains
   - Common takeover targets (GitHub, Heroku, AWS S3, CloudFront, etc.)
   - Testing commands (dig, nslookup, host)
   - Payload verification techniques
   - Metasploit modules

USAGE NOTES:
------------
- Replace ORIGIN_IP with your actual IP address in reverse shell payloads
- Replace target IPs and domains with actual values from target_ip.txt
- Test payloads in a controlled environment first
- Some payloads may need encoding/decoding based on target application
- Always ensure proper authorization before testing

METASPLOIT INTEGRATION:
-----------------------
Many payloads include notes for Metasploit module usage. Refer to individual payload files for specific module names and parameters.

LEGAL DISCLAIMER:
-----------------
These payloads are provided for authorized security testing only. Unauthorized use of these payloads against systems you do not own or have explicit written permission to test is illegal and unethical.














