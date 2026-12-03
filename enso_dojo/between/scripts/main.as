var self = this;
var timer = 0;
var DURATION = 220;
Wd.tint(self.banner.bg, "surface", 0.98);
Wd.tint(self.banner.bar, "red");
Wd.tint(self.banner.prog, "gold");
self.banner._visible = false;

function show(song) {
    if (song == undefined) return;
    var total = 0;
    for (var n = 0; n < 5; n++) if (Wd.get("dan.songTitle", n) != undefined) total = n + 1;
    var title = Wd.get("dan.songTitle", song - 1);
    if (title == undefined) title = Wd.get("song.title");
    var sub = Wd.get("song.subtitle");
    self.banner.kicker.text = "SONG " + song + (total > 0 ? " OF " + total : "");
    self.banner.title.text = title == undefined ? "" : title;
    self.banner.sub.text = sub == undefined ? "" : sub;
    timer = DURATION;
    self.banner._visible = true;
}

Wd.on("dan.songStart", show);
Wd.on("song.title", function(t) { if (timer > 0 && t != undefined) self.banner.title.text = t; });
Wd.on("song.subtitle", function(s) { if (timer > 0 && s != undefined) self.banner.sub.text = s; });

this.onEnterFrame = function() {
    if (timer <= 0) { self.banner._visible = false; return; }
    timer--;
    var elapsed = DURATION - timer;
    var alpha = elapsed < 15 ? elapsed / 15 : (timer < 20 ? timer / 20 : 1);
    self.banner._alpha = alpha * 100;
    self.banner.prog._xscale = Math.max(0.01, (timer / DURATION) * 600 / 16 * 100);
};
stop();
