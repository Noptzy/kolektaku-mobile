const quietPage = '''
(() => {
const refuse = () => Promise.reject(new DOMException("Refused", "NotAllowedError"));
const answers = [
[window.StorageManager, "persist", () => Promise.resolve(false)],
[window.MediaDevices, "getUserMedia", refuse],
[window.MediaDevices, "getDisplayMedia", refuse],
[window.Clipboard, "read", refuse],
[window.Clipboard, "readText", refuse],
[window.Navigator, "requestMIDIAccess", refuse],
[window.Geolocation, "getCurrentPosition", () => undefined],
[window.Geolocation, "watchPosition", () => 0],
];
for (const [kind, name, answer] of answers) {
if (kind && name in kind.prototype) kind.prototype[name] = answer;
}
if (window.Notification) window.Notification.requestPermission = () => Promise.resolve("denied");
if (window.queryLocalFonts) window.queryLocalFonts = refuse;
if (window.getScreenDetails) window.getScreenDetails = refuse;
})();
''';
