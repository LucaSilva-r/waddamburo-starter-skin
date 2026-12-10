// Starter lane_obi (Festival Paper): animated drum hit pads, score, combo, live tallies (the course and the pause button
// are on the name plate, player_name; the song's progress under its title, song_info).
var self = this;
// Skin settings (off: the counts hidden, the pads stay dark).
var showCounts = Wd.setting("counts") != false, drumHits = Wd.setting("drumHit") != false;
var dl = 0, dr = 0, kl = 0, kr = 0;

Wd.tint(self.panel, "surface");
self.don_left._alpha = self.don_right._alpha = self.ka_left._alpha = self.ka_right._alpha = 0;

function updateCounts() {
    var inDan = Wd.get("dan.rank") != undefined && Wd.get("dan.rank") != "";
    self.counts._visible = showCounts && !inDan;
    if (inDan || !showCounts) return;
    var g = Wd.get("play.good"); if (g == undefined) g = 0;
    var o = Wd.get("play.ok"); if (o == undefined) o = 0;
    var b = Wd.get("play.bad"); if (b == undefined) b = 0;
    var r = Wd.get("play.rollHits"); if (r == undefined) r = 0;
    var bl = Wd.get("play.balloonHits"); if (bl == undefined) bl = 0;
    self.counts.text = "G " + g + "   O " + o + "   B " + b + (r + bl > 0 ? "   R " + (r + bl) : "");
}

Wd.on("drum.hit", function(side, part) {
    if (!drumHits) return;
    if (part == "don") {
        if (side == "left") dl = 100;
        else dr = 100;
    } else {
        if (side == "left") kl = 100;
        else kr = 100;
    }
});
Wd.on("play.combo", function(c) {
    var show = c != undefined && c >= 10;
    self.combo.text = show ? "" + c : "";
    if (show) Wd.tint(self.combo, c >= 100 ? "gold" : (c >= 50 ? "red" : "text"));
});
// A stage narrower than 1280 (4:3; scenes.json "narrow": "center"): gameplay stays centred and the 1280 box's left is
// cut. The panel keeps its right edge and starts where the screen does; the drum shrinks, the score too. At 1280 and
// wider: as drawn.
var DRUM_PARTS = ["drumBase", "ka_left", "ka_right", "don_left", "don_right", "combo"];
function fit() {
    var width = Wd.get("stage.width");
    var cut = width != undefined && width < 1280 ? (1280 - width) / 2 : 0; // stage units
    var left = cut > 0 ? Math.max(0, (cut - 41.3) / 0.9 + 8) : 0;      // the panel's left, board units
    var inner = left + 16;
    self.panel._x = left;
    self.panel._xscale = (320 - left) / 32 * 100;
    var drumScale = cut > 0 ? 75 : 100;
    for (var i = 0; i < DRUM_PARTS.length; i++) {
        var part = self[DRUM_PARTS[i]];
        part._x = cut > 0 ? 276 : 266;
        part._y = 73; // level with the hit target (lane_hit)
        part._xscale = part._yscale = drumScale;
    }
    self.score._x = self.counts._x = inner;
    self.score._xscale = self.score._yscale = cut > 0 ? 70 : 100;
    self.score._y = cut > 0 ? 64 : 56;
}
Wd.on("stage.width", fit);
fit();
Wd.on("play.good", updateCounts);
Wd.on("play.ok", updateCounts);
Wd.on("play.bad", updateCounts);
Wd.on("play.rollHits", updateCounts);
Wd.on("play.balloonHits", updateCounts);
Wd.on("dan.rank", updateCounts);

updateCounts();

this.onEnterFrame = function() {
    dl *= 0.78; dr *= 0.78; kl *= 0.78; kr *= 0.78;
    self.don_left._alpha = dl;
    self.don_right._alpha = dr;
    self.ka_left._alpha = kl;
    self.ka_right._alpha = kr;
};
stop();
