// Starter Dan Dojo exam panel (Festival Paper): rank badge, song progress dots, notes left, red & gold exam targets.
var self = this;
var EXAM_LABELS = { gauge: "Soul gauge", good: "GOOD", ok: "OK", bad: "BAD", combo: "Max combo", roll: "Rolls", hits: "Hits", score: "Score" };
var rows = [self.e0, self.e1, self.e2, self.e3];
var dots = [self.d0, self.d1, self.d2, self.d3, self.d4];

Wd.tint(self.panel, "surface", 0.96);
Wd.tint(self.topBar, "red");
Wd.tint(self.rankBg, "red");

for (var i = 0; i < rows.length; i++) {
    rows[i]._visible = false;
    Wd.tint(rows[i].track, "surfaceHigh");
}

function drawDots() {
    var cur = Wd.get("dan.song");
    var total = 0;
    for (var n = 0; n < dots.length; n++) {
        if (Wd.get("dan.songTitle", n) != undefined) total = n + 1;
    }
    for (var d = 0; d < dots.length; d++) {
        dots[d]._visible = d < total;
        if (d < total) Wd.tint(dots[d], d + 1 < cur ? "gold" : (d + 1 == cur ? "red" : "line"));
    }
}

function write(index) {
    var count = Wd.get("dan.exam.count");
    for (var i = 0; i < rows.length; i++) {
        rows[i]._visible = i < count;
        if (i >= count) continue;
        var tp = Wd.get("dan.exam.type", i);
        var nm = EXAM_LABELS[tp] == undefined ? ("" + tp) : EXAM_LABELS[tp];
        var val = Wd.get("dan.exam.value", i);
        var tgt = Wd.get("dan.exam.target", i);
        var gld = Wd.get("dan.exam.gold", i);
        var poss = Wd.get("dan.exam.possible", i) != false;
        rows[i].label.text = nm;
        rows[i].val.text = (val == undefined ? 0 : val) + " / " + (tgt == undefined ? 0 : tgt) + (gld != undefined ? "  ★" + gld : "");
        var denom = gld != undefined && gld > tgt ? gld : (tgt > 0 ? tgt : 1);
        var ratio = Math.max(0, Math.min(1, (val == undefined ? 0 : val) / denom));
        rows[i].fill._xscale = Math.max(0.01, ratio * 380 / 16 * 100);
        var col = !poss ? "muted" : (gld != undefined && val >= gld ? "gold" : (val >= tgt ? "red" : "blue"));
        Wd.tint(rows[i].fill, col);
        Wd.tint(rows[i].label, poss ? "text" : "muted");
    }
}

Wd.on("dan.name", function(name) { self.courseName.text = name == undefined ? "" : name; });
Wd.on("dan.rank", function(rank) { self.rankText.text = rank == undefined ? "" : rank; });
Wd.on("dan.notesLeft", function(left) { self.notesLeft.text = left == undefined ? "" : left + " notes left"; });
Wd.on("dan.song", drawDots);
Wd.on("dan.songTitle", drawDots);
Wd.on("dan.exam.count", write);
Wd.on("dan.exam.type", write);
Wd.on("dan.exam.target", write);
Wd.on("dan.exam.gold", write);
Wd.on("dan.exam.value", write);
Wd.on("dan.exam.possible", write);
drawDots();
write(0);
stop();
