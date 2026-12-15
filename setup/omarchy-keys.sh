#!/bin/bash
# Optional Omarchy-style shortcuts.  setup/omarchy-keys.sh [apply|undo|list]
exec python3 -I "$(dirname "$0")/omarchy-keys/keys.py" "${1:-apply}"
