# SuperForm Minting Vulnerability POC Generator

A comprehensive proof-of-concept generator for testing SuperForm protocol minting vulnerabilities. This tool generates targeted exploits and test suites for various minting-related security issues.

## Features

- **Multiple Vulnerability Types**: Support for 6 different minting vulnerability types
- **Automated POC Generation**: Generate ready-to-deploy exploit contracts
- **Comprehensive Test Suite**: Generate full test suites for all vulnerabilities
- **Customizable Parameters**: Configure target vaults, attack amounts, and gas limits
- **Template System**: Extensible template system for adding new vulnerabilities

## Supported Vulnerabilities

### 1. ERC1155 Callback Reentrancy
- **Severity**: HIGH
- **Description**: Reentrancy attack through ERC1155 callbacks during SuperPositions minting
- **Attack Vector**: Malicious vault contracts that reenter during mint callbacks

### 2. onlyMinter Modifier Bypass
- **Severity**: CRITICAL
- **Description**: Bypass access control in SuperPositions minting function
- **Attack Vector**: Registry ID manipulation or router impersonation

### 3. Slippage Validation Bypass
- **Severity**: HIGH
- **Description**: Manipulate slippage parameters to mint unlimited shares
- **Attack Vector**: outputAmount and maxSlippage parameter manipulation

### 4. State Corruption During Minting
- **Severity**: HIGH
- **Description**: Corrupt contract state during multi-vault operations
- **Attack Vector**: State manipulation in complex deposit flows

### 5. Front-Running Mint Attacks
- **Severity**: MEDIUM
- **Description**: Front-run legitimate deposits to manipulate state
- **Attack Vector**: Transaction ordering manipulation via MEV

### 6. Gas Griefing Attacks
- **Severity**: LOW
- **Description**: Cause excessive gas consumption during minting
- **Attack Vector**: Infinite loops or expensive operations in callbacks

## Installation

```bash
# Ensure Python 3.8+ is installed
python3 --version

# Install dependencies (if any)
pip install argparse  # Usually included in Python standard library
```

## Usage

### Generate Single POC

```bash
# Generate ERC1155 callback reentrancy exploit
python3 pocgen.py reentrancy_callback \
  --target-vault 0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2 \
  --attack-amount 1000000000000000000 \
  --output reentrancy_exploit.sol

# Generate access control bypass test
python3 pocgen.py access_control_bypass \
  --test \
  --output access_control_test.sol
```

### Generate Complete Test Suite

```bash
# Generate comprehensive test suite for all vulnerabilities
python3 pocgen.py --generate-suite --output SuperFormMintingTestSuite.t.sol
```

### Command Line Options

```
positional arguments:
  vulnerability_type     Type of vulnerability to generate POC for

optional arguments:
  -h, --help            Show help message
  --target-vault        Target vault address (default: WETH)
  --attack-amount       Attack amount in wei (default: 1 ETH)
  --gas-limit           Gas limit for attack (default: 5000000)
  --output, -o          Output file path
  --test                Generate test contract instead of exploit
  --generate-suite      Generate complete test suite for all vulnerabilities
```

## Examples

### 1. Basic Exploit Generation

```bash
python3 pocgen.py reentrancy_callback --output my_exploit.sol
```

This generates a complete Solidity exploit contract that can be deployed and executed.

### 2. Custom Parameters

```bash
python3 pocgen.py slippage_manipulation \
  --target-vault 0xA0b86a33E6441e88C5F2712C3E9B867fB8B8c2b0 \
  --attack-amount 10000000000000000000 \
  --gas-limit 8000000 \
  --output custom_slippage_exploit.sol
```

### 3. Test Contract Generation

```bash
python3 pocgen.py state_corruption --test --output state_corruption_test.sol
```

### 4. Full Test Suite

```bash
python3 pocgen.py --generate-suite --output comprehensive_test_suite.sol
```

## Generated File Structure

### Exploit Contracts
- **Imports**: Forge standard libraries
- **Constants**: Protocol addresses and attack parameters
- **Setup**: Contract deployment and initialization
- **Attack Logic**: Specific exploit implementation
- **Verification**: Result checking and logging

### Test Contracts
- **Setup**: Test environment initialization
- **Test Functions**: Individual vulnerability tests
- **Assertions**: Security property verification
- **Cleanup**: State reset between tests

## Architecture

```
pocgen.py              # Main generator script
├── templates/         # Template files
│   ├── *.sol         # Exploit templates
│   └── base_exploit.sol
├── generated/         # Generated POCs (created)
└── test/             # Test contracts (created)
```

## Adding New Vulnerabilities

1. **Define Vulnerability Config**: Add to `vulnerabilities` dict in `SuperFormPOCGenerator`
2. **Create Template**: Add template file in `templates/` directory
3. **Implement Logic**: Add generation logic in `_generate_*_template()` methods
4. **Update CLI**: Add new vulnerability type to argument choices

## Integration with Foundry

Generated POCs are designed to work with Foundry:

```bash
# Deploy and run generated exploit
forge script generated_exploit.sol --rpc-url <rpc> --private-key <key>

# Run generated test suite
forge test --match-contract SuperFormMintingTestSuite
```

## Security Considerations

- **Test Environment**: Always test exploits in isolated environments first
- **Mainnet Risks**: Never deploy exploits on mainnet without authorization
- **Code Review**: Thoroughly review generated code before execution
- **Legal Compliance**: Ensure compliance with applicable laws and regulations

## Contributing

1. Fork the repository
2. Add new vulnerability templates
3. Update vulnerability configurations
4. Test thoroughly
5. Submit pull request

## License

MIT License - see LICENSE file for details
