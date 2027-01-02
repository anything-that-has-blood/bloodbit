# Bring the engine to another system

For the person or the agent who brings bloodbit to a console, a phone or any other system. A game and all packages above the border stay as they are: only what this page lists is new.
Keep [the rules for each change of the engine](engine.md#ready-for-phones-and-consoles), so that this stays true.

**No port to a console exists.** Each maker wants a contract, its documents are secret, so that code cannot lie in this repository, and Blood has no target for a console. This page needs none of the three.

`tools/bit api --check` compares this page with the code: a call that is missing here, a call here that is gone, and C outside of the border are faults.

## What a port brings

1. **A target of Blood**: the compiler, and its own library for memory, threads, files and time.
2. **`window`**: the calls [below](#window-window-and-hands), in C or in what the system has. [`sdl.c`](../packages/window/sdl.c) serves five systems, because SDL knows them. SDL has ports for some consoles too, for people with the contract.
3. **`gpu`**: the calls [below](#gpu-the-graphics-card). [`nri.c`](../packages/gpu/nri.c) passes them on to NRI, which has Vulkan here and could have Direct3D 12. [`gpu.js`](../packages/web/page/gpu.js) does the same with WebGPU alone, in one file, and is the best pattern for a card without NRI.
4. **Shaders in the form of the card**: see [below](#shaders).
5. **A packer** in `packages/bit`, beside [`android.blood`](../packages/bit/android.blood), and a way to start the program and to see its picture and its log.

`sampler` may do nothing, and so may the shop. Everything marked "may do nothing" below gives 0 or does nothing on some system today.

## How the system starts the game

| System | It calls | Then |
| --- | --- | --- |
| Linux, Windows, macOS | `main` of the program | the game has the loop, and `window_rest` and the picture chain slow it down |
| Android, iPhone | `main` in [`mobile.c`](../packages/window/mobile.c), called by SDL | it goes to the folder `game` of the app, names the folder for saves in `XDG_DATA_HOME`, sends the output to the log of the system (Android), opens [the door](#the-door-to-a-server), and calls `bloodbit_game`, the `main` of the game |
| Web | `start` once, `step` for each picture ([`web.blood`](../packages/web/web.blood)) | the page has the loop. A system that wants to call the game takes this way |
| A running game with new code | `play_on` of a library ([`renewal.blood`](../packages/host/renewal.blood)) | only for the work on a game |

## window: window and hands

Service `Sdl` in [`window.blood`](../packages/window/window.blood). C: [`sdl.c`](../packages/window/sdl.c), for phones also [`android.c`](../packages/window/android.c) and [`apple.m`](../packages/window/apple.m). Web: [`window.js`](../packages/web/page/window.js). A test without a window calls none of them.
Text goes over as bytes in UTF-8 with a length. A call that gives text fills the room that it gets and says the length.

| Call | What the port does |
| --- | --- |
| `window_open` | Opens the window, or takes the whole screen. Gives the number of the system (`window.System`), and the display and the surface for `gpu_chain`. 0 is good |
| `window_trouble` | The words for the last thing that failed |
| `window_close` | Takes the window away |
| `window_surface` | The surface now, when the system can change it while the game sleeps (Android). Else 0 |
| `window_size` | Pixels across and down, 0 when nobody can see the window, and how many pixels a point has |
| `window_edge` | Pixels at the sides, and above and below, that something covers: a notch, the edge of a television |
| `window_takes` | Whether the system takes a picture now. 1 when it always does |
| `window_gives` | Told right before a picture goes, and with 0 when it did not. May do nothing |
| `window_change` | Another size (0), the whole screen (1), a frame again (2), small (3), back (4), as large as the screen leaves room (5), over the whole screen without a frame (6). May do nothing |
| `window_place` | Puts the window with its frame at a place of the desktop. May do nothing |
| `window_desk` | How the window stands (`window.Stand`), 1 when it has the keys, its place and size, and four numbers for each screen: what it leaves free, that of the window first. Gives how many numbers it wrote, and may give 0 |
| `window_next` | The next thing that happened, as one `Happening`; 0 when there is none. See the list below. 2 stands for an event of a gamepad as SDL has it, in the second place, which [`pads.blood`](../packages/window/pads.blood) reads; a system without SDL never gives it and tells of its pads in the list, as the web does |
| `window_typed` | The letters of the last `TEXT`, or the words of a wish to write. Gives the whole length, also when the room is too small for them |
| `window_write` | Shows (2), moves (1) or takes away (0) the keyboard on the screen, for a field at this place |
| `window_capture` | Hides the pointer and keeps it. Its movements still come. May do nothing without a mouse |
| `window_pointer` | The shape of the pointer: arrow, hand, text, move, cross. May do nothing |
| `window_copy` | Puts words on the clipboard. May do nothing |
| `window_ask_paste` | The game wants the words on the clipboard: `PASTED` comes when they are there. May do nothing |
| `window_paste` | The words of the last `PASTED`, at most as much as there is room, and how long all of them are |
| `window_rumble` | Shakes the pad of a seat: heavy motor, light motor, seconds. With SDL only the phone itself, for a seat without a pad |
| `SDL_GetGlobalProperties`, `SDL_GetGamepadProperties`, `SDL_GetPointerProperty`, `SDL_SetPointerProperty`, `SDL_GetNumberProperty`, `SDL_SetNumberProperty`, `SDL_GetFloatProperty`, `SDL_SetFloatProperty`, `SDL_GetGamepadFromID`, `SDL_OpenGamepad`, `SDL_CloseGamepad`, `SDL_SetGamepadSensorEnabled`, `SDL_RumbleGamepad`, `SDL_SetGamepadLED` | The gamepads through SDL (`pads.blood`): their seats, how they turn, shake and shine. A system without SDL has its own way there, as `.Wasm` does, and needs none of them |
| `window_glass` | A stick and buttons on a screen that is touched. 0 where nobody touches |
| `window_sense` | Starts and stops `TILT` and `SWING` of a phone. 0 without its sensors |
| `window_listen` | Opens the microphone with so many numbers a second, one channel. 0 closes it. 0 comes back without one |
| `window_heard` | Copies what the microphone heard since the last call, at most as much as there is room, and says how many numbers. May do nothing |
| `window_gear` | Starts and stops `GEAR`, `AXIS` and `KNOB`: steering wheels, pedals, flight sticks and throttles. 0 without them |
| `window_force` | Pushes a wheel or a stick in this turn: six numbers, a push, a spring to the middle and a damper, each for the first axis and the second one. It must end by itself when the calls end. May do nothing |
| `window_heat` | 0 to 6, the numbers of Android; from 3 on the system makes the game slower, and the engine paints less. May say 0 |
| `window_pace` | How many pictures a second come, for a screen that can change its own number. May do nothing |
| `window_rest` | Waits so many seconds, and ends at once when something happens |
| `SDL_InitSubSystem`, `SDL_QuitSubSystem`, `SDL_AttachVirtualJoystick`, `SDL_DetachVirtualJoystick`, `SDL_OpenJoystick`, `SDL_CloseJoystick`, `SDL_SetJoystickVirtualButton`, `SDL_SetJoystickVirtualAxis`, `SDL_SetJoystickVirtualHat`, `SDL_UpdateJoysticks`, `SDL_SendJoystickVirtualSensorData`, `SDL_SetJoystickVirtualTouchpad`, `SDL_PushEvent`, `SDL_SetGamepadMapping`, `SDL_SetHint`, `SDL_malloc`, `SDL_memcpy` | Only for tests: gamepads, wheels and pens that are not true ([`pretend.blood`](../packages/window/pretend.blood)). A port needs none of them |
| `window_languages` | What the player reads, the best first: `de-DE en` |
| `window_tell` | Words for a screen reader that stand nowhere. May do nothing |
| `window_listens` | Whether a program asked what stands in the window, 0 or 1. The game tells nothing of its controls while it is 0. A port that cannot know it says 1 |
| `window_part` | A control for a screen reader that is new or has something new: its number, its mark, words (1), a button (2), a check box with 0 or 1 (3), a slider from 0 to 100 (4) or a field (5), its corner and its size in pixels of the window (a size of 0 when the player must scroll to it), its name, the words in a field, the two ends of what is selected there (the caret stands at the second one; the same number twice selects nothing), and the place of each letter with the end of the last one, in pixels to the right of the corner. Places in words count letters (scalars of Unicode). May do nothing |
| `window_parts` | The numbers of all controls in their order. Those that are not among them are gone. It comes after the parts, and only when the order is another one. May do nothing |
| `window_keyed` | The number of the control that has the keys, or 0. May do nothing |
| `window_asked` | The way back: a screen reader wants something of the control with this number and this mark. Press or switch it (1), a step less (2), a step more (3), go to a place from 0 to 100 (4), give it the keys (5), write a field anew (6) with the text at the end, where the value is the number of letters that stay behind the caret, or select letters (7) from the value to the next number, where the caret then stands. It may come from any thread, returns at once, and `window_next` tells it as 21; `window_typed` then has the text. A port calls it with the number and the mark that `window_part` gave last, and only for a control that is there. The game itself calls it only on Linux. May do nothing |
| `window_wire` | Opens a line to a program on this computer, for the bus of the screen reader on Linux. -1 where there is none |
| `window_ask` | Asks the system: a page (0), share (1), a review (2), remind (3), forget (4), send a file (5). 0 where it cannot |
| `window_run_library` | Loads a library and calls `play_on`. Only for the work on a game: -1 |
| `window_speaker` | Opens the loudspeaker: `f32`, left and right, so many moments a second (44,100). 0 is good |
| `window_speaking` | Whether it is open |
| `window_queued` | How many moments wait to be heard. The mixer keeps 1,536 of them, or 4,096 without a thread |
| `window_sound` | Puts sound behind what waits. Comes from the thread of the mixer |
| `window_silence` | Closes the loudspeaker and what is left of the library |

What `window_next` tells, with the numbers in `sdl.c`: 1 the end, 2 a key, 3 a button of the mouse, 4 a movement, 5 letters, 6 another size, 7 the player looks away or the system stops the game, 8 a button of a pad, 9 a stick or a trigger, 10 a pad came or went, 11 two fingers, 12 tilt, 13 a turn of the phone, 14 a wheel, pedals, a flight stick or a throttle came or went, 15 one of its axes, 16 one of its buttons, 17 how a pad turned in the hands, 18 a finger on the touchpad of a pad, 19 a pen with its pressure and its tilt, 20 words from the clipboard, also after Ctrl+V, 21 a wish of a screen reader.

- **A console needs 1, 6 to 10 only.** Buttons and sticks have the numbers of SDL, keys those of Godot. Four seats.
- **Sleep:** 7 must come before the system stops the program, and the game must get one more turn after it: there it saves. `window_next` in `sdl.c` shows how, for phones.

**The shop** ([`shop.c`](../packages/window/shop.c) for Steam, `android.c`, `apple.m`). All may do nothing, as on the web; the game goes on and keeps its own list, see [shipping.md](shipping.md).

| Call | What the port does |
| --- | --- |
| `window_shop_open`, `window_shop_close` | Meets the shop: 1 it is there, 0 it is not, -1 it does not work |
| `window_shop_trouble` | Why it does not work |
| `window_shop_turn` | Once in each picture, for shops that want it |
| `window_shop_award`, `window_shop_count`, `window_shop_score` | An achievement, a number, points for a list |
| `window_shop_keep`, `window_shop_kept` | A file in the cloud, and back |
| `window_shop_sell`, `window_shop_price` | Tells what the game sells, and asks for the price in the words of the shop |
| `window_shop_buy`, `window_shop_restore`, `window_shop_sale`, `window_shop_settle` | Begins a purchase, asks for old ones, tells one that is paid, and closes it when the player has the thing |

### The door to a server

Computers call `curl`. A system without programs brings packed files and texts itself. [`door.c`](../packages/window/door.c) makes a pair of sockets and writes the number of one end into `BLOODBIT_DOOR`; a thread of the game writes [a line](../packages/host/door.blood) into it, and the answer is a file. A port that keeps `door.c` writes two functions, as `android.c` and `apple.m` do. Both come back at once:

| Call | What the port does |
| --- | --- |
| `phone_fetch` | Brings some bytes of an address, or all when there are not too many, into the file `to`, which begins with the answer. At the end the file `answer` has three digits, `000` when nothing whole came, or `pay`. The rules against bad servers stand in [`Fetch.java`](../tools/mobile/android/app/Fetch.java) |
| `phone_stop` | Nobody needs `to` any more: stops, and removes it |

`BLOODBIT_STORE_FOLDER` names the folder for the parts, where the system deletes nothing and no backup looks. Without a door a game plays with the files that it has.

## gpu: the graphics card

Services in [`nri.blood`](../packages/gpu/nri.blood). `Nri` belongs to the thread that paints, `Maker` to any thread. C: [`nri.c`](../packages/gpu/nri.c). Web: [`gpu.js`](../packages/web/page/gpu.js).
The things that are passed (`BufferDesc`, `PassDesc` and so on) lie in memory as the headers of NRI have them, and the numbers for formats and uses are those of NRI. A port without NRI reads them field for field, as the page does with `struct` in [`memory.js`](../packages/web/page/memory.js).
A call that gives `i32` says 0 when it is good. A thing of the card is one number of 64 bits that only the port understands.

| Call | What the port does |
| --- | --- |
| `gpu_open`, `gpu_close` | Takes the best card and its queue, and tells its name |
| `gpu_now` | The pass and the thing that the engine draws at the moment, to name them in a message. May do nothing |
| `gpu_complaints` | How many mistakes the checking library found. May say 0 |
| `gpu_reads` | Whether the card reads pictures of this form (BC3, ASTC) |
| `gpu_samples` | 1, 2, 4 or 8 samples for each pixel, for light and depth both: what is asked for, or what the card can paint in its place |
| `gpu_buffer`, `gpu_free_buffer` | Memory: on the card, to write to it, or to read back |
| `gpu_texture`, `gpu_free_texture`, `gpu_texture_format` | A picture with its smaller copies and layers |
| `gpu_buffer_view`, `gpu_texture_view`, `gpu_sampler`, `gpu_free_view` | How a shader sees a buffer or a part of a picture, and how it reads between pixels |
| `gpu_layout`, `gpu_free_layout`, `gpu_graphics`, `gpu_compute`, `gpu_free_pipeline` | What a shader binds, and the shader made ready. Those that make something come from any thread |
| `gpu_remember`, `gpu_fresh`, `gpu_keep` | Reads the pipelines of the last start from a file, counts those that are not in it, and writes it again, from any thread. May do nothing where the driver keeps them by itself |
| `gpu_pool`, `gpu_free_pool`, `gpu_set`, `gpu_fill_set` | Groups of what a shader binds |
| `gpu_allocator`, `gpu_free_allocator`, `gpu_restart`, `gpu_commands`, `gpu_free_commands`, `gpu_begin`, `gpu_finish` | The list of orders of one frame |
| `gpu_fence`, `gpu_free_fence`, `gpu_submit` | Sends the list, with what it waits for and what it tells |
| `gpu_wait`, `gpu_wait_all` | Waits for the card, so many tenths of a second at most. **No wait may be without an end**: a game must stay able to close |
| `gpu_barrier` | A picture or a buffer changes its use. May do nothing where the card does it by itself |
| `gpu_begin_pass`, `gpu_end_pass` | Paints into these pictures |
| `gpu_set_layout`, `gpu_set_group`, `gpu_set_pipeline`, `gpu_set_vertices`, `gpu_set_indices`, `gpu_set_view`, `gpu_set_clip` | What the next triangles use |
| `gpu_draw`, `gpu_draw_indexed`, `gpu_draw_indirect` | Triangles; the last one reads its numbers from a buffer that the card wrote |
| `gpu_dispatch` | A shader without triangles |
| `gpu_copy_buffer`, `gpu_copy_out`, `gpu_read_rows` | From the card back to the program: pictures for tests, what the card counted |
| `gpu_streamer`, `gpu_free_streamer`, `gpu_batch`, `gpu_write`, `gpu_write_texture`, `gpu_copy_batch`, `gpu_end_frame` | Data on its way to the card, a new part for each frame; the engine asks for a larger streamer when a frame writes more than the room of the last one, and frees the old one when the card is done with it |
| `gpu_chain`, `gpu_free_chain`, `gpu_chain_size`, `gpu_chain_texture`, `gpu_next`, `gpu_present` | The pictures of the window: makes them for the surface of `window_open`, takes the next, shows it |
| `gpu_clock`, `gpu_free_clock`, `gpu_clear_marks`, `gpu_mark`, `gpu_copy_marks`, `gpu_read_marks` | How long each part of a frame takes. May do nothing |
| `gpu_ray_queries` | 1 when the card follows rays by itself. With 0 the shaders do it, and the next six give 4 (not supported) or do nothing |
| `gpu_tree`, `gpu_build_tree`, `gpu_free_tree`, `gpu_world`, `gpu_build_world`, `gpu_free_world` | Trees of triangles for rays |
| `gpu_learns`, `gpu_grower`, `gpu_free_grower`, `gpu_grow` | A larger picture by DLSS. 0 without it, and the engine takes its own way |
| `malloc`, `free` | The memory of C, for what must stay in its place while the card reads it |

### Shaders

The shaders are GLSL. The package [`glsl`](engine.md#the-compiler-of-shaders) makes SPIR-V (`.spv`) from them, and WGSL for the web. `tools/bit pack` does it for all shaders of a game, so that a finished one starts at once.
A new form is a new ending in [`shaders.blood`](../packages/gpu/shaders.blood) (`compiled`) and one more way out of the tree of `glsl`, or a step after SPIR-V on the computer that packs.

## sampler: where the time goes

Service `Sampler` in [`sampler.blood`](../packages/sampler/sampler.blood), C in [`sampler.c`](../packages/sampler/sampler.c), for `tools/bit GAME profile` only, and `Copies` in [`copies.blood`](../packages/sampler/copies.blood) for `tools/bit GAME fork`. On Windows `sampler_start` says 0 and the others do nothing. The web has none of them.

| Call | What the port does |
| --- | --- |
| `sampler_start`, `sampler_stop` | Notes again and again which function runs. `sampler_stop` says how many times it did |
| `sampler_read`, `sampler_name` | The addresses of one note, and the name of the function at an address |
| `sampler_watch_memory`, `sampler_watched` | Notes who asks for memory, for `profile allocations`. Only on Linux with an x86-64 processor; 0 elsewhere |
| `sampler_copy`, `sampler_ended`, `sampler_drop`, `sampler_leave` | A copy of the process that plays one way of `fork`, whether it is done, its end from outside and from inside. Only on Linux; elsewhere `sampler_copy` says less than 0, and the input is played again |
| `sampler_free`, `sampler_forget` | Gives the memory back |

## page: the page in place of the system

Service `Page` in [`page.blood`](../packages/page/page.blood), answered by [`bloodbit.js`](../packages/web/page/bloodbit.js) and [`messages.js`](../packages/web/page/messages.js). A page has no files and no clock of its own, so these calls stand below the capabilities of the next part. **A system on which Blood has no files takes the same way**: a small service and layers over it.

| Call | What it is there for |
| --- | --- |
| `page_now`, `page_wall`, `page_zone` | `Clock`: milliseconds since the start, and since 1970, and how many seconds the place of the player is ahead |
| `page_sleep` | `Clock`: the program stands still for so many milliseconds, when the page can wait |
| `page_length`, `page_read`, `page_write` | `Fs`: the files that came with the game, and those that it keeps. A path with a `/` at its end is a folder, and its text has a line for each thing in it |
| `page_size`, `page_written` | `Fs`: how long a file is, also one that is not here yet, and when it was written, in milliseconds since 1970 |
| `page_bring` | `Fs`: brings a file that comes later. `page_length` is -3 for such a file |
| `page_remove` | `Fs`: throws a file away |
| `page_variable` | `Env`: what stands behind the address |
| `page_say` | `Stdio`: a line of the log |
| `page_heard`, `page_post` | `Stdio`: messages between the page and the game, see [messages.md](messages.md) |

## What the engine asks of Blood

All other packages reach the system only through capabilities (`needs`). This is what a finished game uses; `tools/bit` and the readers of files use more, on the computer of the developer.

| Capability | What for | Without it |
| --- | --- | --- |
| `std.sys.Fs` | reads its own files and shaders; `read`, `write`, `write_atomic`, `make_dir_all` and `exists` for saves, `rename`, `stat` and `remove` for reports of crashes, `list` for a folder of a game | a game must have `read`; the web has only `read`, `write`, `exists` and `stat` |
| `std.sys.Clock` | `now` for the turns, `wall` for dates, `sleep` in the thread of the sound and while nobody sees the window | needed |
| `std.sys.Env` | the variables that begin with `BLOODBIT_`, and `LOCALAPPDATA`, `XDG_DATA_HOME` or `HOME` for the folder of the saves ([`place.blood`](../packages/bloodbit/place.blood)) | no variable is there. A port sets `XDG_DATA_HOME` for the saves and `BLOODBIT_RESOURCES` for the files of the game before it starts the game, as `mobile.c` does |
| `std.sys.Stdio` | `eprintln` for the log, input and output for messages | nothing is written |
| `std.sys.Process` | `self_path` finds the files beside the program, `exit` ends it. `run_status` calls `git` and `curl`: the first one only without a pack, the last only to send a report of a crash or a letter of `app.send_letter`, and to ask a server for a text | reports and letters are not sent, or go through `window_ask` as on phones; texts and packed files come through [the door](#the-door-to-a-server) |
| `std.tasks` | threads: meshes, sound, files, shaders that are made ready | `PoolTasks` with one thread, as on the web. The frame does the work |

## In which order

1. Blood compiles `examples/cube` for the system.
2. `gpu` without a window: `BLOODBIT_PICTURE=cube.png` paints one picture, and `tools/bit compare` compares it with `docs/pictures`. All examples follow without a new line in the port.
3. `window_open`, `window_size`, `window_next` and the chain: a window with the right colours.
4. A pad: `examples/coins` to its end, and the menus of `examples/bazaar`.
5. The loudspeaker, then sleep: a game that comes back with its sound and its saved state.
6. The packer, and a run of [the list of a phone](platforms.md#phones).
