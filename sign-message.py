#!/usr/bin/env python3
"""sign-message.py — agentpay CLI replacement for the Solana sign-message step.
Reads MAKEFUN_SIGN_SOL from the secrets file (base58 secret: 32-byte seed or 64-byte keypair),
signs the message file with ed25519, prints {"signature": "<base58>"}.
Values are NEVER printed. Signature output only.
Usage: python3 sign-message.py /path/to/message.txt
"""
import base58, json, sys, re
from nacl.signing import SigningKey

SECRETS = "/home/user/darwin-work/darwin-omega-wealth-swarm/.darwin_secrets.sh"

def load_key():
    raw = open(SECRETS, errors="ignore").read()
    m = re.search(r'MAKEFUN_SIGN_SOL\s*=\s*["\']?([A-Za-z0-9]+)', raw)
    if not m:
        raise SystemExit("MAKEFUN_SIGN_SOL not found in secrets")
    kb = base58.b58decode(m.group(1))
    if len(kb) == 64:
        kb = kb[32:]          # solana keypair json-style: last 32 = seed
    if len(kb) != 32:
        raise SystemExit(f"unexpected key length {len(kb)}")
    return kb

def main():
    msg = open(sys.argv[1], "rb").read()
    # agentpay CLI default: stdin signed "whole and unchanged" EXCEPT a trailing newline is
    # stripped unless --keep-trailing-newline (see packages/cli/src/commands/sign-message.ts).
    # v3 calls without the flag → replicate exactly.
    if msg.endswith(b"\n"):
        msg = msg[:-1]
    sk = SigningKey(load_key())
    sig = sk.sign(msg).signature
    print(json.dumps({"signature": base58.b58encode(sig).decode()}))

if __name__ == "__main__":
    main()
