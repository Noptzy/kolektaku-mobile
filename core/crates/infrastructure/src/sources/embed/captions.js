(() => {
const app = "https://app.kolektaku.mobile";
let known = "";
let seen = "";
const shown = () => {
const video = document.querySelector("video");
if (!video) return null;
return Array.from(video.textTracks).find((track) => track.mode !== "disabled" && track.cues && track.cues.length > 0);
};
setInterval(() => {
if (window.kolektakuPicking) return;
const track = shown();
if (!track) return;
const now = track.label + "|" + track.cues.length;
if (now !== seen) { seen = now; return; }
if (now === known) return;
known = now;
const lines = Array.from(track.cues).map((cue) => [cue.startTime, cue.endTime, cue.text]);
window.top.postMessage({ player: "kolektaku", event: "lines", label: track.label, lines }, app);
}, 400);
})();
