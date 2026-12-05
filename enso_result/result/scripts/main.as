// Starter Results (Festival Paper): unified 1P/2P song results and Dan Dojo results with animated gauge & SFX.
var self = this;
var IS_DAN = Wd.has("dan.passed");
var EXAM_LABELS = { gauge: "Soul gauge", good: "GOOD", ok: "OK", bad: "BAD", combo: "Max combo", roll: "Rolls", hits: "Hits", score: "Score" };
var FILL_FRAMES = 60;

var frame = 0;
var revealed = false;
var leaving = false;
var players = [];
var cards = [self.p1, self.p2];

function label(v) { return v == undefined ? "" : "" + v; }
function thousands(n) {
    var s = "" + Math.floor(n);
    var out = "";
    while (s.length > 3) { out = "," + s.substr(s.length - 3) + out; s = s.substr(0, s.length - 3); }
    return s + out;
}

if (IS_DAN) {
    self.p1._visible = false;
    self.p2._visible = false;
    self.danCard._visible = true;
    Wd.tint(self.danCard.bg, "surface");
    var passed = Wd.get("dan.passed");
    var passColor = passed == "gold" ? "gold" : (passed == "red" ? "red" : "muted");
    Wd.tint(self.danCard.bar, passColor);
    Wd.tint(self.danCard.badgeBg, passColor);
    self.title.text = label(Wd.get("dan.name"));
    self.sub.text = "Dan Dojo  ·  " + label(Wd.get("dan.rank"));
    self.danCard.badge.text = passed == "gold" ? "GOLD PASS" : (passed == "red" ? "PASSED" : "FAILED");

    var exCount = Wd.get("dan.exam.count");
    var exLines = "";
    for (var e = 0; e < exCount; e++) {
        var tp = label(Wd.get("dan.exam.type", e));
        var nm = EXAM_LABELS[tp] == undefined ? tp : EXAM_LABELS[tp];
        var val = label(Wd.get("dan.exam.value", e));
        var tgt = label(Wd.get("dan.exam.target", e));
        var gld = Wd.get("dan.exam.gold", e);
        exLines += nm + ":   " + val + "   /   " + tgt + (gld != undefined ? "  (Gold " + gld + ")" : "") + "\n";
    }
    self.danCard.exams.text = exLines;

    var played = Wd.get("dan.songsPlayed");
    var sLines = "";
    for (var s = 0; s < played; s++) {
        var st = label(Wd.get("dan.songTitle", s));
        var sg = label(Wd.get("dan.songGood", s));
        var so = label(Wd.get("dan.songOk", s));
        var sb = label(Wd.get("dan.songBad", s));
        sLines += (s + 1) + ".  " + st + "    (" + sg + " / " + so + " / " + sb + ")\n";
    }
    self.danCard.songs.text = sLines;
    Wd.request("sound.play", passed == "gold" ? "result.perfect" : (passed == "red" ? "result.clear" : "result.fail"));
    revealed = true;
} else {
    self.danCard._visible = false;
    self.title.text = label(Wd.get("song.title"));
    var genre = label(Wd.get("song.genre"));
    self.sub.text = genre;

    if (Wd.has("result.score", 1)) players.push(1);
    if (Wd.has("result.score", 2)) players.push(2);
    if (players.length == 0) players.push(1);

    var two = players.length == 2;
    for (var i = 0; i < 2; i++) {
        var c = cards[i];
        c._visible = i < players.length;
        if (!c._visible) continue;
        var n = players[i];
        var sw = Wd.get("stage.width");
        if (sw == undefined || sw < 800) sw = 1280;
        var twoSc = sw < 1080 ? 62 : 82;
        var twoW = 720 * twoSc / 100;
        var gap = sw < 1080 ? 16 : 24;
        c._x = two ? (i == 0 ? 640 - twoW - gap / 2 : 640 + gap / 2) : 280;
        c._y = 148;
        c._xscale = two ? twoSc : 100;
        c._yscale = two ? 92 : 100;
        Wd.tint(c.bg, "surface");
        Wd.tint(c.bar, n == 1 ? "player.1" : "player.2");
        Wd.tint(c.gaugeTrack, "surfaceHigh");
        var crs = label(Wd.get("result.course", n));
        var lv = Wd.get("play.level", n);
        var who = label(Wd.get("player.name", n));
        c.who.text = (n + "P") + (who == "" ? "" : "  ·  " + who);
        c.course.text = (crs == "" ? "" : crs.toUpperCase()) + (lv != undefined ? "  ★" + lv : "");
        Wd.tint(c.course, crs == "" ? "muted" : "course." + crs);

        var clearLine = Wd.get("result.gaugeClearLine", n);
        if (clearLine == undefined) clearLine = 0.8;
        c.clearTick._x = 32 + clearLine * 656;
        Wd.tint(c.clearTick, "gold");

        var good = Wd.get("result.good", n);
        var ok = Wd.get("result.ok", n);
        var bad = Wd.get("result.bad", n);
        var tot = good + ok + bad;
        var acc = tot > 0 ? Math.round((good + ok * 0.5) / tot * 1000) / 10 : 0;
        c.good.text = "GOOD   " + good;
        c.ok.text = "OK   " + ok;
        c.bad.text = "BAD   " + bad;
        c.combo.text = "MAX COMBO   " + Wd.get("result.maxCombo", n);
        c.rolls.text = "ROLLS   " + Wd.get("result.rolls", n);
        c.acc.text = "ACCURACY   " + acc + "%";
        Wd.tint(c.good, "gold");
        Wd.tint(c.ok, "blue");
        Wd.tint(c.bad, "muted");
        c.badge._visible = false;
        c.badgeBg._visible = false;
        c.best.text = "";
    }
    Wd.request("sound.play", "result.gauge-fill");
}

function finishReveal() {
    if (revealed) return;
    revealed = true;
    frame = FILL_FRAMES;
    var bestCue = "result.fail";
    for (var i = 0; i < players.length; i++) {
        var n = players[i];
        var c = cards[i];
        var cleared = Wd.get("result.cleared", n) == true;
        var fc = Wd.get("result.fullCombo", n) == true;
        var ok = Wd.get("result.ok", n);
        var bad = Wd.get("result.bad", n);
        var perfect = fc && ok == 0 && bad == 0;
        var g = Wd.get("result.gauge", n);

        var bText = perfect ? "DONDAFUL!" : (fc ? "FULL COMBO!" : (cleared ? "CLEAR!" : "FAILED"));
        var bCol = perfect ? "crown.dondaful" : (fc ? "crown.fullCombo" : (cleared ? "course.normal" : "muted"));
        c.badge._visible = c.badgeBg._visible = true;
        c.badge.text = bText;
        Wd.tint(c.badgeBg, bCol);

        var sc = Wd.get("result.score", n);
        var best = Wd.get("result.best", n);
        if (best != undefined && best > 0) {
            var diff = sc - best;
            c.best.text = diff > 0 ? "NEW BEST  +" + thousands(diff) : "BEST  " + thousands(best);
            Wd.tint(c.best, diff > 0 ? "red" : "muted");
        } else {
            c.best.text = "NEW RECORD!";
            Wd.tint(c.best, "red");
        }

        if (perfect) bestCue = "result.perfect";
        else if (fc && bestCue != "result.perfect") bestCue = "result.full-gauge";
        else if (cleared && bestCue == "result.fail") bestCue = g >= 1 ? "result.full-gauge" : "result.clear";
    }
    Wd.request("sound.play", bestCue);
}

function onHit(side, part) {
    if (part != "don" || leaving) return;
    if (!revealed) {
        finishReveal();
    } else {
        leaving = true;
        Wd.request("sound.play", "ui.decide");
        Wd.request("result.continue");
    }
}
Wd.on("drum.hit", onHit, 1);
Wd.on("drum.hit", onHit, 2);
var pointer = new Object();
pointer.onMouseUp = function() { onHit("left", "don"); };
Mouse.addListener(pointer);

self.hint.text = "Hit DON or tap to continue";

this.onEnterFrame = function() {
    if (IS_DAN) return;
    if (frame < FILL_FRAMES) {
        frame++;
        if (frame >= FILL_FRAMES) finishReveal();
    }
    var t = Math.min(1, frame / FILL_FRAMES);
    var ease = 1 - (1 - t) * (1 - t);
    for (var i = 0; i < players.length; i++) {
        var n = players[i];
        var c = cards[i];
        var sc = Wd.get("result.score", n);
        var g = Wd.get("result.gauge", n);
        var clearLine = Wd.get("result.gaugeClearLine", n);
        if (clearLine == undefined) clearLine = 0.8;
        c.score.text = thousands(Math.round(sc * ease));
        var curG = g * ease;
        c.gaugeFill._xscale = Math.max(0.01, curG * 656 / 16 * 100);
        Wd.tint(c.gaugeFill, curG >= clearLine ? "gold" : (n == 1 ? "red" : "blue"));
        c.gaugePct.text = Math.round(curG * 100) + "%";
    }
};
stop();
