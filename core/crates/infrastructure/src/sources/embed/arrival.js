(() => {
const frame = document.getElementById("player");
let arrived = false;
frame.style.visibility = "hidden";
window.addEventListener("message", (event) => {
if (event.source !== frame.contentWindow || event.origin !== "{{origin}}") return;
arrived = true;
frame.style.visibility = "visible";
});
frame.addEventListener("load", () => {
if (!frame.getAttribute("src")) return;
setTimeout(() => {
if (!arrived) window.flutter_inappwebview.callHandler("embed", "error", 0, 0);
}, 4000);
});
})();
