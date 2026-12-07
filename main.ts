// make.fun rubiks-cube-solver-01 entry. Solver: Herbert Kociemba's two-phase as cubejs 1.3.2
// implements it, vendored from make.fun's own house baseline (twophase.mjs + cube.mjs, MIT,
// see NOTICE and LICENSE). One change of driver: instead of stopping at the first solution of
// at most 22 moves, it searches with a deterministic node budget and answers the shortest
// solution found within that budget, falling back to the first solution of at most 22 moves
// if a budget runs out before any solution is found. Node budgets make the run deterministic:
// the search visits the same nodes every time, so both executions write the same bytes.
import { mkdirSync, readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { Cube, moveName } from './cube.mjs';
import { initTables, solve } from './twophase.mjs';

const I = process.env.MAKEFUN_INPUT_DIR ?? '/input';
const O = process.env.MAKEFUN_OUTPUT_DIR ?? '/output';
const NODES = 60_000_000; // deterministic search-node budget per instance (~2.4s of search each on the dev box). Build 4: doubled from 30M — the extra search finds strictly shorter solutions where the budget is the binding constraint.

initTables();
for (const id of readdirSync(I).sort()) {
  const cube = Cube.fromFacelets(readFileSync(join(I, id, 'cube.txt'), 'utf8').trim());
  if (cube === null) throw new Error(`${id}/cube.txt names no cube`);
  let moves = solve(cube, { maxLength: 22, nodes: NODES, first: false }).moves;
  if (!moves) moves = solve(cube, { maxLength: 22, first: true }).moves; // guaranteed
  mkdirSync(join(O, id), { recursive: true });
  writeFileSync(join(O, id, 'solution.txt'), (moves ?? []).map(moveName).join(' ') + '\n');
}
