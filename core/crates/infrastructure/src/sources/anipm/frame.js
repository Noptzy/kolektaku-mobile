(() => {
const outer = window.parent === window.top;
const dress = () => {
const style = document.createElement("style");
style.textContent = `body *{visibility:hidden!important}${outer ? "iframe[src*='/embed/']" : "video"}{visibility:visible!important}video::-webkit-media-text-track-container{display:none!important}`;
document.documentElement.append(style);
};
if (document.documentElement) dress();
else document.addEventListener("DOMContentLoaded", dress);
})();
