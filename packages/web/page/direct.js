// Direct connections to the other players of a room of `lobby` (WebRTC). The server says with whom and carries the first words. `packages/lobby/direct.blood` chooses the way of each line and checks what comes.
// The same limits as those of the server for one player (`servers/gate/limits.blood`), in bytes and milliseconds.
const EACH_SECOND = 64 * 1024, AT_ONCE = 128 * 1024, COST_OF_LINE = 64, MOST_FLOOD = 10000;
/// A line of a match has at most 4,096 letters, and two numbers stand before it.
const LONGEST = 4096 + 42;
const MOST_WAITING = 65536;

// All that a browser must know of the other one. It is made here, so nobody else can write anything into it.
const description = (type, [name, password, print]) => ({
    type,
    sdp: `${["v=0", "o=- 1 1 IN IP4 0.0.0.0", "s=-", "t=0 0", "a=group:BUNDLE 0", "m=application 9 UDP/DTLS/SCTP webrtc-datachannel", "c=IN IP4 0.0.0.0", "a=mid:0", `a=ice-ufrag:${name}`, `a=ice-pwd:${password}`, "a=ice-options:trickle",
        `a=fingerprint:sha-256 ${print.match(/../g).join(":")}`, `a=setup:${type === "offer" ? "actpass" : "active"}`, "a=sctp-port:5000", `a=max-message-size:${LONGEST}`].join("\r\n")}\r\n`,
});
const secrets = (sdp) => [/^a=ice-ufrag:(.+)$/m, /^a=ice-pwd:(.+)$/m, /^a=fingerprint:sha-256 (.+)$/mi].map((find) => sdp.match(find)[1].trim().replaceAll(":", "")).join(" ");

export const directWays = (tellGame, tellServer, host) => {
    const pipes = new Map();
    let agreed = false;

    const close = (seat) => {
        const pipe = pipes.get(seat);
        if (!pipe) return;
        pipes.delete(seat);
        pipe.line.close();
        if (pipe.up) tellGame(`direct down ${seat}`);
    };
    const closeAll = () => [...pipes.keys()].forEach(close);

    const hear = (pipe, data) => {
        const now = performance.now();
        pipe.left = Math.min(pipe.left + (now - pipe.heard) * EACH_SECOND / 1000, AT_ONCE);
        pipe.heard = now;
        // A line of the game is never so long, and never has an end inside.
        if (typeof data !== "string" || data.length > LONGEST || /[\r\n]/.test(data)) return close(pipe.seat);
        if (pipe.left < data.length + COST_OF_LINE) {
            pipe.flood ??= now;
            if (now - pipe.flood > MOST_FLOOD) close(pipe.seat);
            return;
        }
        if (pipe.left > AT_ONCE / 2) pipe.flood = null;
        pipe.left -= data.length + COST_OF_LINE;
        tellGame(`direct heard ${pipe.seat} ${data}`);
    };

    const begin = (seat, number, role, stun) => {
        close(seat);
        if (!agreed) return;
        const [port, name = host] = stun.split(":").reverse();
        const line = new RTCPeerConnection({ iceServers: stun === "-" ? [] : [{ urls: `stun:${name}:${port}` }] });
        const channel = line.createDataChannel("peers", { negotiated: true, id: 1, ordered: false, maxRetransmits: 0 });
        const pipe = { seat, number, line, channel, up: false, left: AT_ONCE, heard: performance.now(), flood: null, work: Promise.resolve() };
        pipes.set(seat, pipe);
        const lives = () => pipes.get(seat) === pipe;
        const say = (words) => { if (lives()) tellServer(`direct to ${seat} ${number} ${words}`); };
        // One step after the other: an address counts only after the description that it belongs to.
        pipe.next = (step) => { pipe.work = pipe.work.then(() => lives() && step()).catch(() => { if (lives()) close(seat); }); };
        channel.onopen = () => { if (lives()) { pipe.up = true; tellGame(`direct up ${seat}`); } };
        channel.onmessage = ({ data }) => { if (lives()) hear(pipe, data); };
        channel.onclose = () => { if (lives()) close(seat); };
        line.onconnectionstatechange = () => { if (lives() && line.connectionState === "failed") close(seat); };
        const own = async (made) => {
            const told = [];
            let tell = (words) => told.push(words);
            let done = false;
            line.onicecandidate = ({ candidate }) => {
                const [, , protocol, , address, at] = candidate?.candidate?.split(" ") ?? [];
                if (!protocol) return;
                if (!done) return protocol.toLowerCase() === "udp" ? tell(`at ${address} ${at}`) : undefined;
                // The network of this computer changed, so nobody knows by which way it goes out now.
                tell("unsure");
                close(seat);
            };
            // One way out of this computer got no answer, so it may be one past a VPN. The server answers only over IPv4, so a question over IPv6 has none.
            line.onicecandidateerror = ({ address }) => {
                if (address?.includes(":")) return;
                tell("unsure");
                if (tell === say) close(seat);
            };
            line.onicegatheringstatechange = () => {
                if (line.iceGatheringState !== "complete" || done) return;
                done = true;
                tell("done");
            };
            await line.setLocalDescription(made);
            say(`self ${secrets(line.localDescription.sdp)}`);
            told.forEach(say);
            tell = say;
        };
        let known = 0;
        pipe.learn = (words) => pipe.next(async () => {
            if (words[0] === "self") {
                await line.setRemoteDescription(description(role === "offer" ? "answer" : "offer", words.slice(1)));
                if (role === "answer") await own(await line.createAnswer());
            } else await line.addIceCandidate({ candidate: `candidate:${++known} 1 udp ${2130706431 - known} ${words[1]} ${words[2]} typ host`, sdpMid: "0" });
        });
        if (role === "offer") pipe.next(async () => own(await line.createOffer()));
    };

    return {
        can: "RTCPeerConnection" in globalThis,
        closeAll,
        /// A line of the server that is not for the game.
        hear(text) {
            const [, what, seat, number, ...words] = text.split(" ");
            if (what === "begin") begin(seat, number, ...words);
            const pipe = pipes.get(seat);
            if (pipe?.number !== number) return;
            if (what === "from") pipe.learn(words);
            if (what === "end") close(seat);
        },
        /// Sees each line of the game. True when it is not for the server.
        takes(text) {
            const [head, what, seat] = text.split(" ", 3);
            // Without the server too, nobody stays connected whom the player does not want any more.
            if (head === "lobby" && (what === "block" || what === "report")) close(seat);
            if (head !== "direct") return false;
            if (what === "on" || what === "off") agreed = what === "on";
            if (what === "off") closeAll();
            if (what !== "send") return false;
            const channel = pipes.get(seat)?.channel;
            if (channel?.readyState === "open" && channel.bufferedAmount < MOST_WAITING) channel.send(text.slice(`direct send ${seat} `.length));
            return true;
        },
    };
};
