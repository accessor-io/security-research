#!/bin/bash
echo "Metasploit Scan Status Check"
echo "============================"
echo ""
echo "Active Metasploit processes:"
ps aux | grep -i msfconsole | grep -v grep | wc -l
echo ""
echo "Completed scan files:"
ls -lh sovryn_metasploit_live/*.txt 2>/dev/null | wc -l
echo ""
echo "Recent scan outputs (last 5):"
ls -lt sovryn_metasploit_live/*.txt 2>/dev/null | head -5
echo ""
echo "File sizes:"
ls -lh sovryn_metasploit_live/*.txt 2>/dev/null | awk '{print $5, $9}'














