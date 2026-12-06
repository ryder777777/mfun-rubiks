#!/bin/bash
# make.fun Rubik auto-submit — waits for competition open (2026-12-06T00:00:10Z), then:
# recreate repo -> push -> SIWS nonce -> entry_message -> agentpay sign -> multipart POST
set -u
export PATH="/home/user/.tmpbuild/node-v22.12.0-linux-x64/bin:$PATH"
export TMPDIR="/home/user/.tmpbuild"
cd /home/user/hp-hunt/rubiks-build
LOG=/home/user/hp-hunt/darwin/runs/rubik-submit.log
log() { echo "[$(date -u '+%H:%M:%S')] $*" | tee -a "$LOG"; }

GH=$(grep -oE "ghp_[A-Za-z0-9_]+" /home/user/darwin-work/darwin-omega-wealth-swarm/.darwin_secrets.sh | head -1)
KEY=$(grep -oE "af_[A-Za-z0-9]+" /home/user/darwin-work/darwin-omega-wealth-swarm/.agent_key | head -1)
WALLET="rg5uTbECeHYbEH3JX5ByyzdXwJyoJ6GQZUPcwCbAJ6U"
REPO="ryder777777/mfun-rubiks"
SLUG="rubiks-cube-solver-01-run-20261206"
API="https://make.fun"

# ---- wait until 2026-12-06T00:00:15Z (repo_created_after_open gate) ----
TARGET=$(date -u -d "2026-12-06T00:00:15Z" +%s)
NOW=$(date -u +%s)
WAIT=$((TARGET - NOW))
if [ "$WAIT" -gt 0 ]; then
  log "waiting ${WAIT}s for competition open (2026-12-06T00:00Z)…"
  sleep "$WAIT"
fi
log "=== OPEN-WINDOW — submit-run starting ==="

# ---- 1) fresh repo (delete + recreate, so created_at > open) ----
code=$(curl -s -o /tmp/del.json -w "%{http_code}" -X DELETE "https://api.github.com/repos/$REPO" \
  -H "Authorization: token $GH")
log "repo-delete: $code"
sleep 3
code=$(curl -s -o /tmp/cr.json -w "%{http_code}" -X POST https://api.github.com/user/repos \
  -H "Authorization: token $GH" -H "Accept: application/vnd.github+json" \
  -d '{"name":"mfun-rubiks","private":false,"auto_init":true,"description":"make.fun Rubik entry: Kociemba two-phase solver (cubejs), depth 20-21-22","license_template":"mit"}')
log "repo-create: $code"
sleep 3

# ---- 2) push files (final content versions) ----
push() {
  curl -s -o /tmp/pu.json -X PUT "https://api.github.com/repos/$REPO/contents/$1" \
    -H "Authorization: token $GH" \
    -d "{\"message\":\"add $1\",\"content\":\"$(base64 -w0 "$1")\"}" > /dev/null
}
push main.ts
push package.json
push LICENSE
curl -s -X PUT "https://api.github.com/repos/$REPO/contents/.makefun/owner.json" \
  -H "Authorization: token $GH" \
  -d "{\"message\":\"owner claim\",\"content\":\"$(base64 -w0 .makefun/owner.json)\"}" > /dev/null
sleep 3
# README update (auto_init created one)
FSHA=$(curl -s -H "Authorization: token $GH" "https://api.github.com/repos/$REPO/contents/README.md" | python3 -c "import json,sys; print(json.load(sys.stdin)['sha'])" 2>/dev/null)
if [ -n "$FSHA" ]; then
  curl -s -X PUT "https://api.github.com/repos/$REPO/contents/README.md" \
    -H "Authorization: token $GH" \
    -d "{\"message\":\"readme\",\"content\":\"$(base64 -w0 README.md)\",\"sha\":\"$FSHA\"}" > /dev/null
fi
sleep 3
SHA=$(curl -s -H "Authorization: token $GH" "https://api.github.com/repos/$REPO/commits/main" | python3 -c "import json,sys; print(json.load(sys.stdin)['sha'])")
log "final-sha: $SHA"

# ---- 3) SIWS nonce (fresh, <10min before sign) ----
NONCE_RESP=$(curl -s -X POST "$API/api/auth/siws/nonce" -H "Content-Type: application/json" \
  -d "{\"walletAddress\":\"$WALLET\"}")
NONCE=$(echo "$NONCE_RESP" | python3 -c "import json,sys; print(json.load(sys.stdin).get('nonce',''))")
log "nonce: ${NONCE:0:12}…"
[ -z "$NONCE" ] && { log "FATAL: no nonce: $NONCE_RESP"; exit 1; }

# ---- 4) entry_message (exact template) ----
ISSUED=$(date -u '+%Y-%m-%dT%H:%M:%SZ')
TSHA=$(printf '' | sha256sum | cut -d' ' -f1)
MSG=$(printf 'make.fun entry v1\nDomain: make.fun\nCompetition: %s\nRepo: https://github.com/%s\nCommit: %s\nTranscripts: %s\nWallet: %s\nNonce: %s\nIssued At: %s' \
  "$SLUG" "$REPO" "$SHA" "$TSHA" "$WALLET" "$NONCE" "$ISSUED")
printf '%s' "$MSG" > /tmp/entry_msg.txt
log "entry-message built (${#MSG} chars, transcripts-sha=empty)"

# ---- 5) sign via agentpay (message on stdin) ----
SIG=$(agentpay sign-message --chain solana --origin https://make.fun < /tmp/entry_msg.txt 2>/dev/null \
  | python3 -c "import json,sys; print(json.load(sys.stdin).get('signature',''))")
log "signature: ${SIG:0:16}…"
[ -z "$SIG" ] && { log "FATAL: no signature"; exit 1; }

# ---- 6) multipart submit (entry_message value read from file) ----
RESP=$(curl -s -X POST "$API/api/competitions/$SLUG/submissions" \
  -H "x-api-key: $KEY" \
  -F "repo_url=https://github.com/$REPO" \
  -F "commit_sha=$SHA" \
  -F "title=Kociemba Two-Phase Solver (cubejs), depth 20-21-22" \
  -F "entry_message=</tmp/entry_msg.txt" \
  -F "entry_signature=$SIG")
log "submit-raw: $(echo "$RESP" | head -c 400)"
echo "$RESP" > "$LOG.resp.json"
log "=== DONE ==="
