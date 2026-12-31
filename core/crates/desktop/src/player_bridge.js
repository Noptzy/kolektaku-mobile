(() => {
const own = location.origin;
window.flutter_inappwebview = {
callHandler: (name, ...values) => window.parent.postMessage({ from: "player", values }, own),
};
window.addEventListener("message", (event) => {
if (event.source !== window.parent || event.origin !== own) return;
const { call, values } = event.data || {};
if (typeof call === "string" && window.embed && Object.hasOwn(window.embed, call)) window.embed[call](...(values || []));
});
window.addEventListener("load", () => window.parent.postMessage({ from: "player", values: ["loaded"] }, own));
})();
