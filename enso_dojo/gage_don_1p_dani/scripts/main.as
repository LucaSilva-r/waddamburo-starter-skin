var self = this;
Wd.tint(self.track, "lane");
Wd.tint(self.bar, "red");
Wd.tint(self.over, "gold");
Wd.tint(self.tick, "paper");
Wd.tint(self.soulBg, "laneLight");
function refresh() {
    var g = Wd.get("play.gauge");
    if (g == undefined) g = 0;
    var cl = Wd.get("play.gaugeClearLine");
    if (cl == undefined) cl = 0.8;
    var w = 776;
    var base = Math.min(g, cl);
    var extra = Math.max(0, g - cl);
    self.bar._xscale = Math.max(0.01, base * w / 16 * 100);
    self.over._x = 252 + cl * w;
    self.over._visible = extra > 0;
    self.over._xscale = Math.max(0.01, extra * w / 16 * 100);
    self.tick._x = 252 + cl * w;
    var cleared = Wd.get("play.gaugeCleared") == true || g >= cl;
    Wd.tint(self.soulBg, cleared ? "gold" : "laneLight");
}
Wd.on("play.gauge", refresh);
Wd.on("play.gaugeCleared", refresh);
Wd.on("play.gaugeClearLine", refresh);
refresh();
stop();
