#!/bin/bash
# Quick Spring Boot Detection Script
# Usage: ./quick-springboot-test.sh https://target.com

TARGET="$1"

if [ -z "$TARGET" ]; then
    echo "Usage: $0 <target_url>"
    exit 1
fi

echo "🔍 Testing $TARGET for Spring Boot..."
echo ""

# Remove trailing slash
TARGET="${TARGET%/}"

# Test 1: Actuator endpoints
echo "[1] Testing actuator endpoints..."
for endpoint in "actuator" "actuator/env" "actuator/health" "actuator/info" "actuator/refresh"; do
    status=$(curl -s -o /dev/null -w "%{http_code}" "$TARGET/$endpoint" 2>/dev/null)
    if [ "$status" != "000" ] && [ "$status" != "404" ]; then
        echo "  ✓ $endpoint: HTTP $status"
    fi
done

# Test 2: Whitelabel error
echo ""
echo "[2] Testing for whitelabel error page..."
response=$(curl -s "$TARGET/__nonexistent__path__test__" 2>/dev/null)
if echo "$response" | grep -qi "whitelabel\|spring boot\|This application has no explicit mapping"; then
    echo "  ⚠️  Spring Boot whitelabel error detected!"
fi

# Test 3: Spring Boot JSON error format
echo ""
echo "[3] Testing for Spring Boot JSON error format..."
response=$(curl -s "$TARGET/api/test" -X POST -H "Content-Type: application/json" -d '{}' 2>/dev/null)
if echo "$response" | grep -qE '"timestamp".*"status".*"error"'; then
    echo "  🎯 Spring Boot JSON error format detected!"
    echo "  Response: $(echo "$response" | head -c 200)"
fi

# Test 4: Check headers
echo ""
echo "[4] Checking HTTP headers..."
headers=$(curl -s -I "$TARGET" 2>/dev/null)
if echo "$headers" | grep -qi "x-application-context\|server.*tomcat"; then
    echo "  ✓ Spring Boot indicators in headers"
fi

# Test 5: Alternative actuator paths
echo ""
echo "[5] Testing alternative paths..."
for path in "management" "monitoring" "api/actuator" "api/management"; do
    status=$(curl -s -o /dev/null -w "%{http_code}" "$TARGET/$path" 2>/dev/null)
    if [ "$status" != "000" ] && [ "$status" != "404" ]; then
        echo "  ✓ $path: HTTP $status"
    fi
done

echo ""
echo "✅ Testing complete!"
