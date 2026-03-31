# proto_map (MVP)
Generates a visual graph of contracts/protocol components from the artifacts already in this repo (chatlogs/analysis/docs).

## Quickstart
From the repo root:
- `python3 proto_map/build_graph.py --root .`

Outputs:
- `proto_map/out/graph.html` (interactive)
- `proto_map/out/graph.dot` (Graphviz)

Open the HTML:
- `open proto_map/out/graph.html`

## Interaction
- Right-click a node: open the details panel (acts like a context menu)
- Double-click a node: copy its address (when known)
- Focus button: show only a node + its direct neighbors

## What this MVP extracts today
- Call edges from Tenderly-ish chatlog snippets:
  - `([Sender] NAME => [Receiver] NAME)` blocks
- Delegatecall dependency edges from nearby `DELEGATECALL` + `Blockie for 0x...` text

## Next upgrades (recommended)
- Ingest Tenderly trace JSON / debug_traceTransaction to get *true* edges + selectors
- Compute and display codehash/codesize for identity
- Attach findings to the correct node (caller vs implementation) automatically
- Add heuristics layers:
  - Delegatecall present
  - External CALL before SSTORE (checks-effects-interactions)
  - Writes to privileged slots (0/1) without CALLER/role gating
  - Permission checks via external contracts
