# How long a game is

Characters of each example here and in three.js, without comments and without the spaces before a line. `tools/check.sh` fails when an example is
longer than its twin, or more than 10 % longer than in this table. `tools/bit sizes write` writes the table again.

The twins are in `compare/three`, written for three.js 0.187.0. All ran in a browser and show the same scene. `hero` needs `Knight.glb` beside it, from
https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0 (CC0); it is not in this repository, because the engine reads its own form.
Examples without a twin use what three.js alone does not have: bodies, voxels, entities, particles, words in the world, pictures of pixels, or drawing that the card decides.
`city` has a night in a file of its own (`night.blood`) that its twin does not have, so it does not count here.

**Length that comes from the language**, in these 15 examples:

- `bloodbit.` before each type and function: 5 % of all characters. Blood has no way to use the names of another package without it.
- The function `main`, about 115 characters in each game: only `main` may allow the use of C libraries, so the engine cannot do it.

| Example | bloodbit | three.js | Part |
| --- | ---: | ---: | ---: |
| bells | 2344 | 3696 | 63 % |
| chrome | 2019 | 3378 | 59 % |
| city | 2959 | 4345 | 68 % |
| coins | 4386 | 4424 | 99 % |
| cube | 537 | 1520 | 35 % |
| hero | 1568 | 3584 | 43 % |
| lights | 1232 | 2238 | 55 % |
| materials | 2038 | 3255 | 62 % |
| mist | 2310 | 3490 | 66 % |
| paint | 2319 | 2637 | 87 % |
| pick | 1616 | 3573 | 45 % |
| shapes | 1603 | 2978 | 53 % |
| tree | 1247 | 2299 | 54 % |
| tweens | 1162 | 2707 | 42 % |
| walk | 1753 | 3524 | 49 % |
| **all** | 29093 | 47648 | 61 % |
