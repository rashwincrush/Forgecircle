#!/usr/bin/env python3
"""Create 16 cross-epic dependency links between ForgeCircle Mobile Jira issues.

Link types:
  Blocks: Epic A blocks Epic B (B can't start until A is done)
  Relates: Related epics
"""
import sys
import os
import json
import time
import base64
import urllib.request
import urllib.error

CLOUD_ID = "063efb93-c1b5-4b1f-b7f1-8b69be52ca2f"
BASE_URL = f"https://api.atlassian.com/ex/jira/{CLOUD_ID}/rest/api/3"


def get_credentials():
    cred_path = os.path.expanduser('~/.atlassian_credentials')
    with open(cred_path, 'r') as f:
        lines = f.read().strip().split('\n')
        return lines[0].strip(), lines[1].strip()


def make_request(url, payload, email, token, method='POST', max_retries=3):
    auth = base64.b64encode(f"{email}:{token}".encode()).decode()
    data = json.dumps(payload).encode('utf-8')

    for attempt in range(max_retries):
        req = urllib.request.Request(url, data=data, method=method)
        req.add_header('Content-Type', 'application/json')
        req.add_header('Accept', 'application/json')
        req.add_header('Authorization', f'Basic {auth}')

        try:
            with urllib.request.urlopen(req) as response:
                body = response.read().decode()
                if not body or response.status in (200, 201, 204):
                    return {}
                return json.loads(body)
        except urllib.error.HTTPError as e:
            if e.code == 429:
                wait = min(2 ** attempt, 60)
                print(f"  429 rate limited, waiting {wait}s...")
                time.sleep(wait)
                continue
            body = e.read().decode()
            print(f"  HTTP {e.code}: {body[:500]}")
            if attempt < max_retries - 1 and e.code >= 500:
                time.sleep(2 ** attempt)
                continue
            raise
        except Exception as e:
            if attempt < max_retries - 1:
                time.sleep(2 ** attempt)
                continue
            raise
    return None


def main():
    email, token = get_credentials()

    # Load key map
    keys_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "jira_mobile_keys.json")
    with open(keys_path, 'r') as f:
        key_map = json.load(f)

    epic_keys = [e["key"] for e in key_map["epics"]]
    # epic_keys: [Phase0, Phase1, Phase2, Phase3, Phase4, Validation, PWA]

    # Define 16 links
    # Format: (inward_key, outward_key, link_type)
    # "Blocks" means inward blocks outward (outward is blocked by inward)
    links = [
        # Phase dependencies (sequential)
        (epic_keys[0], epic_keys[1], "Blocks"),  # Phase 0 blocks Phase 1
        (epic_keys[1], epic_keys[2], "Blocks"),  # Phase 1 blocks Phase 2
        (epic_keys[2], epic_keys[3], "Blocks"),  # Phase 2 blocks Phase 3
        (epic_keys[3], epic_keys[4], "Blocks"),  # Phase 3 blocks Phase 4

        # Validation depends on all phases
        (epic_keys[0], epic_keys[5], "Blocks"),  # Phase 0 blocks Validation
        (epic_keys[1], epic_keys[5], "Blocks"),  # Phase 1 blocks Validation
        (epic_keys[2], epic_keys[5], "Blocks"),  # Phase 2 blocks Validation
        (epic_keys[3], epic_keys[5], "Blocks"),  # Phase 3 blocks Validation
        (epic_keys[4], epic_keys[5], "Blocks"),  # Phase 4 blocks Validation

        # PWA can run parallel to Phase 2-4 but blocked by Phase 0
        (epic_keys[0], epic_keys[6], "Blocks"),  # Phase 0 blocks PWA
        (epic_keys[6], epic_keys[5], "Blocks"),  # PWA blocks Validation

        # Relates links
        (epic_keys[1], epic_keys[3], "Relates"),  # Phase 1 relates to Phase 3 (auth + sync)
        (epic_keys[2], epic_keys[3], "Relates"),  # Phase 2 relates to Phase 3 (modules + sync)
        (epic_keys[4], epic_keys[6], "Relates"),  # Phase 4 relates to PWA (deep linking shared)
        (epic_keys[3], epic_keys[4], "Relates"),  # Phase 3 relates to Phase 4 (sync + push)
        (epic_keys[5], epic_keys[6], "Relates"),  # Validation relates to PWA
    ]

    print(f"Creating {len(links)} issue links...")
    created = 0
    for i, (inward, outward, link_type) in enumerate(links):
        if i % 5 == 0 and i > 0:
            time.sleep(0.5)

        payload = {
            "type": {"name": link_type},
            "inwardIssue": {"key": inward},
            "outwardIssue": {"key": outward},
        }

        try:
            make_request(f"{BASE_URL}/issueLink", payload, email, token)
            print(f"  [{i+1}/{len(links)}] {inward} --{link_type}--> {outward}")
            created += 1
        except Exception as e:
            print(f"  [{i+1}/{len(links)}] FAILED: {inward} --{link_type}--> {outward}: {e}")

    print(f"\n=== COMPLETE ===")
    print(f"Links created: {created}/{len(links)}")


if __name__ == '__main__':
    main()
