var lane = this;
Wd.on("play.goGo", function(on) { lane.gogo._alpha = on == true ? 22 : 0; });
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
    lane.hit_effect._alpha = 100;
    lane.hit_effect._xscale = lane.hit_effect._yscale = big ? 100 : 88;
    if (result != "bad") {
        lane.don._alpha = kind == "ka" ? 0 : 65;
        lane.ka._alpha = kind == "ka" ? 65 : 0;
    }
});
this.onEnterFrame = function() {
    lane.don._alpha *= 0.78;
    lane.ka._alpha *= 0.78;
    lane.hit_effect._alpha *= 0.84;
};
stop();
