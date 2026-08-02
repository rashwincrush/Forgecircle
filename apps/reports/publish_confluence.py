#!/usr/bin/env python3
"""Publish the approved ForgeCircle industry-template report files as Confluence child pages.

Usage:
    python3 apps/reports/publish_confluence.py

Reads:
    - ~/.atlassian_credentials (line 1 = email, line 2 = API token)
    - apps/reports/forgecircle-industry-templates-approved-part*.md

Creates child pages under the "ForgeCircle — Confirmed Structure" Confluence page.
"""
import json
import re
import sys
from pathlib import Path

import markdown
import requests

REPO_ROOT = Path(__file__).resolve().parent.parent.parent
REPORTS_DIR = REPO_ROOT / "apps" / "reports"
CREDENTIALS_FILE = Path.home() / ".atlassian_credentials"

BASE_URL = "https://forgeashsworkspace-43851024.atlassian.net"
API_BASE = f"{BASE_URL}/wiki/api/v2"
SPACE_ID = "425987"
PARENT_PAGE_ID = "6094851"

FILE_CONFIG = {
    "forgecircle-industry-templates-approved-part1-discovery.md": {
        "title": "Industry Templates — Deep Discovery & Audit",
        "status_label": "APPROVED",
        "status_color": "green",
        "panel_type": "panel-success",
    },
    "forgecircle-industry-templates-approved-part2-proposal.md": {
        "title": "Industry Templates — Experience Proposal",
        "status_label": "APPROVED",
        "status_color": "green",
        "panel_type": "panel-success",
    },
    "forgecircle-industry-templates-approved-part3-council-verdict.md": {
        "title": "Industry Templates — Council Verdict & Handoff",
        "status_label": "APPROVED WITH CONDITIONS",
        "status_color": "yellow",
        "panel_type": "panel-warning",
    },
}


def get_auth() -> tuple[str, str]:
    if not CREDENTIALS_FILE.exists():
        sys.exit(f"Credentials file not found: {CREDENTIALS_FILE}")
    lines = CREDENTIALS_FILE.read_text().strip().splitlines()
    if len(lines) < 2:
        sys.exit(f"Credentials file must contain email on line 1 and API token on line 2.")
    return lines[0].strip(), lines[1].strip()


def strip_title_from_markdown(text: str) -> tuple[str, str]:
    """Return (title, remaining_text) removing the first H1."""
    m = re.match(r"^#\s+(.+?)\n\n(.*)", text, re.DOTALL)
    if m:
        return m.group(1).strip(), m.group(2).strip()
    return "Untitled", text


def make_confluence_body(title: str, status_label: str, status_color: str, panel_type: str, md_html: str, source_filename: str) -> str:
    # Clean up markdown-generated anchors if needed
    html = re.sub(r'<a id="[^"]*"></a>', "", md_html)
    # Confluence accepts standard tables, but we want a clean top block
    top = (
        f"<h1>{title}</h1>"
        f'<p><strong>Status:</strong> <span data-type="status" data-color="{status_color}" data-status-style="bold">{status_label}</span> &nbsp; '
        f'<strong>Published:</strong> <time datetime="2026-07-30">30 July 2026</time></p>'
        f'<div data-type="{panel_type}"><p><strong>Approved version.</strong> This page is a child of '
        f'<a href="{BASE_URL}/wiki/spaces/FO/pages/6094851" data-card-appearance="inline">ForgeCircle — Confirmed Structure</a> '
        f'and was generated from the canonical report in <code>apps/reports/{source_filename}</code>.</p></div>'
    )
    return top + html


def create_page(title: str, body: str, email: str, token: str) -> dict:
    url = f"{API_BASE}/pages"
    payload = {
        "spaceId": SPACE_ID,
        "status": "current",
        "title": title,
        "parentId": PARENT_PAGE_ID,
        "parentType": "page",
        "body": {
            "representation": "storage",
            "value": body,
        },
    }
    resp = requests.post(
        url,
        auth=(email, token),
        headers={"Accept": "application/json", "Content-Type": "application/json"},
        json=payload,
        timeout=60,
    )
    resp.raise_for_status()
    return resp.json()


def main():
    email, token = get_auth()
    md = markdown.Markdown(extensions=["tables", "fenced_code", "toc"])

    for filename, config in FILE_CONFIG.items():
        md_path = REPORTS_DIR / filename
        if not md_path.exists():
            print(f"SKIP: {md_path} not found")
            continue

        raw_md = md_path.read_text(encoding="utf-8")
        _title, content_md = strip_title_from_markdown(raw_md)

        html = md.convert(content_md)
        md.reset()

        # Ensure code blocks are clean
        html = re.sub(r'<pre><code class="language-(\w+)">', r'<pre><code class="language-\1">', html)

        body = make_confluence_body(
            config["title"],
            config["status_label"],
            config["status_color"],
            config["panel_type"],
            html,
            filename,
        )

        page = create_page(config["title"], body, email, token)
        webui = page.get("_links", {}).get("webui", f"/spaces/FO/pages/{page['id']}")
        print(f"Created: {BASE_URL}/wiki{webui}")


if __name__ == "__main__":
    main()
