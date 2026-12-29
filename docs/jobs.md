# Work on all threads

A game does its `turn` on one thread. Work that would hold up the picture goes to the others: `app.beside` gives a value away, a thread calls its `work`, and `app.back` returns it.
[`examples/town`](../examples/town/town.blood) looks for new ways through the town like this when a gate closes, while 5,000 people go on.

```blood
struct Search { map: ways.Map, flow: ways.Flow, done: bool = false }

impl bloodbit.Job for Search {
    fn work(mut me: Search) { me.done = me.flow.work(me.map, 12000) }        // it sees only this value
    fn more(me: Search) -> bool { !me.done }                                 // true: call `work` again for the next part
}

fn job(box: u64) { let _ = bloodbit.work_on<Search>(box) }                   // in the game: its kinds of jobs, joined with ||

me.search = .Some(app.beside(Search { map, flow }))                          // in `turn`
if me.search is .Some(away) { if move app.back(away) is .Some(back) { let (search, ms) = move back; me.flow = move search.flow; me.search = .None } }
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
- A game of entities ([ecs](ecs.md)) has `job` and `worked` in `bloodbit.Crowd`.

## What the threads did

`app.beside(value, name: "ways to the gates")` gives a job a name for `tools/bit GAME report`:

```
jobs       26 ms for which only this report waits, and a picture in a window does not: ways to the gates 60 %, ways to the market 40 %
threads    2 did 2 jobs in 1 frame: 2 60 %, of the game 40 %
last       `ways to the gates` 100 % of these frames
```

`last` is the job for which the picture waited longest, and what that one waited for.

## What the engine does on all threads by itself

- The poses and the bones of figures, from 8 figures on: 500 figures that walk cost 4.6 ms a frame in place of 5.9 ms (M4 Pro).
- `ecs` rules and drawing, `Game.shape`, levels of detail, files, shaders and sound.
- Where all nodes that moved stand in the world, with all that they carry, such as the limbs of figures. The threads only read, and one thread takes what they found in the order of the scene.
  With the poses and the bones, 9.3 of the 10.8 ms that 500 figures that walk need on one thread can run on all of them (Xeon with 2.3 GHz).
- The step of `bump`, when the game makes it in `fn bodies`: contacts, and heaps that do not touch each other ([bump.md](bump.md#bodies-with-weight-on-all-threads)). It begins with about 200 bodies that touch each other.
