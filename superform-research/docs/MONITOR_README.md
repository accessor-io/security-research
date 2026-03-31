# Superform Protocol Live Monitor

A real-time CLI UI for monitoring all aspects of the Superform Protocol.

## Features

- **Live Event Tracking**: Monitors events from CoreStateRegistry, SuperformFactory, and SuperPositions
- **Real-time State Updates**: Tracks payload states, superform counts, and protocol metrics
- **Interactive Dashboard**: Beautiful terminal UI with live updates
- **Event History**: Maintains history of recent events
- **Payload Monitoring**: Tracks payload lifecycle (STORED → UPDATED → PROCESSED)
- **MEV Detection**: Persistent background process that monitors for:
  - Sandwich attacks
  - MEV bot activity
  - Front-running patterns
  - Suspicious transaction patterns

## Installation

```bash
pip install -r requirements-monitor.txt
```

## Usage

### Basic Usage

```bash
python monitor_ui.py
```

### With Custom RPC

```bash
export MAINNET_RPC_URL="https://your-rpc-url"
python monitor_ui.py --rpc $MAINNET_RPC_URL
```

### With MEV Detection Enabled

MEV detection requires an Alchemy API key:

```bash
export ALCHEMY_API_KEY="your_alchemy_api_key"
python monitor_ui.py
```

MEV detection runs in a background thread and continuously monitors:
- SuperRegistry
- USDC, WETH, stETH tokens
- iETHv2 vault
- Protocol contracts (Router, Factory, etc.)

It detects:
- Sandwich attacks (multiple transactions in same block)
- MEV bot patterns (high frequency, consistent gas, multi-hop)
- Front-running indicators
- Suspicious addresses

### Command Line Options

```bash
python monitor_ui.py --help

Options:
  --rpc URL          RPC endpoint URL (default: from MAINNET_RPC_URL env var)
  --registry ADDR    SuperRegistry address (default: mainnet address)
  --interval SECONDS Update interval in seconds (default: 2.0)
```

## Dashboard Sections

### Protocol State
- Total Superforms
- Total Payloads
- Active Payloads
- Processed Payloads
- Failed Deposits
- Total SuperPositions

### Recent Payloads
- Payload ID
- State (STORED/UPDATED/PROCESSED)
- Source Chain ID
- Destination Chain ID
- Block Number

### Recent Events
- Event name
- Timestamp
- Block number
- Event data

## Monitored Events

- `PayloadReceived` - New cross-chain payload received
- `PayloadUpdated` - Payload updated with final amounts
- `PayloadProcessed` - Payload processed and finalized
- `FailedXChainDeposits` - Failed deposit detected
- `SuperformCreated` - New superform created
- `TransferSingle` - SuperPositions transfer

## Exit

Press `Ctrl+C` to exit the monitor.





