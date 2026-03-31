#!/bin/bash

# Script to automatically set environment variables from deployment logs
# Usage: ./set_env_from_deployment.sh <log_file>

if [ $# -eq 0 ]; then
    echo "Usage: $0 <log_file>"
    echo "Example: $0 broadcast/DeployMaliciousSuperformComponents.s.sol/1/run-latest.json"
    exit 1
fi

LOG_FILE="$1"

if [ ! -f "$LOG_FILE" ]; then
    echo "Log file not found: $LOG_FILE"
    exit 1
fi

# Extract addresses from the JSON log
TOKEN_ADDR=$(grep -o '"MaliciousToken deployed at: 0x[0-9a-fA-F]*"' "$LOG_FILE" | grep -o '0x[0-9a-fA-F]*' | head -1)
ACCOUNTING_ADDR=$(grep -o '"SharedAccounting deployed at: 0x[0-9a-fA-F]*"' "$LOG_FILE" | grep -o '0x[0-9a-fA-F]*' | head -1)
VAULT_ADDR=$(grep -o '"ERC4626CompliantVault deployed at: 0x[0-9a-fA-F]*"' "$LOG_FILE" | grep -o '0x[0-9a-fA-F]*' | head -1)
SUPERFORM_ID=$(grep -o '"Superform ID: [0-9]*"' "$LOG_FILE" | grep -o '[0-9]*' | head -1)

echo "Extracted from deployment logs:"
echo "MALICIOUS_TOKEN=$TOKEN_ADDR"
echo "SHARED_ACCOUNTING=$ACCOUNTING_ADDR"
echo "ERC4626_VAULT=$VAULT_ADDR"
echo "MALICIOUS_SUPERFORM_ID=$SUPERFORM_ID"

# Create .env file
cat > .env << EOF
# Environment variables for Malicious Vault Exploit
# Generated from deployment logs: $LOG_FILE

# Contract Addresses
MALICIOUS_TOKEN=$TOKEN_ADDR
SHARED_ACCOUNTING=$ACCOUNTING_ADDR
ERC4626_VAULT=$VAULT_ADDR

# SuperForm Configuration
MALICIOUS_SUPERFORM_ID=$SUPERFORM_ID

# Mainnet Private Key (set this securely!)
# MAINNET_PK=0x...

# SuperForm Protocol Addresses (testnet defaults)
SUPERFORM_ROUTER=0xa195608C2306A26f727d5199D5A382a4508308DA
SUPER_POSITIONS=0x01dF6fb6a28a89d6bFa53b2b3F20644AbF417678
EOF

echo ""
echo "Created .env file with extracted addresses."
echo "Review and set your MAINNET_PK securely before running on mainnet!"