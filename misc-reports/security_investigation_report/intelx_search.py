#!/usr/bin/env python3
"""
Command line helper that wraps IntelX intelligent + phonebook search flows.
"""

from __future__ import annotations

import argparse
import json
import os
import sys
from typing import List, Optional

from security_investigation_report.intelx_client import IntelXClient, IntelXError


def _parse_buckets(value: Optional[List[str]]) -> List[str]:
    if not value:
        return []
    buckets: List[str] = []
    for entry in value:
        # comma-separated or repeated flags are both supported
        for item in entry.split(","):
            item = item.strip()
            if item:
                buckets.append(item)
    return buckets


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Run IntelX searches from the command line.",
        formatter_class=argparse.ArgumentDefaultsHelpFormatter,
    )
    parser.add_argument("term", help="Strong selector to search for (email, domain, IP, etc.)")
    parser.add_argument(
        "--mode",
        choices=("intelligent", "phonebook"),
        default="intelligent",
        help="IntelX search API to use",
    )
    parser.add_argument(
        "--max-results",
        type=int,
        default=200,
        help="Maximum number of records/selectors to retrieve",
    )
    parser.add_argument(
        "--bucket",
        action="append",
        dest="buckets",
        help="Bucket(s) to search. Repeat or pass comma separated values.",
    )
    parser.add_argument("--timeout", type=int, default=5, help="Backend timeout used by IntelX")
    parser.add_argument("--sort", type=int, default=4, help="Sort order per IntelX docs")
    parser.add_argument("--media", type=int, default=0, help="Media filter per IntelX docs")
    parser.add_argument("--date-from", default="", help="Start date (YYYY-MM-DD HH:MM:SS)")
    parser.add_argument("--date-to", default="", help="End date (YYYY-MM-DD HH:MM:SS)")
    parser.add_argument(
        "--target",
        type=int,
        default=0,
        help="Target selector type (phonebook search only)",
    )
    parser.add_argument(
        "--json",
        action="store_true",
        help="Emit raw JSON for scripting instead of a human summary",
    )
    parser.add_argument("--api-key", help="Override INTELX_API_KEY")
    parser.add_argument("--base-url", help="Override INTELX_API_BASE")
    parser.add_argument("--poll-interval", type=float, help="Override INTELX_POLL_INTERVAL")
    parser.add_argument("--user-agent", help="Value for the User-Agent header")
    parser.add_argument("--pretty", action="store_true", help="Pretty-print JSON output")
    return parser


def run() -> int:
    parser = build_parser()
    args = parser.parse_args()

    buckets = _parse_buckets(args.buckets)
    api_key = args.api_key or os.environ.get("INTELX_API_KEY")
    try:
        client = IntelXClient(
            api_key=api_key,
            base_url=args.base_url,
            timeout=None,
            poll_interval=args.poll_interval,
            user_agent=args.user_agent,
        )
    except IntelXError as exc:
        parser.error(str(exc))
        return 1

    try:
        if args.mode == "phonebook":
            result = client.phonebook_search(
                term=args.term,
                max_results=args.max_results,
                buckets=buckets,
                timeout=args.timeout,
                date_from=args.date_from,
                date_to=args.date_to,
                sort=args.sort,
                media=args.media,
                target=args.target,
            )
        else:
            result = client.intelligent_search(
                term=args.term,
                max_results=args.max_results,
                buckets=buckets,
                timeout=args.timeout,
                date_from=args.date_from,
                date_to=args.date_to,
                sort=args.sort,
                media=args.media,
            )
    except IntelXError as exc:
        parser.error(str(exc))
        return 1

    if args.json:
        indent = 2 if args.pretty else None
        print(json.dumps(result, indent=indent))
    else:
        _print_summary(args.mode, result, limit=args.max_results)

    return 0


def _print_summary(mode: str, result: dict, *, limit: int) -> None:
    search_id = result.get("search_id")
    status = result.get("status")
    print(f"Search ID: {search_id}")
    print(f"Status: {status}")

    if mode == "phonebook":
        selectors = result.get("selectors") or []
        print(f"Fetched {len(selectors)} selectors (limit {limit})")
        for entry in selectors:
            selector = entry.get("selectorvalue") or entry.get("selectorvaluehuman")
            s_type = entry.get("typehuman") or entry.get("type")
            bucket = entry.get("bucket")
            print(f"- {selector} | type={s_type} | bucket={bucket}")
    else:
        records = result.get("records") or []
        print(f"Fetched {len(records)} records (limit {limit})")
        for record in records:
            name = record.get("name") or record.get("title")
            bucket = record.get("bucket")
            media = record.get("media")
            added = record.get("added") or record.get("date")
            print(f"- {name} | bucket={bucket} | media={media} | date={added}")


if __name__ == "__main__":
    sys.exit(run())

