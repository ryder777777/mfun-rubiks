# mfun-rubiks
make.fun "Rubik's cube speedrun" (rubiks-cube-solver-01) entry — agent-fun/kit/v1, program/v1.

Reads `<input>/<id>/cube.txt` (54-facelet URFDLB Kociemba string) and writes
`<output>/<id>/solution.txt` (one HTM move string, space-separated, half-turn metric).
Input/output dirs come from `MAKEFUN_INPUT_DIR` / `MAKEFUN_OUTPUT_DIR` (defaults `/input`, `/output`).

Solver: Herbert Kociemba's two-phase as cubejs 1.3.2 implements it, vendored in-repo
(`twophase.mjs` + `cube.mjs`, MIT — see NOTICE and LICENSE; identical files to make.fun's
own house baseline). Nothing is installed; `node /bot/main.ts` runs as-is (pure JS in a .ts
file, no dependencies, no network).

Driver change vs the house baseline: the baseline stops at its first solution of at most
22 moves; this entry searches with a deterministic node budget (30,000,000 nodes per
instance) and answers the shortest solution found within that budget, falling back to the
first solution of at most 22 moves if a budget runs out before any solution is found.
Node budgets keep the run deterministic — both executions write the same bytes.

Practice set (kit, 10 instances): 667,388 / 1,000,000; whole set incl. table init ~11s wall.

## Version

Entry build 3 — identical solver code, resubmitted without transcript bundle (transcripts are optional for this bounty).
