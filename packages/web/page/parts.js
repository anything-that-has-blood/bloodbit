/// Parts of packed files, from the server of the page or another one. The browser keeps them, and lets the oldest go when it has no room.
const STORE = "bloodbit-parts";
const TOGETHER = 8;
/// A part that did not come is asked for again after so many milliseconds, and then after twice the time, up to the longest.
const AGAIN = 500;
const LONGEST = 30000;
const LATE = 20000;
/// A slow line gets more time for a large part: a millisecond for so many bytes.
const SLOWEST = 20;
const KEEP = 1000;

const NOTHING = new Uint8Array(0);

/// Files that the page has not read yet: the path in the game, where the file is, and how long. `tools/bit wrap` lists them.
const laters = new Map();
/// The names of the parts that are packed on the server.
const packed = new Set();
const parts = new Map();
const row = [];
let running = 0;

const wait = (time) => new Promise((then) => setTimeout(then, time));

async function kept(key) {
    try {
        const answer = await (await caches.open(STORE)).match(key);
        return answer && new Uint8Array(await answer.arrayBuffer());
    } catch {
        return undefined;
    }
}

async function keep(key, bytes) {
    try {
        const store = await caches.open(STORE);
        for (let tries = 0; tries < 8; tries++) {
            try {
                return await store.put(key, new Response(bytes));
            } catch {
                const old = await store.keys();
                await Promise.all(old.slice(0, Math.max(old.length >> 2, 1)).map((one) => store.delete(one)));
            }
        }
    } catch {
        // A private window keeps nothing, and the game goes on.
    }
}

async function ask({ path, at, size }) {
    const answer = await fetch(path, { headers: { range: `bytes=${at}-${at + size - 1}` }, signal: AbortSignal.timeout(LATE + size / SLOWEST) });
    if (answer.status === 404 || answer.status === 403 || answer.status === 410) return null;
    if (!answer.ok) throw new Error(`${answer.status}`);
    const bytes = new Uint8Array(await answer.arrayBuffer());
    const part = answer.status === 206 ? bytes : bytes.subarray(at, at + size);
    if (part.length !== size) throw new Error("too short");
    return part;
}

const unpacked = async (bytes) => new Uint8Array(await new Response(new Blob([bytes]).stream().pipeThrough(new DecompressionStream("gzip"))).arrayBuffer());

async function bring(part) {
    const key = new URL(`${part.path}?at=${part.at}&size=${part.size}`, location.href).href;
    let bytes = await kept(key);
    for (let time = AGAIN; bytes === undefined; time = Math.min(time * 2, LONGEST)) {
        try {
            bytes = await ask(part);
            if (bytes && !part.only) keep(key, bytes.slice());
            if (bytes && part.only) await keep(key, bytes);
        } catch {
            await wait(time);
        }
    }
    if (part.only && bytes) part.bytes = NOTHING;
    else part.bytes = bytes && packed.has(part.name) ? await unpacked(bytes) : bytes;
}

async function work() {
    if (running >= TOGETHER || !row.length) return;
    running++;
    const part = row.shift();
    await bring(part);
    part.came();
    running--;
    work();
}

/// How many bytes of `path#at+size` are there: -2 while they come, and -1 when the server does not have them.
/// With a `!` at the end the browser only keeps them for later, after all that the game needs now.
export function partLength(name) {
    let part = parts.get(name);
    if (!part) {
        const [, path, at, size, later] = name.match(/^(.*)#(\d+)\+(\d+)(!?)$/);
        part = { name, path, at: Number(at), size: Number(size), only: later === "!", bytes: undefined };
        part.here = new Promise((then) => { part.came = then; });
        parts.set(name, part);
        const first = part.only ? -1 : row.findIndex(({ only }) => only);
        row.splice(first < 0 ? row.length : first, 0, part);
        work();
    }
    clearTimeout(part.going);
    return part.bytes === undefined ? -2 : part.bytes === null ? -1 : part.bytes.length;
}

/// The bytes go to the game, and the page forgets them a moment later: the corners and the pictures of a small model can lie in the same part.
export function takePart(name) {
    const part = parts.get(name);
    clearTimeout(part.going);
    part.going = setTimeout(() => parts.delete(name), KEEP);
    return part.bytes;
}

export function listLaters(text) {
    for (const line of text.split("\n")) {
        const [path, place, size, turn, stored] = line.split("\t");
        if (!size) continue;
        const later = { place, size: Number(size), turn: turn ? Number(turn) : -1, stored: Number(stored || size) };
        laters.set(path, later);
        if (stored) packed.add(partOf(later));
    }
    const soon = [...laters.values()].filter(({ turn }) => turn >= 0).sort((one, other) => one.turn - other.turn);
    for (const later of soon) partLength(partOf(later));
    return laters;
}

/// The part of the files that come at once which is here, from 0 to 1.
export function soonHere() {
    const soon = [...laters.values()].filter(({ turn }) => turn >= 0);
    const size = (all) => all.reduce((sum, { stored }) => sum + stored, 0);
    const missing = soon.filter((later) => parts.has(partOf(later)) && parts.get(partOf(later)).bytes === undefined);
    return 1 - size(missing) / Math.max(size(soon), 1);
}

/// The packed files, for a browser that cannot let a program wait: they are there before the game starts.
export const bringPacked = () => Promise.all([...laters].filter(([, later]) => packed.has(partOf(later))).map(async ([path, later]) => {
    await parts.get(partOf(later)).here;
    return [path, takeLater(path)];
}));

const partOf = ({ place, stored }) => `${place}#0+${stored}`;
const NOT_HERE = -3;

/// Like `partLength` for a whole file. `wanted` sends for it, and it is -3 while nobody did.
export function laterLength(path, wanted) {
    const name = partOf(laters.get(path));
    return wanted ? partLength(name) : (parts.get(name)?.bytes?.length ?? NOT_HERE);
}

export const takeLater = (path) => takePart(partOf(laters.get(path)));

/// A file that the game needs at once goes before all others.
export async function bringLater(path) {
    const name = partOf(laters.get(path));
    partLength(name);
    const part = parts.get(name);
    if (row.includes(part)) {
        row.splice(row.indexOf(part), 1);
        row.unshift(part);
    }
    await part.here;
}

/// The same for a browser that cannot let a program wait: the page stands still until the file is there.
export function bringLaterStanding(path) {
    const later = laters.get(path);
    const ask = new XMLHttpRequest();
    ask.open("GET", later.place, false);
    ask.overrideMimeType("text/plain; charset=x-user-defined");
    ask.send();
    if (ask.status === 200) parts.set(partOf(later), { bytes: Uint8Array.from(ask.responseText, (letter) => letter.charCodeAt(0) & 255) });
}
