#!/bin/bash

echo "Checking available Metasploit modules for Lido web application testing..."
echo ""

# Only verified working modules from Metasploit
MODULES=(
    "auxiliary/scanner/portscan/tcp"
    "auxiliary/scanner/http/http_version"
    "auxiliary/scanner/http/http_header"
    "auxiliary/scanner/http/options"
    "auxiliary/scanner/http/title"
    "auxiliary/scanner/http/verb_auth_bypass"
    "auxiliary/scanner/http/http_put"
    "auxiliary/scanner/ssl/ssl_version"
    "auxiliary/scanner/http/cert"
    "auxiliary/scanner/http/dir_scanner"
    "auxiliary/scanner/http/brute_dirs"
    "auxiliary/scanner/http/robots_txt"
    "auxiliary/scanner/http/backup_file"
    "auxiliary/scanner/http/files_dir"
    "auxiliary/scanner/http/prev_dir_same_name_file"
    "auxiliary/scanner/http/http_login"
    "auxiliary/scanner/http/trace_axd"
    "auxiliary/scanner/http/blind_sql_query"
    "auxiliary/scanner/http/error_sql_injection"
    "auxiliary/scanner/http/xpath"
    "auxiliary/scanner/http/http_traversal"
    "auxiliary/scanner/http/dir_listing"
    "auxiliary/scanner/http/trace"
    "auxiliary/scanner/http/webdav_scanner"
    "auxiliary/scanner/http/wordpress_scanner"
    "auxiliary/scanner/http/drupal_scanner"
    "auxiliary/scanner/http/webdav_website_content"
    "auxiliary/scanner/http/host_header_injection"
    "auxiliary/scanner/http/git_scanner"
    "auxiliary/scanner/http/svn_scanner"
    "auxiliary/scanner/http/log4shell_scanner"
    "auxiliary/scanner/http/ms15_034_http_sys_memory_dump"
    "auxiliary/scanner/http/open_proxy"
    "auxiliary/gather/dns_enum"
    "auxiliary/gather/certificate_transparency"
)

AVAILABLE=()
MISSING=()

for module in "${MODULES[@]}"; do
    if msfconsole -q -x "use $module; exit" 2>/dev/null | grep -q "use $module"; then
        AVAILABLE+=("$module")
        echo "[+] $module"
    else
        MISSING+=("$module")
        echo "[-] $module (not available)"
    fi
done

echo ""
echo "=========================================="
echo "Summary:"
echo "Available: ${#AVAILABLE[@]}"
echo "Missing: ${#MISSING[@]}"
echo "=========================================="
echo ""
echo "Available modules saved to: lido_available_modules.txt"
echo "Missing modules saved to: lido_missing_modules.txt"
echo ""

printf '%s\n' "${AVAILABLE[@]}" > lido_available_modules.txt
printf '%s\n' "${MISSING[@]}" > lido_missing_modules.txt

echo "To use available modules, run:"
echo "  ./lido_metasploit_runner.sh lido.fi lido.fi 443"
echo ""
echo "Or manually test modules with:"
echo "  msfconsole"
echo "  use <module_name>"
echo "  show options"
echo "  set RHOSTS <target>"
echo "  set VHOST <hostname>"
echo "  run"

