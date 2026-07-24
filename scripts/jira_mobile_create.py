#!/usr/bin/env python3
"""Create 180 ForgeCircle Mobile Architecture Jira issues via REST API.

Creates issues sequentially with parent hierarchy:
  Epic → Story (parent: epic) → Sub-task (parent: story)
  Epic → Task (parent: epic)

Features:
  - 429 backoff with exponential retry
  - Small delay every 5 calls
  - All issues labeled: devin-chain, mobile-arch
  - Credentials read from ~/.atlassian_credentials
  - Progress output with issue keys
  - Saves created key mapping to jira_mobile_keys.json
"""
import sys
import os
import json
import time
import base64
import urllib.request
import urllib.error

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from jira_mobile_data import ALL_PHASES, EPIC, STORY, TASK, SUBTASK

CLOUD_ID = "063efb93-c1b5-4b1f-b7f1-8b69be52ca2f"
PROJECT_KEY = "CIRCLE"
BASE_URL = f"https://api.atlassian.com/ex/jira/{CLOUD_ID}/rest/api/3"
LABELS = ["devin-chain", "mobile-arch"]


def get_credentials():
    cred_path = os.path.expanduser('~/.atlassian_credentials')
    with open(cred_path, 'r') as f:
        lines = f.read().strip().split('\n')
        return lines[0].strip(), lines[1].strip()


def make_request(url, payload, email, token, method='POST', max_retries=5):
    """Make a REST API request with 429 backoff."""
    auth = base64.b64encode(f"{email}:{token}".encode()).decode()
    data = json.dumps(payload).encode('utf-8')

    for attempt in range(max_retries):
        req = urllib.request.Request(url, data=data, method=method)
        req.add_header('Content-Type', 'application/json')
        req.add_header('Accept', 'application/json')
        req.add_header('Authorization', f'Basic {auth}')

        try:
            with urllib.request.urlopen(req) as response:
                return json.loads(response.read().decode())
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
                print(f"  Error: {e}, retrying...")
                time.sleep(2 ** attempt)
                continue
            raise
    return None


def build_description(text):
    """Build a Jira Atlassian Document Format description."""
    return {
        "type": "doc",
        "version": 1,
        "content": [
            {
                "type": "paragraph",
                "content": [{"type": "text", "text": text}]
            }
        ]
    }


def create_epic(epic_data, email, token):
    """Create an epic issue."""
    payload = {
        "fields": {
            "project": {"key": PROJECT_KEY},
            "summary": epic_data["summary"],
            "issuetype": {"id": EPIC},
            "labels": LABELS,
            "description": build_description(epic_data.get("description", "")),
        }
    }
    result = make_request(f"{BASE_URL}/issue", payload, email, token)
    key = result["key"]
    print(f"  [Epic] {key}: {epic_data['summary']}")
    return key


def create_story(story_data, epic_key, email, token):
    """Create a story under an epic."""
    payload = {
        "fields": {
            "project": {"key": PROJECT_KEY},
            "summary": story_data["summary"],
            "issuetype": {"id": STORY},
            "labels": LABELS,
            "parent": {"key": epic_key},
            "description": build_description(story_data.get("description", "See parent epic for context.")),
        }
    }
    result = make_request(f"{BASE_URL}/issue", payload, email, token)
    key = result["key"]
    print(f"    [Story] {key}: {story_data['summary']}")
    return key


def create_subtask(summary, parent_key, email, token):
    """Create a sub-task under a story."""
    payload = {
        "fields": {
            "project": {"key": PROJECT_KEY},
            "summary": summary,
            "issuetype": {"id": SUBTASK},
            "labels": LABELS,
            "parent": {"key": parent_key},
            "description": build_description("Sub-task of parent story."),
        }
    }
    result = make_request(f"{BASE_URL}/issue", payload, email, token)
    key = result["key"]
    print(f"      [Sub-task] {key}: {summary}")
    return key


def create_task(summary, epic_key, email, token):
    """Create a task under an epic."""
    payload = {
        "fields": {
            "project": {"key": PROJECT_KEY},
            "summary": summary,
            "issuetype": {"id": TASK},
            "labels": LABELS,
            "parent": {"key": epic_key},
            "description": build_description("Gate task for this phase."),
        }
    }
    result = make_request(f"{BASE_URL}/issue", payload, email, token)
    key = result["key"]
    print(f"    [Task] {key}: {summary}")
    return key


def main():
    email, token = get_credentials()
    key_map = {"epics": [], "stories": [], "subtasks": [], "tasks": []}
    call_count = 0
    total_created = 0

    for phase_idx, phase in enumerate(ALL_PHASES):
        phase_name = phase["epic"]["summary"]
        print(f"\n=== Phase {phase_idx}: {phase_name} ===")

        # Create epic
        epic_key = create_epic(phase["epic"], email, token)
        key_map["epics"].append({"key": epic_key, "summary": phase["epic"]["summary"]})
        total_created += 1
        call_count += 1

        # Create stories + subtasks
        for story in phase["stories"]:
            if call_count % 5 == 0:
                time.sleep(0.5)
            story_key = create_story(story, epic_key, email, token)
            key_map["stories"].append({"key": story_key, "summary": story["summary"], "parent": epic_key})
            total_created += 1
            call_count += 1

            for subtask_summary in story["subtasks"]:
                if call_count % 5 == 0:
                    time.sleep(0.5)
                sub_key = create_subtask(subtask_summary, story_key, email, token)
                key_map["subtasks"].append({"key": sub_key, "summary": subtask_summary, "parent": story_key})
                total_created += 1
                call_count += 1

        # Create tasks
        for task_summary in phase["tasks"]:
            if call_count % 5 == 0:
                time.sleep(0.5)
            task_key = create_task(task_summary, epic_key, email, token)
            key_map["tasks"].append({"key": task_key, "summary": task_summary, "parent": epic_key})
            total_created += 1
            call_count += 1

    # Save key mapping
    output_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "jira_mobile_keys.json")
    with open(output_path, 'w') as f:
        json.dump(key_map, f, indent=2)

    print(f"\n=== COMPLETE ===")
    print(f"Total issues created: {total_created}")
    print(f"  Epics: {len(key_map['epics'])}")
    print(f"  Stories: {len(key_map['stories'])}")
    print(f"  Sub-tasks: {len(key_map['subtasks'])}")
    print(f"  Tasks: {len(key_map['tasks'])}")
    print(f"Key map saved to: {output_path}")


if __name__ == '__main__':
    main()
