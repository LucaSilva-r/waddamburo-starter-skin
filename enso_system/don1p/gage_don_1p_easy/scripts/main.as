// Off in the skin's settings ("gauge"): not shown.
this._visible = Wd.setting("gauge") != false;
var self = this;
Wd.tint(self.track, "lane");
Wd.tint(self.bar, "red");
Wd.tint(self.over, "gold");
Wd.tint(self.tick, "paper");
Wd.tint(self.soulBg, "laneLight");
// On a stage narrower than 1280 (gameplay centred, its right end cut) the gauge is shorter by the cut (gauge units),
// its start kept, so the soul stays on screen and the judgement word over the target stays clear.
var shift = 0;
function fit() {
    var width = Wd.get("stage.width");
    shift = width != undefined && width < 1280 ? (1280 - width) / 2 / 0.9 : 0;
    self.track._xscale = (780 - shift) / 16 * 100;
    self.soulBg._x = self.soul._x = 1058 - shift;
    refresh();
}
function refresh() {
    var g = Wd.get("play.gauge");
    if (g == undefined) g = 0;
    var cl = Wd.get("play.gaugeClearLine");
    if (cl == undefined) cl = 0.8;
    var w = 776 - shift;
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
Wd.on("stage.width", fit);
fit();
stop();
