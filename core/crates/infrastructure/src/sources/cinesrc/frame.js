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
const heightOf = (button) => /^\d{3,4}p$/.test(nameOf(button)) ? parseInt(nameOf(button), 10) : 0;
const languageOf = (button) => {
const flag = button.querySelector("img[alt]");
return flag && codeOf(flag.alt) ? flag.alt : "";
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
setInterval(() => {
const all = buttons();
openMenu(all);
report("qualities", [...new Set(all.map(heightOf).filter((height) => height > 0))]);
report("tracks", [...new Set(all.map(languageOf).filter(Boolean))].map((label) => ({ label, language: codeOf(label) })));
}, 700);
window.addEventListener("message", (event) => {
if (event.source !== window.parent || event.origin !== app) return;
const wish = event.data;
if (!wish || wish.player !== "kolektaku") return;
if ("quality" in wish) {
const match = buttons().find((button) => wish.quality ? heightOf(button) === wish.quality : nameOf(button).startsWith("AutoCurrently"));
if (match) match.click();
}
if (wish.subtitle) {
const match = buttons().find((button) => languageOf(button) === wish.subtitle);
if (match) match.click();
}
});
})();
