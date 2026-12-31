(() => {
const app = "https://app.kolektaku.mobile";
const steps = { original: 1, bright: 1.45, brighter: 2.2 };
const lifted = 1.9;
let light = "auto";
let seen = "";
let deep = false;
const isDeep = (video) => {
try {
const still = new VideoFrame(video);
const transfer = still.colorSpace.transfer;
still.close();
return transfer === "pq" || transfer === "hlg";
} catch {
return false;
}
};
const shine = () => {
const video = document.querySelector("video");
if (!video || video.readyState < 2) return;
const now = [video.currentSrc, video.videoWidth].join("|");
if (now !== seen) {
seen = now;
deep = isDeep(video);
if (deep) window.top.postMessage({ player: "kolektaku", event: "deep" }, app);
}
const factor = steps[light] || (deep ? lifted : 1);
const wanted = factor === 1 ? "" : `brightness(${factor})`;
if (video.style.filter !== wanted) video.style.filter = wanted;
};
setInterval(shine, 500);
window.addEventListener("message", (event) => {
const wish = event.data;
const known = event.origin === app || event.source === window.parent;
if (!known || !wish || wish.player !== "kolektaku" || typeof wish.light !== "string") return;
light = wish.light;
shine();
for (let one = 0; one < window.frames.length; one += 1) window.frames[one].postMessage(wish, "*");
});
})();
