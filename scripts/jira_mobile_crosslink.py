#!/usr/bin/env python3
"""Cross-link Confluence and Jira for Mobile Architecture.

1. Update Confluence 'Jira Execution Plan — Mobile' page (ID 2949238) with real Jira keys
2. Add remote links to each Jira epic pointing to Confluence architecture pages
"""
import sys
import os
import json
import time
import base64
import urllib.request
import urllib.error

CLOUD_ID = "063efb93-c1b5-4b1f-b7f1-8b69be52ca2f"
CONFLUENCE_BASE = f"https://api.atlassian.com/ex/confluence/{CLOUD_ID}/wiki/api/v2"
JIRA_BASE = f"https://api.atlassian.com/ex/jira/{CLOUD_ID}/rest/api/3"
SPACE_ID = "425987"

# Confluence page IDs
CONF_PARENT_PAGE_ID = "2850826"  # ForgeCircle Mobile Architecture
CONF_JIRA_PLAN_PAGE_ID = "2949238"  # Jira Execution Plan — Mobile
CONF_DEEP_PAGES = {
    "flutter": "2949259",
    "pwa": "2916430",
    "sync": "2916451",
    "security": "2850870",
    "push": "2850890",
}


def get_credentials():
    cred_path = os.path.expanduser('~/.atlassian_credentials')
    with open(cred_path, 'r') as f:
        lines = f.read().strip().split('\n')
        return lines[0].strip(), lines[1].strip()


def make_request(url, payload, email, token, method='POST', max_retries=3):
    auth = base64.b64encode(f"{email}:{token}".encode()).decode()
    data = json.dumps(payload).encode('utf-8') if payload else None

    for attempt in range(max_retries):
        req = urllib.request.Request(url, data=data, method=method)
        req.add_header('Content-Type', 'application/json')
        req.add_header('Accept', 'application/json')
        req.add_header('Authorization', f'Basic {auth}')

        try:
            with urllib.request.urlopen(req) as response:
                body = response.read().decode()
                if not body:
                    return {}
                return json.loads(body)
        except urllib.error.HTTPError as e:
            if e.code == 429:
                wait = min(2 ** attempt, 60)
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


def build_jira_plan_html(key_map):
    """Build the HTML for the Jira Execution Plan page with real keys."""
    html_parts = [
        "<h1>Jira Execution Plan — Mobile Architecture</h1>",
        "<p><strong>Project:</strong> CIRCLE (Forgecircle)</p>",
        "<p><strong>Total Issues:</strong> 180 (7 epics, 34 stories, 133 sub-tasks, 6 tasks)</p>",
        "<p><strong>Labels:</strong> devin-chain, mobile-arch</p>",
        '<p><strong>Confluence Architecture:</strong> <a href="/wiki/spaces/FO/pages/2850826">ForgeCircle Mobile Architecture</a></p>',
        "<hr/>",
    ]

    phase_names = [
        "Phase 0 — Foundation & Scaffolding",
        "Phase 1 — Core Auth & Navigation",
        "Phase 2 — Module Migration (Read-Only)",
        "Phase 3 — Write Operations & Sync",
        "Phase 4 — Polish, Security & Release",
        "Validation & Testing",
        "PWA Enhancement",
    ]

    for i, epic in enumerate(key_map["epics"]):
        html_parts.append(f"<h2>{epic['key']} — {phase_names[i]}</h2>")
        html_parts.append(f'<p><a href="https://forgeashsworkspace-43851024.atlassian.net/browse/{epic["key"]}">View in Jira →</a></p>')

        # Stories
        stories = [s for s in key_map["stories"] if s["parent"] == epic["key"]]
        if stories:
            html_parts.append("<table><thead><tr><th>Key</th><th>Story</th><th>Sub-tasks</th></tr></thead><tbody>")
            for story in stories:
                subtasks = [st for st in key_map["subtasks"] if st["parent"] == story["key"]]
                subtask_list = "<br/>".join(f'{st["key"]}: {st["summary"]}' for st in subtasks)
                html_parts.append(
                    f'<tr><td><a href="https://forgeashsworkspace-43851024.atlassian.net/browse/{story["key"]}">{story["key"]}</a></td>'
                    f'<td>{story["summary"]}</td><td>{subtask_list}</td></tr>'
                )
            html_parts.append("</tbody></table>")

        # Tasks
        tasks = [t for t in key_map["tasks"] if t["parent"] == epic["key"]]
        for task in tasks:
            html_parts.append(
                f'<p><strong>Task:</strong> <a href="https://forgeashsworkspace-43851024.atlassian.net/browse/{task["key"]}">{task["key"]}</a> — {task["summary"]}</p>'
            )

        html_parts.append("<hr/>")

    html_parts.append("<h2>Issue Links</h2>")
    html_parts.append("<ul>")
    html_parts.append("<li>Phase 0 → Blocks → Phase 1, 2, 3, 4, Validation, PWA</li>")
    html_parts.append("<li>Phase 1 → Blocks → Phase 2, Validation</li>")
    html_parts.append("<li>Phase 2 → Blocks → Phase 3, Validation</li>")
    html_parts.append("<li>Phase 3 → Blocks → Phase 4, Validation</li>")
    html_parts.append("<li>Phase 4 → Blocks → Validation</li>")
    html_parts.append("<li>PWA → Blocks → Validation</li>")
    html_parts.append("<li>Phase 1 ↔ Relates ↔ Phase 3 (auth + sync)</li>")
    html_parts.append("<li>Phase 2 ↔ Relates ↔ Phase 3 (modules + sync)</li>")
    html_parts.append("<li>Phase 4 ↔ Relates ↔ PWA (deep linking shared)</li>")
    html_parts.append("<li>Phase 3 ↔ Relates ↔ Phase 4 (sync + push)</li>")
    html_parts.append("<li>Validation ↔ Relates ↔ PWA</li>")
    html_parts.append("</ul>")

    return "\n".join(html_parts)


def update_confluence_page(page_id, title, html_body, email, token):
    """Update a Confluence page with new content."""
    # First, GET the page to retrieve its current version
    get_url = f"{CONFLUENCE_BASE}/pages/{page_id}?body-format=storage"
    page_data = make_request(get_url, None, email, token, method='GET')
    current_version = page_data.get("version", {}).get("number", 1)

    payload = {
        "id": page_id,
        "status": "current",
        "title": title,
        "body": {
            "representation": "storage",
            "value": html_body
        },
        "version": {
            "number": current_version + 1,
            "message": "Updated with real Jira issue keys"
        }
    }
    url = f"{CONFLUENCE_BASE}/pages/{page_id}"
    result = make_request(url, payload, email, token, method='PUT')
    print(f"  Confluence page updated: {page_id} — {title} (v{current_version + 1})")
    return result


def add_jira_remote_link(issue_key, link_title, link_url, email, token):
    """Add a remote link to a Jira issue."""
    payload = {
        "object": {
            "title": link_title,
            "url": link_url,
            "icon": {
                "title": "Confluence",
                "url16x16": "https://forgeashsworkspace-43851024.atlassian.net/wiki/favicon.ico"
            }
        }
    }
    url = f"{JIRA_BASE}/issue/{issue_key}/remotelink"
    make_request(url, payload, email, token, method='POST')
    print(f"  Remote link added to {issue_key}: {link_title}")


def main():
    email, token = get_credentials()

    # Load key map
    keys_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "jira_mobile_keys.json")
    with open(keys_path, 'r') as f:
        key_map = json.load(f)

    # 1. Update Confluence Jira Execution Plan page with real keys
    print("=== Updating Confluence Jira Execution Plan page ===")
    html = build_jira_plan_html(key_map)
    update_confluence_page(CONF_JIRA_PLAN_PAGE_ID, "Jira Execution Plan — Mobile", html, email, token)

    # 2. Add remote links to each Jira epic → Confluence parent page
    print("\n=== Adding remote links to Jira epics ===")
    conf_parent_url = f"https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/{CONF_PARENT_PAGE_ID}"
    for i, epic in enumerate(key_map["epics"]):
        if i > 0 and i % 5 == 0:
            time.sleep(0.5)
        add_jira_remote_link(
            epic["key"],
            "Confluence: ForgeCircle Mobile Architecture",
            conf_parent_url,
            email, token
        )

    # 3. Add remote links to key stories → relevant deep-dive pages
    print("\n=== Adding remote links to key stories → deep-dive pages ===")
    story_to_deep = {
        # Phase 0 stories → Flutter layer deep dive
        key_map["stories"][0]["key"]: ("Confluence: Flutter Layer Detail", f"https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/{CONF_DEEP_PAGES['flutter']}"),
        key_map["stories"][2]["key"]: ("Confluence: Flutter Layer Detail", f"https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/{CONF_DEEP_PAGES['flutter']}"),
        # Phase 3 stories → Offline sync deep dive
        key_map["stories"][15]["key"]: ("Confluence: Offline Sync Engine", f"https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/{CONF_DEEP_PAGES['sync']}"),
        key_map["stories"][16]["key"]: ("Confluence: Offline Sync Engine", f"https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/{CONF_DEEP_PAGES['sync']}"),
        key_map["stories"][17]["key"]: ("Confluence: Offline Sync Engine", f"https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/{CONF_DEEP_PAGES['sync']}"),
        key_map["stories"][18]["key"]: ("Confluence: Offline Sync Engine", f"https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/{CONF_DEEP_PAGES['sync']}"),
        # Phase 4 stories → Push + Security deep dives
        key_map["stories"][20]["key"]: ("Confluence: Push Notification & Deep Linking", f"https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/{CONF_DEEP_PAGES['push']}"),
        key_map["stories"][21]["key"]: ("Confluence: Push Notification & Deep Linking", f"https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/{CONF_DEEP_PAGES['push']}"),
        key_map["stories"][22]["key"]: ("Confluence: Push Notification & Deep Linking", f"https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/{CONF_DEEP_PAGES['push']}"),
        key_map["stories"][23]["key"]: ("Confluence: Security & Compliance", f"https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/{CONF_DEEP_PAGES['security']}"),
        key_map["stories"][24]["key"]: ("Confluence: Security & Compliance", f"https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/{CONF_DEEP_PAGES['security']}"),
        # PWA stories → PWA manifests deep dive
        key_map["stories"][29]["key"]: ("Confluence: PWA Role-Scoped Manifests", f"https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/{CONF_DEEP_PAGES['pwa']}"),
        key_map["stories"][30]["key"]: ("Confluence: PWA Role-Scoped Manifests", f"https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/{CONF_DEEP_PAGES['pwa']}"),
        key_map["stories"][31]["key"]: ("Confluence: PWA Role-Scoped Manifests", f"https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/{CONF_DEEP_PAGES['pwa']}"),
        key_map["stories"][32]["key"]: ("Confluence: PWA Role-Scoped Manifests", f"https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/{CONF_DEEP_PAGES['pwa']}"),
    }

    for issue_key, (title, url) in story_to_deep.items():
        add_jira_remote_link(issue_key, title, url, email, token)
        time.sleep(0.3)

    print(f"\n=== COMPLETE ===")
    print(f"Confluence page updated: 1")
    print(f"Remote links added to epics: {len(key_map['epics'])}")
    print(f"Remote links added to stories: {len(story_to_deep)}")


if __name__ == '__main__':
    main()
