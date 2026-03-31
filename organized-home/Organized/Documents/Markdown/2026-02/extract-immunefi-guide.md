# How to Extract Endpoints from Immunefi Programs

## Step 1: Visit Immunefi
Go to: https://immunefi.com/bug-bounty/

## Step 2: Filter Programs
Use filters:
- Product Type: Web Application, API
- Severity: Critical, High  
- Status: Active

## Step 3: For Each Program

Click on the program and look for:

### In-Scope Assets Section
Look for domains like:
- api.*.com
- app.*.com
- admin.*.com
- *.app
- *.api

### Scope Details
Check for:
- In-scope domains/subdomains
- Out-of-scope domains
- Specific endpoints allowed
- Authentication requirements

### Example Information to Extract:
```
Project: Example DeFi Platform
Program: https://immunefi.com/bug-bounty/example-defi/
In-Scope:
  - api.example-defi.com
  - app.example-defi.com
  - admin.example-defi.com/api
Out-of-Scope:
  - www.example-defi.com
  - blog.example-defi.com
```

## Step 4: Add to JSON

Edit `/Users/acc/immunefi-targets.json`:

```json
{
  "targets": [
    {
      "name": "Example DeFi Platform",
      "program_url": "https://immunefi.com/bug-bounty/example-defi/",
      "domains": [
        "api.example-defi.com",
        "app.example-defi.com",
        "admin.example-defi.com"
      ],
      "endpoints": [
        "/api/v1",
        "/api/v2",
        "/admin/api",
        "/actuator"
      ],
      "scope_info": {
        "in_scope": [
          "api.example-defi.com",
          "app.example-defi.com",
          "admin.example-defi.com/api"
        ],
        "out_of_scope": [
          "www.example-defi.com",
          "blog.example-defi.com"
        ]
      },
      "tested": false
    }
  ]
}
```

## Step 5: Test All Targets

Run:
```bash
python3 test-targets.py
```

This will automatically test all domains for Spring Boot!

## Tips

- Focus on API endpoints first (most likely to use Spring Boot)
- Check for subdomain enumeration opportunities
- Look for admin/management interfaces
- Check program rules for allowed testing methods
- Document everything for your report

