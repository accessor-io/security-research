#!/usr/bin/env python3
"""
Maltego Transform: Recent Ethereum Transactions via Etherscan
"""

from __future__ import annotations

import os
from datetime import datetime, timezone

from MaltegoTransform import *

from etherscan_client import EtherscanClient, EtherscanError, Transaction


def recent_transactions(address: str) -> MaltegoTransform:
    mt = MaltegoTransform()
    try:
        client = EtherscanClient()
    except EtherscanError as exc:
        mt.addUIMessage(str(exc), "FatalError")
        return mt

    limit = int(os.environ.get("ETHERSCAN_TX_LIMIT", "10"))
    try:
        transactions = client.get_transactions(address, limit=limit)
    except EtherscanError as exc:
        mt.addUIMessage(f"Etherscan error: {exc}", "FatalError")
        return mt

    if not transactions:
        mt.addUIMessage("No transactions found for address", "Informational")
        return mt

    for tx in transactions:
        add_transaction_entity(mt, tx, address)

    mt.addUIMessage(f"Generated {len(transactions)} transaction entities", "Informational")
    return mt


def add_transaction_entity(mt: MaltegoTransform, tx: Transaction, pivot_address: str) -> None:
    ts = datetime.fromtimestamp(tx.time_stamp, tz=timezone.utc)
    title = f"{tx.hash[:10]}… ({tx.value_eth:.4f} ETH)"
    entity = mt.addEntity("maltego.Phrase", title)
    entity.addProperty("transaction.hash", "Hash", "strict", tx.hash)
    entity.addProperty("transaction.valueEth", "Value (ETH)", "loose", f"{tx.value_eth:.8f}")
    entity.addProperty("transaction.valueWei", "Value (Wei)", "loose", str(tx.value_wei))
    entity.addProperty("transaction.from", "From", "strict", tx.from_address)
    entity.addProperty("transaction.to", "To", "strict", tx.to_address)
    entity.addProperty("transaction.timestamp", "Timestamp", "loose", ts.isoformat())
    entity.addProperty(
        "transaction.direction",
        "Direction",
        "loose",
        "outbound" if tx.from_address.lower() == pivot_address.lower() else "inbound",
    )
    if tx.method_id:
        entity.addProperty("transaction.methodId", "Method ID", "loose", tx.method_id)
    if tx.function_name:
        entity.addProperty("transaction.functionName", "Function", "loose", tx.function_name)

    etherscan_tx_url = f"https://etherscan.io/tx/{tx.hash}"
    url_entity = mt.addEntity("maltego.URL", etherscan_tx_url)
    url_entity.addProperty("url.url", "URL", "strict", etherscan_tx_url)
    url_entity.addProperty("transaction.hash", "Hash", "loose", tx.hash)


if __name__ == "__main__":
    import sys

    if len(sys.argv) > 1:
        transform = recent_transactions(sys.argv[1])
        transform.returnOutput()

















