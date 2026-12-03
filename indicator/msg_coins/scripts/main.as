var self = this;
Wd.tint(self.bg, "surface", 0.9);
function refresh() {
    var shown = Wd.get("credits.shown") == true;
    var free = Wd.get("credits.freePlay") == true;
    var svc = Wd.get("credits.service") == true;
    var count = Wd.get("credits.count");
    var toJoin = Wd.get("credits.toJoin");
    var text = "";
    if (shown && !free) {
        if (svc) text = "SERVICE";
        else if (count != undefined) text = "CREDIT(S) " + count + (toJoin != undefined && toJoin > 1 ? " / " + toJoin : "");
    }
    self._visible = text != "";
    self.line.text = text;
}
Wd.on("credits.shown", refresh);
Wd.on("credits.freePlay", refresh);
Wd.on("credits.service", refresh);
Wd.on("credits.count", refresh);
Wd.on("credits.toJoin", refresh);
refresh();
stop();
