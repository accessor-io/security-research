#!/usr/bin/env python3
"""
Live CLI UI for monitoring all aspects of the Superform Protocol
Real-time event tracking and state monitoring
"""

import os
import sys
import time
import json
import signal
import threading
from datetime import datetime, timedelta
from typing import Dict, List, Optional, Tuple
from dataclasses import dataclass, field
from collections import defaultdict, deque
import argparse

try:
    import requests
except ImportError:
    requests = None  # Optional for MEV detection

try:
    import warnings
    # Suppress urllib3 warnings about OpenSSL
    warnings.filterwarnings('ignore', category=UserWarning)
    warnings.filterwarnings('ignore', message='.*urllib3.*')
    import urllib3
    urllib3.disable_warnings()
    
    from web3 import Web3
    try:
        from web3.middleware import geth_poa_middleware
    except ImportError:
        geth_poa_middleware = None  # Optional, not used in this script
except ImportError as e:
    print(f"Error: web3.py not installed. Run: pip install web3")
    print(f"Details: {e}")
    sys.exit(1)

try:
    from rich.console import Console
    from rich.table import Table
    from rich.panel import Panel
    from rich.layout import Layout
    from rich.live import Live
    from rich.text import Text
    from rich.progress import Progress, SpinnerColumn, TextColumn
    from rich import box
except ImportError as e:
    print(f"Error: rich not installed. Run: pip install rich")
    print(f"Details: {e}")
    sys.exit(1)

# Configuration
CONFIG = {
    "rpc_url": os.getenv("MAINNET_RPC_URL", "https://eth-mainnet.g.alchemy.com/v2/demo"),
    "super_registry": "0x17A332dC7B40aE701485023b219E9D6f493a2514",
    "update_interval": 2.0,  # seconds
    "max_event_history": 10000,  # Increased to show all events
    "max_payload_history": 1000,  # Increased to show all payloads
    "max_transaction_history": 10000,  # Track all transactions
    "mev_check_interval": 30.0,  # seconds between MEV checks
    "alchemy_api_key": os.getenv("ALCHEMY_API_KEY", "YvbIM24ek8LDHyHo_PhQExjUlwu9mrcV"),
    "transaction_check_interval": 5.0,  # seconds between transaction checks
}

# Addresses to monitor for MEV
MEV_MONITOR_ADDRESSES = {
    "SUPER_REGISTRY": "0x17A332dC7B40aE701485023b219E9D6f493a2514",
    "USDC_TOKEN": "0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48",
    "WETH_TOKEN": "0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2",
    "STETH_TOKEN": "0xae7ab96520DE3A18E5e111B5EaAb095312D7fE84",
    "iETHv2_VAULT": "0xA0D3707c569ff8C87FA923d3823eC5D81c98Be78",
}

# Contract ABIs (simplified - key functions only)
ABIS = {
    "SuperRegistry": [
        {
            "constant": True,
            "inputs": [{"name": "", "type": "bytes32"}],
            "name": "getAddress",
            "outputs": [{"name": "", "type": "address"}],
            "type": "function"
        }
    ],
    "CoreStateRegistry": [
        {
            "constant": True,
            "inputs": [],
            "name": "payloadsCount",
            "outputs": [{"name": "", "type": "uint256"}],
            "type": "function"
        },
        {
            "constant": True,
            "inputs": [{"name": "payloadId_", "type": "uint256"}],
            "name": "payloadTracking",
            "outputs": [{"name": "payloadState_", "type": "uint8"}],
            "type": "function"
        },
        {
            "anonymous": False,
            "inputs": [
                {"indexed": True, "name": "srcChainId", "type": "uint64"},
                {"indexed": True, "name": "dstChainId", "type": "uint64"},
                {"indexed": True, "name": "payloadId", "type": "uint256"}
            ],
            "name": "PayloadReceived",
            "type": "event"
        },
        {
            "anonymous": False,
            "inputs": [{"indexed": True, "name": "payloadId", "type": "uint256"}],
            "name": "PayloadUpdated",
            "type": "event"
        },
        {
            "anonymous": False,
            "inputs": [{"indexed": True, "name": "payloadId", "type": "uint256"}],
            "name": "PayloadProcessed",
            "type": "event"
        },
        {
            "anonymous": False,
            "inputs": [{"indexed": True, "name": "payloadId", "type": "uint256"}],
            "name": "FailedXChainDeposits",
            "type": "event"
        }
    ],
    "SuperformFactory": [
        {
            "constant": True,
            "inputs": [],
            "name": "getSuperformCount",
            "outputs": [{"name": "", "type": "uint256"}],
            "type": "function"
        },
        {
            "constant": True,
            "inputs": [{"name": "index", "type": "uint256"}],
            "name": "superforms",
            "outputs": [{"name": "", "type": "uint256"}],
            "type": "function"
        },
        {
            "constant": True,
            "inputs": [{"name": "superformId_", "type": "uint256"}],
            "name": "getSuperform",
            "outputs": [
                {"name": "", "type": "address"},
                {"name": "", "type": "uint32"},
                {"name": "", "type": "uint64"}
            ],
            "type": "function"
        },
        {
            "anonymous": False,
            "inputs": [
                {"indexed": True, "name": "formImplementationId", "type": "uint256"},
                {"indexed": True, "name": "vault", "type": "address"},
                {"indexed": True, "name": "superformId", "type": "uint256"},
                {"indexed": False, "name": "superform", "type": "address"}
            ],
            "name": "SuperformCreated",
            "type": "event"
        }
    ],
    "SuperPositions": [
        {
            "constant": True,
            "inputs": [
                {"name": "account", "type": "address"},
                {"name": "id", "type": "uint256"}
            ],
            "name": "balanceOf",
            "outputs": [{"name": "", "type": "uint256"}],
            "type": "function"
        },
        {
            "constant": True,
            "inputs": [{"name": "id", "type": "uint256"}],
            "name": "totalSupply",
            "outputs": [{"name": "", "type": "uint256"}],
            "type": "function"
        },
        {
            "anonymous": False,
            "inputs": [
                {"indexed": True, "name": "operator", "type": "address"},
                {"indexed": True, "name": "from", "type": "address"},
                {"indexed": True, "name": "to", "type": "address"},
                {"indexed": False, "name": "id", "type": "uint256"},
                {"indexed": False, "name": "value", "type": "uint256"}
            ],
            "name": "TransferSingle",
            "type": "event"
        }
    ]
}

@dataclass
class EventLog:
    event_name: str
    contract: str
    block_number: int
    timestamp: datetime
    data: Dict
    tx_hash: str


@dataclass
class TransactionInfo:
    tx_hash: str
    from_address: str
    to_address: Optional[str]
    value: int
    gas_used: Optional[int]
    gas_price: Optional[int]
    block_number: int
    timestamp: datetime
    status: Optional[int]
    contract_address: Optional[str] = None

@dataclass
class PayloadInfo:
    payload_id: int
    state: str  # STORED, UPDATED, PROCESSED
    src_chain_id: Optional[int] = None
    dst_chain_id: Optional[int] = None
    block_number: Optional[int] = None
    timestamp: Optional[datetime] = None

@dataclass
class SuperformInfo:
    superform_id: int
    address: str
    vault_address: Optional[str] = None
    form_implementation_id: Optional[int] = None
    chain_id: Optional[int] = None

@dataclass
class ProtocolState:
    total_superforms: int = 0
    total_payloads: int = 0
    active_payloads: int = 0
    processed_payloads: int = 0
    failed_deposits: int = 0
    total_super_positions: int = 0
    last_update: Optional[datetime] = None

@dataclass
class MEVAlert:
    alert_type: str  # "sandwich", "frontrun", "mev_bot", "suspicious_pattern"
    address: str
    block_number: int
    timestamp: datetime
    details: Dict
    severity: str  # "low", "medium", "high", "critical"

@dataclass
class MEVBot:
    address: str
    first_seen: datetime
    last_seen: datetime
    interaction_count: int
    patterns: Dict
    risk_level: str

class MEVDetector:
    """MEV detection running in background thread"""
    def __init__(self, alchemy_api_key: str, monitor):
        self.api_key = alchemy_api_key
        self.monitor = monitor
        self.base_url = f"https://eth-mainnet.g.alchemy.com/v2/{alchemy_api_key}"
        self.running = False
        self.thread = None
        self.last_check_block = monitor.w3.eth.block_number - 100
        
    def _get_transactions(self, address: str, from_block: int = None, limit: int = 100):
        """Get recent transactions for an address"""
        if not requests:
            return []
        try:
            params = {
                "id": 1,
                "jsonrpc": "2.0",
                "method": "alchemy_getAssetTransfers",
                "params": [{
                    "fromAddress": address,
                    "category": ["external", "erc20", "erc721", "erc1155"],
                    "maxCount": hex(min(limit, 1000)),
                    "excludeZeroValue": False,
                }]
            }
            if from_block:
                params["params"][0]["fromBlock"] = hex(from_block)
            
            response = requests.post(self.base_url, json=params, timeout=10)
            if response.status_code == 200:
                data = response.json()
                if "result" in data and "transfers" in data["result"]:
                    return data["result"]["transfers"]
        except Exception:
            pass
        return []
    
    def _detect_sandwich_pattern(self, transactions: List[Dict]) -> List[MEVAlert]:
        """Detect sandwich attack patterns"""
        alerts = []
        by_block = defaultdict(list)
        
        for tx in transactions:
            block_num = int(tx.get("blockNum", "0x0"), 16) if tx.get("blockNum") else 0
            if block_num > 0:
                by_block[block_num].append(tx)
        
        for block_num, txs in by_block.items():
            if len(txs) >= 3:  # Minimum for sandwich
                by_token = defaultdict(list)
                for tx in txs:
                    token = tx.get("asset", "").lower()
                    if token:
                        by_token[token].append(tx)
                
                for token, token_txs in by_token.items():
                    if len(token_txs) >= 3:
                        block = self.monitor.w3.eth.get_block(block_num)
                        alert = MEVAlert(
                            alert_type="sandwich",
                            address=token_txs[0].get("from", ""),
                            block_number=block_num,
                            timestamp=datetime.fromtimestamp(block.timestamp),
                            details={
                                "token": token,
                                "transaction_count": len(token_txs),
                                "block": block_num
                            },
                            severity="high" if len(token_txs) > 5 else "medium"
                        )
                        alerts.append(alert)
        
        return alerts
    
    def _check_mev_bot(self, address: str) -> Optional[MEVBot]:
        """Check if address shows MEV bot patterns"""
        transactions = self._get_transactions(address, limit=200)
        if len(transactions) < 10:
            return None
        
        # Check patterns
        patterns = {
            "high_frequency": len(transactions) > 100,
            "consistent_gas": False,
            "multi_hop": False,
        }
        
        # Check gas price consistency
        gas_prices = []
        for tx in transactions:
            if tx.get("gas"):
                try:
                    gas = int(tx.get("gas", "0x0"), 16) if isinstance(tx.get("gas"), str) else tx.get("gas", 0)
                    gas_prices.append(gas)
                except:
                    pass
        
        if gas_prices:
            avg_gas = sum(gas_prices) / len(gas_prices)
            std_dev = (sum((g - avg_gas) ** 2 for g in gas_prices) / len(gas_prices)) ** 0.5
            patterns["consistent_gas"] = std_dev / avg_gas < 0.15 if avg_gas > 0 else False
        
        # Check multi-hop patterns
        by_block = defaultdict(list)
        for tx in transactions:
            block_num = int(tx.get("blockNum", "0x0"), 16) if tx.get("blockNum") else 0
            by_block[block_num].append(tx)
        
        multi_token_blocks = sum(1 for txs in by_block.values() 
                                if len(set(tx.get("asset", "") for tx in txs if tx.get("asset"))) > 2)
        patterns["multi_hop"] = multi_token_blocks > len(transactions) * 0.1
        
        if any(patterns.values()):
            first_seen = datetime.now() - timedelta(days=1)  # Approximate
            last_seen = datetime.now()
            
            risk_level = "high" if patterns["high_frequency"] else "medium"
            
            return MEVBot(
                address=address,
                first_seen=first_seen,
                last_seen=last_seen,
                interaction_count=len(transactions),
                patterns=patterns,
                risk_level=risk_level
            )
        return None
    
    def _scan_for_mev(self):
        """Scan monitored addresses for MEV activity"""
        current_block = self.monitor.w3.eth.block_number
        from_block = max(self.last_check_block, current_block - 50)  # Last 50 blocks
        
        for name, address in MEV_MONITOR_ADDRESSES.items():
            try:
                # Get recent transactions
                transactions = self._get_transactions(address, from_block=from_block, limit=100)
                
                # Detect sandwich patterns
                sandwich_alerts = self._detect_sandwich_pattern(transactions)
                for alert in sandwich_alerts:
                    self.monitor.mev_alerts.append(alert)
                
                # Check interacting addresses for MEV bot patterns
                unique_addresses = set()
                for tx in transactions[:20]:  # Limit to avoid too many checks
                    if tx.get("from"):
                        unique_addresses.add(tx["from"].lower())
                    if tx.get("to"):
                        unique_addresses.add(tx["to"].lower())
                
                # Check top interactors
                for addr in list(unique_addresses)[:5]:  # Check top 5
                    if addr == address.lower():
                        continue
                    bot = self._check_mev_bot(addr)
                    if bot:
                        if addr not in self.monitor.detected_mev_bots:
                            self.monitor.detected_mev_bots[addr] = bot
                            # Create alert
                            alert = MEVAlert(
                                alert_type="mev_bot",
                                address=addr,
                                block_number=current_block,
                                timestamp=datetime.now(),
                                details={
                                    "patterns": bot.patterns,
                                    "interactions": bot.interaction_count
                                },
                                severity=bot.risk_level
                            )
                            self.monitor.mev_alerts.append(alert)
                        else:
                            # Update last seen
                            self.monitor.detected_mev_bots[addr].last_seen = datetime.now()
                            self.monitor.detected_mev_bots[addr].interaction_count += 1
                
                time.sleep(0.5)  # Rate limiting
            except Exception:
                pass
        
        self.last_check_block = current_block
    
    def _run(self):
        """Background thread main loop"""
        while self.running:
            try:
                self._scan_for_mev()
                time.sleep(CONFIG["mev_check_interval"])
            except Exception:
                time.sleep(CONFIG["mev_check_interval"])
    
    def start(self):
        """Start MEV detection thread"""
        if not self.running:
            self.running = True
            self.thread = threading.Thread(target=self._run, daemon=True)
            self.thread.start()
    
    def stop(self):
        """Stop MEV detection thread"""
        self.running = False
        if self.thread:
            self.thread.join(timeout=5)

class SuperformMonitor:
    def __init__(self, rpc_url: str, super_registry: str):
        self.w3 = Web3(Web3.HTTPProvider(rpc_url))
        try:
            connected = self.w3.is_connected() if hasattr(self.w3, "is_connected") else self.w3.isConnected()
        except Exception:
            connected = False
        if not connected:
            raise ConnectionError(f"Failed to connect to RPC: {rpc_url}")
        
        self.super_registry = Web3.to_checksum_address(super_registry)
        self.console = Console()
        
        # Initialize contracts
        self._init_contracts()
        
        # State tracking
        self.protocol_state = ProtocolState()
        self.event_history: deque = deque(maxlen=CONFIG["max_event_history"])
        self.transaction_history: deque = deque(maxlen=CONFIG["max_transaction_history"])
        self.payloads: Dict[int, PayloadInfo] = {}
        self.superforms: Dict[int, SuperformInfo] = {}
        self.event_counts = defaultdict(int)
        self.transaction_counts = defaultdict(int)
        
        # Monitored addresses for transaction tracking
        self.monitored_addresses = set()
        self.monitored_addresses.add(Web3.to_checksum_address(super_registry))
        
        # Event filters
        self.event_filters = []
        self.running = False
        self.last_block = self.w3.eth.block_number
        self.last_tx_check_block = self.w3.eth.block_number
        self.use_polling = False  # Will be set based on RPC capabilities
        
        # MEV detection
        self.mev_detector = None
        self.mev_alerts: deque = deque(maxlen=1000)  # Increased to show all alerts
        self.detected_mev_bots: Dict[str, MEVBot] = {}
        self.mev_running = False
        if CONFIG["alchemy_api_key"]:
            try:
                self.mev_detector = MEVDetector(CONFIG["alchemy_api_key"], self)
                self.mev_running = True
            except Exception as e:
                self.console.print(f"[yellow]MEV detection disabled: {e}[/yellow]")
    
    def setup_event_filters(self, from_block: Optional[int] = None):
        """Setup event filters for real-time monitoring"""
        if from_block is None:
            from_block = max(self.w3.eth.block_number - 1000, 0)
        
        to_block = "latest"
        
        # Try to use filters first (works with full nodes)
        try:
            # CoreStateRegistry events
            if self.contracts["core_state_registry"]["contract"]:
                contract = self.contracts["core_state_registry"]["contract"]
                try:
                    self.event_filters.append({
                        "name": "PayloadReceived",
                        "filter": contract.events.PayloadReceived.create_filter(
                            fromBlock=from_block,
                            toBlock=to_block
                        ),
                        "contract": contract
                    })
                    self.event_filters.append({
                        "name": "PayloadUpdated",
                        "filter": contract.events.PayloadUpdated.create_filter(
                            fromBlock=from_block,
                            toBlock=to_block
                        ),
                        "contract": contract
                    })
                    self.event_filters.append({
                        "name": "PayloadProcessed",
                        "filter": contract.events.PayloadProcessed.create_filter(
                            fromBlock=from_block,
                            toBlock=to_block
                        ),
                        "contract": contract
                    })
                    self.event_filters.append({
                        "name": "FailedXChainDeposits",
                        "filter": contract.events.FailedXChainDeposits.create_filter(
                            fromBlock=from_block,
                            toBlock=to_block
                        ),
                        "contract": contract
                    })
                except Exception:
                    # Fallback to polling
                    self.use_polling = True
            
            # SuperformFactory events
            if self.contracts["factory"]["contract"]:
                contract = self.contracts["factory"]["contract"]
                try:
                    self.event_filters.append({
                        "name": "SuperformCreated",
                        "filter": contract.events.SuperformCreated.create_filter(
                            fromBlock=from_block,
                            toBlock=to_block
                        ),
                        "contract": contract
                    })
                except Exception:
                    pass
        except Exception:
            self.use_polling = True
        
    def _init_contracts(self):
        """Initialize contract instances"""
        registry_abi = ABIS["SuperRegistry"]
        registry_contract = self.w3.eth.contract(
            address=self.super_registry,
            abi=registry_abi
        )
        
        # Get protocol addresses
        keys = {
            "router": "SUPERFORM_ROUTER",
            "super_positions": "SUPER_POSITIONS",
            "factory": "SUPERFORM_FACTORY",
            "core_state_registry": "CORE_STATE_REGISTRY"
        }
        
        self.contracts = {}
        for name, key in keys.items():
            key_hash = Web3.keccak(text=key)
            try:
                addr = registry_contract.functions.getAddress(key_hash).call()
                self.contracts[name] = {
                    "address": addr,
                    "contract": None
                }
            except Exception as e:
                self.console.print(f"[red]Error getting {name}: {e}[/red]")
                self.contracts[name] = {"address": None, "contract": None}
        
        # Initialize contract instances
        if self.contracts["core_state_registry"]["address"]:
            self.contracts["core_state_registry"]["contract"] = self.w3.eth.contract(
                address=self.contracts["core_state_registry"]["address"],
                abi=ABIS["CoreStateRegistry"]
            )
        
        if self.contracts["factory"]["address"]:
            self.contracts["factory"]["contract"] = self.w3.eth.contract(
                address=self.contracts["factory"]["address"],
                abi=ABIS["SuperformFactory"]
            )
        
        if self.contracts["super_positions"]["address"]:
                self.contracts["super_positions"]["contract"] = self.w3.eth.contract(
                address=self.contracts["super_positions"]["address"],
                abi=ABIS["SuperPositions"]
            )
    
    def poll_events(self):
        """Poll for new events"""
        if self.use_polling:
            self._poll_blocks()
        else:
            self._poll_filters()
        # Also poll for transactions
        self._poll_transactions()
    
    def _poll_filters(self):
        """Poll using event filters"""
        for event_filter_info in self.event_filters:
            try:
                events = event_filter_info["filter"].get_new_entries()
                for event in events:
                    self._process_event(event_filter_info["name"], event)
            except Exception:
                # If filters fail, switch to polling
                self.use_polling = True
                break
    
    def _poll_blocks(self):
        """Poll by scanning recent blocks"""
        current_block = self.w3.eth.block_number
        if current_block <= self.last_block:
            return
        
        # Scan blocks since last check (limit to 100 blocks per poll)
        from_block = max(self.last_block + 1, current_block - 100)
        to_block = current_block
        
        if from_block > to_block:
            return
        
        # Poll CoreStateRegistry events
        if self.contracts["core_state_registry"]["contract"]:
            contract = self.contracts["core_state_registry"]["contract"]
            try:
                events = contract.events.PayloadReceived.get_logs(
                    fromBlock=from_block,
                    toBlock=to_block
                )
                for event in events:
                    self._process_event("PayloadReceived", event)
                
                events = contract.events.PayloadUpdated.get_logs(
                    fromBlock=from_block,
                    toBlock=to_block
                )
                for event in events:
                    self._process_event("PayloadUpdated", event)
                
                events = contract.events.PayloadProcessed.get_logs(
                    fromBlock=from_block,
                    toBlock=to_block
                )
                for event in events:
                    self._process_event("PayloadProcessed", event)
                
                events = contract.events.FailedXChainDeposits.get_logs(
                    fromBlock=from_block,
                    toBlock=to_block
                )
                for event in events:
                    self._process_event("FailedXChainDeposits", event)
            except Exception:
                pass
        
        # Poll SuperformFactory events
        if self.contracts["factory"]["contract"]:
            contract = self.contracts["factory"]["contract"]
            try:
                events = contract.events.SuperformCreated.get_logs(
                    fromBlock=from_block,
                    toBlock=to_block
                )
                for event in events:
                    self._process_event("SuperformCreated", event)
            except Exception:
                pass
        
        self.last_block = current_block
    
    def _poll_transactions(self):
        """Poll for transactions involving monitored addresses"""
        current_block = self.w3.eth.block_number
        if current_block <= self.last_tx_check_block:
            return
        
        # Use Alchemy API if available for faster transaction fetching
        if CONFIG["alchemy_api_key"] and requests:
            try:
                self._poll_transactions_alchemy(current_block)
                self.last_tx_check_block = current_block
                return
            except Exception:
                pass  # Fallback to block scanning
        
        # Fallback: Scan blocks since last check (limit to 50 blocks per poll)
        from_block = max(self.last_tx_check_block + 1, current_block - 50)
        to_block = current_block
        
        if from_block > to_block:
            return
        
        try:
            # Get transactions for each monitored address
            for address in self.monitored_addresses:
                try:
                    # Get transactions from blocks
                    for block_num in range(from_block, to_block + 1):
                        try:
                            block = self.w3.eth.get_block(block_num, full_transactions=True)
                            for tx in block.transactions:
                                # Check if transaction involves monitored address
                                tx_from = tx.get('from', '').lower() if tx.get('from') else ''
                                tx_to = tx.get('to', '').lower() if tx.get('to') else ''
                                addr_lower = address.lower()
                                
                                if tx_from == addr_lower or tx_to == addr_lower:
                                    # Get transaction receipt for gas info
                                    try:
                                        receipt = self.w3.eth.get_transaction_receipt(tx['hash'])
                                        gas_used = receipt.get('gasUsed')
                                        status = receipt.get('status')
                                    except:
                                        gas_used = None
                                        status = None
                                    
                                    tx_info = TransactionInfo(
                                        tx_hash=tx['hash'].hex(),
                                        from_address=tx.get('from', ''),
                                        to_address=tx.get('to'),
                                        value=tx.get('value', 0),
                                        gas_used=gas_used,
                                        gas_price=tx.get('gasPrice'),
                                        block_number=block_num,
                                        timestamp=datetime.fromtimestamp(block.timestamp),
                                        status=status,
                                        contract_address=address
                                    )
                                    
                                    # Avoid duplicates
                                    if not any(t.tx_hash == tx_info.tx_hash for t in self.transaction_history):
                                        self.transaction_history.append(tx_info)
                                        self.transaction_counts[address] += 1
                                time.sleep(0.01)  # Small delay to avoid rate limits
                        except Exception:
                            continue
                except Exception:
                    continue
        except Exception:
            pass
        
        self.last_tx_check_block = current_block
    
    def _poll_transactions_alchemy(self, current_block: int):
        """Poll transactions using Alchemy API (faster and more reliable)"""
        from_block = max(self.last_tx_check_block + 1, current_block - 100)
        base_url = f"https://eth-mainnet.g.alchemy.com/v2/{CONFIG['alchemy_api_key']}"
        
        for address in self.monitored_addresses:
            try:
                # Get transfers TO the address
                params_to = {
                    "id": 1,
                    "jsonrpc": "2.0",
                    "method": "alchemy_getAssetTransfers",
                    "params": [{
                        "toAddress": address,
                        "category": ["external", "erc20", "erc721", "erc1155"],
                        "maxCount": hex(1000),
                        "excludeZeroValue": False,
                        "fromBlock": hex(from_block),
                        "toBlock": "latest"
                    }]
                }
                
                # Get transfers FROM the address
                params_from = {
                    "id": 1,
                    "jsonrpc": "2.0",
                    "method": "alchemy_getAssetTransfers",
                    "params": [{
                        "fromAddress": address,
                        "category": ["external", "erc20", "erc721", "erc1155"],
                        "maxCount": hex(1000),
                        "excludeZeroValue": False,
                        "fromBlock": hex(from_block),
                        "toBlock": "latest"
                    }]
                }
                
                for params in [params_to, params_from]:
                    response = requests.post(base_url, json=params, timeout=10)
                    if response.status_code == 200:
                        data = response.json()
                        if "result" in data and "transfers" in data["result"]:
                            for transfer in data["result"]["transfers"]:
                                try:
                                    block_num = int(transfer.get("blockNum", "0x0"), 16) if transfer.get("blockNum") else 0
                                    if block_num <= self.last_tx_check_block:
                                        continue
                                    
                                    tx_hash = transfer.get("hash", "")
                                    if not tx_hash or any(t.tx_hash == tx_hash for t in self.transaction_history):
                                        continue
                                    
                                    # Get full transaction details
                                    try:
                                        tx = self.w3.eth.get_transaction(tx_hash)
                                        receipt = self.w3.eth.get_transaction_receipt(tx_hash)
                                        block = self.w3.eth.get_block(block_num)
                                        
                                        tx_info = TransactionInfo(
                                            tx_hash=tx_hash,
                                            from_address=transfer.get("from", tx.get('from', '')),
                                            to_address=transfer.get("to", tx.get('to')),
                                            value=int(transfer.get("value", 0)) if transfer.get("value") else tx.get('value', 0),
                                            gas_used=receipt.get('gasUsed'),
                                            gas_price=tx.get('gasPrice'),
                                            block_number=block_num,
                                            timestamp=datetime.fromtimestamp(block.timestamp),
                                            status=receipt.get('status'),
                                            contract_address=address
                                        )
                                        
                                        self.transaction_history.append(tx_info)
                                        self.transaction_counts[address] += 1
                                    except Exception:
                                        # If we can't get full details, create basic entry
                                        tx_info = TransactionInfo(
                                            tx_hash=tx_hash,
                                            from_address=transfer.get("from", ""),
                                            to_address=transfer.get("to"),
                                            value=int(transfer.get("value", 0)) if transfer.get("value") else 0,
                                            gas_used=None,
                                            gas_price=None,
                                            block_number=block_num,
                                            timestamp=datetime.now(),  # Approximate
                                            status=None,
                                            contract_address=address
                                        )
                                        self.transaction_history.append(tx_info)
                                        self.transaction_counts[address] += 1
                                except Exception:
                                    continue
                    time.sleep(0.1)  # Rate limiting
            except Exception:
                continue
    
    def _process_event(self, event_name: str, event):
        """Process a new event"""
        block = self.w3.eth.get_block(event.blockNumber)
        timestamp = datetime.fromtimestamp(block.timestamp)
        
        event_log = EventLog(
            event_name=event_name,
            contract=event.address,
            block_number=event.blockNumber,
            timestamp=timestamp,
            data=dict(event.args),
            tx_hash=event.transactionHash.hex()
        )
        
        self.event_history.append(event_log)
        self.event_counts[event_name] += 1
        
        # Update state based on event
        if event_name == "PayloadReceived":
            payload_id = event.args.payloadId
            self.payloads[payload_id] = PayloadInfo(
                payload_id=payload_id,
                state="STORED",
                src_chain_id=event.args.srcChainId,
                dst_chain_id=event.args.dstChainId,
                block_number=event.blockNumber,
                timestamp=timestamp
            )
            self.protocol_state.active_payloads += 1
        elif event_name == "PayloadUpdated":
            payload_id = event.args.payloadId
            if payload_id in self.payloads:
                self.payloads[payload_id].state = "UPDATED"
        elif event_name == "PayloadProcessed":
            payload_id = event.args.payloadId
            if payload_id in self.payloads:
                self.payloads[payload_id].state = "PROCESSED"
            self.protocol_state.processed_payloads += 1
            if self.protocol_state.active_payloads > 0:
                self.protocol_state.active_payloads -= 1
        elif event_name == "FailedXChainDeposits":
            self.protocol_state.failed_deposits += 1
        elif event_name == "SuperformCreated":
            superform_id = event.args.superformId
            self.superforms[superform_id] = SuperformInfo(
                superform_id=superform_id,
                address=event.args.superform,
                vault_address=event.args.vault,
                form_implementation_id=event.args.formImplementationId
            )
    
    def update_state(self):
        """Update protocol state by querying contracts"""
        try:
            # Update payload count
            if self.contracts["core_state_registry"]["contract"]:
                contract = self.contracts["core_state_registry"]["contract"]
                self.protocol_state.total_payloads = contract.functions.payloadsCount().call()
            
            # Update superform count
            if self.contracts["factory"]["contract"]:
                contract = self.contracts["factory"]["contract"]
                self.protocol_state.total_superforms = contract.functions.getSuperformCount().call()
            
            self.protocol_state.last_update = datetime.now()
        except Exception as e:
            pass  # Silently handle errors
    
    def get_dashboard(self) -> Layout:
        """Generate the dashboard layout"""
        layout = Layout()
        
        # Header
        header = Panel(
            Text("Superform Protocol Monitor", style="bold cyan"),
            box=box.ROUNDED,
            style="cyan"
        )
        
        # Main content - expanded layout
        layout.split_column(
            Layout(header, size=3),
            Layout(name="top", ratio=1),
            Layout(name="middle", ratio=2),
            Layout(name="bottom", ratio=1)
        )
        
        layout["top"].split_row(
            Layout(name="state"),
            Layout(name="payloads")
        )
        
        layout["middle"].split_row(
            Layout(name="transactions", ratio=3),
            Layout(name="events", ratio=2)
        )
        
        layout["bottom"].split_row(
            Layout(name="mev", ratio=1),
            Layout(name="stats", ratio=1)
        )
        
        # State panel
        state_table = self._create_state_table()
        layout["state"].update(Panel(state_table, title="Protocol State", border_style="green"))
        
        # Payloads panel
        payloads_table = self._create_payloads_table()
        layout["payloads"].update(Panel(payloads_table, title="Recent Payloads", border_style="yellow"))
        
        # Events panel
        events_text = self._create_events_text()
        layout["events"].update(Panel(events_text, title="Recent Events", border_style="blue"))
        
        # MEV panel
        mev_text = self._create_mev_text()
        layout["mev"].update(Panel(mev_text, title="MEV Detection", border_style="red"))

        # Transactions panel
        transactions_table = self._create_transactions_table()
        layout["transactions"].update(
            Panel(transactions_table, title="Recent Transactions", border_style="magenta")
        )

        # Stats panel
        stats_text = self._create_stats_text()
        layout["stats"].update(Panel(stats_text, title="Activity Stats", border_style="cyan"))
        
        return layout
    
    def _create_state_table(self) -> Table:
        """Create protocol state table"""
        table = Table(show_header=True, header_style="bold magenta", box=box.SIMPLE)
        table.add_column("Metric", style="cyan")
        table.add_column("Value", style="green", justify="right")
        
        table.add_row("Total Superforms", str(self.protocol_state.total_superforms))
        table.add_row("Total Payloads", str(self.protocol_state.total_payloads))
        table.add_row("Active Payloads", str(self.protocol_state.active_payloads))
        table.add_row("Processed Payloads", str(self.protocol_state.processed_payloads))
        table.add_row("Failed Deposits", str(self.protocol_state.failed_deposits))
        table.add_row("Total SuperPositions", str(self.protocol_state.total_super_positions))
        
        if self.protocol_state.last_update:
            table.add_row("Last Update", self.protocol_state.last_update.strftime("%H:%M:%S"))
        
        return table
    
    def _create_payloads_table(self) -> Table:
        """Create payloads table"""
        table = Table(show_header=True, header_style="bold magenta", box=box.SIMPLE)
        table.add_column("Payload ID", style="cyan")
        table.add_column("State", style="yellow")
        table.add_column("Src Chain", style="blue")
        table.add_column("Dst Chain", style="blue")
        table.add_column("Block", style="dim")
        
        # Show all payloads (sorted by block number)
        all_payloads = sorted(
            self.payloads.values(),
            key=lambda x: x.block_number or 0,
            reverse=True
        )
        
        for payload in all_payloads:
            state_style = {
                "STORED": "yellow",
                "UPDATED": "blue",
                "PROCESSED": "green"
            }.get(payload.state, "white")
            
            table.add_row(
                str(payload.payload_id),
                Text(payload.state, style=state_style),
                str(payload.src_chain_id) if payload.src_chain_id else "-",
                str(payload.dst_chain_id) if payload.dst_chain_id else "-",
                str(payload.block_number) if payload.block_number else "-"
            )
        
        return table
    
    def _create_transactions_table(self) -> Table:
        """Create transactions table showing all transactions"""
        table = Table(show_header=True, header_style="bold magenta", box=box.SIMPLE)
        table.add_column("Time", style="dim", width=8)
        table.add_column("From", style="cyan", width=12)
        table.add_column("To", style="blue", width=12)
        table.add_column("Value (ETH)", style="green", justify="right", width=12)
        table.add_column("Gas", style="yellow", justify="right", width=10)
        table.add_column("Status", style="white", width=8)
        table.add_column("Tx Hash", style="dim", width=12)
        
        # Show all transactions (most recent first)
        all_transactions = sorted(
            list(self.transaction_history),
            key=lambda x: (x.block_number, x.timestamp),
            reverse=True
        )
        
        if not all_transactions:
            table.add_row("", "", "", "No transactions yet...", "", "", "", style="dim")
            return table
        
        for tx in all_transactions:
            time_str = tx.timestamp.strftime("%H:%M:%S")
            from_addr = f"{tx.from_address[:6]}...{tx.from_address[-4:]}" if tx.from_address else "-"
            to_addr = f"{tx.to_address[:6]}...{tx.to_address[-4:]}" if tx.to_address else "-"
            
            # Convert value from wei to ETH
            value_eth = tx.value / 1e18 if tx.value else 0
            value_str = f"{value_eth:.6f}" if value_eth > 0 else "0"
            
            gas_str = str(tx.gas_used) if tx.gas_used else "-"
            
            # Status
            if tx.status is not None:
                status_str = "✓" if tx.status == 1 else "✗"
                status_style = "green" if tx.status == 1 else "red"
            else:
                status_str = "?"
                status_style = "dim"
            
            tx_hash_short = f"{tx.tx_hash[:8]}...{tx.tx_hash[-6:]}" if tx.tx_hash else "-"
            
            table.add_row(
                time_str,
                from_addr,
                to_addr,
                value_str,
                gas_str,
                Text(status_str, style=status_style),
                tx_hash_short
            )
        
        return table
    
    def _create_events_text(self) -> Text:
        """Create events text display showing all events"""
        text = Text()
        
        # Show all events (most recent first)
        all_events = sorted(
            list(self.event_history),
            key=lambda x: (x.block_number, x.timestamp),
            reverse=True
        )
        
        if not all_events:
            text.append("No events yet...", style="dim")
            return text
        
        for event in all_events:
            time_str = event.timestamp.strftime("%H:%M:%S")
            event_style = {
                "PayloadReceived": "yellow",
                "PayloadUpdated": "blue",
                "PayloadProcessed": "green",
                "FailedXChainDeposits": "red",
                "SuperformCreated": "cyan"
            }.get(event.event_name, "white")
            
            text.append(f"[{time_str}] ", style="dim")
            text.append(f"{event.event_name}", style=event_style)
            text.append(f" (Block {event.block_number})", style="dim")
            text.append(f" {event.tx_hash[:10]}...\n", style="dim")
        
        return text
    
    def _create_stats_text(self) -> Text:
        """Create activity statistics text"""
        text = Text()
        
        total_txs = len(self.transaction_history)
        total_events = len(self.event_history)
        total_payloads = len(self.payloads)
        
        text.append("Total Transactions: ", style="cyan")
        text.append(f"{total_txs}\n", style="bold green")
        
        text.append("Total Events: ", style="cyan")
        text.append(f"{total_events}\n", style="bold green")
        
        text.append("Total Payloads: ", style="cyan")
        text.append(f"{total_payloads}\n", style="bold green")
        
        text.append("\nEvent Breakdown:\n", style="bold")
        for event_name, count in sorted(self.event_counts.items(), key=lambda x: x[1], reverse=True):
            text.append(f"  {event_name}: ", style="dim")
            text.append(f"{count}\n", style="yellow")
        
        text.append("\nTransactions by Address:\n", style="bold")
        for addr, count in sorted(self.transaction_counts.items(), key=lambda x: x[1], reverse=True)[:5]:
            addr_short = f"{addr[:8]}...{addr[-6:]}"
            text.append(f"  {addr_short}: ", style="dim")
            text.append(f"{count}\n", style="yellow")
        
        return text
    
    def _create_mev_text(self) -> Text:
        """Create MEV alerts text display"""
        text = Text()
        
        if not self.mev_running:
            text.append("MEV detection disabled\n", style="dim")
            text.append("(Set ALCHEMY_API_KEY to enable)", style="dim")
            return text
        
        # Show all alerts
        recent_alerts = list(self.mev_alerts)
        
        if not recent_alerts:
            text.append("No MEV activity detected\n", style="green")
        else:
            for alert in reversed(recent_alerts):
                time_str = alert.timestamp.strftime("%H:%M:%S")
                severity_style = {
                    "low": "dim",
                    "medium": "yellow",
                    "high": "red",
                    "critical": "bold red"
                }.get(alert.severity, "white")
                
                text.append(f"[{time_str}] ", style="dim")
                text.append(f"{alert.alert_type.upper()}", style=severity_style)
                text.append(f" @ {alert.address[:10]}...\n", style="dim")
        
        # Show detected bots count
        bot_count = len(self.detected_mev_bots)
        if bot_count > 0:
            text.append(f"\nDetected MEV Bots: ", style="yellow")
            text.append(f"{bot_count}\n", style="bold yellow")
            # Show all detected bots
            if self.detected_mev_bots:
                text.append(f"\nDetected Bots ({len(self.detected_mev_bots)}):\n", style="bold yellow")
                sorted_bots = sorted(self.detected_mev_bots.values(), key=lambda b: b.last_seen, reverse=True)
                for bot in sorted_bots[:10]:  # Show top 10
                    text.append(f"  {bot.address[:12]}...", style="dim")
                    text.append(f" (Risk: {bot.risk_level.upper()}, ", style="yellow")
                    text.append(f"{bot.interaction_count} txs)\n", style="dim")
        
        return text
    
    def run(self):
        """Run the monitoring loop"""
        self.running = True
        self.setup_event_filters()
        
        # Start MEV detection if available
        if self.mev_detector:
            self.mev_detector.start()
            self.console.print("[green]MEV detection started[/green]")
        
        with Live(self.get_dashboard(), refresh_per_second=2, screen=True) as live:
            try:
                while self.running:
                    self.poll_events()
                    self.update_state()
                    live.update(self.get_dashboard())
                    time.sleep(CONFIG["update_interval"])
            except KeyboardInterrupt:
                self.console.print("\n[yellow]Stopping monitor...[/yellow]")
                self.running = False
                if self.mev_detector:
                    self.mev_detector.stop()
                    self.console.print("[yellow]MEV detection stopped[/yellow]")

def main():
    parser = argparse.ArgumentParser(description="Superform Protocol Live Monitor")
    parser.add_argument("--rpc", default=CONFIG["rpc_url"], help="RPC URL")
    parser.add_argument("--registry", default=CONFIG["super_registry"], help="SuperRegistry address")
    parser.add_argument("--interval", type=float, default=CONFIG["update_interval"], help="Update interval in seconds")
    parser.add_argument("--alchemy-key", default=None, help="Alchemy API key for MEV detection")
    parser.add_argument("--config", default=None, help="Path to config file (JSON)")
    
    args = parser.parse_args()
    CONFIG["update_interval"] = args.interval
    
    # Load config file if provided
    if args.config and os.path.exists(args.config):
        try:
            with open(args.config, 'r') as f:
                file_config = json.load(f)
                CONFIG.update(file_config)
        except Exception as e:
            print(f"Warning: Could not load config file: {e}")
    
    # Override with command line args
    if args.alchemy_key:
        CONFIG["alchemy_api_key"] = args.alchemy_key
    elif not CONFIG["alchemy_api_key"]:
        # Try to load from .env file
        env_file = os.path.join(os.path.dirname(__file__), ".env")
        if os.path.exists(env_file):
            try:
                with open(env_file, 'r') as f:
                    for line in f:
                        line = line.strip()
                        if line and not line.startswith('#') and '=' in line:
                            key, value = line.split('=', 1)
                            if key.strip() == "ALCHEMY_API_KEY":
                                CONFIG["alchemy_api_key"] = value.strip().strip('"').strip("'")
                                break
            except Exception:
                pass
    
    try:
        monitor = SuperformMonitor(args.rpc, args.registry)
        monitor.console.print("[green]Connected to blockchain[/green]")
        monitor.console.print(f"[cyan]Monitoring Superform Protocol...[/cyan]")
        monitor.console.print("[dim]Press Ctrl+C to exit[/dim]\n")
        
        monitor.run()
    except KeyboardInterrupt:
        print("\nExiting...")
    except Exception as e:
        print(f"Error: {e}")
        sys.exit(1)

if __name__ == "__main__":
    main()




