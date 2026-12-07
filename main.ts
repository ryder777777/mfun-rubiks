// make.fun rubiks-cube-solver-01 entry, build 6. Solver: Herbert Kociemba's two-phase as cubejs 1.3.2
// implements it, vendored from make.fun's own house baseline (twophase.mjs + cube.mjs, MIT, see NOTICE
// and LICENSE). Driver: for each instance first search for a 20-move solution with a fixed node budget,
// then fall back to a budgeted 22-move search, then to the guaranteed first solution of at most 22
// moves. Fixed node budgets keep the run deterministic (the same nodes every run), and the ladder is
// sized so the whole ten-instance set stays well inside the 60-second wall budget on one CPU.
import { mkdirSync, readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { Cube, moveName } from './cube.mjs';
import { initTables, solve } from './twophase.mjs';

const I = process.env.MAKEFUN_INPUT_DIR ?? '/input';
const O = process.env.MAKEFUN_OUTPUT_DIR ?? '/output';
const N20 = 120_000_000; // nodes for the 20-move search per instance
const N22 = 60_000_000;  // nodes for the budgeted 22-move search per instance

initTables();
for (const id of readdirSync(I).sort()) {
  const cube = Cube.fromFacelets(readFileSync(join(I, id, 'cube.txt'), 'utf8').trim());
  if (cube === null) throw new Error(`${id}/cube.txt names no cube`);
  let moves = solve(cube, { maxLength: 20, nodes: N20, first: false }).moves;
  if (!moves) moves = solve(cube, { maxLength: 22, nodes: N22, first: false }).moves;
  if (!moves) moves = solve(cube, { maxLength: 22, first: true }).moves; // guaranteed
  mkdirSync(join(O, id), { recursive: true });
  writeFileSync(join(O, id, 'solution.txt'), (moves ?? []).map(moveName).join(' ') + '\n');
}
