#!/usr/bin/env python3
"""
Utility client for interacting with the Etherscan API from Maltego transforms.
"""

from __future__ import annotations

import os
from dataclasses import dataclass
from decimal import Decimal, getcontext
from typing import Any, Dict, List, Optional, Sequence

import requests

getcontext().prec = 28


class EtherscanError(RuntimeError):
    """Raised when the Etherscan API returns an error or cannot be reached."""


def _require_address(address: str) -> str:
    addr = address.strip()
    if not addr.startswith("0x") or len(addr) != 42:
        raise EtherscanError(f"Invalid Ethereum address: {address}")
    try:
        int(addr[2:], 16)
    except ValueError as exc:
        raise EtherscanError(f"Invalid Ethereum address: {address}") from exc
    return addr.lower()


@dataclass(frozen=True)
class Transaction:
    hash: str
    from_address: str
    to_address: str
    value_wei: int
    time_stamp: int
    is_error: bool
    method_id: Optional[str]
    function_name: Optional[str]

    @property
    def value_eth(self) -> Decimal:
        return Decimal(self.value_wei) / Decimal(10**18)


class EtherscanClient:
    """Minimal Etherscan API client with sane defaults and validation."""

    def __init__(
        self,
        api_key: Optional[str] = None,
        base_url: Optional[str] = None,
        timeout: Optional[float] = None,
    ) -> None:
        self.api_key = api_key or os.environ.get("ETHERSCAN_API_KEY")
        if not self.api_key:
            raise EtherscanError(
                "ETHERSCAN_API_KEY not configured. Set it in the environment or pass explicitly."
            )

        self.base_url = base_url or os.environ.get(
            "ETHERSCAN_API_BASE", "https://api.etherscan.io/api"
        )
        self.timeout = timeout or float(os.environ.get("ETHERSCAN_TIMEOUT", "10"))
        self.session = requests.Session()

    def _call(self, params: Dict[str, Any]) -> Dict[str, Any]:
        params = {**params, "apikey": self.api_key}
        response = self.session.get(self.base_url, params=params, timeout=self.timeout)
        response.raise_for_status()
        payload = response.json()
        status = payload.get("status")
        message = payload.get("message")

        # Etherscan returns status "0" for some empty datasets; allow explicit cases.
        if status == "0" and message not in {"No transactions found", "No records found"}:
            raise EtherscanError(payload.get("result") or message or "Unknown Etherscan error")

        return payload

    def get_balance(self, address: str) -> Dict[str, Any]:
        normalized = _require_address(address)
        payload = self._call(
            {
                "module": "account",
                "action": "balance",
                "address": normalized,
                "tag": "latest",
            }
        )
        wei_value = int(payload["result"])
        return {
            "address": normalized,
            "balance_wei": wei_value,
            "balance_eth": Decimal(wei_value) / Decimal(10**18),
        }

    def get_transactions(self, address: str, limit: int = 10) -> Sequence[Transaction]:
        normalized = _require_address(address)
        payload = self._call(
            {
                "module": "account",
                "action": "txlist",
                "address": normalized,
                "startblock": 0,
                "endblock": 99999999,
                "sort": "desc",
                "offset": max(limit, 1),
                "page": 1,
            }
        )
        result = payload.get("result") or []
        transactions: List[Transaction] = []
        for entry in result[:limit]:
            transactions.append(
                Transaction(
                    hash=entry.get("hash", ""),
                    from_address=entry.get("from", ""),
                    to_address=entry.get("to", ""),
                    value_wei=int(entry.get("value", "0")),
                    time_stamp=int(entry.get("timeStamp", "0")),
                    is_error=entry.get("isError", "0") == "1",
                    method_id=entry.get("methodId"),
                    function_name=entry.get("functionName"),
                )
            )
        return transactions

    def get_contract_metadata(self, address: str) -> Optional[Dict[str, Any]]:
        normalized = _require_address(address)
        payload = self._call(
            {
                "module": "contract",
                "action": "getsourcecode",
                "address": normalized,
            }
        )
        entries = payload.get("result") or []
        if not entries:
            return None
        entry = entries[0]
        if not entry or not entry.get("ContractName"):
            return None
        return {
            "contract_name": entry.get("ContractName"),
            "compiler_version": entry.get("CompilerVersion"),
            "optimization_used": entry.get("OptimizationUsed") == "1",
            "license": entry.get("LicenseType"),
            "source_code": entry.get("SourceCode"),
        }


