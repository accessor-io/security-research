#!/usr/bin/env python3
"""proto_map/build_graph.py

MVP visual mapper for protocol/contract relationships.

Inputs (auto-detected):
- ../analysis/TRACE_RAW.txt (optional)
- ../chatlogs/*.md (optional)

Outputs:
- out/graph.dot   (Graphviz)
- out/graph.html  (interactive)

Design goals:
- Zero non-stdlib dependencies.
- Prefer attribution correctness over perfect completeness.

Current heuristic:
- Parses chatlog markdown that contains Tenderly-style blocks:
    ([Sender] NAME => [Receiver] NAME)
    plus nearby lines with addresses.
- Extracts edges and nodes with (best-effort) name + address.

If you want deeper bytecode-level graphs later, we can add:
- Tenderly trace JSON ingestion
- Foundry debug_traceTransaction JSON
- EVM disassembly parsing (PUSH20/DELEGATECALL patterns)
"""

from __future__ import annotations

import argparse
import html
import json
import os
import re
from dataclasses import dataclass
from pathlib import Path
from typing import Dict, Iterable, List, Optional, Set, Tuple


RE_ADDR = re.compile(r"0x[a-fA-F0-9]{40}")
RE_EDGE_BLOCK = re.compile(
    r"\(\s*\[Sender\]\s*(?P<sender_name>[^\]\n]+?)\s*=>\s*\[Receiver\]\s*(?P<receiver_name>[^\]\n]+?)\s*\)",
    re.MULTILINE,
)
RE_BLOCKIE_FOR = re.compile(r"Blockie for (?P<addr>0x[a-fA-F0-9]{40})")


@dataclass(frozen=True)
class Node:
    id: str  # address if available else stable synthetic id
    label: str
    address: Optional[str] = None
    kind: str = "contract"  # contract | name | proxy | impl


@dataclass(frozen=True)
class Edge:
    src: str
    dst: str
    label: str = "CALL"
    evidence: Optional[str] = None


def _read_text(path: Path) -> str:
    try:
        return path.read_text(encoding="utf-8", errors="replace")
    except Exception:
        return ""


def find_candidate_files(root: Path) -> List[Path]:
    candidates: List[Path] = []
    chatlogs = root / "chatlogs"
    if chatlogs.is_dir():
        candidates.extend(sorted(chatlogs.glob("*.md")))
    analysis_trace = root / "analysis" / "TRACE_RAW.txt"
    if analysis_trace.is_file():
        candidates.append(analysis_trace)
    # also pick up any analysis markdowns that might include sender/receiver blocks
    candidates.extend(sorted((root / "analysis").glob("*.md")) if (root / "analysis").is_dir() else [])
    candidates.extend(sorted((root / "docs").glob("*.md")) if (root / "docs").is_dir() else [])
    # de-dup while preserving order
    seen: Set[Path] = set()
    out: List[Path] = []
    for p in candidates:
        if p not in seen:
            seen.add(p)
            out.append(p)
    return out


def extract_edges_from_chatlog(text: str, source: str) -> Tuple[Dict[str, Node], List[Edge]]:
    nodes: Dict[str, Node] = {}
    edges: List[Edge] = []

    # Strategy:
    # - Identify each sender=>receiver block.
    # - In the window following that block, grab first 1-2 addresses (usually receiver address repeats).
    # - Also look slightly above for another address.
    for m in RE_EDGE_BLOCK.finditer(text):
        sender_name = m.group("sender_name").strip()
        receiver_name = m.group("receiver_name").strip()

        start = m.start()
        end = m.end()

        window_after = text[end : min(len(text), end + 800)]
        window_before = text[max(0, start - 300) : start]

        addrs_after = RE_ADDR.findall(window_after)
        addrs_before = RE_ADDR.findall(window_before)

        # Heuristic mapping:
        # - receiver address is usually present right after the block (often repeated). take the first.
        # - sender address might not be present; if it is, it may appear before. take the last before.
        receiver_addr = addrs_after[0] if addrs_after else None
        sender_addr = addrs_before[-1] if addrs_before else None

        sender_id = (sender_addr or f"name:{sender_name}").lower()
        receiver_id = (receiver_addr or f"name:{receiver_name}").lower()

        if sender_id not in nodes:
            nodes[sender_id] = Node(
                id=sender_id,
                # keep labels short; put full address in tooltip
                label=sender_name,
                address=sender_addr,
                kind="name" if sender_addr is None else "contract",
            )
        if receiver_id not in nodes:
            nodes[receiver_id] = Node(
                id=receiver_id,
                label=receiver_name,
                address=receiver_addr,
                kind="name" if receiver_addr is None else "contract",
            )

        evidence = f"{source} @ {m.start()}"
        edges.append(Edge(src=sender_id, dst=receiver_id, label="CALL", evidence=evidence))

    return nodes, edges


def extract_delegatecall_mentions(text: str, source: str) -> Tuple[Dict[str, Node], List[Edge]]:
    """Extract simple DELEGATECALL relationships when text includes:
    - a 'Blockie for <impl>' and a nearby delegating contract address/name

    This is best-effort; it helps highlight implementation dependencies.
    """
    nodes: Dict[str, Node] = {}
    edges: List[Edge] = []

    # Look for patterns like:
    #  - "Opcode: [DELEGATECALL]" followed by "Blockie for 0x..." (proxy) and later "Blockie for 0xbb..." (impl)
    # We'll scan in chunks around each DELEGATECALL word.
    for idx in [m.start() for m in re.finditer(r"DELEGATECALL", text)]:
        chunk = text[max(0, idx - 600) : min(len(text), idx + 1200)]
        addrs = RE_ADDR.findall(chunk)
        if len(addrs) < 2:
            continue

        # try to pick proxy vs impl by using blockie markers when present
        blockies = [m.group("addr") for m in RE_BLOCKIE_FOR.finditer(chunk)]
        proxy_addr = blockies[0] if len(blockies) >= 1 else addrs[0]
        impl_addr = blockies[-1] if len(blockies) >= 2 else addrs[1]

        proxy_id = proxy_addr.lower()
        impl_id = impl_addr.lower()

        if proxy_id not in nodes:
            nodes[proxy_id] = Node(id=proxy_id, label="Proxy", address=proxy_addr, kind="proxy")
        if impl_id not in nodes:
            nodes[impl_id] = Node(id=impl_id, label="Implementation", address=impl_addr, kind="impl")

        evidence = f"{source} @ {idx}"
        edges.append(Edge(src=proxy_id, dst=impl_id, label="DELEGATECALL", evidence=evidence))

    return nodes, edges


def merge_graph(into_nodes: Dict[str, Node], into_edges: List[Edge], nodes: Dict[str, Node], edges: List[Edge]) -> None:
    for k, v in nodes.items():
        if k not in into_nodes:
            into_nodes[k] = v
    into_edges.extend(edges)


def write_dot(nodes: Iterable[Node], edges: Iterable[Edge], out_path: Path) -> None:
    out_path.parent.mkdir(parents=True, exist_ok=True)

    def esc(s: str) -> str:
        return s.replace("\\", "\\\\").replace('"', '\\"')

    lines = ["digraph G {", "  rankdir=LR;", "  node [shape=box, style=rounded];"]
    for n in nodes:
        lines.append(f'  "{esc(n.id)}" [label="{esc(n.label)}"];')
    for e in edges:
        lbl = esc(e.label)
        lines.append(f'  "{esc(e.src)}" -> "{esc(e.dst)}" [label="{lbl}"];')
    lines.append("}")
    out_path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def write_html(nodes: List[Node], edges: List[Edge], out_path: Path, title: str) -> None:
    out_path.parent.mkdir(parents=True, exist_ok=True)

    # vis-network expects arrays like [{id, label}, ...]
    vis_nodes = []
    for n in nodes:
        title_lines = [n.label]
        if n.address:
            title_lines.append(n.address)
        title_lines.append(f"kind={n.kind}")

        vis_nodes.append(
            {
                "id": n.id,
                "label": n.label,
                "title": "\n".join(title_lines),
                "address": n.address,
                "kind": n.kind,
                "group": n.kind,
            }
        )

    vis_edges = []
    for e in edges:
        # edge styling by label
        color = {
            "DELEGATECALL": "#d97706",  # amber
            "STATICCALL": "#64748b",    # slate
            "CALL": "#334155",          # slate/dark
        }.get(e.label, "#334155")

        vis_edges.append(
            {
                "from": e.src,
                "to": e.dst,
                "label": e.label,
                "arrows": "to",
                "color": {"color": color},
                "font": {"align": "middle", "size": 10, "strokeWidth": 0},
                "evidence": e.evidence,
                "title": e.evidence or "",
            }
        )

    payload = {
        "title": title,
        "nodes": vis_nodes,
        "edges": vis_edges,
    }

    # Minimal UI:
    # - Left: graph
    # - Right: details panel (acts like a context menu on right-click)
    # - Right-click node: open details
    # - Double click: copy address (if present)
    #
    # NOTE: We *must not* use an f-string here because the JS uses lots of `{}` and `${...}`
    # which collides with Python's f-string formatting.
    escaped_title = html.escape(title)
    payload_json = json.dumps(payload)

    html_doc = """<!doctype html>
<html>
<head>
  <meta charset=\"utf-8\" />
  <meta name=\"viewport\" content=\"width=device-width, initial-scale=1\" />
  <title>__TITLE__</title>
  <style>
    :root {
      --bg: #0b1220;
      --panel: #0f172a;
      --border: #1e293b;
      --text: #e2e8f0;
      --muted: #94a3b8;
      --accent: #38bdf8;
    }
    body { margin: 0; background: var(--bg); color: var(--text); font-family: -apple-system, BlinkMacSystemFont, Segoe UI, Roboto, Helvetica, Arial, sans-serif; }
    #wrap { display: flex; height: 100vh; }
    #mynetwork { flex: 1; border-right: 1px solid var(--border); }
    #panel { width: 440px; padding: 12px; overflow: auto; background: var(--panel); }
    .kv { margin: 10px 0; }
    .k { font-weight: 700; color: var(--muted); font-size: 12px; text-transform: uppercase; letter-spacing: 0.06em; }
    .v { font-family: ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace; white-space: pre-wrap; word-break: break-word; }
    button { padding: 6px 10px; margin-right: 8px; background: #111c33; border: 1px solid var(--border); color: var(--text); border-radius: 8px; cursor: pointer; }
    button:hover { border-color: #334155; }
    .hint { color: var(--muted); font-size: 12px; }
    input { width: 100%; padding: 8px 10px; border-radius: 10px; border: 1px solid var(--border); background: #0b1630; color: var(--text); }
    .pill { display: inline-block; padding: 2px 8px; border-radius: 999px; font-size: 12px; border: 1px solid var(--border); color: var(--muted); margin-right: 6px; }
    a { color: var(--accent); }
  </style>
  <script type=\"text/javascript\" src=\"https://unpkg.com/vis-network/standalone/umd/vis-network.min.js\"></script>
</head>
<body>
<div id=\"wrap\">
  <div id=\"mynetwork\"></div>
  <div id=\"panel\">
    <h2 style=\"margin: 0 0 8px 0\">__TITLE__</h2>
    <div class=\"hint\">Right-click: details. Double-click: copy address. Use search to highlight + focus.</div>
    <div style=\"margin: 10px 0\">
      <input id=\"search\" placeholder=\"Search (label or 0x… address)\" />
    </div>
    <div style=\"margin: 8px 0 12px 0\">
      <span class=\"pill\">CALL</span>
      <span class=\"pill\">DELEGATECALL</span>
      <span class=\"pill\">proxy/impl/name nodes</span>
    </div>
    <hr style=\"border: 0; border-top: 1px solid var(--border)\" />
    <div id=\"details\">No node selected.</div>
  </div>
</div>
<script>
  const data = __PAYLOAD_JSON__;

  const nodes = new vis.DataSet(data.nodes.map(n => ({
    id: n.id,
    label: n.label,
    title: n.title,
    group: n.group,
  })));
  const edges = new vis.DataSet(data.edges);

  const container = document.getElementById('mynetwork');
  const network = new vis.Network(container, { nodes, edges }, {
    layout: { improvedLayout: true },
    interaction: { hover: true, multiselect: true },
    physics: {
      stabilization: { iterations: 200 },
      solver: 'forceAtlas2Based',
      forceAtlas2Based: { gravitationalConstant: -40, springLength: 140, springConstant: 0.06 },
    },
    nodes: {
      shape: 'box',
      margin: 10,
      font: { size: 13, color: '#e2e8f0' },
      color: { border: '#334155', background: '#0b1630', highlight: { border: '#38bdf8', background: '#0b2a44' } },
    },
    edges: { smooth: { type: 'dynamic' } },
    groups: {
      contract: { color: { border: '#334155', background: '#0b1630' } },
      name: { color: { border: '#475569', background: '#0b1324' }, font: { color: '#cbd5e1' } },
      proxy: { color: { border: '#fb7185', background: '#2a0b16' } },
      impl: { color: { border: '#fbbf24', background: '#2a1d0b' } },
    }
  });

  const nodeIndex = new Map(data.nodes.map(n => [n.id, n]));

  function setDetails(nodeId) {
    const d = document.getElementById('details');
    const n = nodeIndex.get(nodeId);
    if (!n) { d.textContent = 'No node selected.'; return; }

    const addr = n.address || '(unknown)';
    const kind = n.kind || '(unknown)';

    d.innerHTML = `
      <div class="kv"><div class="k">Label</div><div class="v">${escapeHtml(n.label)}</div></div>
      <div class="kv"><div class="k">Address</div><div class="v">${escapeHtml(addr)}</div></div>
      <div class="kv"><div class="k">Kind</div><div class="v">${escapeHtml(kind)}</div></div>
      <div class="kv">
        <button onclick="copyAddr('${nodeId}')">Copy address</button>
        <button onclick="filterTo('${nodeId}')">Focus</button>
        <button onclick="resetFilter()">Reset</button>
        <button onclick="selectInGraph('${nodeId}')">Select</button>
      </div>
      <div class="hint">Tip: search highlights matches; press Enter to focus if there is a single match.</div>
    `;
  }

  function escapeHtml(s) {
    return String(s).replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');
  }

  function copyAddr(nodeId) {
    const n = nodeIndex.get(nodeId);
    if (!n || !n.address) return;
    navigator.clipboard.writeText(n.address);
  }

  function selectInGraph(nodeId) {
    network.selectNodes([nodeId]);
    network.focus(nodeId, { scale: 1.1, animation: true });
  }

  function filterTo(nodeId) {
    // show node + its immediate neighbors
    const connected = new Set([nodeId]);
    network.getConnectedNodes(nodeId).forEach(x => connected.add(x));

    const hiddenNodes = [];
    nodes.forEach(n => { if (!connected.has(n.id)) hiddenNodes.push(n.id); });

    hiddenNodes.forEach(id => nodes.update({id, hidden: true}));
    connected.forEach(id => nodes.update({id, hidden: false}));
  }

  function resetFilter() {
    nodes.forEach(n => nodes.update({id: n.id, hidden: false}));
  }

  function highlightMatches(query) {
    const q = (query || '').trim().toLowerCase();
    const matches = [];
    nodes.forEach(n => {
      const meta = nodeIndex.get(n.id);
      const hay = ((meta?.label || '') + ' ' + (meta?.address || '')).toLowerCase();
      const isMatch = q.length > 0 && hay.includes(q);
      nodes.update({ id: n.id, color: undefined, borderWidth: 1, hidden: false });
      if (isMatch) matches.push(n.id);
    });

    if (matches.length > 0) {
      matches.forEach(id => nodes.update({ id, borderWidth: 3 }));
    }
    return matches;
  }

  const search = document.getElementById('search');
  search.addEventListener('input', (e) => {
    highlightMatches(e.target.value);
  });

  search.addEventListener('keydown', (e) => {
    if (e.key === 'Enter') {
      const matches = highlightMatches(search.value);
      if (matches.length === 1) {
        filterTo(matches[0]);
        setDetails(matches[0]);
        selectInGraph(matches[0]);
      }
    }
  });

  network.on('oncontext', function(params) {
    params.event.preventDefault();
    const nodeId = network.getNodeAt(params.pointer.DOM);
    if (nodeId) setDetails(nodeId);
  });

  network.on('click', function(params) {
    if (params.nodes && params.nodes.length === 1) {
      setDetails(params.nodes[0]);
    }
  });

  network.on('doubleClick', function(params) {
    if (params.nodes && params.nodes.length === 1) {
      copyAddr(params.nodes[0]);
    }
  });
</script>
</body>
</html>
"""

    html_doc = html_doc.replace("__TITLE__", escaped_title).replace("__PAYLOAD_JSON__", payload_json)

    out_path.write_text(html_doc, encoding="utf-8")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--root",
        default=str(Path(__file__).resolve().parents[1]),
        help="Repo root (defaults to ../ from this script)",
    )
    parser.add_argument(
        "--title",
        default="Protocol/Contract Map (MVP)",
        help="Graph title",
    )
    parser.add_argument(
        "--out",
        default=str(Path(__file__).resolve().parent / "out"),
        help="Output directory",
    )
    args = parser.parse_args()

    root = Path(args.root).resolve()
    out_dir = Path(args.out).resolve()

    nodes: Dict[str, Node] = {}
    edges: List[Edge] = []

    for p in find_candidate_files(root):
        text = _read_text(p)
        if not text:
            continue

        n1, e1 = extract_edges_from_chatlog(text, source=str(p.relative_to(root)))
        merge_graph(nodes, edges, n1, e1)

        n2, e2 = extract_delegatecall_mentions(text, source=str(p.relative_to(root)))
        merge_graph(nodes, edges, n2, e2)

    # de-dupe edges
    uniq: Set[Tuple[str, str, str]] = set()
    deduped: List[Edge] = []
    for e in edges:
        k = (e.src, e.dst, e.label)
        if k in uniq:
            continue
        uniq.add(k)
        deduped.append(e)

    node_list = list(nodes.values())

    write_dot(node_list, deduped, out_dir / "graph.dot")
    write_html(node_list, deduped, out_dir / "graph.html", title=args.title)

    # summary for CLI usage
    print(f"Wrote: {out_dir / 'graph.dot'}")
    print(f"Wrote: {out_dir / 'graph.html'}")
    print(f"Nodes: {len(node_list)}  Edges: {len(deduped)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
