(() => {
const app = "https://app.kolektaku.mobile";
const dress = () => {
const style = document.createElement("style");
style.textContent = "body *{visibility:hidden!important}video{visibility:visible!important}";
document.documentElement.append(style);
};
if (document.documentElement) dress();
else document.addEventListener("DOMContentLoaded", dress);
const player = () => {
let found = null;
const box = document.querySelector("[data-media-player]");
if (box) box.dispatchEvent(new CustomEvent("find-media-player", { detail: (one) => { found = one; } }));
return found;
};
window.kolektakuReel = () => {
const one = player();
return one && one.provider ? one.provider.instance : null;
};
const qualities = () => {
const one = player();
return one && one.qualities ? Array.from(one.qualities) : [];
};
const heightOf = (quality) => Math.max(quality.height || 0, Math.round((quality.width || 0) * 9 / 16));
let wanted = null;
let chosenAt = 0;
const choose = () => {
chosenAt = Date.now();
const match = qualities().find((quality) => heightOf(quality) === wanted);
if (match) match.selected = true;
else if (player()) player().qualities.autoSelect();
};
const keep = () => {
if (wanted === null || Date.now() - chosenAt < 5000) return;
const list = qualities();
if (!list.some((quality) => heightOf(quality) === wanted)) return;
if (list.some((quality) => quality.selected && heightOf(quality) === wanted)) return;
choose();
};
const languageOf = (track) => {
try {
return new Intl.Locale(track.language).language;
} catch {
return "";
}
};
const voices = () => {
const one = player();
return one && one.audioTracks ? Array.from(one.audioTracks).filter(languageOf) : [];
};
let voice = "";
let told = "[]";
const speak = () => {
const all = voices();
const match = all.find((track) => languageOf(track) === voice);
if (match && !all.some((track) => track.selected && languageOf(track) === voice)) match.selected = true;
const found = [...new Set(all.map(languageOf))].map((language) => ({ language, on: all.some((track) => track.selected && languageOf(track) === language) }));
const now = JSON.stringify(found);
if (now === told) return;
told = now;
window.parent.postMessage({ player: "kolektaku", event: "voices", voices: found }, app);
};
let known = "[]";
setInterval(() => {
keep();
speak();
const heights = [...new Set(qualities().map(heightOf))].filter((height) => height > 0);
const now = JSON.stringify(heights);
if (now === known) return;
known = now;
if (wanted !== null) choose();
window.parent.postMessage({ player: "kolektaku", event: "qualities", heights }, app);
}, 500);
let rate = 1;
const apply = () => {
const video = document.querySelector("video");
if (video && video.playbackRate !== rate) video.playbackRate = rate;
};
window.addEventListener("message", (event) => {
if (event.source !== window.parent || event.origin !== app) return;
if (!event.data || event.data.player !== "kolektaku") return;
if (typeof event.data.rate === "number") {
rate = event.data.rate;
apply();
}
if (event.data.voice) {
voice = event.data.voice;
speak();
}
if ("quality" in event.data) {
wanted = event.data.quality;
choose();
}
});
document.addEventListener("playing", apply, true);
})();
