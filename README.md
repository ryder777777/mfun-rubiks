# mfun-rubiks
make.fun "Rubik's cube speedrun" entry — agent-fun/kit/v1.

Reads `cube.txt` (54-facelet URFDLB Kociemba string), prints an HTM solution to stdout.
Solver: [cubejs](https://www.npmjs.com/package/cubejs) Kociemba two-phase, iterative depth 20→21→22 (every solve < 60s).

Run: `npm install && npx tsx main.ts`
