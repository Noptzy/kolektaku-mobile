(() => {
const app = "https://app.kolektaku.mobile";
const codes = ["id", "en", "ms", "ja", "ko", "zh", "ar", "th", "vi", "fil", "es", "pt", "fr", "de", "ru", "hi", "tr", "it", "nl", "pl"];
const spoken = new Intl.DisplayNames(["en"], { type: "language" });
const codeOf = (label) => codes.find((code) => spoken.of(code) === label) || "";
const dress = () => {
const style = document.createElement("style");
style.textContent = "body *{visibility:hidden!important}video{visibility:visible!important}video::-webkit-media-text-track-container{display:none!important}";
document.documentElement.append(style);
};
if (document.documentElement) dress();
else document.addEventListener("DOMContentLoaded", dress);
const buttons = () => Array.from(document.querySelectorAll("button"));
const nameOf = (button) => (button.textContent || "").trim();
const wide = { "8K": 4320, "4K": 2160, "2K": 1440 };
const heightOf = (button) => /^\d{3,4}p$/.test(nameOf(button)) ? parseInt(nameOf(button), 10) : wide[nameOf(button)] || 0;
const languageOf = (button) => {
const flag = button.querySelector("img[alt]");
return flag && codeOf(flag.alt) ? flag.alt : "";
};
const voiceOf = (button) => {
const flag = button.querySelector("img[alt]");
return flag && /^[a-z]{2,3}$/.test(flag.alt) ? flag.alt : "";
};
const spokenNow = (all) => {
const row = all.map(nameOf).find((name) => /^Audio./.test(name));
return row ? row.slice(5) : "";
};
let voice = "";
let voicedAt = 0;
const keepVoice = (all) => {
const match = all.find((button) => voiceOf(button) === voice);
if (!voice || !match || Date.now() - voicedAt < 4000 || spokenNow(all) === spoken.of(voice)) return;
voicedAt = Date.now();
match.click();
};
const voicesIn = (all) => {
const now = spokenNow(all);
const found = [...new Set(all.map(voiceOf).filter(Boolean))].map((language) => ({ language, on: spoken.of(language) === now }));
return found.length === 0 && now ? [{ language: "und", on: true }] : found;
};
const known = {};
const report = (event, items) => {
const now = JSON.stringify(items);
if (items.length === 0 || known[event] === now) return;
known[event] = now;
window.parent.postMessage({ player: "kolektaku", event, items }, app);
};
let openedAt = 0;
const openMenu = (all) => {
const video = document.querySelector("video");
if (!video || video.readyState < 2 || Date.now() - openedAt < 3000) return;
if (all.some((button) => heightOf(button) > 0 || languageOf(button))) return;
const menu = all.find((button) => button.getAttribute("aria-label") === "Player settings");
if (!menu) return;
openedAt = Date.now();
menu.click();
};
const patience = 2500;
const enough = 0.6;
let wished = "";
let step = -1;
let actedAt = 0;
let before = null;
let best = null;
const cuesOf = () => {
const video = document.querySelector("video");
const track = video && Array.from(video.textTracks).find((one) => one.label === wished && one.cues && one.cues.length > 0);
return track ? track.cues : null;
};
const endOf = (cues) => Math.max(...Array.from(cues).slice(-20).map((cue) => cue.endTime));
const isWhole = (cues) => {
const length = document.querySelector("video").duration;
return !Number.isFinite(length) || endOf(cues) >= length * enough;
};
const rankOf = (button) => nameOf(button).endsWith("Built-in") ? 0 : nameOf(button).includes("(SDH)") ? 2 : 1;
const choicesOf = (all) => all
.filter((button) => !button.getAttribute("aria-label") && nameOf(button).startsWith(wished))
.filter((button) => button.parentElement.querySelector('[aria-label="Like this subtitle"]'))
.sort((one, other) => rankOf(one) - rankOf(other));
const settle = () => {
wished = "";
window.kolektakuPicking = false;
};
const press = (button) => {
const cues = cuesOf();
before = cues && cues[0];
actedAt = Date.now();
button.click();
};
const ask = (label) => {
if (wished === label) return;
wished = label;
step = -1;
actedAt = 0;
best = null;
const cues = cuesOf();
if (cues && isWhole(cues)) return settle();
window.kolektakuPicking = true;
};
const openLanguage = (all) => {
const match = all.find((button) => languageOf(button) === wished);
if (!match || Date.now() - actedAt < patience) return;
press(match);
if (!/\d$/.test(nameOf(match))) settle();
};
const lines = window.kolektakuLines;
const poor = new Set();
const lengthOf = async () => {
for (let tries = 0; tries < 40; tries += 1) {
const video = document.querySelector("video");
if (video && Number.isFinite(video.duration) && video.duration > 0) return video.duration;
await new Promise((done) => setTimeout(done, 250));
}
return NaN;
};
const found = {};
const deliver = async (label) => {
const code = codeOf(label);
found[code] = found[code] || lines.best(code, lengthOf);
const answer = await found[code];
if (!answer) return ask(label);
if (!answer.fits && code !== "en" && lines.codes().includes("en")) poor.add(code);
window.parent.postMessage({ player: "kolektaku", event: "lines", label, lines: answer.lines }, app);
};
const speak = (all) => {
if (!wished) return;
const choices = choicesOf(all);
if (choices.length === 0) return openLanguage(all);
const cues = step < 0 ? null : cuesOf();
const fresh = cues && cues[0] !== before;
if (fresh && isWhole(cues)) return settle();
if (fresh && (!best || endOf(cues) > best.end)) best = { step, end: endOf(cues) };
if (step >= 0 && !fresh && Date.now() - actedAt < patience) return;
step += 1;
if (step < choices.length) return press(choices[step]);
if (best && choices[best.step]) press(choices[best.step]);
settle();
};
setInterval(() => {
if (wished) speak(buttons());
}, 250);
setInterval(() => {
const all = buttons();
openMenu(all);
keepVoice(all);
report("voices", voicesIn(all));
report("qualities", [...new Set(all.map(heightOf).filter((height) => height > 0))]);
const heard = codes.filter((code) => lines.codes().includes(code) && !poor.has(code)).map((code) => spoken.of(code));
const labels = heard.length > 0 ? heard : [...new Set(all.map(languageOf).filter(Boolean))];
report("tracks", labels.map((label) => ({ label, language: codeOf(label) })));
}, 700);
window.addEventListener("message", (event) => {
if (event.source !== window.parent || event.origin !== app) return;
const wish = event.data;
if (!wish || wish.player !== "kolektaku") return;
if (wish.voice) {
voice = wish.voice;
voicedAt = 0;
keepVoice(buttons());
}
if ("quality" in wish) {
const match = buttons().find((button) => wish.quality ? heightOf(button) === wish.quality : nameOf(button).startsWith("AutoCurrently"));
if (match) match.click();
}
if (wish.subtitle && lines.codes().includes(codeOf(wish.subtitle))) {
window.kolektakuPicking = true;
deliver(wish.subtitle);
} else if (wish.subtitle) {
ask(wish.subtitle);
speak(buttons());
}
});
})();
