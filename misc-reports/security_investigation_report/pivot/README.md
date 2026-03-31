# OSINT Pivot System

A modular framework for security investigation and OSINT pivoting techniques. This system implements advanced pivot methodologies for infrastructure analysis, cryptocurrency forensics, identity investigation, and smart contract analysis.

## Features

### Infrastructure Pivots
- **Favicon Hash**: Calculate favicon hashes for Shodan searches to find hidden infrastructure
- **SSL Certificate**: Query Certificate Transparency logs to discover subdomains
- **Google Analytics**: Extract tracking IDs to link related domains

### Cryptocurrency Pivots
- **ENS Resolution**: Resolve ENS names and retrieve text records
- **Bridge Analysis**: Find cross-chain bridge transactions linking addresses
- **POAP Tracking**: Query POAP collections to determine physical location history
- **First Gas**: Identify wallet funding sources via first transaction analysis

### Identity Pivots
- **GitHub PGP**: Extract email addresses from GitHub GPG keys
- **Discord Snowflake**: Parse Discord IDs to determine account creation dates
- **BSSID Geolocation**: Locate WiFi routers via MAC addresses
- **Document Metadata**: Extract EXIF and metadata from PDFs and images

### Private Key Analysis
- **Nonce Reuse**: Detect ECDSA nonce reuse vulnerabilities
- **Profanity Check**: Identify vulnerable vanity addresses
- **Biased Nonce**: Analyze signatures for lattice attack patterns

### Smart Contract Forensics
- **Honeypot Detection**: Identify malicious token contracts
- **Storage Slot Reading**: Read private variables from contract storage
- **Sandwich Attack Detection**: Analyze MEV sandwich attacks
- **CREATE2 Analysis**: Detect metamorphic contracts

## Installation

```bash
pip install -r requirements.txt
```

## Configuration

Set API keys for enhanced functionality:

```bash
python -m pivot_system.cli config set api_keys.etherscan YOUR_KEY
python -m pivot_system.cli config set api_keys.shodan YOUR_KEY
```

## Usage

### List Available Techniques

```bash
python -m pivot_system.cli list
```

### Execute Single Pivot

```bash
python -m pivot_system.cli pivot FaviconHashPivot https://example.com
python -m pivot_system.cli pivot ENSPivot vitalik.eth
python -m pivot_system.cli pivot NonceReusePivot 0x1234...
```

### Execute Workflow

Run multiple techniques on a target:

```bash
python -m pivot_system.cli workflow 0x1234... --techniques ENSPivot FirstGasPivot BridgePivot
```

### View History

```bash
python -m pivot_system.cli history --target 0x1234...
```

### Build Relationship Graph

```bash
python -m pivot_system.cli graph 0x1234... --depth 3
```

## Python API

```python
from pivot_system.engine import PivotEngine
from pivot_system.config import Config

config = Config()
engine = PivotEngine(config)

# Execute single pivot
result = engine.execute_pivot('FaviconHashPivot', 'https://example.com')
print(result.findings)

# Execute workflow
results = engine.execute_workflow('0x1234...', ['ENSPivot', 'FirstGasPivot'])

# Build relationship graph
graph = engine.build_relationship_graph('0x1234...', depth=2)
```

## Architecture

- **Base Classes**: Abstract pivot module interface
- **Pivot Modules**: Individual technique implementations
- **Engine**: Orchestration and workflow management
- **Database**: SQLite storage for results and relationships
- **Reporting**: JSON, Markdown, and CSV report generation
- **CLI**: Command-line interface for all operations

## Enhancements

- Parallel execution of multiple pivots
- Relationship graph building
- Persistent storage of results
- Multiple report formats
- Configurable API keys and endpoints
- Caching support
- Error handling and retry logic

## Legal and Ethical Use

This tool is intended for:
- Authorized security assessments
- Personal security research
- Educational purposes
- Legitimate OSINT investigations

Always ensure you have proper authorization before investigating targets. Unauthorized access or investigation may violate laws in your jurisdiction.

## License

This project is provided for educational and authorized security research purposes.


