#!/usr/bin/env python3
"""
Maltego Transform: Ethereum Address Summary via Etherscan
"""

from __future__ import annotations

import os
from datetime import datetime, timezone

from MaltegoTransform import *

from etherscan_client import EtherscanClient, EtherscanError


def summarize_address(address: str) -> MaltegoTransform:
    mt = MaltegoTransform()
    try:
        client = EtherscanClient()
    except EtherscanError as exc:
        mt.addUIMessage(str(exc), "FatalError")
        return mt

    try:
        summary = client.get_balance(address)
        tx_limit = int(os.environ.get("ETHERSCAN_TX_LIMIT", "5"))
        transactions = client.get_transactions(address, limit=tx_limit)
        contract_meta = client.get_contract_metadata(address)
    except EtherscanError as exc:
        mt.addUIMessage(f"Etherscan error: {exc}", "FatalError")
        return mt
    except Exception as exc:
        mt.addUIMessage(f"Unexpected error: {exc}", "PartialError")
        return mt

    balance_entity = mt.addEntity(
        "maltego.Phrase",
        f"ETH Balance: {summary['balance_eth']:.8f}",
    )
    balance_entity.addProperty("etherscan.address", "Address", "strict", summary["address"])
    balance_entity.addProperty("etherscan.balanceWei", "Balance (Wei)", "loose", str(summary["balance_wei"]))
    balance_entity.addProperty("etherscan.balanceEth", "Balance (ETH)", "loose", f"{summary['balance_eth']:.8f}")

    address_url = f"https://etherscan.io/address/{summary['address']}"
    url_entity = mt.addEntity("maltego.URL", address_url)
    url_entity.addProperty("url.url", "URL", "strict", address_url)
    url_entity.addProperty("etherscan.label", "Source", "loose", "Etherscan")

    if contract_meta:
        contract_entity = mt.addEntity("maltego.Phrase", contract_meta["contract_name"])
        contract_entity.addProperty("contract.compiler", "Compiler", "loose", contract_meta.get("compiler_version", ""))
        contract_entity.addProperty(
            "contract.optimization",
            "Optimization",
            "loose",
            "enabled" if contract_meta.get("optimization_used") else "disabled",
        )
        contract_entity.addProperty("contract.license", "License", "loose", contract_meta.get("license", ""))

    for tx in transactions:
        ts = datetime.fromtimestamp(tx.time_stamp, tz=timezone.utc)
        tx_entity = mt.addEntity("maltego.Phrase", f"Tx {tx.hash[:10]}…")
        tx_entity.addProperty("transaction.hash", "Hash", "strict", tx.hash)
        tx_entity.addProperty("transaction.valueEth", "Value (ETH)", "loose", f"{tx.value_eth:.8f}")
        tx_entity.addProperty("transaction.direction", "Direction", "loose", direction_label(tx, summary["address"]))
        tx_entity.addProperty("transaction.timestamp", "Timestamp", "loose", ts.isoformat())
        tx_entity.addProperty("transaction.counterparty", "Counterparty", "loose", counterparty(tx, summary["address"]))

    mt.addUIMessage(
        f"Retrieved balance and {len(transactions)} transactions for {summary['address']}",
        "Informational",
    )
    return mt


def direction_label(tx, address: str) -> str:
    address = address.lower()
    if tx.from_address.lower() == address and tx.to_address.lower() == address:
        return "self"
    if tx.from_address.lower() == address:
        return "outbound"
    return "inbound"


def counterparty(tx, address: str) -> str:
    address = address.lower()
    if tx.from_address.lower() == address:
        return tx.to_address.lower()
    if tx.to_address.lower() == address:
        return tx.from_address.lower()
    return "unknown"


if __name__ == "__main__":
    import sys

    if len(sys.argv) > 1:
        transform = summarize_address(sys.argv[1])
        transform.returnOutput()

















