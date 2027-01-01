# Work on all threads

A game does its `turn` on one thread. Work that would hold up the picture goes to the others: `app.beside` gives a value away, a thread calls its `work`, and `app.back` returns it.
For new ways of a crowd there is a ready job, `bloodbit.Ways`: [below](#new-ways-for-a-crowd).

```blood
struct River { land: Vec<f32>, water: Vec<f32>, left: u32 = 200 }

impl bloodbit.Job for River {
    fn work(mut me: River) { me.flow_on(); me.left -= 1 }                    // it sees only this value
    fn more(me: River) -> bool { me.left > 0 }                               // true: call `work` again for the next part
}

fn job(box: u64) { let _ = bloodbit.work_on<River>(box) }                    // in the game: its kinds of jobs, joined with ||

me.away = .Some(app.beside(River { land, water }))                           // in `turn`
if me.away is .Some(away) { if move app.back(away) is .Some(back) { let (river, ms) = move back; me.water = move river.water; me.away = .None } }
```

## When it is done

| | The job has time | `next: true` | `now: true` |
| --- | --- | --- | --- |
| The picture | goes on, and `app.back` gives the value some turns later | goes on, but the next turn waits for it, and `app.back` always has the value there | waits for it. `fn worked(mut me, mut app)` of the game comes after it and before the picture, and `app.back` always has the value there |
| Good for | paths, land that comes | the world itself, that takes its steps while the picture is drawn | cars, herds, anything that must be right in this picture |
| Same input, same game | only when the game does not mind in which turn it comes | yes | yes, with each number of threads |

- **A world that steps beside its picture**: move the whole world into a job at the end of `turn` with `next: true`, and take it back at the start of the next one. Nothing is copied, no picture sees a half step, and a turn costs only what the step takes longer than the picture. What the picture needs must be in the scene before the world goes.
- **First things first**: a thread takes a job for this picture before all others, then those with `next: true`, and the thread of the game helps with those. A long job that says `more` is put back after each part, so it never stands in the way. A part of 1 to 5 ms is good.
- **One after the other**: `app.beside(leaves, now: true, after: [wind.number])` begins when `wind` is done. The job can keep `wind` in its value and read it with `wind.look { wind => ... }`. Take `wind` back only when `leaves` is done too.
- **Many jobs**: 16 jobs of 7 ms took 117 ms on one thread and 16 ms on all (M4 Pro, 12 threads). An empty job costs about 5 microseconds, so give 100 cars to one job and not one car to each.
- `away.take()` takes a value back at once, for work that nobody needs any more. It waits when a thread is at it.
- **Bodies with weight** need no job: `fn bodies` of the game comes after `turn` and steps a `bump.Space` on all threads, with the same numbers as on one ([bump.md](bump.md#bodies-with-weight-on-all-threads)).
- In a test, without a window and for `tools/bit` the picture waits for all jobs, so the same input gives the same game.
- A browser has one thread. Jobs with `now: true` are done before the picture, and the others in what is left of 5 ms in each frame, at least one part. So there a long job needs `more`.
- A game of entities ([ecs](ecs.md)) has `job`, `rounds`, `worked` and `bodies` in `bloodbit.Crowd`.

## One job on all threads

`app.beside` gives a job to one thread. A job with too much work for one, such as water, light or a large picture, goes in **rounds**: `split` cuts the work, each `part` goes at the same time as the others, and `join` takes them back in order.

```blood
struct Strip { row: u64, heat: Vec<f32> = [] }

impl bloodbit.Job for Plate { fn work(mut me: Plate) { me.rounds = 4 } }     // comes first, alone
impl bloodbit.Rounds<Strip> for Plate {
    fn split(mut me: Plate) -> Vec<Strip> { if me.rounds == 0 { [] } else { [Strip { row } for row in 0..me.rows.len()] } }   // alone. No parts: the job is done
    fn part(me: Plate, mut part: Strip) { part.heat = me.warmed(part.row) }  // on all threads: reads the whole value, changes only its part
    fn join(mut me: Plate, move parts: Vec<Strip>) { me.rows = [strip.heat.clone() for strip in parts]; me.rounds -= 1 }      // alone
}

fn rounds(step: bloodbit.RoundStep) -> bool { bloodbit.rounds_on<Plate, Strip>(step) }   // in the game, joined with ||. `job` does not name this kind
```

- **The same result with each number of threads**: a part changes only what it owns, and `join` has the parts in the order of `split`. So let the work say how many parts there are, never the computer. Dice go into the part: `geo.Chance.new(me.chance.below(1000000))` in `split`.
- **Nothing is copied** when a part takes a list out of the value with `std.mem.take` in `split` and `join` puts it back. Lists that do not need each other, such as the speeds to the right and the speeds down, go at the same time in this way, each in a part. Until `join` nobody else can read such a list.
- **A round costs about 20 microseconds** with 16 parts, so a round must have a tenth of a millisecond of work or more. 16 parts of 0.7 ms took 1.4 ms a round in place of 11 (Ryzen 7 5700X, 8 cores, 16 threads), 16 parts of 7 microseconds 0.03 ms in place of 0.11. A search that needs 50 short rounds is faster alone.
- What `split` and `join` do counts whole: a job that is half of its time alone becomes at most twice as fast.
- The rounds of one job follow each other at once. When work for the picture must come between, let `split` give one round for each `work`, and let `more` ask for the next.
- A browser has one thread: it does the parts one after the other.
- `bloodbit.go_round<Plate, Strip>(mut plate)` does all rounds of a value that is not away, in a test or a tool with `std.tasks.PoolTasks`. `go_alone` does the same on one thread, also in `start`.

[`engadin`](../examples/engadin/paving.blood) makes its roads so.

## New ways for a crowd

A gate closes or the market moves, and thousands of people need other ways ([ways.md](ways.md)). `bloodbit.Ways` holds a flow and looks for the next one on another thread, while the crowd takes the old one. The game needs no `job` for it. [`examples/town`](../examples/town/town.blood) does it with 5,000 people.

```blood
let market = bloodbit.Ways.to(map, [goal])                                   // at once, in `start`
me.market.seek(mut app, me.map, [goal], "ways to the market")                // after `map.refresh` or with another goal; the name is for `report`
let _ = me.market.take(mut app)                                              // once in each turn. True in the turn in which the new ways are there
me.market.flow.way(me.map, at)                                               // the ways of now
```

**The new ways come after 12 turns, on each computer in the same one**, so the same input gives the same game, also with one thread and in a browser. A fifth value of `seek` is another number of turns: more for a very large map. When no thread had time until then, that turn does what is left.

## What the threads did

`app.beside(value, name: "ways to the gates")` gives a job a name for `tools/bit GAME report`:

```
jobs       26 ms that have time. A picture in a window does not wait for them, so no time of a frame here has them: ways to the gates 60 %, ways to the market 40 %
threads    2 did 2 jobs in 1 frame: 2 60 %, of the game 40 %
last       `ways to the gates` 100 % of these frames
```

`last` is the job for which the picture waited longest, and what that one waited for. Without a window the game waits for jobs that have time too, and for coarse geometries, but the times of `frame`, `processor`, the slow frames and `check` leave that out: no player sees it.

## What the engine does on all threads by itself

- The poses and the bones of figures, from 8 figures on: 500 figures that walk cost 4.6 ms a frame in place of 5.9 ms (M4 Pro).
- The pictures of films ([reel.md](reel.md#what-it-costs)).
- `ecs` rules and drawing, `Game.shape`, levels of detail, files, shaders and sound.
- Where all nodes that moved stand in the world, with all that they carry, such as the limbs of figures. The threads only read, and one thread takes what they found in the order of the scene.
  With the poses and the bones, 9.3 of the 10.8 ms that 500 figures that walk need on one thread can run on all of them (Xeon with 2.3 GHz).
- The step of `bump`, when the game makes it in `fn bodies`: contacts, heaps that do not touch each other, and one large heap ([bump.md](bump.md#bodies-with-weight-on-all-threads)). It begins with about 200 bodies that touch each other.
