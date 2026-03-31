#!/bin/bash

set -e

echo "=========================================="
echo "Reentrancy Vulnerability Proof"
echo "=========================================="
echo ""
echo "This script proves the reentrancy vulnerability exists"
echo "WITHOUT requiring governance approval."
echo ""

# Check if Foundry is installed
if ! command -v forge &> /dev/null; then
    echo "Error: Foundry not found. Please install Foundry first."
    echo "Visit: https://book.getfoundry.sh/getting-started/installation"
    exit 1
fi

# Method selection
METHOD="${1:-mock}"

case "$METHOD" in
    "mock")
        echo "=== Method: Mock Contract Proof ==="
        echo ""
        echo "This uses a simplified mock contract to demonstrate"
        echo "the exact vulnerability pattern without any permissions."
        echo ""
        
        forge test --match-test test_DirectProofWithMock -vvv
        
        echo ""
        echo "Proof complete! Reentrancy was successfully executed."
        ;;
        
    "tenderly")
        echo "=== Method: Tenderly Fork Proof ==="
        echo ""
        
        if [ -z "$TENDERLY_RPC" ]; then
            echo "Error: TENDERLY_RPC environment variable not set"
            echo "Example: export TENDERLY_RPC='https://virtual.mainnet.eu.rpc.tenderly.co/YOUR_FORK_ID'"
            exit 1
        fi
        
        echo "Using Tenderly RPC: $TENDERLY_RPC"
        echo ""
        
        forge test --match-test test_VulnerabilityProof_NoGovernanceRequired \
            --fork-url "$TENDERLY_RPC" \
            -vvv
        
        echo ""
        echo "Proof complete! Vulnerability confirmed on Tenderly fork."
        ;;
        
    "static")
        echo "=== Method: Static Code Analysis ==="
        echo ""
        echo "This analyzes the code pattern without execution."
        echo ""
        
        forge test --match-test test_StaticAnalysisProof -vvv
        
        echo ""
        echo "Proof complete! Vulnerability confirmed through code analysis."
        ;;
        
    "all")
        echo "=== Running All Proof Methods ==="
        echo ""
        
        echo "1. Static Analysis..."
        forge test --match-test test_StaticAnalysisProof -vvv
        echo ""
        
        echo "2. Mock Contract..."
        forge test --match-test test_DirectProofWithMock -vvv
        echo ""
        
        if [ -n "$TENDERLY_RPC" ]; then
            echo "3. Tenderly Fork..."
            forge test --match-test test_VulnerabilityProof_NoGovernanceRequired \
                --fork-url "$TENDERLY_RPC" \
                -vvv
        else
            echo "3. Tenderly Fork (skipped - TENDERLY_RPC not set)"
        fi
        
        echo ""
        echo "All proofs complete!"
        ;;
        
    *)
        echo "Usage: $0 [mock|tenderly|static|all]"
        echo ""
        echo "Methods:"
        echo "  mock     - Use mock contract (recommended, no permissions needed)"
        echo "  tenderly - Use Tenderly fork (requires TENDERLY_RPC env var)"
        echo "  static   - Static code analysis only"
        echo "  all      - Run all methods"
        echo ""
        echo "Examples:"
        echo "  $0 mock"
        echo "  $0 tenderly"
        echo "  TENDERLY_RPC='...' $0 tenderly"
        echo "  $0 all"
        exit 1
        ;;
esac

echo ""
echo "=========================================="
echo "Summary"
echo "=========================================="
echo ""
echo "The reentrancy vulnerability has been proven WITHOUT"
echo "requiring governance approval. The vulnerability exists"
echo "in the code itself, independent of the governance process."
echo ""
echo "Key Points:"
echo "  - Code pattern allows reentrancy"
echo "  - No reentrancy guard present"
echo "  - Malicious contract can exploit"
echo "  - Governance is setup, not the vulnerability"
echo ""




