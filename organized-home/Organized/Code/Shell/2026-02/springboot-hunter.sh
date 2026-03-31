#!/bin/bash
# Spring Boot RCE Hunter for Immunefi Bug Bounties
# Tests web applications for Spring Boot framework and RCE vulnerabilities

echo "🔍 Spring Boot RCE Hunter"
echo "=========================="
echo ""

# Function to test if target uses Spring Boot
test_spring_boot() {
    local url=$1
    local name=$2
    
    echo "Testing: $name"
    echo "URL: $url"
    echo "---"
    
    # Test 1: Check for Spring Boot error pages
    response=$(curl -s -o /dev/null -w "%{http_code}" "$url/actuator" 2>/dev/null)
    if [ "$response" = "200" ] || [ "$response" = "404" ]; then
        echo "  ✓ /actuator endpoint exists (HTTP $response)"
    fi
    
    # Test 2: Check for whitelabel error page
    response=$(curl -s "$url/nonexistent-path-12345" 2>/dev/null | grep -i "whitelabel\|spring boot" | head -1)
    if [ ! -z "$response" ]; then
        echo "  ⚠️  Potential Spring Boot detected (whitelabel error)"
    fi
    
    # Test 3: Check for common actuator endpoints
    for endpoint in "env" "health" "info" "refresh"; do
        response=$(curl -s -o /dev/null -w "%{http_code}" "$url/actuator/$endpoint" 2>/dev/null)
        if [ "$response" != "000" ] && [ "$response" != "404" ]; then
            echo "  🎯 /actuator/$endpoint returns HTTP $response"
        fi
    done
    
    # Test 4: Check for Spring Boot JSON error format
    response=$(curl -s "$url/api/test" -X POST -H "Content-Type: application/json" -d '{}' 2>/dev/null | grep -i "timestamp.*status.*error" | head -1)
    if [ ! -z "$response" ]; then
        echo "  🎯 Spring Boot JSON error format detected"
    fi
    
    # Test 5: Test for Spring4Shell patterns
    response=$(curl -s "$url/api/test" -X POST -H "Content-Type: application/x-www-form-urlencoded" -d "class.module=test" 2>/dev/null)
    if echo "$response" | grep -qi "WAF\|403\|400"; then
        echo "  ⚠️  WAF or security controls detected"
    fi
    
    echo ""
}

# Example targets (replace with actual Immunefi projects)
# You need to manually find these from immunefi.com

echo "IMPORTANT: Replace the URLs below with actual Immunefi bug bounty targets"
echo "Visit: https://immunefi.com/bug-bounty/ and filter for web applications"
echo ""

# Example format - add real targets here
# test_spring_boot "https://example.com" "Example Project"

echo "Add your targets to this script and run it!"
