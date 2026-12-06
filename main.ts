// make.fun Rubik competition entry — agent-fun/kit/v1
// Reads cube.txt (54-facelet URFDLB Kociemba string), prints HTM solution to stdout.
// Solver: cubejs (Kociemba two-phase). Iterative depth: 20 -> 21 -> 22 (all < 60s).
import * as fs from "fs";
import * as path from "path";
import { createRequire } from "module";
const require = createRequire(import.meta.url);
// eslint-disable-next-line @typescript-eslint/no-var-requires
const Cube = require("cubejs");

function readCube(): string {
  const candidates = [
    path.join(process.cwd(), "cube.txt"),
    path.join(process.cwd(), "bot", "cube.txt"),
    "/bot/cube.txt",
    "cube.txt",
  ];
  for (const p of candidates) {
    try {
      const t = fs.readFileSync(p, "utf8").trim();
      if (t.length >= 54) return t.slice(0, 54).toUpperCase();
    } catch { /* try next */ }
  }
  throw new Error("cube.txt not found");
}

const CENTER_IDX = [4, 13, 22, 31, 40, 49]; // U R F D L B centers
function validate(f: string): void {
  if (f.length !== 54) throw new Error(`expected 54 facelets, got ${f.length}`);
  const counts: Record<string, number> = {};
  for (const ch of f) counts[ch] = (counts[ch] || 0) + 1;
  for (const face of "URFDLB") {
    if (counts[face] !== 9) throw new Error(`face ${face} count ${counts[face] || 0} != 9`);
  }
  const centers = CENTER_IDX.map((i) => f[i]).sort().join("");
  if (centers !== "BDFLRU") throw new Error(`centers invalid: ${centers}`);
}

function solveBounded(facelets: string): string | null {
  // depth 20 first (shorter = better score), then 21, then guaranteed 22
  for (const depth of [20, 21, 22]) {
    try {
      const c = Cube.fromString(facelets);
      const s = c.solve(depth);
      if (s && typeof s === "string" && s.length > 0) return s;
    } catch { /* depth too low for this state — next */ }
  }
  return null;
}

function main(): void {
  const facelets = readCube();
  validate(facelets);
  Cube.initSolver();
  const sol = solveBounded(facelets);
  if (!sol) {
    process.stderr.write("no solution found\n");
    process.exit(1);
  }
  process.stdout.write(sol + "\n");
}

main();
