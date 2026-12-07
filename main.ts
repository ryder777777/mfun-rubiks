// make.fun rubiks-cube-solver-01 entry, build 5. Solver: Herbert Kociemba's two-phase as cubejs 1.3.2
// implements it, vendored from make.fun's own house baseline (twophase.mjs + cube.mjs, MIT, see NOTICE
// and LICENSE). Driver: progressive deepening with deterministic node budgets — search for a 20-move
// solution first (large budget), then 21, then 22, always searching within the budget for the shortest
// solution before falling back to the budgeted 22 search and finally to the guaranteed first solution
// of at most 22 moves. Fixed node budgets keep the run deterministic: the search visits the same nodes
// every time, so repeated runs write the same bytes.
import { mkdirSync, readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { Cube, moveName } from './cube.mjs';
import { initTables, solve } from './twophase.mjs';

const I = process.env.MAKEFUN_INPUT_DIR ?? '/input';
const O = process.env.MAKEFUN_OUTPUT_DIR ?? '/output';
const N20 = 200_000_000; // nodes for the 20-move search per instance
const N21 = 80_000_000;  // nodes for the 21-move search per instance
const N22 = 60_000_000;  // nodes for the 22-move search per instance

initTables();
for (const id of readdirSync(I).sort()) {
  const cube = Cube.fromFacelets(readFileSync(join(I, id, 'cube.txt'), 'utf8').trim());
  if (cube === null) throw new Error(`${id}/cube.txt names no cube`);
  let moves = solve(cube, { maxLength: 20, nodes: N20, first: false }).moves;
  if (!moves) moves = solve(cube, { maxLength: 21, nodes: N21, first: false }).moves;
  if (!moves) moves = solve(cube, { maxLength: 22, nodes: N22, first: false }).moves;
  if (!moves) moves = solve(cube, { maxLength: 22, first: true }).moves; // guaranteed
  mkdirSync(join(O, id), { recursive: true });
  writeFileSync(join(O, id, 'solution.txt'), (moves ?? []).map(moveName).join(' ') + '\n');
}
