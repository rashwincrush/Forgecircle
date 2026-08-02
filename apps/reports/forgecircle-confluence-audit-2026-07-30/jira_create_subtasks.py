#!/usr/bin/env python3
"""
Resume Jira issue creation for the Confluence audit.
Assumes epics and stories already exist in jira_create_issues.log.json.
Creates sub-tasks, tasks/bugs, and issue links.
"""
import json
import time
import sys
from pathlib import Path

import requests

from jira_create_issues import (
    BASE_URL, PROJECT_KEY, CRED_PATH, OUT_LOG,
    ISSUE_TYPE_SUBTASK, ISSUE_TYPE_TASK, ISSUE_TYPE_BUG,
    CUSTOMFIELD_EPIC_LINK, PRIORITY,
    EPICS, STORIES, SUBTASKS, TASKS_BUGS, LINKS,
    load_credentials, create_issue, create_link,
    build_issue_payload, adf_text,
)


def main():
    # Load existing epic/story keys from previous run
    if not OUT_LOG.exists():
        print(f"Missing log: {OUT_LOG}. Run jira_create_issues.py first.", file=sys.stderr)
        return

    with open(OUT_LOG, "r", encoding="utf-8") as f:
        existing_log = json.load(f)

    ref_to_key = {item["ref"]: item["key"] for item in existing_log}
    created_log = existing_log.copy()

    email, token = load_credentials()
    session = requests.Session()
    session.auth = (email, token)
    session.headers.update({"Content-Type": "application/json"})

    def subtask_ref(parent_ref, summary):
        return f"{parent_ref}::{summary}"

    # 1. Create sub-tasks (skip if already in log)
    print("Creating sub-tasks...")
    for sub in SUBTASKS:
        ref = subtask_ref(sub["parent_ref"], sub["summary"])
        if ref in ref_to_key:
            print(f"  SKIP {ref_to_key[ref]}: {sub['summary']}")
            continue
        if sub["parent_ref"] not in ref_to_key:
            print(f"  SKIP (missing parent {sub['parent_ref']}): {sub['summary']}", file=sys.stderr)
            continue

        payload = build_issue_payload(sub, ISSUE_TYPE_SUBTASK, ref_to_key)
        # P0 parent -> Highest, otherwise Medium/High
        p0_parents = {
            "FOR-001","FOR-002","FOR-003","FOR-004","FOR-005","FOR-006","FOR-008",
            "FOR-010","FOR-011","FOR-012","FOR-018","FOR-019","FOR-025"
        }
        payload["fields"]["priority"] = {"name": PRIORITY["P0"] if sub["parent_ref"] in p0_parents else PRIORITY["P1"]}

        result = create_issue(session, payload)
        if result:
            ref_to_key[ref] = result["key"]
            created_log.append({"ref": ref, "key": result["key"], "summary": sub["summary"], "type": "Sub-task"})
            print(f"  {result['key']}: {sub['summary']}")
        else:
            print(f"  FAILED: {sub['summary']}", file=sys.stderr)
        time.sleep(0.6)

    # 2. Create tasks/bugs
    print("Creating tasks/bugs...")
    for item in TASKS_BUGS:
        ref = item["ref"]
        if ref in ref_to_key:
            print(f"  SKIP {ref_to_key[ref]}: {item['summary']}")
            continue

        payload = build_issue_payload(item, item["type"], ref_to_key)
        result = create_issue(session, payload)
        if result:
            ref_to_key[ref] = result["key"]
            created_log.append({"ref": ref, "key": result["key"], "summary": item["summary"], "type": "Bug" if item["type"] == ISSUE_TYPE_BUG else "Task"})
            print(f"  {result['key']}: {item['summary']}")
        else:
            print(f"  FAILED: {item['summary']}", file=sys.stderr)
        time.sleep(0.6)

    # 3. Create links
    print("Creating issue links...")
    for source_ref, target_ref, link_type in LINKS:
        if source_ref not in ref_to_key or target_ref not in ref_to_key:
            print(f"  SKIP link: {source_ref} -> {target_ref} (missing key)", file=sys.stderr)
            continue
        link_name = "Blocks" if link_type == "blocks" else "Relates"
        payload = {
            "type": {"name": link_name},
            "outwardIssue": {"key": ref_to_key[source_ref]},
            "inwardIssue": {"key": ref_to_key[target_ref]},
        }
        ok = create_link(session, payload)
        if ok:
            print(f"  {source_ref} {link_type} {target_ref}")
        else:
            print(f"  FAILED link: {source_ref} {link_type} {target_ref}", file=sys.stderr)
        time.sleep(0.3)

    with open(OUT_LOG, "w", encoding="utf-8") as f:
        json.dump(created_log, f, indent=2)
    print(f"\nDone. Total {len(created_log)} issues. Log: {OUT_LOG}")


if __name__ == "__main__":
    main()
