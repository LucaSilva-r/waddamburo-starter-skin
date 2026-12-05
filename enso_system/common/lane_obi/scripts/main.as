// Starter lane_obi (Festival Paper): animated drum hit pads, course badge, score, combo, progress, live tallies.
var self = this;
var dl = 0, dr = 0, kl = 0, kr = 0;

Wd.tint(self.panel, "surface");
Wd.tint(self.track, "surfaceHigh");
Wd.tint(self.bar, "red");
self.don_left._alpha = self.don_right._alpha = self.ka_left._alpha = self.ka_right._alpha = 0;

function updateCourse() {
    var crs = Wd.get("play.course");
    var lv = Wd.get("play.level");
    if (crs == undefined) { self.course.text = ""; return; }
    self.course.text = ("" + crs).toUpperCase() + (lv != undefined ? " ★" + lv : "");
    Wd.tint(self.course, "course." + crs);
}

function updateCounts() {
    var inDan = Wd.get("dan.rank") != undefined && Wd.get("dan.rank") != "";
    self.counts._visible = !inDan;
    if (inDan) return;
    var g = Wd.get("play.good"); if (g == undefined) g = 0;
    var o = Wd.get("play.ok"); if (o == undefined) o = 0;
    var b = Wd.get("play.bad"); if (b == undefined) b = 0;
    var r = Wd.get("play.rollHits"); if (r == undefined) r = 0;
    var bl = Wd.get("play.balloonHits"); if (bl == undefined) bl = 0;
    self.counts.text = "G " + g + "   O " + o + "   B " + b + (r + bl > 0 ? "   R " + (r + bl) : "");
}

Wd.on("drum.hit", function(side, part) {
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
Wd.on("play.progress", function(p) {
    self.bar._xscale = Math.max(0.01, (p == undefined ? 0 : p) * 204 / 16 * 100);
});
Wd.on("play.course", updateCourse);
Wd.on("play.level", updateCourse);
Wd.on("play.good", updateCounts);
Wd.on("play.ok", updateCounts);
Wd.on("play.bad", updateCounts);
Wd.on("play.rollHits", updateCounts);
Wd.on("play.balloonHits", updateCounts);
Wd.on("dan.rank", updateCounts);

updateCourse();
updateCounts();

// Pause button on touch devices (phones/tablets): opens the pause menu (app.back); touches on it are not drum hits.
var platform = Wd.get("app.platform");
var touchScreen = platform == "android" || platform == "ios";
function arrangePause() {
    var two = Wd.get("play.lanes") == 2;
    var top = Wd.get("play.lane") != 1;
    self.pause._visible = touchScreen && top;
    self.pause._y = two ? -202 : -168;
}
Wd.on("play.lanes", arrangePause);
Wd.on("play.lane", arrangePause);
arrangePause();

Wd.tint(self.pause.disc, "surface", 0.92);
Wd.tint(self.pause.ring, "line");
Wd.tint(self.pause.icon, "text", 0.9);
self.pause.onPress = function() { Wd.tint(self.pause.ring, "red"); };
self.pause.onReleaseOutside = function() { Wd.tint(self.pause.ring, "line"); };
self.pause.onRelease = function() {
    Wd.tint(self.pause.ring, "line");
    Wd.request("app.back");
};

this.onEnterFrame = function() {
    dl *= 0.78; dr *= 0.78; kl *= 0.78; kr *= 0.78;
    self.don_left._alpha = dl;
    self.don_right._alpha = dr;
    self.ka_left._alpha = kl;
    self.ka_right._alpha = kr;
};
stop();
