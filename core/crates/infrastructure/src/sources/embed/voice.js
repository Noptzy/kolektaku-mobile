(() => {
const pace = 20;
const rate = 8000;
const hop = rate / pace;
const memory = 300 * pace;
const loud = new Map();
const waiting = [];
let init = null;
let [busy, front] = [false, 0];
const nameAt = (view, at) => String.fromCharCode(view.getUint8(at), view.getUint8(at + 1), view.getUint8(at + 2), view.getUint8(at + 3));
const boxesIn = (view, from, to) => {
const found = [];
let at = from;
while (at + 8 <= to) {
const size = view.getUint32(at) === 1 ? Number(view.getBigUint64(at + 8)) : view.getUint32(at) || to - at;
if (size < 8) break;
found.push({ name: nameAt(view, at + 4), from: at + (view.getUint32(at) === 1 ? 16 : 8), to: Math.min(at + size, to) });
at += size;
}
return found;
};
const inside = (view, box, name) => box ? boxesIn(view, box.from, box.to).filter((one) => one.name === name) : [];
const soundTrackOf = (view) => {
const moov = boxesIn(view, 0, view.byteLength).find((box) => box.name === "moov");
for (const trak of inside(view, moov, "trak")) {
const [mdia] = inside(view, trak, "mdia");
const [hdlr] = inside(view, mdia, "hdlr");
const [mdhd] = inside(view, mdia, "mdhd");
const [tkhd] = inside(view, trak, "tkhd");
if (!hdlr || !mdhd || !tkhd || nameAt(view, hdlr.from + 8) !== "soun") continue;
return {
id: view.getUint32(tkhd.from + (view.getUint8(tkhd.from) === 1 ? 20 : 12)),
scale: view.getUint32(mdhd.from + (view.getUint8(mdhd.from) === 1 ? 20 : 12)),
};
}
return null;
};
const startOf = (view, track) => {
for (const moof of boxesIn(view, 0, view.byteLength).filter((box) => box.name === "moof")) {
for (const traf of inside(view, moof, "traf")) {
const [tfhd] = inside(view, traf, "tfhd");
const [tfdt] = inside(view, traf, "tfdt");
if (!tfhd || !tfdt || view.getUint32(tfhd.from + 4) !== track.id) continue;
const time = view.getUint8(tfdt.from) === 1 ? Number(view.getBigUint64(tfdt.from + 4)) : view.getUint32(tfdt.from + 4);
return time / track.scale;
}
}
return NaN;
};
const voiceOf = (sound) => {
if (sound.numberOfChannels > 5) return sound.getChannelData(2);
const [left, right] = [sound.getChannelData(0), sound.getChannelData(Math.min(1, sound.numberOfChannels - 1))];
return left.map((value, at) => (value + right[at]) / 2);
};
const levelsOf = (sound) => {
const voice = voiceOf(sound);
const power = new Float64Array(voice.length + 1);
for (let at = 0, low = 0; at < voice.length; at += 1) {
low += (voice[at] - (voice[at - hop / 20] || 0)) / (hop / 20);
power[at + 1] = power[at] + (voice[at] - low) ** 2;
}
const levels = [];
for (let step = 0; (step + 2) * hop <= voice.length; step += 1) {
levels.push(Math.log10(1e-7 + (power[(step + 2) * hop] - power[step * hop]) / (2 * hop)));
}
return levels;
};
const remember = (sound, start) => {
const first = Math.round(start * pace) + 1;
levelsOf(sound).forEach((level, step) => loud.set(first + step, level));
front = first;
for (const slot of loud.keys()) if (Math.abs(slot - front) > memory) loud.delete(slot);
};
const decoded = (head, piece) => {
const whole = new Uint8Array(head.length + piece.length);
whole.set(head);
whole.set(piece, head.length);
return new OfflineAudioContext(1, 1, rate).decodeAudioData(whole.buffer);
};
const listen = async () => {
if (busy) return;
busy = true;
while (waiting.length > 0) {
const { head, track, piece, offset } = waiting.shift();
try {
const start = startOf(new DataView(piece.buffer), track) + offset;
const sound = await decoded(head, piece);
if (Number.isFinite(start)) remember(sound, start);
} catch {
continue;
}
window.kolektakuVoice.changed();
await new Promise((done) => setTimeout(done, 60));
}
busy = false;
};
const heard = (buffer, data) => {
const bytes = ArrayBuffer.isView(data) ? new Uint8Array(data.buffer, data.byteOffset, data.byteLength) : new Uint8Array(data);
if (bytes.length < 16) return;
const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
if (boxesIn(view, 0, bytes.length).some((box) => box.name === "moov")) {
const track = soundTrackOf(view);
if (track) init = { head: bytes.slice(), track, buffer };
} else if (init && init.buffer === buffer) {
waiting.push({ ...init, piece: bytes.slice(), offset: buffer.timestampOffset });
if (waiting.length > 6) waiting.shift();
listen();
}
};
const append = SourceBuffer.prototype.appendBuffer;
SourceBuffer.prototype.appendBuffer = function (data) {
try {
heard(this, data);
} catch {
init = null;
}
return append.call(this, data);
};
window.kolektakuVoice = { pace, loud, levelsOf, decoded, front: () => front, changed: () => {} };
})();
