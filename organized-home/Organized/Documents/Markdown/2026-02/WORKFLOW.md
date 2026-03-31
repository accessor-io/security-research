# Spring Boot Bug Bounty Hunting Workflow

## Step-by-Step Process

### 1. Find Targets on Immunefi

Visit: https://immunefi.com/bug-bounty/

Filter criteria:
- Product Type: Web Application, API
- Severity: Critical, High
- Status: Active

Look for projects that:
- Have public-facing APIs
- Accept web application vulnerabilities
- Offer substantial bounties for RCE

### 2. Extract Target URLs

For each project, identify:
- Main API domain (e.g., api.project.com)
- Admin panels (e.g., admin.project.com)
- Management interfaces
- Documentation endpoints

### 3. Quick Detection

Run quick scan:
```bash
./quick-springboot-test.sh https://api.target-project.com
```

Or use Python scanner:
```bash
python3 springboot-scanner.py https://api.target-project.com
```

### 4. If Spring Boot Detected

Deep testing:
1. Enumerate all actuator endpoints
2. Test authentication bypasses
3. Test RCE payloads (within scope)
4. Document all findings

### 5. Manual Testing Commands

```bash
# Test actuator endpoints
curl -s https://target.com/actuator/env
curl -s https://target.com/actuator/health
curl -s https://target.com/actuator/refresh -X POST -d '{}'

# Test Spring4Shell
curl -s https://target.com/api/test -X POST \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "class.module.classLoader=test"

# Test SpEL injection
curl -s https://target.com/api/test -X POST \
  -H "Content-Type: application/json" \
  -d '{"test":"${7*7}"}'
```

### 6. Report Findings

- Document with screenshots
- Include proof-of-concept
- Follow Immunefi guidelines
- Submit through platform

## Tools Created

1. `quick-springboot-test.sh` - Quick bash tester
2. `springboot-scanner.py` - Automated Python scanner
3. `springboot-hunter.sh` - Batch testing script
4. `immunefi-target-finder.md` - Methodology guide

## Techniques to Test

Based on our research:
- Spring4Shell (CVE-2022-22965)
- Actuator env + refresh chain
- SpEL injection
- ClassLoader manipulation
- WAF bypass techniques

