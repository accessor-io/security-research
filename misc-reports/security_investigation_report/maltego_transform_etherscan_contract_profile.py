#!/usr/bin/env python3
"""
Maltego Transform: Ethereum Contract Profile via Etherscan
"""

from __future__ import annotations

from MaltegoTransform import *

from etherscan_client import EtherscanClient, EtherscanError


def contract_profile(address: str) -> MaltegoTransform:
    mt = MaltegoTransform()
    try:
        client = EtherscanClient()
    except EtherscanError as exc:
        mt.addUIMessage(str(exc), "FatalError")
        return mt

    try:
        metadata = client.get_contract_metadata(address)
    except EtherscanError as exc:
        mt.addUIMessage(f"Etherscan error: {exc}", "FatalError")
        return mt

    if not metadata:
        mt.addUIMessage("Address is not a verified contract on Etherscan", "Informational")
        return mt

    contract_entity = mt.addEntity("maltego.Phrase", metadata["contract_name"])
    contract_entity.addProperty("contract.compiler", "Compiler", "loose", metadata.get("compiler_version", ""))
    contract_entity.addProperty(
        "contract.optimization",
        "Optimization",
        "loose",
        "enabled" if metadata.get("optimization_used") else "disabled",
    )
    contract_entity.addProperty("contract.license", "License", "loose", metadata.get("license", ""))

    if metadata.get("source_code"):
        contract_entity.addProperty("contract.source", "Source Code", "loose", metadata["source_code"][:1024])

    etherscan_url = f"https://etherscan.io/address/{address}#code"
    url_entity = mt.addEntity("maltego.URL", etherscan_url)
    url_entity.addProperty("url.url", "URL", "strict", etherscan_url)
    url_entity.addProperty("etherscan.section", "Section", "loose", "Code")

    mt.addUIMessage("Contract metadata loaded from Etherscan", "Informational")
    return mt


if __name__ == "__main__":
    import sys

    if len(sys.argv) > 1:
        transform = contract_profile(sys.argv[1])
        transform.returnOutput()

















