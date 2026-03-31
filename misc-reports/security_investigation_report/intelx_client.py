#!/usr/bin/env python3
"""
High-level IntelX Search API helper used by the CLI entrypoint.
"""

from __future__ import annotations

import os
import time
from typing import Any, Dict, Iterable, List, Optional

import requests


class IntelXError(RuntimeError):
    """Raised when the IntelX API returns an error or cannot be reached."""


def _clean_list(value: Optional[Iterable[str]]) -> List[str]:
    if not value:
        return []
    return [item for item in value if item]


class IntelXClient:
    """
    Minimal IntelX API client that exposes the two most common search flows:

    * intelligent search (`/intelligent/search`) for full records
    * phonebook search (`/phonebook/search`) for selector enumeration
    """

    def __init__(
        self,
        api_key: Optional[str] = None,
        base_url: Optional[str] = None,
        timeout: Optional[float] = None,
        poll_interval: Optional[float] = None,
        user_agent: Optional[str] = None,
    ) -> None:
        self.api_key = api_key or os.environ.get("INTELX_API_KEY")
        if not self.api_key:
            raise IntelXError(
                "INTELX_API_KEY not configured. Set it in the environment or pass explicitly."
            )

        self.base_url = (
            base_url
            or os.environ.get("INTELX_API_BASE")
            or "https://2.intelx.io"
        ).rstrip("/")
        self.timeout = timeout or float(os.environ.get("INTELX_TIMEOUT", "15"))
        self.poll_interval = poll_interval or float(
            os.environ.get("INTELX_POLL_INTERVAL", "1.0")
        )
        self.user_agent = user_agent or os.environ.get(
            "INTELX_USER_AGENT", "intelx-search-script/0.1"
        )
        self.session = requests.Session()

    # ------------------------------------------------------------------ #
    # Public entrypoints
    # ------------------------------------------------------------------ #

    def intelligent_search(
        self,
        term: str,
        max_results: int = 200,
        *,
        buckets: Optional[Iterable[str]] = None,
        timeout: Optional[int] = None,
        date_from: str = "",
        date_to: str = "",
        sort: int = 4,
        media: int = 0,
        terminate: Optional[Iterable[str]] = None,
    ) -> Dict[str, Any]:
        """
        Run the `/intelligent/search` flow and return a consolidated payload
        containing the accumulated records for convenience.
        """
        search_id = self._start_intelligent_search(
            term=term,
            max_results=max_results,
            buckets=_clean_list(buckets),
            timeout=timeout,
            date_from=date_from,
            date_to=date_to,
            sort=sort,
            media=media,
            terminate=_clean_list(terminate),
        )

        records: List[Dict[str, Any]] = []
        remaining = max_results
        status = None
        while remaining > 0:
            batch_limit = min(remaining, 1000)
            batch = self._get_intelligent_results(search_id, batch_limit)
            status = batch.get("status")
            chunk = batch.get("records") or []
            records.extend(chunk)
            remaining -= len(chunk)
            if status in {1, 2} or not chunk:
                break
            if status == 3:
                time.sleep(self.poll_interval)
            else:
                time.sleep(self.poll_interval)

        return {
            "search_id": search_id,
            "status": status,
            "records": records,
        }

    def phonebook_search(
        self,
        term: str,
        max_results: int = 1000,
        *,
        buckets: Optional[Iterable[str]] = None,
        timeout: Optional[int] = None,
        date_from: str = "",
        date_to: str = "",
        sort: int = 4,
        media: int = 0,
        terminate: Optional[Iterable[str]] = None,
        target: int = 0,
    ) -> Dict[str, Any]:
        """
        Run the `/phonebook/search` flow and return all selectors gathered.
        """
        search_id = self._start_phonebook_search(
            term=term,
            max_results=max_results,
            buckets=_clean_list(buckets),
            timeout=timeout,
            date_from=date_from,
            date_to=date_to,
            sort=sort,
            media=media,
            terminate=_clean_list(terminate),
            target=target,
        )

        selectors: List[Dict[str, Any]] = []
        remaining = max_results
        status = None
        while remaining > 0:
            batch_limit = min(remaining, 1000)
            batch = self._get_phonebook_results(search_id, batch_limit)
            status = batch.get("status")
            chunk = batch.get("selectors") or []
            selectors.extend(chunk)
            remaining -= len(chunk)
            if status in {1, 2} or not chunk:
                break
            if status == 3:
                time.sleep(self.poll_interval)
            else:
                time.sleep(self.poll_interval)

        return {
            "search_id": search_id,
            "status": status,
            "selectors": selectors,
        }

    # ------------------------------------------------------------------ #
    # Internal helpers
    # ------------------------------------------------------------------ #

    def _headers(self) -> Dict[str, str]:
        return {"X-Key": self.api_key, "User-Agent": self.user_agent}

    def _start_intelligent_search(
        self,
        *,
        term: str,
        max_results: int,
        buckets: List[str],
        timeout: Optional[int],
        date_from: str,
        date_to: str,
        sort: int,
        media: int,
        terminate: List[str],
    ) -> str:
        payload = {
            "term": term,
            "buckets": buckets,
            "lookuplevel": 0,
            "maxresults": max_results,
            "timeout": timeout or 5,
            "datefrom": date_from,
            "dateto": date_to,
            "sort": sort,
            "media": media,
            "terminate": terminate,
        }
        response = self.session.post(
            f"{self.base_url}/intelligent/search",
            headers=self._headers(),
            json=payload,
            timeout=self.timeout,
        )
        self._raise_for_status(response)
        data = response.json()
        search_id = data.get("id")
        if not search_id:
            raise IntelXError(f"IntelX intelligent search failed: {data}")
        return search_id

    def _get_intelligent_results(self, search_id: str, limit: int) -> Dict[str, Any]:
        response = self.session.get(
            f"{self.base_url}/intelligent/search/result",
            params={"id": search_id, "limit": limit},
            headers=self._headers(),
            timeout=self.timeout,
        )
        self._raise_for_status(response)
        return response.json()

    def _start_phonebook_search(
        self,
        *,
        term: str,
        max_results: int,
        buckets: List[str],
        timeout: Optional[int],
        date_from: str,
        date_to: str,
        sort: int,
        media: int,
        terminate: List[str],
        target: int,
    ) -> str:
        payload = {
            "term": term,
            "buckets": buckets,
            "lookuplevel": 0,
            "maxresults": max_results,
            "timeout": timeout or 5,
            "datefrom": date_from,
            "dateto": date_to,
            "sort": sort,
            "media": media,
            "terminate": terminate,
            "target": target,
        }
        response = self.session.post(
            f"{self.base_url}/phonebook/search",
            headers=self._headers(),
            json=payload,
            timeout=self.timeout,
        )
        self._raise_for_status(response)
        data = response.json()
        search_id = data.get("id")
        if not search_id:
            raise IntelXError(f"IntelX phonebook search failed: {data}")
        return search_id

    def _get_phonebook_results(self, search_id: str, limit: int) -> Dict[str, Any]:
        response = self.session.get(
            f"{self.base_url}/phonebook/search/result",
            params={"id": search_id, "limit": limit, "offset": -1},
            headers=self._headers(),
            timeout=self.timeout,
        )
        self._raise_for_status(response)
        return response.json()

    @staticmethod
    def _raise_for_status(response: requests.Response) -> None:
        try:
            response.raise_for_status()
        except requests.HTTPError as exc:
            raise IntelXError(
                f"IntelX API request failed ({response.status_code}): {response.text}"
            ) from exc
















