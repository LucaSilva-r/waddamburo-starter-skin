// Starter Song & Dan Select (Festival Paper): colorful geometric card-list with blurred song background,
// paper_glow shader, 2P independent course picking, in-screen play options, leaderboard, Dan Dojo mode, and onboarding.
var self = this;
var DAN = Wd.get("screen.name") == "danSelect";
var COURSES = ["easy", "normal", "hard", "oni", "ura"];
var OPT_KEYS = ["speed", "doron", "abekobe", "random", "shinuchi"];
var OPT_LABELS = ["Speed", "Vanish", "Inverse", "Random", "Shin-uchi"];
var EXAM_LABELS = { gauge: "Soul gauge", good: "GOOD", ok: "OK", bad: "BAD", combo: "Max combo", roll: "Rolls", hits: "Total hits", score: "Score" };

var rows = [self.r0, self.r1, self.r2, self.r3, self.r4, self.r5, self.r6, self.r7, self.r8, self.r9, self.r10, self.r11];
var ranks = [self.rank0, self.rank1, self.rank2];
var courseSlots = [self.c0, self.c1, self.c2, self.c3, self.c4];
var danSongs = [self.ds0, self.ds1, self.ds2];
var danExams = [self.de0, self.de1, self.de2, self.de3];
var optPanels = [self.opt1, self.opt2];

var firstShown = -1;
var scroll = -1;
var picking = false;
var danConfirm = false;
var danChoice = 0; // 0 start, 1 cancel
var started = false;
var bgAlpha = [0, 0];
var washPhase = 0;
self.songBg0._visible = self.songBg1._visible = false;

// Per-player course pick state (-3 = Back, -2 = Options, -1 = Leaderboard, 0..N-1 = chart index)
var picks = [0, 0];
var locked = [false, false];
var optOpen = [false, false];
var optRow = [0, 0]; // 0..4 options, 5 = Done
var optEditing = [false, false];

self.atmos._shader = "paper_glow";
self.atmos.setShaderParam(0, 0.89, 0.23, 0.17, 0.65);
self.atmos.setShaderParam(1, 0.26, 0.45, 0.3, 0.3);

Wd.tint(self.bg, "background");
Wd.tint(self.paperVeil, "background", 0.78);
Wd.tint(self.topRed, DAN ? "blue" : "red");
Wd.tint(self.topGold, "gold");
Wd.tint(self.botTeal, "genre.jpop");
Wd.tint(self.botBlue, DAN ? "red" : "blue");
Wd.tint(self.detailBg, "surface");
Wd.tint(self.hintBg, "surface", 0.94);
Wd.tint(self.emptyCard.bg, "surface");
Wd.tint(self.emptyCard.bar, "red");
Wd.tint(self.danAsk.bg, "surface");
Wd.tint(self.danAsk.bar, "gold");

for (var op = 0; op < 2; op++) {
    Wd.tint(optPanels[op].bg, "surface");
    Wd.tint(optPanels[op].bar, op == 0 ? "player.1" : "player.2");
    optPanels[op]._visible = false;
}

function label(v) { return v == undefined ? "" : "" + v; }

function genreKey(title) {
    var k = label(title).toLowerCase();
    if (k == "pop" || k == "j-pop" || k == "pops") return "genre.jpop";
    if (k == "anime" || k == "アニメ") return "genre.anime";
    if (k == "vocaloid" || k == "ボーカロイド") return "genre.vocaloid";
    if (k == "kids" || k == "children and folk" || k == "童謡") return "genre.doyo";
    if (k == "variety" || k == "バラエティ") return "genre.variety";
    if (k == "classical" || k == "classic" || k == "クラシック") return "genre.classic";
    if (k == "game music" || k == "game" || k == "ゲームミュージック") return "genre.game";
    if (k == "namco original" || k == "namco" || k == "ナムコオリジナル") return "genre.namco";
    if (DAN) {
        var danColors = ["course.easy", "course.normal", "course.hard", "course.oni", "course.ura", "gold"];
        var h = 0;
        for (var i = 0; i < k.length; i++) h = (h * 31 + k.charCodeAt(i)) % 997;
        return danColors[h % danColors.length];
    }
    if (k == "") return "muted";
    var fallbacks = ["genre.jpop", "genre.anime", "genre.vocaloid", "genre.doyo", "genre.variety", "genre.classic", "genre.game", "genre.namco"];
    var hash = 0;
    for (var c = 0; c < k.length; c++) hash = (hash * 31 + k.charCodeAt(c)) % 997;
    return fallbacks[hash % fallbacks.length];
}

function hexToRgb(c) {
    if (c == undefined) return [0.89, 0.23, 0.17];
    return [(c >> 16 & 255) / 255, (c >> 8 & 255) / 255, (c & 255) / 255];
}

function cleanLevels(v) {
    var s = label(v);
    while (s.length > 0 && (s.charAt(s.length - 1) == "," || s.charAt(s.length - 1) == " ")) {
        s = s.substr(0, s.length - 1);
    }
    return s;
}

function isJoined(d) { return Wd.get("player.joined", d + 1) == true; }
function bothJoined() { return isJoined(0) && isJoined(1); }

function tellChart(d) {
    if (picks[d] >= 0) {
        var c = Wd.get("chart.course", picks[d]);
        if (c != undefined) Wd.request("select.course", c);
        Wd.request("select.chart", picks[d], d + 1);
    }
}

function enterPicking() {
    picking = true;
    for (var d = 0; d < 2; d++) {
        picks[d] = 0;
        locked[d] = false;
        optOpen[d] = false;
        if (isJoined(d)) tellChart(d);
    }
    Wd.request("sound.play", "ui.decide");
}

function leavePicking() {
    picking = false;
    locked[0] = locked[1] = false;
    optOpen[0] = optOpen[1] = false;
    Wd.request("sound.play", "ui.cancel");
}

function tryStartSong() {
    if (started) return;
    var ready = true;
    for (var d = 0; d < 2; d++) {
        if (isJoined(d) && !locked[d]) ready = false;
    }
    if (!ready) return;
    for (var p = 0; p < 2; p++) {
        if (isJoined(p)) tellChart(p);
    }
    Wd.request("sound.play", "ui.enter");
    started = Wd.request("song.start");
}

function goBack() {
    if (danConfirm) {
        danConfirm = false;
        Wd.request("sound.play", "ui.cancel");
        return;
    }
    if (optOpen[0] || optOpen[1]) {
        if (optEditing[0] || optEditing[1]) {
            optEditing[0] = optEditing[1] = false;
        } else {
            optOpen[0] = optOpen[1] = false;
        }
        return;
    }
    if (picking) {
        leavePicking();
        return;
    }
    var parent = Wd.get("selected.parent");
    if (parent != undefined && parent >= 0) {
        Wd.request("sound.play", "ui.cancel");
        Wd.request("row.close", parent);
    } else {
        Wd.request("sound.play", "ui.cancel");
        Wd.request("select.title");
    }
}

function optValueText(key, d) {
    if (key == "speed") {
        var sp = Wd.get("player.speed", d + 1);
        return (sp == undefined ? 1 : sp) + "x";
    }
    if (key == "doron") return Wd.get("player.doron", d + 1) == true ? "On" : "Off";
    if (key == "abekobe") return Wd.get("player.abekobe", d + 1) == true ? "On" : "Off";
    if (key == "random") {
        var r = Wd.get("player.random", d + 1);
        return r == 2 ? "Detarame" : (r == 1 ? "Kimagure" : "Off");
    }
    return Wd.get("player.shinuchi", d + 1) == true ? "On" : "Off";
}

function hit(d, side, part) {
    if (started) return;
    if (Wd.get("songs.total") == 0) {
        if (part == "don") Wd.request("select.menu");
        return;
    }
    // Let an unjoined second player join directly from song select
    if (!isJoined(d)) {
        if (part == "don" && !DAN) Wd.request("select.join", d + 1);
        return;
    }
    var step = side == "left" ? -1 : 1;

    // Dan confirmation dialog
    if (danConfirm) {
        if (part == "don") {
            if (danChoice == 0) {
                Wd.request("sound.play", "ui.enter");
                started = Wd.request("course.start");
            } else {
                danConfirm = false;
                Wd.request("sound.play", "ui.cancel");
            }
        } else {
            danChoice = 1 - danChoice;
            Wd.request("sound.play", "ui.move");
        }
        return;
    }

    // Play options drawer for this player (works like Drumhead: KA moves rows, DON edits a row, KA steps -1/+1, DON leaves row)
    if (optOpen[d]) {
        var row = optRow[d];
        if (optEditing[d]) {
            if (part == "don") {
                optEditing[d] = false;
            } else {
                Wd.request("options.step", OPT_KEYS[row], step, d + 1);
            }
        } else if (part == "don") {
            if (row >= OPT_KEYS.length) {
                optOpen[d] = false;
            } else {
                optEditing[d] = true;
            }
        } else {
            optRow[d] = Math.max(0, Math.min(OPT_KEYS.length, row + step));
        }
        return;
    }

    // Course picking mode
    if (picking) {
        var total = Wd.get("chart.count");
        if (part == "don") {
            if (locked[d]) {
                locked[d] = false;
                Wd.request("sound.play", "ui.cancel");
                return;
            }
            if (picks[d] == -3) {
                leavePicking();
            } else if (picks[d] == -2) {
                optOpen[d] = true;
                optRow[d] = 0;
                optEditing[d] = false;
            } else if (picks[d] == -1) {
                if (!bothJoined()) Wd.request("scores.show");
            } else {
                tellChart(d);
                locked[d] = true;
                tryStartSong();
            }
        } else if (!locked[d]) {
            var span = total + 3; // -3 Back, -2 Options, -1 Scores, 0..total-1 charts
            picks[d] = ((picks[d] + 3 + step) % span + span) % span - 3;
            if (bothJoined() && picks[d] == -1) {
                picks[d] = ((picks[d] + 3 + step) % span + span) % span - 3;
            }
            if (picks[d] >= 0) tellChart(d);
        }
        return;
    }

    // Main song / dan list navigation
    var cur = Wd.get("selected.row");
    var count = Wd.get("rows.count");
    if (part == "don") {
        var kind = Wd.get("row.kind", cur);
        if (kind == "back") {
            goBack();
        } else if (kind == "folder") {
            var open = Wd.get("row.opened", cur) == true;
            Wd.request("sound.play", open ? "ui.cancel" : "ui.decide");
            Wd.request(open ? "row.close" : "row.open", cur);
        } else if (DAN) {
            if (Wd.get("row.playable", cur) != false) {
                danConfirm = true;
                danChoice = 0;
                Wd.request("sound.play", "ui.decide");
            } else {
                Wd.request("sound.play", "ui.cancel");
            }
        } else if (kind == "song" && Wd.get("chart.count") > 0) {
            enterPicking();
        } else if (kind == "chart") {
            Wd.request("sound.play", "ui.enter");
            started = Wd.request("song.start");
        }
    } else if (count > 0) {
        Wd.request("select.row", (cur + step + count) % count);
        Wd.request("sound.play", "ui.move");
    }
}

Wd.on("drum.hit", function(side, part) { hit(0, side, part); }, 1);
Wd.on("drum.hit", function(side, part) { hit(1, side, part); }, 2);
Wd.on("select.back", goBack);
Wd.on("rows.rebuilt", function() { firstShown = -1; scroll = -1; picking = false; danConfirm = false; });

function renderOptions(d) {
    var panel = optPanels[d];
    panel._visible = optOpen[d];
    if (!optOpen[d]) return;
    panel.title.text = (d + 1) + "P Play Options";
    var optClips = [panel.r0, panel.r1, panel.r2, panel.r3, panel.r4, panel.r5];
    for (var i = 0; i < optClips.length; i++) {
        var rc = optClips[i];
        var on = optRow[d] == i;
        var ed = on && optEditing[d];
        rc.tick._visible = on;
        Wd.tint(rc.tick, ed ? "gold" : (d == 0 ? "player.1" : "player.2"));
        Wd.tint(rc.line, "line");
        rc.line._visible = i < OPT_KEYS.length;
        if (i < OPT_KEYS.length) {
            rc.label.text = OPT_LABELS[i];
            var vtxt = optValueText(OPT_KEYS[i], d);
            rc.val.text = ed ? "< " + vtxt + " >" : vtxt;
            Wd.tint(rc.label, on ? "text" : "muted");
            Wd.tint(rc.val, ed ? "red" : (on ? "text" : "muted"));
        } else {
            rc.label.text = "Done";
            rc.val.text = "";
            Wd.tint(rc.label, on ? (d == 0 ? "player.1" : "player.2") : "muted");
        }
    }
}

this.onEnterFrame = function() {
    washPhase += 0.007;
    self.atmos.setShaderParam(1, 0.24, 0.45, 0.45 + Math.cos(washPhase) * 0.26, 0.48 + Math.sin(washPhase * 0.7) * 0.22);

    // Blurred song background crossfade
    var hasBg = Wd.get("music.background") == true;
    var slot = Wd.get("music.background.slot");
    var t0 = hasBg && slot == 0 ? 1 : 0;
    var t1 = hasBg && slot == 1 ? 1 : 0;
    bgAlpha[0] += (t0 - bgAlpha[0]) * 0.07;
    bgAlpha[1] += (t1 - bgAlpha[1]) * 0.07;
    if (bgAlpha[0] < 0.005) bgAlpha[0] = 0; else if (bgAlpha[0] > 0.995) bgAlpha[0] = 1;
    if (bgAlpha[1] < 0.005) bgAlpha[1] = 0; else if (bgAlpha[1] > 0.995) bgAlpha[1] = 1;
    self.songBg0._visible = bgAlpha[0] > 0;
    self.songBg1._visible = bgAlpha[1] > 0;
    self.songBg0._alpha = bgAlpha[0] * 100;
    self.songBg1._alpha = bgAlpha[1] * 100;
    self.paperVeil._alpha = (bgAlpha[0] > 0 || bgAlpha[1] > 0) ? 78 : 100;

    // Empty library onboarding
    var empty = !DAN && Wd.get("songs.total") == 0;
    self.emptyCard._visible = empty;
    if (empty) {
        var plat = label(Wd.get("app.platform"));
        var folder = label(Wd.get("songs.folder"));
        self.emptyCard.title.text = "No songs found yet";
        self.emptyCard.body.text = "Place TJA or osu! charts into:\n" + folder + (plat == "" ? "" : "\n(" + plat + ")");
        self.emptyCard.foot.text = "Hit DON to open Settings";
        return;
    }

    // Responsive 4:3 / 16:9 / ultrawide layout using stage.width
    var sw = Wd.get("stage.width");
    if (sw == undefined || sw < 800) sw = 1280;
    var leftEdge = 640 - sw / 2;
    var rightEdge = 640 + sw / 2;
    var narrow = sw < 1080;
    var detailX = leftEdge + (narrow ? 20 : 36);
    var detailW = narrow ? 356 : 400;
    var listX = detailX + detailW + (narrow ? 20 : 32);
    var listW = Math.max(460, Math.min(760, rightEdge - listX - (narrow ? 20 : 36)));

    self.pathCard._x = detailX;
    self.pathCard._xscale = detailW / 32 * 100;
    self.pathLabel._x = detailX + 18;
    self.detailBg._x = detailX;
    self.detailBg._xscale = detailW / 32 * 100;
    self.detailBar._x = detailX;
    self.detailBar._xscale = detailW / 16 * 100;
    self.detailTitle._x = self.detailSub._x = self.detailBpm._x = detailX + 18;
    self.actionRow._x = detailX + 18;
    self.bestText._x = detailX + 18;
    for (var rkAlign = 0; rkAlign < 3; rkAlign++) ranks[rkAlign]._x = detailX + 18;
    for (var dsAlign = 0; dsAlign < 3; dsAlign++) danSongs[dsAlign]._x = detailX + 18;
    for (var deAlign = 0; deAlign < 4; deAlign++) danExams[deAlign]._x = detailX + 18;
    var cScale = narrow ? (detailW - 36) / 360 * 100 : 100;
    for (var csAlign = 0; csAlign < courseSlots.length; csAlign++) {
        courseSlots[csAlign]._x = detailX + 18;
        courseSlots[csAlign]._xscale = cScale;
    }
    var hintW = narrow ? 320 : 580;
    self.hintBg._x = 640 - hintW / 2;
    self.hintBg._xscale = hintW / 32 * 100;
    self.help._xscale = narrow ? 62 : 100;

    var cur = Wd.get("selected.row"), count = Wd.get("rows.count");
    if (cur == undefined || count == undefined) return;

    var first = Math.max(0, Math.min(cur - 5, count - rows.length));
    if (first != firstShown || Wd.get("row.kind", cur) == undefined) {
        firstShown = first;
        Wd.request("rows.window", first, rows.length);
    }
    if (scroll < 0 || Math.abs(cur - scroll) > 2) scroll = cur;
    scroll += (cur - scroll) * 0.28;

    var curColorKey = genreKey(Wd.get("row.folder", cur));
    var curHex = Wd.color(curColorKey);
    var rgb = hexToRgb(curHex);
    self.atmos.setShaderParam(0, rgb[0], rgb[1], rgb[2], 0.65);

    // Update 12 scrolling cards
    for (var i = 0; i < rows.length; i++) {
        var r = first + i;
        var card = rows[i];
        var name = Wd.get("row.title", r);
        var kind = Wd.get("row.kind", r);
        var depth = Wd.get("row.depth", r);
        var current = r == cur;
        var offset = r - scroll;
        var grow = Math.max(0, 1 - Math.abs(offset));
        var top = 264 + offset * 54 + 44 * Math.max(0, Math.min(1, offset));
        var visible = r < count && name != undefined && top >= 44 && top <= 612;
        card._visible = visible;
        if (!visible) continue;

        var indent = current || depth == undefined ? 0 : Math.min(depth, 3) * 14;
        card._x = listX + indent;
        card._y = top;
        var cw = Math.max(320, listW - indent);
        card.bg._xscale = cw / 32 * 100;
        card.focus._xscale = cw / 32 * 100;
        card.meta._x = cw - 216;
        var h = 46 + 44 * grow;
        card.bg._yscale = h / 32 * 100;
        card.ribbon._yscale = h / 32 * 100;
        card.focus._visible = current;
        if (current) card.focus._yscale = h / 32 * 100;

        var cKey = kind == "back" ? "muted" : genreKey(Wd.get("row.folder", r));
        Wd.tint(card.bg, current ? "paper" : "surface");
        Wd.tint(card.ribbon, cKey);
        if (current) Wd.tint(card.focus, cKey);

        var playable = Wd.get("row.playable", r) != false;
        card._alpha = playable ? 100 : 52;

        var prefix = kind == "folder" ? (Wd.get("row.opened", r) ? "- " : "+ ") : (kind == "back" ? "< " : "");
        card.title.text = prefix + name;
        card.title._y = 10 + 10 * grow;

        var badge = "";
        if (DAN) {
            var rk = label(Wd.get("row.rank", r));
            var md = label(Wd.get("row.medal", r));
            badge = (rk != "" ? rk + "  " : "") + (md == "gold" ? "★ Gold" : md == "red" ? "● Pass" : "");
        } else if (kind == "folder") {
            var rcnt = Wd.get("row.count", r);
            badge = rcnt != undefined ? rcnt + " songs" : "";
        } else if (kind == "song") {
            var lv = cleanLevels(Wd.get("row.levels", r));
            var cr = label(Wd.get("row.crown", r));
            var crMark = cr == "dondaful" ? "◆ " : cr == "fullCombo" ? "★ " : cr == "clear" ? "● " : "";
            badge = crMark + lv;
        }
        card.meta.text = badge;
        card.meta._y = 13 + 10 * grow;
        if (kind == "song") {
            var cr2 = label(Wd.get("row.crown", r));
            Wd.tint(card.meta, cr2 == "dondaful" ? "crown.dondaful" : cr2 == "fullCombo" ? "crown.fullCombo" : cr2 == "clear" ? "crown.clear" : "muted");
        } else {
            Wd.tint(card.meta, "muted");
        }
    }

    // Breadcrumb & left detail card
    var path = label(Wd.get("selected.path"));
    if (Wd.get("row.kind", cur) == "folder" && Wd.get("row.opened", cur)) {
        path += (path == "" ? "" : " / ") + label(Wd.get("row.title", cur));
    }
    self.pathLabel.text = path == "" ? (DAN ? "Dan Dojo" : "Library") : path;
    Wd.tint(self.pathCard, curColorKey);
    Wd.tint(self.detailBar, curColorKey);

    self.detailTitle.text = label(Wd.get("row.title", cur));
    var sub = label(Wd.get("row.subtitle", cur));
    if (Wd.get("row.kind", cur) == "folder") sub = label(Wd.get("row.count", cur)) + " songs in folder";
    self.detailSub.text = sub == "" ? label(Wd.get("row.folder", cur)) : sub;

    var bpm = Wd.get("selected.bpm");
    self.detailBpm.text = bpm != undefined && bpm > 0 ? "BPM  " + Math.round(bpm) : (DAN ? label(Wd.get("row.rank", cur)) : "");

    // Course / Dan detail content
    var showDan = DAN && Wd.get("row.kind", cur) != "folder" && Wd.get("row.kind", cur) != "back";
    var showCourses = !DAN && Wd.get("row.kind", cur) == "song" && Wd.get("chart.count") > 0;

    self.danAsk._visible = danConfirm;
    if (danConfirm) {
        self.danAsk.title.text = label(Wd.get("row.title", cur));
        self.danAsk.opt0.text = (danChoice == 0 ? "▶ " : "   ") + "Start Course";
        self.danAsk.opt1.text = (danChoice == 1 ? "▶ " : "   ") + "Cancel";
    }

    for (var ds = 0; ds < danSongs.length; ds++) {
        danSongs[ds]._visible = showDan && ds < Wd.get("chart.count");
        if (danSongs[ds]._visible) {
            danSongs[ds].text = (ds + 1) + ".  " + label(Wd.get("chart.name", ds)) + "  ★" + label(Wd.get("chart.stars", ds));
        }
    }
    var exCount = showDan ? Wd.get("dan.exam.count") : 0;
    for (var de = 0; de < danExams.length; de++) {
        danExams[de]._visible = showDan && de < exCount;
        if (danExams[de]._visible) {
            var tp = label(Wd.get("dan.exam.type", de));
            var nm = EXAM_LABELS[tp] == undefined ? tp : EXAM_LABELS[tp];
            var tgt = label(Wd.get("dan.exam.target", de));
            var gld = Wd.get("dan.exam.gold", de);
            danExams[de].text = nm + ":  " + tgt + (gld != undefined ? "  (Gold " + gld + ")" : "");
        }
    }

    // Normal song course pills + action pills (Back / Options / Scores)
    self.actionRow._visible = showCourses && picking;
    if (self.actionRow._visible) {
        var twoP = bothJoined();
        var p0 = isJoined(0) ? picks[0] : -99;
        var p1 = isJoined(1) ? picks[1] : -99;
        self.actionRow.bBack.text = (p0 == -3 || p1 == -3 ? "[< Back]" : "< Back");
        self.actionRow.bOpt.text = (p0 == -2 || p1 == -2 ? "[Options]" : "Options");
        self.actionRow.bBoard._visible = !twoP;
        if (!twoP) {
            self.actionRow.bBoard.text = (p0 == -1 || p1 == -1 ? "[Scores]" : "Scores");
            Wd.tint(self.actionRow.bBoard, (p0 == -1 || p1 == -1) ? "blue" : "muted");
        }
        Wd.tint(self.actionRow.bBack, (p0 == -3 || p1 == -3) ? "red" : "muted");
        Wd.tint(self.actionRow.bOpt, (p0 == -2 || p1 == -2) ? "gold" : "muted");
    }

    var totalCharts = showCourses ? Wd.get("chart.count") : 0;
    for (var cs = 0; cs < courseSlots.length; cs++) {
        var slotClip = courseSlots[cs];
        slotClip._visible = showCourses && cs < totalCharts;
        if (!slotClip._visible) continue;
        var crs = label(Wd.get("chart.course", cs));
        var cColor = "course." + (crs == "" ? "oni" : crs);
        Wd.tint(slotClip.bg, cColor);
        slotClip.name.text = label(Wd.get("chart.name", cs));
        slotClip.stars.text = "★" + label(Wd.get("chart.stars", cs));
        var sel1 = picking && isJoined(0) && picks[0] == cs;
        var sel2 = picking && isJoined(1) && picks[1] == cs;
        slotClip.m1._visible = sel1;
        slotClip.m2._visible = sel2;
        if (sel1) slotClip.m1.text = locked[0] ? "1P ✓" : "1P";
        if (sel2) slotClip.m2.text = locked[1] ? "2P ✓" : "2P";
        slotClip._alpha = !picking || sel1 || sel2 ? 100 : 58;
    }

    // Best score & top 3 leaderboard preview
    var me = isJoined(0) ? 1 : 2;
    var bestScore = !DAN ? Wd.get("best.score", me) : undefined;
    var bestCrown = !DAN ? label(Wd.get("best.crown", me)) : "";
    self.bestText.text = bestScore == undefined ? "" : "Best  " + bestScore + (bestCrown == "dondaful" ? "  ◆" : bestCrown == "fullCombo" ? "  ★" : bestCrown == "clear" ? "  ●" : "");
    var scCount = !DAN && showCourses ? Wd.get("scores.count") : 0;
    for (var rk2 = 0; rk2 < 3; rk2++) {
        ranks[rk2].text = rk2 < scCount ? (rk2 + 1) + ".  " + label(Wd.get("scores.name", rk2)) + "   " + label(Wd.get("scores.score", rk2)) : "";
    }

    renderOptions(0);
    renderOptions(1);

    // Bottom hint
    if (danConfirm) {
        self.help.text = "KA: switch   |   DON: confirm   |   Esc: cancel";
    } else if (optOpen[0] || optOpen[1]) {
        var anyEd = optEditing[0] || optEditing[1];
        self.help.text = anyEd ? "KA: - / +   |   DON: confirm   |   Esc: back" : "KA: move   |   DON: edit / done   |   Esc: close";
    } else if (picking) {
        self.help.text = bothJoined() ? "KA: chart / options   |   DON: pick   |   Esc: back" : "KA: chart / options / scores   |   DON: pick   |   Esc: back";
    } else {
        self.help.text = "KA: browse   |   DON: choose   |   Esc: back";
    }

    // Arcade timer auto-start
    if (!started && Wd.get("select.timeLeft") == 0) {
        var knd = Wd.get("row.kind", cur);
        if (DAN && Wd.get("row.playable", cur) != false) {
            started = Wd.request("course.start");
        } else if (knd == "song") {
            if (!picking) enterPicking();
            if (picks[0] < 0) picks[0] = 0;
            if (picks[1] < 0) picks[1] = 0;
            locked[0] = locked[1] = true;
            tryStartSong();
        } else if (knd == "back") {
            Wd.request("select.row", Math.max(0, cur - 1));
        } else if (Wd.get("row.opened", cur)) {
            Wd.request("select.row", Math.min(count - 1, cur + 1));
        }
    }
};
stop();
