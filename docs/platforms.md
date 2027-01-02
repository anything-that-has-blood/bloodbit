# Platforms

| | Linux | Windows | macOS | Web |
| --- | --- | --- | --- | --- |
| Draws with | Vulkan | Vulkan | Vulkan over Metal (MoltenVK) | WebGPU |
| Window, keys, gamepads, sound | SDL | SDL | SDL | the page itself |
| Setup | `sh tools/setup.sh` | `tools\bloodbit.ps1 setup` | `sh tools/setup.sh` | the same as on the system where you build it, with `wasm-ld` |
| New game | `sh tools/new.sh ../my-game` | `tools\bloodbit.ps1 new ..\my-game` | `sh tools/new.sh ../my-game` | the same game |
| Run an example | `sh tools/run.sh cube` | `tools\bloodbit.ps1 run cube` | `sh tools/run.sh cube` | `tools/bit web cube`, then `tools/bit browser dist/cube-web --serve` |
| Finished game | `tools/bit pack cube` | `tools\bloodbit.ps1 bit pack cube` | `tools/bit pack cube` | the folder of `tools/bit web` is the whole site |
| Checked by the CI on | Ubuntu 24.04, x86-64 | Windows Server 2025, x86-64 | macOS 15, Apple silicon | Chrome with SwiftShader: `cube`, built on Linux and on Windows |

Another system, such as a console: [porting.md](porting.md) lists each call that it must answer.

`.github/workflows/check.yml` does this on Linux and Windows and `check-macos.yml` on macOS after each push: build, tests, a picture of each example, a comparison
with `docs/pictures`, a real window with the right colours, and a finished game that starts without any tool. On Windows also a page, played in Chrome. `site.yml` builds the
pages of the examples each night, plays `cube` in Chrome, and puts them on [the site](https://anything-that-has-blood.github.io/bloodbit).

## Real cards and software

| System | Software drawing (CI) | Real card |
| --- | --- | --- |
| Linux | lavapipe | NVIDIA RTX 3070 |
| Windows | lavapipe, the MinGW build of Mesa | nobody tried Windows itself. [With Wine 11.0 on Linux](#windows-programs-with-wine), NVIDIA RTX 3070: 96 of 97 examples give the pictures of `docs/pictures` |
| macOS | the virtual Metal card of the runner | Apple M4 Pro, macOS 27.2: all 24 examples of that time give the pictures of `docs/pictures`, and on 31 December 2026 `bounce`, `rays`, `hybrid` and `relight` too. It has no ray queries through MoltenVK, so [probes](api.md) bring the light from outside the picture |
| Web | SwiftShader in Chrome | NVIDIA RTX 3070, Chrome on Linux: the same pixels as the native program |

## What each system needs

**Linux.** `git`, `curl` and `clang` 16 or newer. The ready C libraries and `tools/bit` are made on glibc 2.35 (Ubuntu 22.04) and work on newer ones; on an older or another system the setup builds them, and `tools/setup.sh` names the packages for it.
Blood itself needs glibc 2.27. ARM: Blood has a build for it, bloodbit was not tried there.

**Windows.** Git, LLVM and the Visual Studio Build Tools; the top of `tools/bloodbit.ps1` has the line for `winget`. Windows 10 or 11 with a Vulkan 1.2 driver; the drivers of NVIDIA, AMD and Intel bring it. Blood calls its Windows
support [experimental](https://github.com/anomalyco/blood/blob/v0.0.27/docs/targets.md). A finished game brings the C runtime of Microsoft.
A processor without AVX2 needs a build with `BLOOD_CPU=x86-64`. The MSVC builds of lavapipe (25.3.6 to 26.3.3) crash in their own
compiled shaders; `tools/software-vulkan.ps1` takes the MinGW build. On an AMD processor with AVX-512 that one makes wrong code from
the shaders of rays, so the script sets `GALLIUM_OVERRIDE_CPU_CAPS=avx` there: then the pixels are those of Linux.

**macOS.** macOS 15 on Apple silicon. First `xcode-select --install`, then `sh tools/setup.sh`. `tools/env.sh` takes the
SDK of the chosen Xcode; for another one set `SDKROOT`. Blood can compile for Intel, but does not test it, and neither do we. A finished game is an `.app`
with MoltenVK inside. Without a certificate it is signed for the own computer only, so macOS asks other players before the first start: [signed programs](shipping.md). Khronos
[does not develop MoltenVK any more](https://github.com/KhronosGroup/MoltenVK) and recommends KosmicKrisp for Apple silicon. It is a
Vulkan driver too, so a change later touches only the setup.

**Web.** A browser with WebGPU, and an address with `https://` or `localhost`. A page that cannot run says why. One finger is the left mouse
button and two fingers are the wheel; `app.touch` adds a stick and buttons. A hidden Chrome with touch tried it, and Chrome on a phone with Android showed `glow`.

- The same Blood code runs as WebAssembly. `packages/web/page/gpu.js` gives the `gpu` package WebGPU in place of Vulkan, and
  `window.js` gives the page in place of SDL. The game itself does not change.
- `wasm-ld` comes with LLVM on Windows, with `apt install lld` on Ubuntu and with `brew install lld` on macOS. On Windows the command is `tools\bloodbit.ps1 bit web cube`.
- `tools/bit web` turns the shaders into WGSL with the package [`glsl`](engine.md#the-compiler-of-shaders).
- The graphics pipelines of the first picture compile side by side: the page keeps what the card would do with them until all are there. One that a game needs later compiles in that frame.
- One thread, so sound is mixed between frames. A frame that takes longer than 90 ms can tear the sound.
- The page gets all files of the game before the start: four compressed packs (code, engine, shaders, its own data), 2.7 to 3 MB for an
  example. A hash in each name lets browsers keep them for ever, when your server sends such a rule. GitHub Pages, which has our site, lets them keep a file for 10 minutes. What `app.save` keeps goes into the IndexedDB of the browser.
- **A program with a main loop of its own**, which does not use `bloodbit.App`, becomes a page too. It exports `start` and `step`, gets files, clock, log and variables from the package `page` (`provide { page.Page, page.Files, page.Watch, page.Console, page.Address, page.Alone }`), and goes on without threads.
  `tools/bit wrap FROM TO` puts it, its files and the page files of the engine into a static site. Files after `later` and `soon` stay beside the page and come when the program reads them; those after `soon` start at once, and come packed where that saves something.
  Its shaders lie in `files/shaders`, made before by the native program with `gpu.compile_all(sources, cache, folder, true)`. **Tinyhold**, a city builder with 170 MB of files, is made in this way.
- Such a page can wait: where the browser has WebAssembly with promises (`WebAssembly.Suspending`), `Clock.sleep` and a file that comes later let the browser paint and go on after it. Elsewhere `sleep` does nothing, and a late file holds the page until it is there.
- A game cannot read its own picture back; `tools/bit browser` takes pictures from outside.
- Sound starts after the first click, touch or key. This is a rule of the browsers.

## Windows at home

`sh tools/on.sh windows check` tests the present commit on a true Windows before a push, on a Linux computer with KVM. It sends the commit there, runs the tests, paints all examples with lavapipe,
compares the pictures, opens a window, and brings the pictures to `dist/windows`. `test`, `look [NAMES]` and `window` do one part, `run COMMAND` does anything in the checkout there. The top of `tools/on.sh` lists all.

- **Once**: `sh tools/on.sh windows setup`. It needs QEMU (or its path in `QEMU`; the script prints the line for nix), 60 GB of disk, 10 GB of memory and nobody before the screen. It downloads Windows Server 2025 in the
  evaluation version from Microsoft, the same Windows as in the CI, and installs Git, LLVM, PowerShell and 7-Zip in the versions of the CI and the Visual Studio Build Tools. With it you accept the terms of Microsoft for the evaluation.
- The evaluation lasts 180 days. The command says when less than 15 are left; then `remove` and `setup` again. The file of the setup stays, so only the tools come new.
- It lives in `~/.cache/bloodbit/windows` (`BLOODBIT_WINDOWS`), for all checkouts of this computer: a second command waits for the first. It stays on, hidden, until `stop`; `BLOODBIT_WINDOWS_CORES` and `BLOODBIT_WINDOWS_MEMORY` change
  what it takes. Only this computer reaches it, over SSH with a key of its own.
- It has no graphics card, so it says nothing about the drivers of NVIDIA, AMD and Intel.

**Tried on 29 December 2026** with 8 threads of a computer that others used too. The setup takes about 45 minutes, most of it alone.

| Command | Result | Time |
| --- | --- | --- |
| `windows test`, with a new Blood | all 1740 tests passed | 69 minutes |
| `windows test`, after 12 commits that changed the engine | 1789 of 1792 passed. The other three failed in the CI too, on Linux and Windows, and 9a33c0f4 repaired them | 67 minutes |
| `windows look` | all 120 pictures agree | 36 minutes |
| `windows look cube coins` | both agree | 3 minutes |
| `windows window` | the right colours | 2 minutes |

So the whole check is for a change of what differs between systems. For a small one take `look` with some names, `window`, or `run "blood test --release packages/window"`.

## Windows programs with Wine

Without a computer with Windows, `sh tools/hidden.sh sh tools/wine.sh` plays the Windows program on Linux: it gets the newest one that the CI kept (five days), plays all examples and compares the pictures with
`docs/pictures`. Names after it play only these, and `sh tools/wine.sh open coins` plays one in a window. It says from which commit the program is.

- It needs `gh`, Wine, and a display also for pictures: without one Wine finds no card. `WINE` takes a path, for example of Wine from nix; the script prints the line for it. Its Windows is in `.tools/wine`.
- Wine from nix does not find the driver of NVIDIA on another system: `LD_LIBRARY_PATH` needs a folder with links to its libraries (`libnvidia*`, `libGLX_nvidia*`, `libEGL_nvidia*`, `libcuda*`).
- With lavapipe set `LP_NUM_THREADS=0`, or the program hangs at the start.
- **Tried on 29 December 2026**, Wine 11.0: all 97 examples play on the RTX 3070 in seven minutes, three at once, and 96 give the pictures of `docs/pictures`. `rocks` is 2.9 of 255 apart: the eye sees no
  difference, and the CI on Windows itself has 0.5. Probably the cause is `cosf` and `powf`, which Wine has of its own and which give the towers their shape.
- `coins` in a window of a hidden X display with lavapipe: the arrow keys roll the ball, a coin sounds, the window takes a new size and closes. Three programs at once with an empty cache of shaders all end well.
- **Not tried: a gamepad**, because a test needs the right to make one in `/dev/uinput`, **and a window on the RTX 3070**: Wine does not draw with it on a hidden display (Xvfb, weston), and nobody looked on a visible one.

## What Blood supports

From the [targets of Blood 0.0.27](https://github.com/anomalyco/blood/blob/v0.0.27/docs/targets.md):

| Target | State in Blood |
| --- | --- |
| `linux-x64`, `macos-arm64` | tested in its CI |
| `windows-x64` | experimental, tested in its CI |
| `wasm32-unknown-unknown` | tested in its CI, one thread |
| `linux-arm64` | has a release |
| `macos-x64`, Windows on ARM | only compiled from another system |

## Phones

The native port is in progress in [#61](https://github.com/anything-that-has-blood/bloodbit/issues/61). A game keeps its entry point, assets, actions and saves. Use `app.action`, `app.touch` and `app.fingers()` as on the web. All of this was tried on the emulator of Android and in the iPhone simulator. On a true phone only the picture and the speed were tried, with a Pixel 8 Pro: `coins` takes 16.8 ms for a frame. **Nobody tried a true iPhone yet**, and long play, heat and the gyro are not known on any phone.

### What a phone does for a game

[`pocket`](../examples/pocket/pocket.blood) uses all of it. A system that cannot do one of them does nothing, so the game asks no question about the system.

| Call | Android and iPhone | In a browser | Windows, macOS, Linux |
| --- | --- | --- | --- |
| `app.rumble(0.4, 0.8, 0.08)` | the phone shakes, or the gamepad | the same, not in Safari | the gamepad |
| `app.open_page("https://...")` | the browser | a new tab | the browser |
| `app.share("I won", true)` | words and the picture of the window | words only | nothing |
| `app.ask_review()` | the store asks a few times a year, when it wants | nothing | nothing |
| `app.remind("mill", "The mill is full", "Fetch the flour", 3600.0)` | a notification then, also when the game is closed | nothing | nothing |
| `app.forget_reminder("mill")` | takes it back | nothing | nothing |

- The first reminder asks the player for the right to send them. So give it after the player did something that takes time, not at the start.
- A reminder does not show while the player is in the game, and Android may be some minutes late.
- A test reads the wishes of the turn: `trial.app.wished() == [.Review]`.

### Tilt

`app.tilts()` turns the sensors on, and `app.input.tilt()` tells how the phone is held, in the apps and in a browser, upright and on each side: [`marble`](../examples/marble/marble.blood). A browser may ask the player at the first touch after it, and only on a page with `https://`. Without the yes the tilt stays 0, so leave another way to steer. `tools/bit marble tilt 1 0 for 0.7 look` tilts without a phone.

### Heat and battery

The engine does this by itself in each game with a window. A browser tells no heat and chooses its pace, so nothing of it runs there.

- **A limit for frames**: a phone starts with 60 a second. A calm game takes less: `app.menu.ui.screen.most_frames = 30` in `start`; 0 is no limit.
- **Fewer pixels when the phone gets hot** (`app.menu.ui.screen.heat`, 0 to 6): at 1, 2 and 3 the world has 85, 70 and 55 % of its pixels each way, and from 3 on at most 30 frames come. Menus keep all pixels. After 20 cooler seconds it goes back.
- **A picture that stands still** for one second takes 15 frames, until the next touch or key. A shader that reads `TIME` counts as moving until the game is paused, and so does a node that gets a place in each turn.

`tools/bit GAME report` and the panel behind `debug` (`BLOODBIT_METER=1`) say what the limit is. `adb shell cmd thermalservice override-status 3` makes the emulator hot, `reset` ends it.

### Android from Linux x86-64

After the usual setup install JDK 21 (or 17), zip, unzip, Clang with ARM64 support and the [command line tools of Android](https://developer.android.com/studio#command-line-tools-only). Set `ANDROID_HOME` to the SDK.

```sh
sdkmanager 'platform-tools' 'platforms;android-37.2' 'build-tools;37.0.0' 'ndk;30.0.16248370'
# Without a phone, an emulator. Lavapipe, because SwiftShader gave a black picture:
sdkmanager emulator 'system-images;android-35;google_apis;x86_64'
avdmanager create avd -n bloodbit35 -d pixel_6 -k 'system-images;android-35;google_apis;x86_64'
emulator -avd bloodbit35 -gpu lavapipe -no-snapshot -no-window
```

With a phone: in Settings, About, press the build number seven times, then Developer options, USB debugging. Connect it and accept the question.

```sh
tools/bit coins phone                 # builds, installs, starts, waits 6 seconds, answers
tools/bit coins phone for 20          # waits longer
PHONE=R5CT... tools/bit coins phone   # one of several; `adb devices` has the names
```

The answer is a picture (`dist/phones/coins.png`), the memory, the heat, the times of the frames and what the game wrote. When the game ended by itself, `dist/phones/coins-system.txt` has the log of the phone.

- `tools/bit pack coins android` makes `dist/coins-android/coins.apk` with a key for tests. Keep `.tools/android/debug.jks`: with another key the phone refuses the update. [Google Play](shipping.md#google-play) gets a bundle with a key of your own.
- All variables of [a run without a window](engine.md#run-without-a-window) work: `adb shell am start -n org.bloodbit.coins/org.bloodbit.Game --es BLOODBIT_METER 1`. An app for players does not listen to them. `adb logcat -s bloodbit` shows the log.
- A notch on the emulator: `adb shell cmd overlay enable com.android.internal.display.cutout.emulation.tall`. Its keyboard: `adb shell settings put secure show_ime_with_hard_keyboard 1`.
- The files of the game lie in `no_backup/game` of the app, the packed ones stay in the app itself. A new version unpacks them again.
- The back button is Escape for the game. A phone without Vulkan 1.2 gets the words "This phone cannot run the game".

### iOS from an Apple silicon Mac

It needs Xcode with an iOS Simulator runtime, CMake and Ninja, and `sudo xcodebuild -runFirstLaunch` once when Xcode is new. `tools/bit coins phone` works as above, in the simulator that is open or the first one. The simulator draws with the card of the Mac, so its times say nothing about a phone.

- `tools/bit coins phone ios` does it on a connected iPhone, with its name in `PHONE` and signed as below. That answer has no picture.
- By hand: `tools/bit pack coins ios-sim`, then `xcrun simctl install booted dist/coins-ios-sim/build/coins.app` and `xcrun simctl launch booted org.bloodbit.coins`.
- `sh tools/mobile/touch/run.sh DEVICE FOLDER` plays with fingers, after `tools/bit NAME phone` brought `coins`, `paint` and `pocket` into the simulator. In `coins`: the stick, the pause menu, sleep and wake, a turned phone, and a report after a crash that goes to a small server on the Mac. In `paint` it types into the field. In `pocket` it shares a picture and keeps it in the photos, opens the page and gets the reminder. The `phones` workflow does this, and looks for the colours of the world on the picture of cube.
- An app for the simulator may talk to `http://localhost`, one for a phone only to `https://`.
- [Packed files](packs.md#which-systems) lie in the app or come from a server, and [settings](tally.md#settings) come from there too: `sh tools/mobile/far.sh ios-sim FOLDER` tries it, on Android with `android`.
- A game stands still as soon as something of the system lies over it: a question for a right, the notifications, another app. SDL stops it so on Android, and `window_next` in `sdl.c` does it on iOS.
- The card of the simulator cannot compare depths in a sampler, change the size of a vertex or take draws from a buffer. `mobile.c` switches these and the argument buffers of Metal off, and `pack ios-sim` gives the shaders `COMPARED_BY_HAND`.
- Since iOS 26 the world stays dark in the simulator when its pictures lie in a heap of Metal, so `mobile.c` switches the heaps off there (`MVK_CONFIG_USE_MTLHEAP`). A true iPhone keeps them. Nobody tried one with iOS 26.
- SDL gives the events of sleep only to a watcher (`SDL_AddEventWatch`), never to the queue.
- "iOS 26.0 is not installed", although `xcrun simctl list runtimes` has it: `xcrun simctl runtime match set iphoneos26.0 BUILD` takes the build that is there.

#### A true iPhone

`tools/bit pack coins ios` makes the app and `dist/coins-ios/coins.ipa`. You need Xcode 26 or newer and an account of Apple:

1. In Xcode, Settings, Accounts: add the account, then Manage Certificates, "Apple Development". `security find-identity -v -p codesigning` shows its name.
2. On the iPhone: Settings, Privacy & Security, Developer Mode. Connect it, and take its name from `xcrun devicectl list devices`.
3. On [the page of Apple](https://developer.apple.com/account/resources): register the iPhone and the ID `org.bloodbit.coins`, make a profile of the kind "iOS App Development", and download it.
4. `PROFILE=~/coins.mobileprovision SIGN="Apple Development: ..." PHONE="my iPhone" tools/bit coins phone ios`

What the app may do comes from the profile; `ENTITLEMENTS=file` says something else. `SIGN=-` alone tries the build without an account; no phone takes that app. The CI does this for `coins`. **Not tried:** a certificate of Apple, a profile of Apple, and a true iPhone, so also its speed, memory and heat.
