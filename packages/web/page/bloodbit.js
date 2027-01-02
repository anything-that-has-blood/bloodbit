import { gpuCalls, openCard } from "./gpu.js";
import { Memory, struct } from "./memory.js";
import { dropFile, keepFile, keptFiles } from "./keep.js";
import { messageCalls } from "./messages.js";
import { bringLater, bringLaterStanding, bringPacked, laterLength, listLaters, partLength, soonHere, takeLater, takePart } from "./parts.js";
import { windowCalls } from "./window.js";

const canvas = document.querySelector("canvas");
/** Turns without a picture come one after the other, for so long until the page gets a turn too. */
const HURRY_MS = 14;
/** What a step answers after a turn that left its picture out to catch up. */
const HURRIES = 2;
const message = document.querySelector("#message");
const say = (state, text = "") => {
    if (document.documentElement.dataset.state === "failed") return;
    document.documentElement.dataset.state = state;
    message.textContent = text;
};

const fail = (error) => {
    console.error(error);
    say("failed", error.message);
};

const TRAP = struct({ kind: "u32", place: "u32", name: "u32", nameLength: "u32" });

function told(error, memory) {
    if (!(error instanceof WebAssembly.RuntimeError)) return error;
    const { kind, place, name, nameLength } = memory.read(memory.exports.__blood_last_trap_ptr(), TRAP);
    return new Error(`The game broke (trap ${kind} at ${place}${nameLength ? ` in ${memory.text(name, nameLength)}` : ""})\n${error.stack}`);
}

const isGzip = ([first, second] = []) => first === 0x1f && second === 0x8b;

/// Some servers, such as itch.io, send a gzip file so that the browser unpacks it by itself.
async function unpacked({ path, size }, tell) {
    const answer = await fetch(path);
    if (!answer.ok) throw new Error(`The file ${path} did not come (${answer.status}). Load the page again.`);
    let left = size;
    const counted = new TransformStream({
        transform(part, out) {
            const counts = Math.min(part.length, left);
            left -= counts;
            tell(counts);
            out.enqueue(part);
        },
    });
    const parts = answer.body.pipeThrough(counted).getReader();
    const first = await parts.read();
    const whole = new ReadableStream({
        start(out) { first.done ? out.close() : out.enqueue(first.value); },
        async pull(out) {
            const { done, value } = await parts.read();
            done ? out.close() : out.enqueue(value);
        },
        cancel: (reason) => parts.cancel(reason),
    });
    return isGzip(first.value) ? whole.pipeThrough(new DecompressionStream("gzip")) : whole;
}

async function readCode(code, tell) {
    return WebAssembly.compileStreaming(new Response(await unpacked(code, tell), { headers: { "content-type": "application/wasm" } }));
}

async function readPack(pack, tell) {
    const bytes = new Uint8Array(await new Response(await unpacked(pack, tell)).arrayBuffer());
    const start = 4 + new DataView(bytes.buffer).getUint32(0, true);
    let at = start;
    return JSON.parse(new TextDecoder().decode(bytes.subarray(4, start))).map(([name, size]) => [name, bytes.subarray(at, (at += size))]);
}

async function readGame({ code, packs }) {
    const whole = [code, ...packs].reduce((sum, { size }) => sum + size, 0);
    let had = 0;
    const tell = (size) => {
        had += size;
        say("loading", `Loading ${Math.round((had / whole) * 100)} %`);
    };
    const [module, ...files] = await Promise.all([readCode(code, tell), ...packs.map((pack) => readPack(pack, tell))]);
    return { module, files: new Map(files.flat()) };
}

/// A game that waits longer than this for a file says so.
const MOMENT = 400;
const running = () => document.documentElement.dataset.state === "running";

async function patiently(coming) {
    const tell = () => { if (running()) message.textContent = soonHere() < 1 ? `Loading ${Math.round(soonHere() * 100)} %` : "Loading"; };
    const told = setInterval(tell, MOMENT);
    await coming;
    clearInterval(told);
    if (running()) message.textContent = "";
}

/// These calls let the program wait, when the browser can do that (JavaScript Promise Integration) and the page wants it.
const WAITING = ["page_bring", "page_sleep"];
const LATERS = "later-files";

function pageCalls(memory, files, times, given, waits, draw) {
    const variables = new URLSearchParams({ ...given, ...Object.fromEntries(new URLSearchParams(location.search)) });
    const name = (path, length) => memory.text(path, length).replace(/^\/+/, "");
    /// A name with a / at its end is a folder. Its text has a line for each thing in it, and a folder there has the / too.
    const laters = listLaters(new TextDecoder().decode(files.get(LATERS)));
    const inside = (folder) => [...new Set([...files.keys(), ...laters.keys()].filter((path) => path.startsWith(folder)).map((path) => path.slice(folder.length).replace(/\/.*/, "/")))].sort();
    const listed = (folder) => new TextEncoder().encode(inside(folder).join("\n"));
    const file = (path, length) => (name(path, length).endsWith("/") ? listed(name(path, length)) : files.get(name(path, length)));
    const isPart = (path, length) => name(path, length).includes("#");
    const lengthOf = (path) => {
        const wanted = path.endsWith("!");
        const plain = wanted ? path.slice(0, -1) : path;
        if (files.has(plain) || !laters.has(plain)) return files.get(plain)?.length ?? -1;
        return laterLength(plain, wanted);
    };
    return {
        page_now: () => performance.now(),
        page_wall: () => Date.now(),
        page_zone: (milliseconds) => new Date(milliseconds).getTimezoneOffset() * -60,
        page_say(text, length) {
            const words = memory.text(text, length).trimEnd();
            (FAULT.test(words) ? console.error : console.log)(words);
        },
        page_length(path, length) {
            if (isPart(path, length)) return partLength(name(path, length));
            return file(path, length)?.length ?? lengthOf(name(path, length));
        },
        page_size: (path, length) => file(path, length)?.length ?? laters.get(name(path, length))?.size ?? -1,
        page_written: (path, length) => times.get(name(path, length)) ?? 0,
        page_bring: (path, length) => (waits ? patiently(Promise.all([bringLater(name(path, length)), draw()])) : bringLaterStanding(name(path, length))),
        page_sleep: (milliseconds) => (waits ? draw().then(() => new Promise((then) => setTimeout(then, milliseconds))) : undefined),
        page_remove(path, length) {
            files.delete(name(path, length));
            dropFile(name(path, length));
        },
        page_read(path, length, to) {
            const bytes = isPart(path, length) ? takePart(name(path, length)) : file(path, length) ?? takeLater(name(path, length));
            memory.bytes(to, bytes.length).set(bytes);
        },
        page_write(path, length, from, size) {
            const bytes = memory.bytes(from, size).slice();
            if (FOR_THE_PLAYER.test(name(path, length))) { download(name(path, length), bytes); return; }
            files.set(name(path, length), bytes);
            times.set(name(path, length), Date.now());
            if (!PASSING.test(name(path, length))) keepFile(name(path, length), bytes, times.get(name(path, length)));
        },
        page_variable(name, length, to, room) {
            const value = variables.get(memory.text(name, length));
            return value === null ? -1 : memory.putText(to, room, value);
        },
    };
}

/// A tape of a problem that the player saves.
const FOR_THE_PLAYER = /^problems\/[^/]+$/;

function download(path, bytes) {
    const link = document.createElement("a");
    link.href = URL.createObjectURL(new Blob([bytes], { type: "text/plain" }));
    link.download = path.replace(/^problems\//, "");
    link.click();
    setTimeout(() => URL.revokeObjectURL(link.href), 60000);
}

/// Letters to a server and their answers. The browser does not keep them.
const PASSING = /(^|\/)letters\/[^/]*$/;
/// What the engine writes about a mistake of the game.
const FAULT = /^(error: |A shader of the game is )/;
/// `tools/bit browser` gives so many turns to a game that it plays by steps.
const NO_END = 1000000000;
/// Motion needs the picture before, and the first turn was perhaps on its way already.
const DRAWN_FOR_ONE = 4;
const nextFrame = () => new Promise((then) => requestAnimationFrame(() => setTimeout(then)));

async function waitForStart(warning) {
    say("waiting");
    const dialog = document.createElement("dialog");
    dialog.id = "start-demo";
    dialog.innerHTML = `<h1>Before you start</h1><p></p><form method="dialog">
        <button value="skip" autofocus>Skip demo</button>
        <button value="low">Start at low resolution</button>
        <button value="full">Start at full resolution</button></form>`;
    dialog.querySelector("p").textContent = warning;
    document.body.append(dialog);
    dialog.showModal();
    await new Promise((resolve) => dialog.addEventListener("close", resolve, { once: true }));
    dialog.remove();
    if (dialog.returnValue === "low") canvas.dataset.maxSide = "800";
    return dialog.returnValue === "full" || dialog.returnValue === "low";
}

async function play() {
    const warning = document.querySelector('meta[name="bloodbit-warning"]');
    if (warning && !await waitForStart(warning.content)) {
        say("skipped", "Demo skipped. You can close this page.");
        return;
    }
    say("loading", "Loading");
    const { variables, waits, ...parts } = JSON.parse(document.querySelector("#files").textContent);
    const times = new Map();
    const [card, { module, files }, kept] = await Promise.all([openCard(), readGame(parts), keptFiles(times)]);
    kept.forEach(([path, bytes]) => files.set(path, bytes));
    Object.entries(globalThis.lent ?? {}).forEach(([path, text]) => files.set(path, new TextEncoder().encode(text)));
    delete globalThis.lent;
    say("starting", "Starting");
    await nextFrame();
    const complain = (text) => fail(new Error(text));
    card.device.lost.then(({ message: reason }) => fail(new Error(`The graphics card stopped: ${reason}`)));
    const memory = new Memory();
    const canWait = Boolean(waits) && "Suspending" in WebAssembly;
    const calls = { malloc: (size) => memory.malloc(size), free: memory.free, ...pageCalls(memory, files, times, variables, canWait, () => card.drawHeld()), ...windowCalls({ memory, canvas, files }), ...messageCalls(memory), ...gpuCalls({ memory, card, canvas, complain }) };
    const missing = WebAssembly.Module.imports(module).filter(({ name }) => !calls[name]);
    if (missing.length) throw new Error(`The page lacks ${missing.map(({ name }) => name).join(", ")}`);
    if (!canWait) for (const [path, bytes] of await bringPacked()) files.set(path, bytes);
    if (canWait) for (const name of WAITING) calls[name] = new WebAssembly.Suspending(calls[name]);
    const { exports } = await WebAssembly.instantiate(module, { env: calls });
    const door = (name) => (canWait ? WebAssembly.promising(exports[name]) : exports[name]);
    const step = door("step");
    memory.exports = exports;
    exports.__wasm_call_ctors();
    const game = await Promise.resolve().then(door("start")).catch((error) => { throw told(error, memory); });
    if (!game) throw new Error("The game did not start. The console says why.");
    await step(game);
    await card.drawFirst();
    await card.device.queue.onSubmittedWorkDone();
    say("running");
    globalThis.turns = 0;
    // A run that only compares states need not wait for the clock.
    const longest = new URLSearchParams(location.search).has("BLOODBIT_STATE") ? 100 : 0;
    // A run with an end needs its last picture, so there each turn waits for the picture before it. Any other one leaves pictures out.
    const paced = card.simple && Number(new URLSearchParams(location.search).get("BLOODBIT_FRAMES") ?? NO_END) < NO_END;
    card.leavesOut = card.simple && !paced;
    let wanted = null;
    // The browser itself leaves a canvas that the processor drew out of its pictures of the page.
    if (card.simple) globalThis.takePicture = () => new Promise((then) => { wanted = { then, turns: DRAWN_FOR_ONE }; });
    const next = (turn) => (paced || wanted ? card.device.queue.onSubmittedWorkDone().then(() => requestAnimationFrame(turn)) : requestAnimationFrame(turn));
    await new Promise((end, stop) => {
        const turn = async () => {
            try {
                const begin = performance.now();
                let more;
                do {
                    more = canWait ? await step(game) : step(game);
                    globalThis.turns++;
                } while (more && performance.now() < begin + (more === HURRIES ? Math.max(HURRY_MS, longest) : longest));
                if (more && wanted && --wanted.turns === 0) {
                    wanted.then(canvas.toDataURL());
                    wanted = null;
                }
                if (more) return next(turn);
                globalThis.lastPicture = canvas.toDataURL();
                end();
            } catch (error) {
                stop(told(error, memory));
            }
        };
        requestAnimationFrame(turn);
    });
    if (document.documentElement.dataset.state === "running") say("ended");
}

play().catch(fail);
