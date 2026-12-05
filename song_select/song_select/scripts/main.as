// Starter Song & Dan Select (Festival Paper): colorful geometric card-list with blurred song background,
// 2P independent course picking, in-screen play options, leaderboard, Dan Dojo mode, and onboarding.
var self = this;
var DAN = Wd.get("screen.name") == "danSelect";
var COURSES = ["easy", "normal", "hard", "oni", "ura"];
var OPT_KEYS = ["speed", "doron", "abekobe", "random", "shinuchi"];
var OPT_LABELS = ["Speed", "Vanish", "Inverse", "Random", "Shin-uchi"];
var EXAM_LABELS = { gauge: "Soul gauge", good: "GOOD", ok: "OK", bad: "BAD", combo: "Max combo", roll: "Rolls", hits: "Total hits", score: "Score" };

var rows = [self.r0, self.r1, self.r2, self.r3, self.r4, self.r5, self.r6, self.r7, self.r8, self.r9, self.r10, self.r11, self.r12, self.r13];
var ranks = [self.rank0, self.rank1, self.rank2];
var courseSlots = [self.c0, self.c1, self.c2, self.c3, self.c4];
var danSongs = [self.ds0, self.ds1, self.ds2];
var danExams = [self.de0, self.de1, self.de2, self.de3];
var optPanels = [self.opt1, self.opt2];

var firstShown = -1;
var shownWinCount = -1;
var scroll = 0;
var scrollTarget = 0;
var scrollReady = false;
var lastCur = -1;
var lastCount = -1;
var lastTitle = undefined;
// Folder animation: rows above / below the cursor drawn this many rows off their places, easing to 0 (after an open or
// close they start where they were); opening: how many new rows came in under the cursor (they fade in).
var gapAbove = 0;
var gapBelow = 0;
var opening = 0;
var structureAsked = 0; // frames left to see the open/close we asked for
var openAfter = false;  // another folder was open: it closes first, then the cursor's opens
var focusExpand = 1;
var rowCache = {};
var listStamp = "";
var laidSw = -1;
var laidUi = -1;
var picking = false;
var danConfirm = false;
var danChoice = 0; // 0 start, 1 cancel
var started = false;
var bgAlpha = [0, 0];
self.songBg0._visible = self.songBg1._visible = false;

// Per-player course pick state (-3 = Back, -2 = Options, -1 = Leaderboard, 0..N-1 = chart index)
var picks = [0, 0];
var locked = [false, false];
var optOpen = [false, false];
var optRow = [0, 0]; // 0..4 options, 5 = Done
var optEditing = [false, false];
var optHover = [-1, -1];

// Touch drag & fling state for the card list
var listLeftX = 468;
var rowPitch = 54;
var listDrag = undefined;
var dragged = false;
var listFling = 0;
var lastRequestedRow = -1;
var pendingFolder = undefined;

function wrapRow(v, count) {
    if (count <= 0) return 0;
    return ((v % count) + count) % count;
}

function shortestDiff(target, from, count) {
    if (count <= 1) return 0;
    var d = ((target - from) % count + count) % count;
    if (d > count / 2) d -= count;
    return d;
}

function soloDrum() { return isJoined(0) || !isJoined(1) ? 0 : 1; }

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

// Opens or closes a folder row. One folder is open at a time: when another is, it closes first (and animates), then
// this one opens (onEnterFrame, openAfter), not both in one step.
function toggleFolder(row) {
    var open = Wd.get("row.opened", row) == true;
    Wd.request("sound.play", open ? "ui.cancel" : "ui.decide");
    var sibling = Wd.get("selected.openSibling");
    structureAsked = 6;
    if (!open && sibling != undefined && sibling != row) {
        Wd.request("row.close", sibling);
        openAfter = true;
        return;
    }
    Wd.request(open ? "row.close" : "row.open", row);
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
        structureAsked = 6;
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
            toggleFolder(cur);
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
Wd.on("rows.rebuilt", function() {
    firstShown = -1;
    shownWinCount = -1;
    scroll = 0;
    scrollTarget = 0;
    scrollReady = false;
    lastCur = -1;
    rowCache = {};
    listStamp = "";
    picking = false;
    danConfirm = false;
    listFling = 0;
    listDrag = undefined;
    pendingFolder = undefined;
    gapAbove = gapBelow = opening = structureAsked = 0;
    openAfter = false;
    for (var k = 0; k < rows.length; k++) rows[k].virtualSlot = rows[k].shownRow = undefined;
});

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
            rc.val.text = vtxt;
            rc.less.text = "<";
            rc.more.text = ">";
            rc.less._x = rc.val._x - rc.val.textWidth - 14;
            var showArrows = ed || optHover[d] == i || on;
            rc.less._visible = rc.more._visible = showArrows;
            Wd.tint(rc.less, ed ? "red" : "muted");
            Wd.tint(rc.more, ed ? "red" : "muted");
            Wd.tint(rc.label, on || optHover[d] == i ? "text" : "muted");
            Wd.tint(rc.val, ed ? "red" : (on ? "text" : "muted"));
        } else {
            rc.label.text = "Done";
            rc.val.text = "";
            rc.less._visible = rc.more._visible = false;
            Wd.tint(rc.label, on || optHover[d] == i ? (d == 0 ? "player.1" : "player.2") : "muted");
        }
    }
}

function stepList(delta) {
    var count = Wd.get("rows.count");
    var cur = Wd.get("selected.row");
    if (count == undefined || count <= 0 || cur == undefined) return;
    pendingFolder = undefined;
    var next = (cur + delta + count) % count;
    lastCur = next;
    scrollTarget = (scrollReady ? Math.round(scrollTarget) : cur) + delta;
    Wd.request("select.row", next);
    Wd.request("sound.play", "ui.move");
}

function applyScrollDelta(dy) {
    var count = Wd.get("rows.count");
    if (count == undefined || count <= 0) return;
    scroll -= dy / rowPitch;
    scrollTarget = Math.round(scroll);
    var nearest = wrapRow(scrollTarget, count);
    var cur = Wd.get("selected.row");
    if (nearest != cur && nearest != lastRequestedRow) {
        lastRequestedRow = nearest;
        lastCur = nearest;
        Wd.request("select.row", nearest);
        Wd.request("sound.play", "ui.move");
    }
}

function flingTick() {
    if (started || picking || optOpen[0] || optOpen[1] || danConfirm) {
        listFling = 0;
        listDrag = undefined;
        return;
    }
    if (listFling != 0) {
        applyScrollDelta(listFling);
        listFling *= 0.93;
        if (Math.abs(listFling) < 1.2) listFling = 0;
    }
}

// Text and colours of one card for row r; false when the row's data is not known yet.
function fillCard(card, r, current) {
    var title = Wd.get("row.title", r);
    var info;
    if (title != undefined) {
        info = {
            title: title, kind: Wd.get("row.kind", r), depth: Wd.get("row.depth", r), opened: Wd.get("row.opened", r),
            playable: Wd.get("row.playable", r), count: Wd.get("row.count", r), levels: Wd.get("row.levels", r),
            crown: Wd.get("row.crown", r), rank: Wd.get("row.rank", r), medal: Wd.get("row.medal", r), folder: Wd.get("row.folder", r)
        };
        rowCache[r] = info;
    } else {
        info = rowCache[r];
        if (info == undefined) return false;
    }
    card.shownRow = r;
    card.shownStamp = listStamp;
    card.shownCurrent = current;
    card.depth = info.depth;
    var kind = info.kind;
    var cKey = kind == "back" ? "muted" : genreKey(info.folder);
    Wd.tint(card.bg, current ? "paper" : "surface");
    Wd.tint(card.ribbon, cKey);
    card.focus._visible = current;
    if (current) Wd.tint(card.focus, cKey);
    card.baseAlpha = info.playable != false ? 100 : 52;
    var prefix = kind == "folder" ? (info.opened ? "- " : "+ ") : (kind == "back" ? "< " : "");
    card.title.text = prefix + info.title;
    var badge = "";
    var cr = label(info.crown);
    if (DAN) {
        var rk = label(info.rank);
        var md = label(info.medal);
        badge = (rk != "" ? rk + "  " : "") + (md == "gold" ? "★ Gold" : md == "red" ? "● Pass" : "");
    } else if (kind == "folder") {
        badge = info.count != undefined ? info.count + " songs" : "";
    } else if (kind == "song") {
        badge = (cr == "dondaful" ? "◆ " : cr == "fullCombo" ? "★ " : cr == "clear" ? "● " : "") + cleanLevels(info.levels);
    }
    card.meta.text = badge;
    Wd.tint(card.meta, kind != "song" ? "muted" : cr == "dondaful" ? "crown.dondaful" : cr == "fullCombo" ? "crown.fullCombo" : cr == "clear" ? "crown.clear" : "muted");
    return true;
}

this.onEnterFrame = function() {
    flingTick();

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
    // ponytail: the veil only tones down song art; without it the bg alone (one full-screen layer less)
    self.paperVeil._visible = bgAlpha[0] > 0 || bgAlpha[1] > 0;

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

    // Responsive 4:3 / 16:9 / ultrawide layout using stage.width and ui.scale
    var sw = Wd.get("stage.width");
    if (sw == undefined || sw < 800) sw = 1280;
    var ui = Wd.get("ui.scale");
    ui = ui > 1 ? ui : 1;
    var rowUi = 1 + (ui - 1) * 0.45;
    rowPitch = 54 * rowUi;
    var leftEdge = 640 - sw / 2;
    var rightEdge = 640 + sw / 2;
    var narrow = sw < 1080;
    var detailX = leftEdge + (narrow ? 20 : 36);
    var detailW = narrow ? 356 : 400;
    var listX = detailX + detailW + (narrow ? 20 : 32);
    var listW = Math.max(460, Math.min(760, rightEdge - listX - (narrow ? 20 : 36)));
    // Wider than the panel and list need (a phone, ultrawide): the two sit in the middle, not against the left edge.
    var spare = rightEdge - (narrow ? 20 : 36) - (listX + listW);
    if (spare > 0) {
        detailX += spare / 2;
        listX += spare / 2;
    }
    listLeftX = listX;

    var maxDetailH = Math.max(360, Math.min(560, 720 - 66 * ui - 76));
    var listTop = Math.max(56, 48 * ui);
    var listBottom = 720 - 66 * ui - 14;
    if (sw != laidSw || ui != laidUi) { // the static layout only when the stage or interface size changes
        laidSw = sw;
        laidUi = ui;
        self.pathCard._x = detailX;
        self.pathCard._xscale = detailW / 32 * 100;
        self.pathLabel._x = detailX + 18;
        self.pathLabel._width = detailW - 36;
        self.detailBg._x = detailX;
        self.detailBg._xscale = detailW / 32 * 100;
        self.detailBg._yscale = maxDetailH / 32 * 100;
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
        var hideHint = ui >= 1.35 || narrow;
        self.hintBg._visible = self.help._visible = !hideHint;
        if (!hideHint) {
            var hintW = 580;
            self.hintBg._x = 640 - hintW / 2;
            self.hintBg._xscale = hintW / 32 * 100;
            self.help._xscale = 100;
        }
        self.listMask._x = listX - 8;
        self.listMask._y = listTop;
        self.listMask._xscale = (listW + 16) / 16 * 100;
        self.listMask._yscale = Math.max(100, listBottom - listTop) / 16 * 100;
    }

    var cur = Wd.get("selected.row"), count = Wd.get("rows.count");
    if (cur == undefined || count == undefined || count <= 0) return;

    var moving = (listDrag != undefined && dragged) || listFling != 0;
    var title = Wd.get("selected.title");
    if (structureAsked > 0) structureAsked--;
    if (scrollReady && (count != lastCount || structureAsked > 0 && cur != lastCur)) {
        // A folder opened or closed: the list is rebuilt around the cursor's row. The scroll follows that row at once
        // and the rows start where they were drawn (gaps), easing into their new places; the cards are other cards
        // now, so this tick draws without a tween from the last (a frame of rows sliding to wrong places).
        var above = cur - lastCur;                   // rows that came in (+) or went (-) above the cursor's row
        var below = count - lastCount - above;       // and below it
        if (title == lastTitle) {
            gapAbove += above;
            gapBelow -= below;
            opening = below > 0 ? below : 0;
        } else {
            gapAbove = gapBelow = opening = 0;      // the cursor went to another row (closed from inside): no slide
        }
        scroll = cur + (scroll - scrollTarget);
        scrollTarget = cur;
        lastCur = cur;
        pendingFolder = undefined;
        structureAsked = 0;
        Wd.request("tween.cut");
    }
    lastTitle = title;
    lastCount = count;
    if (!scrollReady) {
        scroll = cur;
        scrollTarget = cur;
        lastCur = cur;
        scrollReady = true;
    } else if (!moving) {
        lastRequestedRow = -1;
        if (cur != lastCur) {
            // Engine moved cursor externally (drum rim, search, etc.): glide by shortest modular path.
            scrollTarget = Math.round(scroll + shortestDiff(cur, scroll, count));
            lastCur = cur;
        }
        var diff = scrollTarget - scroll;
        if (Math.abs(diff) < 0.004) {
            scroll = scrollTarget;
        } else {
            scroll += diff * 0.22;
        }
    }
    var settled = !moving && Math.abs(scrollTarget - scroll) < 0.06;
    if (pendingFolder != undefined && settled && cur == pendingFolder.row && Math.abs(scroll - pendingFolder.v) < 0.06) {
        var f = pendingFolder.row;
        pendingFolder = undefined;
        if (Wd.get("row.kind", f) == "folder") toggleFolder(f);
    }
    gapAbove *= 0.72;
    gapBelow *= 0.72;
    if (Math.abs(gapAbove) < 0.01) gapAbove = 0;
    if (Math.abs(gapBelow) < 0.01) gapBelow = 0;
    if (gapBelow == 0) opening = 0;
    if (openAfter && settled && Math.abs(gapAbove) < 0.05 && Math.abs(gapBelow) < 0.05 && structureAsked == 0) {
        openAfter = false;
        if (Wd.get("row.kind", cur) == "folder" && Wd.get("row.opened", cur) != true) {
            structureAsked = 6;
            Wd.request("row.open", cur);
        }
    }
    focusExpand += ((settled ? 1 : 0) - focusExpand) * (settled ? 0.22 : 0.35);
    if (focusExpand < 0.005) focusExpand = 0; else if (focusExpand > 0.995) focusExpand = 1;

    var center = Math.round(scroll);
    var anchor = wrapRow(center, count);
    var winFirst = count <= 200 ? 0 : Math.max(0, Math.min(anchor - 18, count - 40));
    // Up to 200 rows: all of them, asked once (a window as long as the list was one row short after every open: the
    // new rows had no data for a frame).
    var winLen = count <= 200 ? 200 : Math.min(40, count);
    if (winFirst != firstShown || winLen != shownWinCount || Wd.get("row.kind", anchor) == undefined) {
        firstShown = winFirst;
        shownWinCount = winLen;
        Wd.request("rows.window", winFirst, winLen);
    }

    var curColorKey = genreKey(Wd.get("row.folder", cur));
    // Opening or closing a folder moves every row below it: cached rows and filled cards are stale then.
    var stamp = count + "/" + firstShown + "/" + Wd.get("row.opened", cur);
    if (stamp != listStamp) {
        listStamp = stamp;
        rowCache = {};
    }

    // Update 14 infinitely looping carousel cards inside a clip mask (cards slide under the list's top and bottom edges)
    for (var i = 0; i < rows.length; i++) {
        var v = center - 6 + i;
        var r = wrapRow(v, count);
        var card = rows[wrapRow(v, rows.length)];
        card.virtualSlot = v;
        card.rowIndex = r;
        var offset = v - scroll;
        var grow = Math.max(0, 1 - Math.abs(offset)) * focusExpand;
        var current = v == center && r == cur;
        var below = v - center;
        // New rows under an opening folder slide out from under it (never above it) and fade in.
        var gap = below < 0 ? gapAbove : below > 0 ? Math.max(gapBelow, opening > 0 && below <= opening ? 1 - below : gapBelow) : 0;
        var top = 264 + (offset + gap) * rowPitch + 44 * rowUi * focusExpand * Math.max(0, Math.min(1, offset + gap));
        var h = (46 + 44 * grow) * rowUi;
        var visible = top + h > listTop && top < listBottom;
        // ponytail: a card's text and colours change only when its row, the list (stamp) or the cursor on it changes
        if (visible && (card.shownRow != r || card.shownStamp != listStamp || card.shownCurrent != current)) {
            visible = fillCard(card, r, current);
        }
        card._visible = visible;
        if (!visible) continue;

        var indent = current || card.depth == undefined ? 0 : Math.min(card.depth, 3) * 14;
        var cw = Math.max(320, listW - indent);
        card._x = listX + indent;
        card._y = top;
        card._alpha = card.baseAlpha * (opening > 0 && below > 0 && below <= opening ? 1 - Math.abs(gapBelow) / opening : 1);
        card.bg._xscale = card.focus._xscale = cw / 32 * 100;
        card.meta._x = cw - 216;
        card.bg._yscale = card.ribbon._yscale = h / 32 * 100;
        if (current) card.focus._yscale = h / 32 * 100;
        card.title._y = 10 + 10 * grow;
        card.meta._y = 13 + 10 * grow;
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
    self.actionRow._visible = showCourses;
    if (self.actionRow._visible) {
        var twoP = bothJoined();
        var p0 = picking && isJoined(0) ? picks[0] : -99;
        var p1 = picking && isJoined(1) ? picks[1] : -99;
        self.actionRow.bBack._visible = picking;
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

    // Best score & top 3 leaderboard preview (hide online ranks when interface size is large so card stays above bottom bar)
    var me = isJoined(0) ? 1 : 2;
    var bestScore = !DAN ? Wd.get("best.score", me) : undefined;
    var bestCrown = !DAN ? label(Wd.get("best.crown", me)) : "";
    self.bestText._visible = 476 + 32 < 76 + maxDetailH;
    self.bestText.text = bestScore == undefined ? "" : "Best  " + bestScore + (bestCrown == "dondaful" ? "  ◆" : bestCrown == "fullCombo" ? "  ★" : bestCrown == "clear" ? "  ●" : "");
    var showRanks = ui < 1.35 && 566 + 26 < 76 + maxDetailH;
    var scCount = !DAN && showCourses && showRanks ? Wd.get("scores.count") : 0;
    for (var rk2 = 0; rk2 < 3; rk2++) {
        ranks[rk2]._visible = showRanks;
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

// ---- Pointer (mouse & touch) ----------------------------------------------------------------------------------------
function tapCard(card) {
    if (dragged || started || danConfirm || optOpen[0] || optOpen[1]) return;
    var r = card.rowIndex;
    var v = card.virtualSlot;
    var count = Wd.get("rows.count");
    if (r == undefined || v == undefined || count == undefined || r < 0 || r >= count) return;
    if (picking) leavePicking();
    var cur = Wd.get("selected.row");
    var kind = Wd.get("row.kind", r);
    var atCenter = Math.abs(v - scroll) < 0.12 && r == cur;
    pendingFolder = undefined;
    if (kind == "back") {
        goBack();
        return;
    }
    if (kind == "folder") {
        if (atCenter) {
            toggleFolder(r);
        } else {
            scrollTarget = v;
            lastCur = r;
            if (r != cur) Wd.request("select.row", r);
            Wd.request("sound.play", "ui.move");
            pendingFolder = { row: r, v: v };
        }
        return;
    }
    if (!atCenter) {
        scrollTarget = v;
        lastCur = r;
        if (r != cur) Wd.request("select.row", r);
        Wd.request("sound.play", "ui.move");
        return;
    }
    if (DAN) {
        if (Wd.get("row.playable", r) != false) {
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
}

for (var ri = 0; ri < rows.length; ri++) {
    rows[ri].onRelease = (function(card) { return function() { tapCard(card); }; })(rows[ri]);
}

function wireCourseSlot(cs) {
    courseSlots[cs].onRelease = function() {
        if (started || DAN || optOpen[0] || optOpen[1]) return;
        var d = soloDrum();
        if (!picking) {
            enterPicking();
            picks[d] = cs;
            tellChart(d);
            return;
        }
        if (picks[d] != cs) {
            picks[d] = cs;
            locked[d] = false;
            tellChart(d);
            Wd.request("sound.play", "ui.move");
            return;
        }
        tellChart(d);
        locked[d] = true;
        tryStartSong();
    };
}
for (var ci = 0; ci < courseSlots.length; ci++) wireCourseSlot(ci);

self.actionRow.bBack.onRelease = function() {
    if (!started && picking && !optOpen[0] && !optOpen[1]) leavePicking();
};
self.actionRow.bOpt.onRelease = function() {
    if (started || DAN) return;
    var d = soloDrum();
    optOpen[d] = !optOpen[d];
    optRow[d] = 0;
    optEditing[d] = false;
    Wd.request("sound.play", optOpen[d] ? "ui.decide" : "ui.cancel");
};
self.actionRow.bBoard.onRelease = function() {
    if (!started && !DAN && !bothJoined()) {
        Wd.request("sound.play", Wd.request("scores.show") ? "ui.decide" : "ui.cancel");
    }
};

function wireOptPanel(d) {
    var panel = optPanels[d];
    var optClips = [panel.r0, panel.r1, panel.r2, panel.r3, panel.r4, panel.r5];
    for (var i = 0; i < optClips.length; i++) {
        (function(rc, idx) {
            rc.hit._visible = false;
            rc.hitArea = rc.hit;
            rc.onRollOver = function() { optHover[d] = idx; };
            rc.onRollOut = function() { if (optHover[d] == idx) optHover[d] = -1; };
            rc.onRelease = function() {
                if (!optOpen[d]) return;
                if (idx >= OPT_KEYS.length) {
                    optOpen[d] = false;
                    optEditing[d] = false;
                    Wd.request("sound.play", "ui.cancel");
                    return;
                }
                optRow[d] = idx;
                optEditing[d] = true;
                var x = this._xmouse;
                var step = (x > rc.less._x - 24 && x < rc.less._x + 24) ? -1 : 1;
                Wd.request("options.step", OPT_KEYS[idx], step, d + 1);
                Wd.request("sound.play", "ui.move");
            };
        })(optClips[i], i);
    }
}
wireOptPanel(0);
wireOptPanel(1);

self.danAsk.opt0.onRelease = function() {
    if (danConfirm && !started) {
        Wd.request("sound.play", "ui.enter");
        started = Wd.request("course.start");
    }
};
self.danAsk.opt1.onRelease = function() {
    if (danConfirm) {
        danConfirm = false;
        Wd.request("sound.play", "ui.cancel");
    }
};
self.emptyCard.onRelease = function() {
    if (!DAN && Wd.get("songs.total") == 0) Wd.request("select.menu");
};

// Mouse wheel & touch drag/fling + click outside options panel closes it.
var pointer = new Object();
pointer.onMouseDown = function() {
    listFling = 0;
    dragged = false;
    lastRequestedRow = -1;
    if (optOpen[0] || optOpen[1]) {
        var inside = (optOpen[0] && optPanels[0].hitTest(_root._xmouse, _root._ymouse, false))
            || (optOpen[1] && optPanels[1].hitTest(_root._xmouse, _root._ymouse, false));
        if (!inside) {
            optOpen[0] = optOpen[1] = false;
            optEditing[0] = optEditing[1] = false;
        }
        listDrag = undefined;
        return;
    }
    if (!started && !danConfirm && _root._xmouse >= listLeftX - 16) {
        listDrag = { y: _root._ymouse, last: _root._ymouse, v: 0 };
    } else {
        listDrag = undefined;
    }
};
pointer.onMouseMove = function() {
    if (listDrag == undefined) return;
    var y = _root._ymouse;
    var dy = y - listDrag.last;
    listDrag.v = listDrag.v * 0.5 + dy * 0.5;
    listDrag.last = y;
    if (!dragged && Math.abs(y - listDrag.y) < 12) return;
    if (!dragged) {
        listDrag.y = y; // no jump by the dead zone
        pendingFolder = undefined;
        if (picking) leavePicking();
    }
    dragged = true;
    applyScrollDelta(y - listDrag.y);
    listDrag.y = y;
};
pointer.onMouseUp = function() {
    if (listDrag != undefined && dragged && Math.abs(listDrag.v) > 3.5) {
        listFling = listDrag.v;
    }
    listDrag = undefined;
};
pointer.onMouseWheel = function(delta) {
    if (delta == 0 || started) return;
    var side = delta > 0 ? "left" : "right";
    if (danConfirm || optOpen[0] || optOpen[1] || picking) {
        hit(soloDrum(), side, "ka");
    } else {
        stepList(delta > 0 ? -1 : 1);
    }
};
Mouse.addListener(pointer);

// Top-right buttons: Search, Pause (app.back), Bell (notices.open).
function wireTopButton(btn, onTap) {
    Wd.tint(btn.disc, "surface");
    Wd.tint(btn.ring, "line");
    Wd.tint(btn.icon, "muted");
    btn.onRelease = onTap;
    btn.onRollOver = function() { Wd.tint(btn.ring, "red"); Wd.tint(btn.icon, "text"); };
    btn.onRollOut = function() { Wd.tint(btn.ring, "line"); Wd.tint(btn.icon, "muted"); };
}

wireTopButton(self.searchButton, function() {
    if (!started && !DAN) {
        Wd.request("sound.play", Wd.request("search.open") ? "ui.decide" : "ui.cancel");
    }
});
self.searchButton._visible = !DAN;

wireTopButton(self.pauseButton, function() { Wd.request("app.back"); });

wireTopButton(self.bellButton, function() { Wd.request("notices.open"); });
Wd.tint(self.bellButton.badge, "red");
Wd.on("notices.count", function(count) { self.bellButton.badge._visible = count > 0; });
self.bellButton.badge._visible = Wd.get("notices.count") > 0;

stop();
