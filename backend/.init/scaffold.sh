#!/usr/bin/env bash
set -euo pipefail
# Idempotent scaffolding for minimal Node/Express app
WORKSPACE="/home/kavia/workspace/code-generation/two-player-tic-tac-toe-30287-30304/backend"
# ensure workspace and switch
mkdir -p "$WORKSPACE" && cd "$WORKSPACE"
# quick env validation
node_bin=$(command -v node || true)
npm_bin=$(command -v npm || true)
if [ -z "${node_bin}" ] || [ -z "${npm_bin}" ]; then
  echo "ERROR: node and/or npm not found on PATH" >&2
  exit 10
fi
node_version=$(node -v || true)
npm_version=$(npm -v || true)
case "$node_version" in
  v1[89]*|v2[0-9]*|v[2-9]*) ;; # >= v18 (v18, v19, v20...)
  *) echo "ERROR: Node >=18 is required, found ${node_version}" >&2; exit 11 ;;
esac
# workspace backup
TS=$(date +%s)
mkdir -p .backup
norm_backup(){ local f="$1"; if [ -e "$f" ]; then bn=$(echo "$f" | sed 's|/|__|g'); cp -a "$f" ".backup/${bn}.${TS}"; fi }
norm_backup package.json
norm_backup index.js
if [ -d public ]; then
  norm_backup public
elif [ -e public/index.html ]; then
  norm_backup public/index.html
fi
# write minimal package.json
cat > package.json <<'JSON'
{
  "name": "two-player-tic-tac-toe-backend",
  "version": "0.1.0",
  "private": true,
  "description": "Minimal backend for two-player tic-tac-toe (Express)",
  "license": "MIT",
  "scripts": {
    "start": "node index.js",
    "dev": "nodemon index.js",
    "smoke": "node -e \"(async()=>{const r=require('child_process').execSync; try{r('curl -sSf http://127.0.0.1:${PORT:-3000}/health',{stdio:'inherit'}); console.log('SMOKE_OK');}catch(e){console.error('SMOKE_FAIL'); process.exit(2)}})()\""
  },
  "dependencies": {
    "express": "^4.18.2"
  },
  "devDependencies": {
    "nodemon": "^2.0.22"
  }
}
JSON
# write index.js
cat > index.js <<'JS'
const express = require('express');
const path = require('path');
const app = express();
const PORT = process.env.PORT || 3000;
app.use(express.static(path.join(__dirname, 'public')));
app.get('/health', (req, res) => res.json({status: 'ok'}));
app.get('/api/hello', (req, res) => res.json({message: 'hello from backend'}));
const server = app.listen(PORT, () => console.log(`Listening on ${PORT}`));
function shutdown(){ server.close(()=>process.exit(0)); }
process.on('SIGINT', shutdown); process.on('SIGTERM', shutdown);
JS
# create public if missing and add minimal index.html only if missing
mkdir -p public
if [ ! -f public/index.html ]; then
  cat > public/index.html <<'HTML'
<!doctype html>
<html>
<head>
  <meta charset="utf-8">
  <title>Two Player Tic Tac Toe - Backend Test</title>
</head>
<body>
  <h1>Backend static served</h1>
  <script>fetch('/api/hello').then(r=>r.json()).then(console.log)</script>
</body>
</html>
HTML
fi
# summary output
echo "SCAFFOLD_DONE: workspace=$WORKSPACE node=${node_version} npm=${npm_version}"
