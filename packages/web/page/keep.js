const STORE = "files";
const AREA = `${location.pathname}|`;
/// Beside each file lies when it was written: no file of a game has a # in its name.
const WRITTEN = "#written";

const done = (request) => new Promise((then, stop) => {
    request.onsuccess = () => then(request.result);
    request.onerror = () => stop(request.error);
});

function open() {
    const request = indexedDB.open("bloodbit", 1);
    request.onupgradeneeded = () => request.result.createObjectStore(STORE);
    return done(request);
}

/// What the game of this page wrote before, and in `times` when. A browser that keeps nothing (a private window) gives nothing.
export async function keptFiles(times) {
    try {
        const store = (await open()).transaction(STORE).objectStore(STORE);
        const mine = IDBKeyRange.bound(AREA, `${AREA}\uffff`);
        const [keys, values] = await Promise.all([done(store.getAllKeys(mine)), done(store.getAll(mine))]);
        const all = keys.map((key, i) => [key.slice(AREA.length), values[i]]);
        for (const [path, time] of all) if (path.endsWith(WRITTEN)) times.set(path.slice(0, -WRITTEN.length), time);
        return all.filter(([path]) => !path.endsWith(WRITTEN));
    } catch (error) {
        console.log(`The browser keeps no saved games: ${error.message}`);
        return [];
    }
}

export async function keepFile(path, bytes, time) {
    try {
        const store = (await open()).transaction(STORE, "readwrite").objectStore(STORE);
        store.put(time, AREA + path + WRITTEN);
        await done(store.put(bytes, AREA + path));
    } catch (error) {
        console.log(`The browser did not save the game: ${error.message}`);
    }
}

export async function dropFile(path) {
    try {
        const store = (await open()).transaction(STORE, "readwrite").objectStore(STORE);
        store.delete(AREA + path + WRITTEN);
        await done(store.delete(AREA + path));
    } catch (error) {
        console.log(`The browser did not remove the file: ${error.message}`);
    }
}
