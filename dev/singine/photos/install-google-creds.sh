#!/usr/bin/env bash
# Install the most recently downloaded Google OAuth2 credential into ~/.singine/
# Usage: ./install-google-creds.sh [path/to/client_secret_*.json]
#
# With no argument: finds the newest client_secret_*.json in ~/Downloads/ and installs it.
# Validates that the file is "installed" (Desktop App) type before copying.

set -euo pipefail

_PYTHON=/usr/local/opt/python@3.14/bin/python3.14
_DEST="$HOME/.singine/google-photos-client-secret.json"

if [[ $# -ge 1 ]]; then
  src="$1"
else
  src=$(ls -t ~/Downloads/client_secret_*.json 2>/dev/null | head -1)
  [[ -n "$src" ]] || { echo "error: no client_secret_*.json found in ~/Downloads/" >&2; exit 1; }
fi

[[ -f "$src" ]] || { echo "error: not a file: $src" >&2; exit 1; }

cred_type=$($_PYTHON -c "import json,sys; d=json.load(open(sys.argv[1])); print(list(d.keys())[0])" "$src")

if [[ "$cred_type" != "installed" ]]; then
  echo "error: credential type is '$cred_type', expected 'installed' (Desktop App)." >&2
  echo "       In Google Cloud Console: Credentials → + Create → OAuth client ID → Desktop app." >&2
  exit 1
fi

mkdir -p "$(dirname "$_DEST")"
cp "$src" "$_DEST"
echo "Installed: $src → $_DEST  (type: $cred_type)"
echo "Token will be saved to: $HOME/.singine/google-photos-token.json on first auth."
