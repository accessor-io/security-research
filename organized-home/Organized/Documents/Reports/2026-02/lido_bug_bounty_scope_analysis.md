# Lido Bug Bounty Program - Web Application Scope Analysis

**Source**: https://immunefi.com/bug-bounty/lido/scope/#top  
**Last Updated**: 10 November 2025  
**Live Since**: 22 May 2021  
**Maximum Bounty**: $2,000,000  
**Triaged by**: Immunefi  
**PoC Required**: Yes

## Program Overview

Lido is a liquid staking solution for Ethereum, backed by industry-leading staking providers and community stakers. It allows users to stake their ETH without locking up assets or maintaining infrastructure, while still participating in on-chain activities.

**Focus**: Web Applications Only

## Web Application Assets in Scope

### Primary Web Application Targets
- **Websites and Applications** (multiple instances)
  - Added: 2 June 2025
  - Added: 31 July 2025

### Auxiliary Services
- **Websites and Applications - Auxiliary Services** (multiple instances)
  - Added: 2 June 2025

**Note**: Specific domain names and subdomains are listed in the Immunefi scope table. Only listed subdomains are in scope.

## Web Application Impact Categories in Scope

### Critical Severity Impacts (Web Applications)

1. **Execute arbitrary system commands**
   - For Auxiliary services: Only vulnerabilities leading to application takeover qualify

2. **Direct theft of user funds**
   - Theft through web application vulnerabilities
   - Funds at-rest or in-motion via web interface

3. **Taking and/modifying authenticated actions** (with or without blockchain state interaction) on behalf of other users without any interaction by that user:
   - Changing registration information
   - Commenting
   - Voting
   - Making trades
   - Withdrawals
   - Any authenticated action without user consent

4. **Subdomain takeover with already-connected wallet interaction**
   - Subdomain takeover that enables malicious wallet interactions

5. **Malicious interactions with an already-connected wallet**, such as:
   - Modifying transaction arguments or parameters
   - Substituting contract addresses
   - Submitting malicious transactions
   - Transaction manipulation through web interface

6. **Any governance voting result manipulation**
   - Manipulating votes through web application vulnerabilities

### High Severity Impacts (Web Applications)

1. **Changing sensitive details of other users** (including modifying browser local storage) without already-connected wallet interaction and with up to one click of user interaction:
   - Email modification
   - Password modification
   - Browser local storage manipulation
   - User profile data changes

2. **Subdomain takeover without already-connected wallet interaction**
   - Subdomain takeover that doesn't require wallet connection

## Web Application Testing Focus Areas

### Authentication & Authorization
- Session management vulnerabilities
- Authentication bypass
- Privilege escalation
- CSRF on authenticated actions
- Broken access controls

### Wallet Integration Security
- Transaction parameter manipulation
- Contract address substitution
- Malicious transaction injection
- Wallet connection vulnerabilities
- Transaction signing bypass

### Client-Side Security
- XSS (Cross-Site Scripting)
- Local storage manipulation
- DOM-based vulnerabilities
- Client-side injection attacks
- Browser storage security

### Subdomain Security
- Subdomain takeover vulnerabilities
- DNS misconfigurations
- CNAME hijacking
- Certificate validation issues

### API Security
- API authentication bypass
- Rate limiting bypass
- Input validation issues
- API endpoint enumeration
- GraphQL/REST API vulnerabilities

## Web Application Out of Scope Items

### Program-Specific Out of Scope (Web Applications)

1. Best practice critiques
2. Reports regarding domains not listed under the scope section are paid at contributors discretion
3. Subdomains other than the one listed in the scope table are not included
4. For Auxiliary services: Only vulnerabilities leading to application takeover qualify as "Execute arbitrary system commands"
5. Impacts on test files and configuration files unless stated otherwise
6. Impacts requiring phishing or other social engineering attacks against project's employees and/or customers

### Default Out of Scope (Web Applications)

1. Impacts requiring attacks that the reporter has already exploited themselves, leading to damage
2. Impacts caused by attacks requiring access to leaked keys/credentials
3. Impacts caused by attacks requiring access to privileged admin accounts without additional modifications to the privileges attributed
4. Mentions of secrets, access tokens, API keys, private keys, etc. in Github will be considered out of scope without proof that they are in-use in production
5. Best practice recommendations
6. Feature requests
7. Impacts on test files and configuration files unless stated otherwise in the bug bounty program
8. Impacts requiring phishing or other social engineering attacks against project's employees and/or customers

## Key Web Application Testing Areas

### Frontend Security
- JavaScript injection vulnerabilities
- React/Vue/Angular framework-specific issues
- Client-side routing vulnerabilities
- WebSocket security
- Service Worker vulnerabilities
- Progressive Web App (PWA) security

### Wallet Integration Testing
- MetaMask/WalletConnect integration flaws
- Transaction signing process vulnerabilities
- Message signing bypass
- Wallet connection state manipulation
- Transaction parameter tampering
- Contract address validation bypass

### Authentication & Session Management
- JWT token vulnerabilities
- Session fixation
- OAuth/OIDC implementation flaws
- Multi-factor authentication bypass
- Password reset vulnerabilities
- Account takeover vectors

### API & Backend Communication
- REST API security
- GraphQL vulnerabilities
- WebSocket authentication
- CORS misconfigurations
- API rate limiting bypass
- Server-side request forgery (SSRF)

### Storage & Data Handling
- LocalStorage/SessionStorage vulnerabilities
- IndexedDB security
- Cookie security (HttpOnly, Secure, SameSite)
- Cache poisoning
- Sensitive data exposure

### Infrastructure & Configuration
- Subdomain takeover
- DNS misconfigurations
- SSL/TLS vulnerabilities
- HTTP security headers
- Content Security Policy (CSP) bypass
- Mixed content issues

## Reporting Requirements

- **PoC Required**: Yes
- **Triaged by**: Immunefi
- **Focus**: Production web applications only
- **Impact Classification**: Must demonstrate actual impact on users or protocol

## Web Application Testing Strategy

### Initial Reconnaissance
1. Identify all in-scope domains and subdomains from Immunefi scope table
2. Map web application architecture (SPA, MPA, PWA)
3. Identify technology stack (frameworks, libraries, APIs)
4. Enumerate API endpoints
5. Identify wallet integration points

### High-Priority Test Cases
1. **Wallet Interaction Manipulation**
   - Test transaction parameter modification
   - Verify contract address validation
   - Test transaction signing process
   - Check for transaction replay vulnerabilities

2. **Authentication Bypass**
   - Test for session management flaws
   - Verify authorization checks
   - Test for privilege escalation
   - Check for CSRF on critical actions

3. **Client-Side Storage**
   - Test local storage manipulation
   - Verify sensitive data exposure
   - Check for XSS leading to storage access

4. **Subdomain Security**
   - Verify DNS configurations
   - Test for subdomain takeover vectors
   - Check certificate validation

5. **API Security**
   - Test authentication on API endpoints
   - Verify input validation
   - Test for rate limiting bypass
   - Check for SSRF vulnerabilities

## Strategic Analysis Points

1. **High Value Target**: $2M maximum bounty indicates significant protocol value
2. **Long-Running Program**: Active since May 2021, well-established
3. **Wallet Integration Critical**: Many critical impacts involve wallet interactions
4. **Strict Domain Scope**: Only listed subdomains are in scope
5. **Auxiliary Services**: Limited to application takeover vulnerabilities
6. **User Impact Focus**: Vulnerabilities must demonstrate actual user impact or fund theft

