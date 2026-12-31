(() => {
const shaky = /\b(cam|camrip|hdcam|hdts|telesync|telecine|hdtc|ts|tc)\b/i;
const scales = [1, 25 / 23.976, 23.976 / 25, 24 / 23.976, 23.976 / 24];
const most = 8;
const reach = 45;
const steps = 4;
const aligned = 0.5;
const plenty = 50;
const near = 0.4;
const agreed = 0.6;
const creditless = 0.985;
const native = window.fetch;
let list = [];
window.fetch = async (...asked) => {
const answer = await native.apply(window, asked);
const address = String((asked[0] && asked[0].url) || asked[0]);
if (address.includes("/api/subtitles/search") && answer.ok) {
answer.clone().json().then((found) => { list = found.subtitles || []; }).catch(() => {});
}
return answer;
};
const codeOf = (item) => String(item.language || "").split("-")[0].toLowerCase();
const isBuiltIn = (item) => item.source === "builtin";
const isShaky = (item) => shaky.test([item.sourceType, item.release].join(" ").replace(/[._]/g, " "));
const isDialogue = (item) => item.url && !item.forced && !item.isSignsAndSongs && !item.isCommentary;
const isDeaf = (item) => item.isHearingImpaired || /sdh/i.test(item.display || "");
const rankOf = (item) => (isBuiltIn(item) ? 0 : 4) + (isShaky(item) ? 2 : 0) + (isDeaf(item) ? 1 : 0);
const choicesOf = (code) => list
.filter((item) => isDialogue(item) && codeOf(item) === code)
.sort((one, other) => rankOf(one) - rankOf(other))
.slice(0, most);
const secondsOf = (time) => time.trim().split(/\s/)[0].split(":").reduce((sum, part) => sum * 60 + parseFloat(part.replace(",", ".")), 0);
const plain = (rows) => rows.join("\n").replace(/<[^>]*>|\{\\[^}]*\}/g, "").trim();
const parse = (body) => body.replace(/\r/g, "").split(/\n\s*\n/).flatMap((block) => {
const rows = block.split("\n");
const at = rows.findIndex((row) => row.includes("-->"));
if (at < 0) return [];
const [from, to] = rows[at].split("-->").map(secondsOf);
const text = plain(rows.slice(at + 1));
return from >= 0 && to > from && text ? [[from, to, text]] : [];
}).sort((one, other) => one[0] - other[0]);
const fetched = async (item) => {
try {
const answer = await native.call(window, item.url, { signal: AbortSignal.timeout(6000) });
return answer.ok ? parse(await answer.text()) : [];
} catch {
return [];
}
};
const kept = new Map();
const read = (item) => {
if (!kept.has(item.url)) kept.set(item.url, fetched(item));
return kept.get(item.url);
};
const agree = (one, other) => {
const [less, more] = one.length <= other.length ? [one, other] : [other, one];
let at = 0;
let hits = 0;
for (const [start] of less) {
while (at < more.length && more[at][0] < start - near) at += 1;
if (at < more.length && more[at][0] <= start + near) hits += 1;
}
return hits >= less.length * agreed;
};
const mostAgreed = (versions) => versions
.map((lines) => ({ lines, votes: versions.filter((other) => other !== lines && agree(lines, other)).length }))
.sort((one, other) => other.votes - one.votes)
.map(({ lines }) => lines)[0] || [];
const countsOf = (starts, beats, scale) => {
const counts = new Map();
let from = 0;
for (const start of starts) {
const at = start * scale;
while (from < beats.length && beats[from] < at - reach) from += 1;
for (let one = from; one < beats.length && beats[one] <= at + reach; one += 1) {
const slot = Math.round((beats[one] - at) * steps);
counts.set(slot, (counts.get(slot) || 0) + 1);
}
}
return counts;
};
const fitOf = (lines, guide) => {
const starts = lines.map((line) => line[0]);
const beats = guide.map((line) => line[0]);
let best = { share: 0, shift: 0, scale: 1 };
for (const scale of scales) {
const counts = countsOf(starts, beats, scale);
for (const [slot, hits] of counts) {
const [less, more] = [counts.get(slot - 1) || 0, counts.get(slot + 1) || 0];
const share = (less + hits + more) / starts.length;
const shift = (slot + (more - less) / (less + hits + more)) / steps;
if (share > best.share * 1.05) best = { share, shift, scale };
}
if (best.share > 0.7) break;
}
return best;
};
const moved = (lines, { shift, scale }) => lines
.map(([from, to, text]) => [Math.max(0, from * scale + shift), to * scale + shift, text])
.filter((line) => line[1] > 0);
const endOf = (lines) => lines.reduce((last, line) => Math.max(last, line[1]), 0);
const reachOf = (lines, length) => {
if (!Number.isFinite(length) || length <= 0) return 1;
const part = endOf(lines) / length;
return part > 1.04 ? 0.3 : Math.min(1, part / 0.9);
};
const judge = (item, lines, guide, length) => {
if (lines.length < plenty) return null;
if (guide.length < plenty) return { lines, fits: true, score: reachOf(lines, length) * (isShaky(item) ? 0.5 : 1) };
const fit = fitOf(lines, guide);
const fits = fit.share >= aligned;
const placed = fits ? moved(lines, fit) : lines;
return { lines: placed, fits, score: reachOf(placed, length) * (fits ? 0.3 + fit.share : 0.2) };
};
const isCut = async (length) => {
const plainOnes = choicesOf("en").filter((item) => !isShaky(item) && !isDeaf(item));
const versions = (await Promise.all(plainOnes.map(read))).filter((lines) => lines.length >= plenty);
return versions.length > 0 && versions.every((lines) => endOf(lines) > length * creditless);
};
const guideFor = async (code, length) => {
const own = ["en", ""]
.map((wish) => list.find((item) => isBuiltIn(item) && isDialogue(item) && (!wish || codeOf(item) === wish)))
.find(Boolean);
if (own) return read(own);
const cut = choicesOf("en").some(isShaky) && await isCut(length);
const pool = [choicesOf("en"), choicesOf(code)].map((all) => all.filter((item) => isShaky(item) === cut)).find((all) => all.length > 0) || [];
const versions = await Promise.all(pool.map(read));
return mostAgreed(versions.filter((lines) => lines.length >= plenty));
};
const best = async (code, lengthOf) => {
const choices = choicesOf(code);
if (choices.length === 0) return null;
if (isBuiltIn(choices[0])) {
const lines = await read(choices[0]);
if (lines.length >= plenty && reachOf(lines, await lengthOf()) > 0.6) return { lines, fits: true, own: true };
}
const reading = Promise.all(choices.map(read));
const length = await lengthOf();
const [guide, found] = await Promise.all([guideFor(code, length), reading]);
const judged = found.map((lines, one) => judge(choices[one], lines, guide, length)).filter(Boolean);
return judged.sort((one, other) => other.score - one.score)[0] || null;
};
window.kolektakuLines = { codes: () => [...new Set(list.filter(isDialogue).map(codeOf))], best };
})();
