#!/usr/bin/env bash
set -euo pipefail

WORKSPACE="/home/kavia/workspace/code-generation/two-player-tic-tac-toe-30287-30304/backend"
mkdir -p "$WORKSPACE" && cd "$WORKSPACE"

# Validate node and npm on PATH and versions
NODE_BIN=$(command -v node || true)
NPM_BIN=$(command -v npm || true)
if [ -z "$NODE_BIN" ] || [ -z "$NPM_BIN" ]; then
  echo "ERROR: node and/or npm not found on PATH. Ensure Node.js is installed and accessible." >&2
  exit 2
fi
NODE_V=$(node -p "process.versions.node" 2>/dev/null || echo "unknown")
NPM_V=$(npm -v 2>/dev/null || echo "0")
echo "Node:$NODE_V npm:$NPM_V"

# Enforce Node >= 18
if [ "$NODE_V" != "unknown" ]; then
  MAJOR=${NODE_V%%.*}
  if [ "$MAJOR" -lt 18 ]; then
    echo "ERROR: Node >= 18 required (found $NODE_V). Please install a newer Node.js runtime." >&2
    exit 3
  fi
fi

# Ensure npm global bin is persisted for future shells if needed
NPM_GBIN=$(npm bin -g 2>/dev/null || true)
if [ -n "$NPM_GBIN" ]; then
  PATH_LINE="export PATH=\"$NPM_GBIN:\$PATH\""
  PROFILE_D="/etc/profile.d/npm_path.sh"
  if [ ! -f "$PROFILE_D" ] || ! grep -Fxq "$PATH_LINE" "$PROFILE_D" 2>/dev/null; then
    TMPFILE=$(mktemp)
    printf "%s\n" "# Added by automated setup" "$PATH_LINE" > "$TMPFILE"
    sudo mv "$TMPFILE" "$PROFILE_D"
    sudo chown root:root "$PROFILE_D" && sudo chmod 0644 "$PROFILE_D"
  fi
fi

# Install dependencies using npm ci if lockfile exists, otherwise npm i
echo "Installing deps; node:${NODE_V} npm:${NPM_V}"
if [ -f package-lock.json ]; then
  echo "Running: npm ci"
  npm ci --no-audit --no-fund --silent
  CMD_RAN="npm ci"
else
  echo "Running: npm i"
  npm i --no-audit --no-fund --silent
  CMD_RAN="npm i"
fi

echo "Command executed: $CMD_RAN"

# Verify express import
if ! node -e "require('express')" >/dev/null 2>&1; then
  echo "ERROR: express import failed after install" >&2
  exit 6
fi

# Emit diagnostics if lockfile not present
if [ ! -f package-lock.json ]; then
  echo "WARNING: package-lock.json not created" >&2
fi

# Success
exit 0
