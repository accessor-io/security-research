Metasploit Framework Setup and Usage
====================================

INSTALLATION:

macOS (using Homebrew):
  brew install metasploit

macOS (manual):
  1. Download from: https://www.metasploit.com/download
  2. Or use: curl https://raw.githubusercontent.com/rapid7/metasploit-omnibus/master/config/templates/metasploit-framework-wrappers/msfupdate.erb | sudo sh

Linux (Debian/Ubuntu):
  sudo apt-get update
  sudo apt-get install metasploit-framework

Linux (RHEL/CentOS):
  sudo yum install metasploit-framework

USAGE:

Option 1: Run automated investigation script
  ./run_metasploit_investigation.sh

Option 2: Run resource script manually
  msfconsole -r metasploit_investigation.rc

Option 3: Use Metasploit console interactively
  msfconsole
  (then follow commands in metasploit_manual_commands.txt)

INVESTIGATION MODULES USED:

1. auxiliary/scanner/portscan/tcp - Port scanning
2. auxiliary/scanner/http/http_version - HTTP version detection
3. auxiliary/scanner/http/http_header - HTTP header analysis
4. auxiliary/scanner/ssl/ssl_version - SSL/TLS version detection
5. auxiliary/scanner/ssl/ssl_cert - SSL certificate extraction
6. auxiliary/scanner/http/http_methods - HTTP methods testing
7. auxiliary/gather/dns_info - DNS information gathering
8. auxiliary/scanner/http/http_title - HTTP page title extraction
9. auxiliary/scanner/http/robots_txt - robots.txt checking

RESULTS:

After running, view results with:
  hosts          # View discovered hosts
  services       # View discovered services
  notes          # View investigation notes

Export results:
  db_export -f xml investigation_results.xml
  db_export -f json investigation_results.json


