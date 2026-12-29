# Hermes Google Docs on dell-g7

Apply the `dell-g7` NixOS configuration from an admin checkout. The host installs the Docs and OAuth commands into the `hermes` user's profile and adds a Google Docs skill for the agent. No Google credentials are provisioned by Nix.

1. In Google Cloud, enable the **Google Docs API** and create an OAuth client of type **Desktop app**. If the consent screen is in Testing, add the Google account as a test user. Download the client JSON; do not commit it or send it in chat.
2. Keep an SSH session to the host open with loopback forwarding, using your normal SSH host alias or address:

   ```sh
   ssh -o ExitOnForwardFailure=yes -L 127.0.0.1:8765:127.0.0.1:8765 dell-g7
   ```

3. On the host, as an admin, copy the downloaded file temporarily so only the service user can read it, then run the auth command as that user:

   ```sh
   sudo install -d -o hermes -m 0700 /run/hermes-google-docs
   sudo install -o hermes -m 0600 /path/to/downloaded-client.json /run/hermes-google-docs/client.json
   sudo -u hermes env HERMES_HOME=/var/lib/hermes/.hermes \
     /etc/profiles/per-user/hermes/bin/hermes-google-docs-auth /run/hermes-google-docs/client.json
   sudo rm -f /run/hermes-google-docs/client.json
   ```

   Open the URL printed by the command in a browser on the SSH client machine. Approve Docs access; the loopback callback travels through the tunnel. The helper stores the token with mode `0600` in the Hermes home, outside Git and the Nix store, and refuses to replace an existing Workspace token. If reauthorizing, revoke the previous grant in Google and remove the old token as the host operator before rerunning.
4. Verify without modifying any document, using an existing Docs ID readable by the authorized account:

   ```sh
   sudo -u hermes env HERMES_HOME=/var/lib/hermes/.hermes \
     /etc/profiles/per-user/hermes/bin/hermes-google-docs get DOC_ID
   ```

A consent screen in Testing can yield refresh tokens that expire after seven days. The Docs scope grants access to documents the authorized account can access; it is not limited to one document and does not grant Drive search or access to Gmail, Calendar, or Sheets.
