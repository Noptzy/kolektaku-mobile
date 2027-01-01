(() => {
const voice = window.kolektakuVoice;
const across = 120;
const stride = 20;
const apart = 600;
const length = 16;
const most = 5;
const waits = 60;
let started = false;
const spotsIn = (lines, end) => {
const found = [];
for (let from = stride; from + across < end; from += stride) {
found.push({ at: from + across / 2, told: lines.filter(([start]) => start >= from && start < from + across).length });
}
const spots = [];
for (const { at, told } of found.sort((one, other) => other.told - one.told)) {
if (told > 0 && spots.every((spot) => Math.abs(spot - at) > apart)) spots.push(at);
if (spots.length === most) break;
}
return spots;
};
const isPlain = (piece) => piece.initSegment && piece.initSegment.url && !piece.encrypted && piece.byteRange.length === 0;
const piecesOf = (reel) => {
const spoken = (reel.audioTracks || [])[reel.audioTrack];
const level = spoken && spoken.url ? spoken : (reel.levels || []).find((one) => one.details);
const pieces = level && level.details ? level.details.fragments : [];
return pieces.length > 0 && pieces.every(isPlain) ? pieces : null;
};
const bytesOf = async (address) => {
const answer = await fetch(address, { signal: AbortSignal.timeout(15000) });
if (!answer.ok) throw new Error(String(answer.status));
return new Uint8Array(await answer.arrayBuffer());
};
const ready = async (reelOf) => {
for (let turn = 0; turn < waits; turn += 1) {
const video = document.querySelector("video");
const reel = reelOf();
const pieces = reel && video && video.readyState > 2 ? piecesOf(reel) : null;
if (pieces) return pieces;
await new Promise((done) => setTimeout(done, 500));
}
return null;
};
const hear = async (pieces, spot, heads) => {
const first = pieces.findIndex((piece) => piece.start + piece.duration > spot);
const wanted = pieces.slice(first).filter((piece) => piece.start < spot + length);
const found = new Map();
await Promise.all(wanted.map(async (piece) => {
const address = piece.initSegment.url;
if (!heads.has(address)) heads.set(address, bytesOf(address));
const [head, body] = await Promise.all([heads.get(address), bytesOf(piece.url)]);
const sound = await voice.decoded(head, body);
voice.levelsOf(sound).forEach((level, step) => found.set(Math.round(piece.start * voice.pace) + 1 + step, level));
}));
return found;
};
const scout = async (lines, tell) => {
if (started || !window.kolektakuReel || lines.length === 0) return;
started = true;
const pieces = await ready(window.kolektakuReel);
if (!pieces) return;
const last = pieces[pieces.length - 1];
const heads = new Map();
for (const spot of spotsIn(lines, Math.min(lines[lines.length - 1][1], last.start))) {
try {
if (tell(await hear(pieces, spot, heads))) return;
} catch {
return;
}
}
};
window.kolektakuScout = { scout };
})();
