#!/bin/bash
# Commands to paste into Metasploit console

cat << 'MSFCOMMANDS'
workspace -a fastly_investigation
workspace fastly_investigation
setg RHOSTS 151.101.41.91

use auxiliary/scanner/portscan/tcp
set PORTS 53,80,443,8080,8443,22,21,25,110,143,993,995
set THREADS 10
run
back

use auxiliary/scanner/http/http_version
set RPORT 80
run
back

use auxiliary/scanner/http/http_header
set RPORT 80
run
back

use auxiliary/scanner/ssl/ssl_version
set RPORT 443
run
back

use auxiliary/scanner/http/options
set RPORT 80
run
back

use auxiliary/scanner/http/title
set RPORT 80
run
back

use auxiliary/scanner/snmp/snmp_enum
run
back

use auxiliary/scanner/http/robots_txt
set RPORT 80
run
back

hosts
services
MSFCOMMANDS

echo ""
echo "Copy and paste the above commands into your Metasploit console"
