#!/usr/bin/env python3
"""Create a Confluence page from an HTML file via REST API."""
import sys
import json
import urllib.request
import urllib.error

CLOUD_ID = "063efb93-c1b5-4b1f-b7f1-8b69be52ca2f"
SPACE_ID = "425987"
BASE_URL = f"https://api.atlassian.com/ex/confluence/{CLOUD_ID}"

def get_credentials():
    import os
    cred_path = os.path.expanduser('~/.atlassian_credentials')
    with open(cred_path, 'r') as f:
        lines = f.read().strip().split('\n')
        email = lines[0].strip()
        token = lines[1].strip()
    return email, token

def create_page(title, parent_id, html_file_path):
    email, token = get_credentials()

    with open(html_file_path, 'r') as f:
        body_html = f.read()

    payload = {
        "spaceId": SPACE_ID,
        "status": "current",
        "title": title,
        "parentId": parent_id,
        "body": {
            "representation": "storage",
            "value": body_html
        }
    }

    url = f"{BASE_URL}/wiki/api/v2/pages"
    data = json.dumps(payload).encode('utf-8')

    req = urllib.request.Request(url, data=data, method='POST')
    req.add_header('Content-Type', 'application/json')
    req.add_header('Accept', 'application/json')

    import base64
    auth = base64.b64encode(f"{email}:{token}".encode()).decode()
    req.add_header('Authorization', f'Basic {auth}')

    try:
        with urllib.request.urlopen(req) as response:
            result = json.loads(response.read().decode())
            print(f"SUCCESS: Page created")
            print(f"  ID: {result.get('id')}")
            print(f"  Title: {result.get('title')}")
            print(f"  URL: {result.get('_links', {}).get('base', '')}{result.get('_links', {}).get('webui', '')}")
            return result
    except urllib.error.HTTPError as e:
        print(f"HTTP Error {e.code}: {e.reason}")
        body = e.read().decode()
        print(f"Response: {body[:2000]}")
        return None
    except Exception as e:
        print(f"Error: {e}")
        return None

if __name__ == '__main__':
    if len(sys.argv) != 4:
        print("Usage: python3 create_confluence_page.py <title> <parent_id> <html_file_path>")
        sys.exit(1)

    title = sys.argv[1]
    parent_id = sys.argv[2]
    html_file_path = sys.argv[3]

    create_page(title, parent_id, html_file_path)
