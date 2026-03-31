# Superform Exploit Research & Development

This project contains research, analysis, and exploit development for vulnerabilities in the Superform protocol. The focus is on identifying and demonstrating security vulnerabilities through comprehensive testing and proof-of-concept implementations.

## Project Structure

```
├── config/                 # Configuration files
│   ├── foundry.toml       # Foundry configuration
│   └── package.json       # Node.js dependencies
├── src/                   # Source code
│   └── interfaces/        # Contract interfaces
├── test/                  # Test files
├── script/                # Foundry scripts organized by functionality
│   ├── exploits/         # Exploit scripts
│   ├── deployments/      # Deployment scripts
│   ├── analysis/         # Analysis scripts
│   ├── tests/            # Test scripts
│   ├── queries/          # Query/information scripts
│   ├── minting/          # Minting/deposit scripts
│   └── utils/            # Utility scripts
├── docs/                  # Documentation
├── analysis/              # Research and analysis files
├── bytecode/              # Bytecode analysis files
├── tools/                 # Utility scripts and tools
├── data/                  # Output data and generated files
│   └── legacy_outputs/   # Archived organized outputs
├── lib/                   # Dependencies (Foundry libraries)
├── out/                   # Build artifacts (ignored)
├── cache/                 # Foundry cache (ignored)
└── broadcast/             # Transaction broadcasts (ignored)
```

## Key Vulnerabilities Researched

- **Reentrancy Vulnerability**: Deposit callback enables unlimited loop and DoS attacks
- **Transaction Replay Protection**: Missing nonce validation
- **Private Key Exposure**: Insecure key handling in JavaScript
- **Weak Random Number Generation**: Predictable randomness using Math.random()
- **Insufficient Input Validation**: Buffer overflow risks
- **Signature Verification Bypass**: Incomplete validation logic
- **Unsafe Deserialization**: MessagePack deserialization without schema validation
- **Cross-Site Scripting**: Deep link processing vulnerabilities

## Setup

### Prerequisites

- Foundry (for Solidity development)
- Node.js (for utility scripts)
- Python 3.x (for analysis tools)

### Installation

1. Install Foundry:
```bash
curl -L https://foundry.paradigm.xyz | bash
foundryup
```

2. Install dependencies:
```bash
forge install
npm install
```

3. Set up Python environment (optional):
```bash
pip install -r requirements-monitor.txt
```

## Usage

### Running Tests

```bash
# Run all tests
forge test

# Run specific test file
forge test --match-path test/SuperformMintStressTest.t.sol

# Run with verbosity
forge test -vvv
```

### Running Scripts

```bash
# Deploy contracts
forge script script/deployments/DeployAndExploit.s.sol

# Run exploit simulation
forge script script/exploits/FullExploitChain.s.sol

# Run analysis
forge script script/analysis/DeepMintAnalysis.s.sol
```

### Using Tools

```bash
# Analyze protocol
python tools/analyze_protocol_traversal.py

# Monitor transactions
python tools/monitor_ui.py

# Extract function selectors
python tools/extract_function_selectors.py
```

## Security Analysis

This project contains critical security research on the Superform protocol. All findings are documented in the `docs/` and `analysis/` directories. The vulnerabilities identified could potentially lead to:

- Complete fund loss through reentrancy attacks
- DoS attacks preventing protocol operation
- Private key exposure and account compromise
- Transaction replay attacks

## Development Guidelines

- All exploit code is for research and educational purposes only
- Test on local fork before mainnet testing
- Document all findings thoroughly
- Follow responsible disclosure practices## LicenseThis project is for security research purposes. Use responsibly and in accordance with applicable laws and regulations.## ContributingThis is a security research project. Contributions should focus on:
- Vulnerability analysis
- Exploit development and testing
- Documentation improvements
- Security best practices