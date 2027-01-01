(() => {
const app = "https://app.kolektaku.mobile";
const voice = window.kolektakuVoice;
const { pace, loud } = voice;
const close = { reach: 12, farthest: 9, spoken: 16, clear: 0.2, apart: 0.5 };
const wide = { reach: 78, farthest: 75, spoken: 40, clear: 0.2, apart: 0.5 };
const sampled = { reach: 78, farthest: 75, spoken: 5, clear: 0.3, apart: 0.65 };
const leastSpots = 3;
const longestGap = 10;
const around = 10 * pace;
const leastRun = 8 * pace;
const longestCue = 6;
const apartBy = 10 * pace;
const near = 0.3;
const worth = 0.35;
const better = { lost: 1.2, fitting: 1.5 };
const atOnce = 4;
let wanted = null;
let samples = [];
const levelled = ({ from, to, values }) => {
const sums = [0];
for (const value of values) sums.push(sums[sums.length - 1] + value);
const flat = values.map((value, at) => {
const [less, more] = [Math.max(0, at - around), Math.min(values.length, at + around)];
return value - (sums[more] - sums[less]) / (more - less);
});
const spread = Math.sqrt(flat.reduce((sum, value) => sum + value * value, 0) / flat.length) || 1;
return { from, to, values: flat.map((value) => Math.max(-2, Math.min(2, value / spread))) };
};
const runsIn = (loud) => {
const found = [];
for (const slot of [...loud.keys()].sort((one, other) => one - other)) {
const last = found[found.length - 1];
if (last && slot - last.to <= longestGap) {
for (let gap = last.to + 1; gap < slot; gap += 1) last.values.push(last.values[last.values.length - 1]);
last.values.push(loud.get(slot));
last.to = slot;
} else found.push({ from: slot, to: slot, values: [loud.get(slot)] });
}
return found.filter((run) => run.values.length >= leastRun).map(levelled);
};
const heard = () => {
const now = runsIn(loud);
const fresh = samples.filter((one) => now.every((run) => one.to < run.from || one.from > run.to));
return [...fresh, ...now];
};
const spokenSlots = (lines) => {
const slots = new Uint8Array(Math.ceil((lines[lines.length - 1][1] + 2 * wide.reach) * pace) + 1);
for (const [from, to] of lines) slots.fill(1, Math.max(0, Math.round(from * pace)), Math.round(Math.min(to, from + longestCue) * pace));
return slots;
};
const matchAt = (parts, slots, move) => {
let [sum, size] = [0, 0];
for (const { from, values } of parts) {
let [said, both, all] = [0, 0, 0];
for (let at = 0; at < values.length; at += 1) {
all += values[at];
if (slots[from + at - move] !== 1) continue;
said += 1;
both += values[at];
}
const share = said / values.length;
const spread = Math.sqrt(share * (1 - share));
if (spread >= 0.05) sum += (both - share * all) / spread;
size += values.length;
}
return size ? sum / size : 0;
};
const guess = (parts, { lines, slots }, center, { reach, farthest, spoken, clear, apart }) => {
const told = lines.filter(([from]) => parts.some((part) => from * pace > part.from && from * pace < part.to)).length;
if (told < spoken) return null;
const middle = Math.round(center * pace);
const scan = (from, to, step) => {
const scores = [];
for (let move = from; move <= to; move += step) scores.push([move / pace, matchAt(parts, slots, move)]);
return scores;
};
const best = (scores) => scores.reduce((top, one) => one[1] > top[1] ? one : top);
const rough = scan(middle - reach * pace, middle + reach * pace, 4);
const around = Math.round(best(rough)[0] * pace);
const [by, score] = best(scan(around - 3, around + 3, 1));
const rival = Math.max(...rough.filter((one) => Math.abs(one[0] - by) > 1.2).map((one) => one[1]));
return score >= clear && rival <= score * apart && Math.abs(by - center) <= farthest ? { by, score } : null;
};
const agreed = (version, by) => {
const front = voice.front();
const { last } = version;
if (!last || Math.abs(last.by - by) > near) version.last = { by, front };
else if (Math.abs(front - last.front) >= apartBy) return true;
return false;
};
const settle = (pick, by) => {
for (const version of wanted.versions) version.last = null;
Object.assign(wanted, { pick, by });
wanted.tell(by, pick);
};
const stay = (parts) => {
const { versions, pick, by } = wanted;
const now = versions[pick];
let found = guess(parts, now, by, close);
if (!found && Math.abs(voice.front() - wanted.searched) >= apartBy) {
wanted.searched = voice.front();
found = guess(parts, now, by, wide);
}
if (!found) return better.lost;
if (Math.abs(found.by - by) < worth) now.last = null;
else if (agreed(now, found.by)) settle(pick, found.by);
return better.fitting;
};
const consider = (parts, least, at, reach) => {
const other = wanted.versions[at];
const found = guess(parts, other, 0, reach);
if (!found) return false;
if (found.score < least) other.last = null;
else if (agreed(other, found.by)) settle(at, found.by);
return true;
};
const compare = (parts, margin) => {
const { versions, pick, by } = wanted;
const others = versions.map((_, at) => at).filter((at) => at !== pick);
if (others.length === 0) return;
const least = margin * matchAt(parts, versions[pick].slots, Math.round(by * pace));
wanted.turn += 1;
for (let step = 0; step < Math.min(atOnce, others.length); step += 1) {
const at = others[(wanted.turn * atOnce + step) % others.length];
consider(parts, least, at, close);
if (wanted.pick !== pick) return;
}
consider(parts, least, others[wanted.turn % others.length], wide);
};
voice.changed = () => {
if (!wanted) return;
const parts = heard();
compare(parts, stay(parts));
};
const place = () => {
if (!wanted) return false;
const { versions, pick, by } = wanted;
const order = [pick, ...versions.keys()].filter((at, turn, all) => all.indexOf(at) === turn);
for (const at of order) {
const found = guess(samples, versions[at], 0, sampled);
if (!found) continue;
const fits = at === pick && Math.abs(found.by - by) < worth;
if (!fits && samples.length < leastSpots) return false;
if (!fits) settle(at, found.by);
return true;
}
return false;
};
const sample = (levels) => {
samples = [...samples, ...runsIn(levels)];
return place();
};
const prepared = (versions) => versions.filter((lines) => lines.length > 0).map((lines) => ({ lines, slots: spokenSlots(lines), last: null }));
const follow = ({ versions, by = 0, pick = 0 }, tell) => {
const ready = prepared(versions);
wanted = ready.length > 0 ? { versions: ready, tell, pick: Math.min(pick, ready.length - 1), by, turn: 0, searched: -Infinity } : null;
place();
voice.changed();
window.kolektakuScout.scout(versions[0] || [], sample);
};
window.kolektakuEars = { follow };
window.addEventListener("message", (event) => {
if (event.source !== window.parent || event.origin !== app) return;
if (!event.data || event.data.player !== "kolektaku" || !event.data.follow) return;
const { label } = event.data.follow;
follow(event.data.follow, (by, pick) => window.parent.postMessage({ player: "kolektaku", event: "shift", label, by, pick }, app));
});
})();
