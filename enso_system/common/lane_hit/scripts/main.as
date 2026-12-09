var lane = this;
// The skin's "judgement" setting: past "glow and word" the target neither flashes nor glows.
lane.don._visible = lane.ka._visible = lane.glowGood._visible = lane.glowOk._visible = Wd.setting("judgement") == undefined || Wd.setting("judgement") == "glow and word";
Wd.on("play.goGo", function(on) { lane.gogo._alpha = on == true && Wd.setting("goGo") != false ? 22 : 0; });
Wd.on("play.branch", function(route) {
    lane.expert._alpha = route == "expert" ? 22 : 0;
    lane.master._alpha = route == "master" ? 22 : 0;
});
Wd.on("drum.hit", function(side, part) {
    lane.don._alpha = part == "don" ? 45 : 0;
    lane.ka._alpha = part == "ka" ? 45 : 0;
});
Wd.on("note.judged", function(result, big, kind, hit) {
    if (hit == false) return;
    // A glow around the target: gold for a GOOD, silver for an OK, none for a BAD (its word alone).
    var glow = result == "good" ? lane.glowGood : result == "ok" ? lane.glowOk : undefined;
    if (glow != undefined) {
        glow._alpha = 100;
        glow._xscale = glow._yscale = big ? 115 : 100;
    }
    if (result != "bad") {
        lane.don._alpha = kind == "ka" ? 0 : 65;
        lane.ka._alpha = kind == "ka" ? 65 : 0;
    }
});
this.onEnterFrame = function() {
    lane.don._alpha *= 0.78;
    lane.ka._alpha *= 0.78;
    lane.glowGood._alpha *= 0.84;
    lane.glowOk._alpha *= 0.84;
};
stop();
