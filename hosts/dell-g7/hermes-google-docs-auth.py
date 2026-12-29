"""Authorize the Hermes Google Docs CLI without passing credentials through chat."""

import argparse
import json
import sys
from pathlib import Path

from google_auth_oauthlib.flow import InstalledAppFlow


SCOPE = "https://www.googleapis.com/auth/documents"


def main():
    sys.path.insert(0, sys.argv.pop(1))  # Pinned scripts directory, set by Nix.
    from _hermes_home import get_hermes_home
    from _secure_storage import write_private_json

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("client_json", type=Path, help="Google Desktop OAuth client JSON")
    args = parser.parse_args()

    token_path = get_hermes_home() / "google_token.json"
    if token_path.exists():
        parser.exit(1, "A Google Workspace token already exists; refusing to replace it.\n")

    client = json.loads(args.client_json.read_text(encoding="utf-8"))
    if "installed" not in client:
        parser.error("Use credentials for a Desktop app OAuth client.")

    flow = InstalledAppFlow.from_client_config(
        client, scopes=[SCOPE], autogenerate_code_verifier=True
    )
    print("Open the URL below in a browser on the other end of the SSH tunnel.", flush=True)
    creds = flow.run_local_server(
        host="127.0.0.1", port=8765, open_browser=False, timeout_seconds=300,
        prompt="consent", success_message="Callback received. Check the terminal for the result.",
    )
    if not creds.refresh_token:
        parser.exit(1, "Google did not return a refresh token; nothing was saved.\n")
    granted = set(creds.granted_scopes or creds.scopes or [])
    if granted != {SCOPE}:
        parser.exit(1, "Google did not grant exactly the Docs scope; nothing was saved.\n")

    token = json.loads(creds.to_json())
    token.update(type="authorized_user", scopes=[SCOPE])
    write_private_json(token_path, token)
    print("Google Docs authorization saved.")


if __name__ == "__main__":
    main()
