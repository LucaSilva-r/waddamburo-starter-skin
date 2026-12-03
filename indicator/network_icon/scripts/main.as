var self = this;
Wd.tint(self.chip.bg, "surface", 0.92);
var LABELS = {
    online: "Online", checking: "Checking...", noToken: "Local", unauthorized: "Sign in",
    noInternet: "Offline", unreachable: "Offline", timeout: "Timeout", serverError: "Server err"
};
function pad(n) { return n < 10 ? "0" + n : "" + n; }
function refreshState() {
    var st = Wd.get("network.state");
    var txt = LABELS[st] == undefined ? "" : LABELS[st];
    self.chip.status.text = txt;
    var col = st == "online" ? "course.normal" : (st == "checking" || st == "noToken" ? "gold" : "red");
    Wd.tint(self.chip.dot, col);
}
function place() {
    var scr = Wd.get("screen.name");
    var show = scr == "entry" || scr == "select" || scr == "danSelect" || scr == "result";
    self.chip._visible = show;
    self.chip._x = 1098;
    self.chip._y = 14;
}
Wd.on("network.state", refreshState);
Wd.on("screen.name", place);
refreshState();
place();
this.onEnterFrame = function() {
    if (!self.chip._visible) return;
    var now = new Date();
    self.chip.clock.text = pad(now.getHours()) + ":" + pad(now.getMinutes());
};
stop();
