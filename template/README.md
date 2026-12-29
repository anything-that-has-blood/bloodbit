# My game

**Play:** `sh run.sh --release`, or `make`. The first time it also gets the engine and Blood, so it takes longer. It needs `git`, `curl`, `clang` and a graphics card with Vulkan (a Mac: [this first](bloodbit/docs/start.md)).

**On Windows**, in PowerShell ([what to install first](bloodbit/docs/platforms.md)):

```powershell
git submodule update --init --depth 1 bloodbit
bloodbit\tools\bloodbit.ps1 setup
bloodbit\tools\bloodbit.ps1 run game -Release
```

## How to play

Write here what the player does, and with which keys.

## Work on it

| | Linux, macOS | Windows |
| --- | --- | --- |
| Build fast and play | `sh run.sh`, or `make dev` | `bloodbit\tools\bloodbit.ps1 run game` |
| Tests and the linter | `make check` | |
| Find the part for a task | `bloodbit/tools/bit how WORDS` | `bloodbit\tools\bloodbit.ps1 bit how WORDS` |
| Read one function, with its callers | `bloodbit/tools/bit code NAME` | `bloodbit\tools\bloodbit.ps1 bit code NAME` |
| Look for faults | `bloodbit/tools/bit game check` | `bloodbit\tools\bloodbit.ps1 bit game check` |
| Newer engine | `bloodbit/tools/bit update` | `bloodbit\tools\bloodbit.ps1 bit update` |
| Finished game | `bloodbit/tools/bit pack game` | `bloodbit\tools\bloodbit.ps1 bit pack game` |
| Web page | `bloodbit/tools/bit web game` | `bloodbit\tools\bloodbit.ps1 bit web game` |

Agents begin in [AGENTS.md](AGENTS.md). The game is in `game/game.blood`. The engine is in `bloodbit` (a Git submodule).
The game can have any licence that you want. The engine and its parts keep theirs: give `bloodbit/LICENSE` and
`bloodbit/THIRD_PARTY.md` to the players with a finished game.
