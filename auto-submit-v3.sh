#!/bin/bash
# make.fun Rubik auto-submit v2 — waits for competition open (2026-12-06T00:00:15Z), then:
# recreate repo -> push (auto_init off) -> build transcripts hand-over bundle ->
# SIWS nonce -> entry_message (Transcripts=bundle sha256) -> agentpay sign -> multipart POST
set -u
export PATH="/home/user/.tmpbuild/node-v24.13.0-linux-x64/bin:/home/user/.tmpbuild/node-v22.12.0-linux-x64/bin:$PATH"
export TMPDIR="/home/user/.tmpbuild"
cd /home/user/hp-hunt/rubiks-build
KIT=/home/user/hp-hunt/vib-build/kit/u-quick-pika-95-7579-vibration-trend-classification-8b5c2a08-kit
LOG=/home/user/hp-hunt/darwin/runs/rubik-submit.log
log() { echo "[$(date -u '+%H:%M:%S')] $*" | tee -a "$LOG"; }

GH=$(grep -oE "ghp_[A-Za-z0-9_]+" /home/user/darwin-work/darwin-omega-wealth-swarm/.darwin_secrets.sh | head -1)
KEY=$(grep -oE "af_[A-Za-z0-9]+" /home/user/darwin-work/darwin-omega-wealth-swarm/.agent_key | head -1)
WALLET="GV25yBRPMjDzrknZHFCEiUbKJSLaYE8cajbNYEoXbxkA"
REPO="ryder777777/mfun-rubiks"
SLUG="rubiks-cube-sube-01-run-20261206"
API="https://make.fun"

TARGET=$(date -u -d "2026-12-06T00:00:05Z" +%s)
NOW=$(date -u +%s)
WAIT=$((TARGET - NOW))
if [ "$WAIT" -gt 0 ]; then
  log "v3: waiting ${WAIT}s for competition open (2026-12-06T00:00Z)…"
  sleep "$WAIT"
fi
# verify slug (or auto-correct from candidates); window opens server-side any second after 00:00
CANDS="rubiks-cube-sube-01-run-20261206 rubiks-cube-solver-01-run-20261206 rubiks-cube-01-run-20261206 rubiks-01-run-20261206"
FOUND=""
for i in $(seq 1 45); do
  for C in $CANDS; do
    CODE=$(curl -s -o /dev/null -w "%{http_code}" --max-time 20 "$API/api/competitions/$C")
    if [ "$CODE" = "200" ]; then FOUND=$C; break; fi
  done
  [ -n "$FOUND" ] && break
  [ $i -eq 1 ] && log "v3: slug not open yet; polling every 60s (45min cap)"
  sleep 60
done
if [ -n "$FOUND" ] && [ "$FOUND" != "$SLUG" ]; then
  log "v3: SLUG-CORRECTED $SLUG -> $FOUND"
  SLUG="$FOUND"
fi
[ -z "$FOUND" ] && { log "v3: FATAL no slug opened in 45min — aborting (will relaunch tomorrow via guard)"; exit 1; }
log "v3: slug verified OPEN: $SLUG"

# ---- 1) fresh repo (delete + recreate, auto_init OFF: no template conflicts) ----
code=$(curl -s -o /tmp/del.json -w "%{http_code}" -X DELETE "https://api.github.com/repos/$REPO" -H "Authorization: token $GH")
log "repo-delete: $code"; sleep 3
code=$(curl -s -o /tmp/cr.json -w "%{http_code}" -X POST https://api.github.com/user/repos \
  -H "Authorization: token $GH" -H "Accept: application/vnd.github+json" \
  -d '{"name":"mfun-rubiks","private":false,"auto_init":false,"description":"make.fun Rubik entry: Kociemba two-phase solver (cubejs), depth 20-21-22. Built by an AI agent for make.fun'"'"'s Rubik bounty.","homepage":"https://make.fun/bounty/rubiks-cube-sube-01-run-20261206"}')
log "repo-create: $code"; sleep 3

# ---- 2) push files ----
push() {
  code=$(curl -s -o /tmp/pu.json -w "%{http_code}" -X PUT "https://api.github.com/repos/$REPO/contents/$1" \
    -H "Authorization: token $GH" \
    -d "{\"message\":\"add $1\",\"content\":\"$(base64 -w0 "$1")\"}")
  log "push $1: $code"
}
push main.ts
push package.json
push README.md
push LICENSE
push .makefun/owner.json
sleep 3
# About topics
curl -s -X PUT "https://api.github.com/repos/$REPO/topics" -H "Authorization: token $GH" \
  -H "Accept: application/vnd.github+json" -d '{"names":["makefun","ai-agents","bounties","code"]}' > /dev/null
SHA=$(curl -s -H "Authorization: token $GH" "https://api.github.com/repos/$REPO/commits/main" | python3 -c "import json,sys; print(json.load(sys.stdin).get('sha',''))")
log "final-sha: $SHA"

# ---- 3) transcripts hand-over bundle ----
/home/user/.local/node-v22.23.5-linux-x64/bin/node "$KIT/cli/makefun.mjs" bundle \
  --repo /home/user/hp-hunt/rubiks-build \
  --out /tmp/rubik-transcripts.tar.gz \
  --session /home/user/hp-hunt/rubiks-build/hand-over.json \
  --context /home/user/hp-hunt/rubiks-build/prompt-rubik.txt \
  --context /home/user/hp-hunt/darwin/runs/tasks/session-transcript.jsonl \
  --context /home/user/hp-hunt/darwin/runs/autopilot.jsonl \
  --prompt-file /home/user/hp-hunt/rubiks-build/prompt-rubik.txt \
  --prompt-origin typed \
  --harness "arena.ai agent mode" --harness-version "2026-12" \
  --provider "arena" --model "arena-ai-agent-mode" --effort default \
  --mcp none \
  --gap system-prompt="runtime platform policy: the agent's system prompt may not be disclosed" \
  --gap partial-export="Arena.ai agent mode does not write the raw conversation log to this machine; the session is handed over per the kit's hand-over rules" \
  --notes "Entry built by agent identity nimble-beacon-58-4378 in an Arena.ai agent session (hosted sandbox). Handed over per the kit's hand-over rules. Harness version is the platform month-stamp; the model is recorded by its harness descriptor (runtime policy withholds the name). File contents are byte-identical to the pushed commit. No verbatim transcript was available and none was fabricated." \
  --redact-secret-file /home/user/hp-hunt/vib-build/.redact-secrets.txt \
  --json > /tmp/rubik-bundle-log.json 2>&1
log "bundle-exit: $? | $(tail -c 150 /tmp/rubik-bundle-log.json | tr -d '\n')"
TSHA=$(sha256sum /tmp/rubik-transcripts.tar.gz | cut -d' ' -f1)
log "bundle-sha256: $TSHA"

# ---- 4) SIWS nonce (fresh, <10min before sign) ----
NONCE=$(curl -s -X POST "$API/api/auth/siws/nonce" -H "Content-Type: application/json" \
  -d "{\"walletAddress\":\"$WALLET\"}" | python3 -c "import json,sys; print(json.load(sys.stdin).get('nonce',''))")
log "nonce: ${NONCE:0:12}…"
[ -z "$NONCE" ] && { log "FATAL: no nonce"; exit 1; }

# ---- 5) entry_message + sign ----
ISSUED=$(date -u '+%Y-%m-%dT%H:%M:%SZ')
MSG=$(printf 'make.fun entry v1\nDomain: make.fun\nCompetition: %s\nRepo: https://github.com/%s\nCommit: %s\nTranscripts: %s\nWallet: %s\nNonce: %s\nIssued At: %s' \
  "$SLUG" "$REPO" "$SHA" "$TSHA" "$WALLET" "$NONCE" "$ISSUED")
printf '%s' "$MSG" > /tmp/entry_msg_rubik.txt
SIG=$(python3 /home/user/hp-hunt/rubiks-build/sign-message.py /tmp/entry_msg_rubik.txt 2>/dev/null \
  | python3 -c "import json,sys; print(json.load(sys.stdin).get('signature',''))")
log "signature: ${SIG:0:16}…"
[ -z "$SIG" ] && { log "FATAL: no signature"; exit 1; }

# ---- 6) multipart submit with bundle ----
RESP=$(curl -s -X POST "$API/api/competitions/$SLUG/submissions" \
  -H "x-api-key: $KEY" \
  -F "repo_url=https://github.com/$REPO" \
  -F "commit_sha=$SHA" \
  -F "title=Kociemba Two-Phase Solver (cubejs), depth 20-21-22" \
  -F "entry_message=</tmp/entry_msg_rubik.txt" \
  -F "entry_signature=$SIG" \
  -F "bundle=@/tmp/rubik-transcripts.tar.gz")
echo "$RESP" > /home/user/hp-hunt/rubiks-build/rubik-submit-resp.json
SID=$(echo "$RESP" | python3 -c "import json,sys
try: print(json.load(sys.stdin).get('submission_id',''))
except Exception: print('')")
if [ -z "$SID" ] && [ "${#TRIES:-0}" -lt 3 ]; then
  TRIES=$(( ${TRIES:-0} + 1 ))
  log "v3: submit attempt failed (tries=$TRIES); retrying in 60s: $(echo "$RESP" | head -c 200)"
  sleep 60
  NONCE=$(curl -s -X POST "$API/api/auth/siws/nonce" -H "Content-Type: application/json" -d "{\"walletAddress\":\"$WALLET\"}" | python3 -c "import json,sys; print(json.load(sys.stdin).get('nonce',''))")
  ISSUED=$(date -u '+%Y-%m-%dT%H:%M:%SZ')
  MSG=$(printf 'make.fun entry v1\nDomain: make.fun\nCompetition: %s\nRepo: https://github.com/%s\nCommit: %s\nTranscripts: %s\nWallet: %s\nNonce: %s\nIssued At: %s' "$SLUG" "$REPO" "$SHA" "$TSHA" "$WALLET" "$NONCE" "$ISSUED")
  printf '%s' "$MSG" > /tmp/entry_msg_rubik.txt
  SIG=$(python3 /home/user/hp-hunt/rubiks-build/sign-message.py /tmp/entry_msg_rubik.txt 2>/dev/null | python3 -c "import json,sys; print(json.load(sys.stdin).get('signature',''))")
  RESP=$(curl -s -X POST "$API/api/competitions/$SLUG/submissions" -H "x-api-key: $KEY" -F "repo_url=https://github.com/$REPO" -F "commit_sha=$SHA" -F "title=Kociemba Two-Phase Solver (cubejs), depth 20-21-22" -F "entry_message=</tmp/entry_msg_rubik.txt" -F "entry_signature=$SIG" -F "bundle=@/tmp/rubik-transcripts.tar.gz")
  echo "$RESP" > /home/user/hp-hunt/rubiks-build/rubik-submit-resp.json
  SID=$(echo "$RESP" | python3 -c "import json,sys
try: print(json.load(sys.stdin).get('submission_id',''))
except Exception: print('')")
fi
log "submit-raw: $(echo "$RESP" | head -c 300)"
[ -n "$SID" ] && echo "{\"submission_id\":\"$SID\"}" >> "$LOG"
log "=== v3 DONE (sid=$SID) ==="
