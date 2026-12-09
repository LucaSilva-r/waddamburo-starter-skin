// Starter Song Select, also Dan Select (scenes.json uses this movie for both). Places and sizes are in movie.json;
// this script says what shows and answers the drums and the pointer.
//
// The list: 13 cards recycled around the cursor. Each sits at a place in an endless list (v; its row is v modulo the
// row count, so the list loops). The list layer is a wheel (movie.json): when the cursor moves, each card is given its
// new place and the engine eases it there; a card coming into view starts where it would have been. When a folder opens or closes the rows below the cursor slide out from under it.
//
// Modes: "list" (browsing), "course" (each joined drum picks a chart, both picked starts the song), "ask" (Dan: start
// this course?). Play options are a panel per drum on top of any of them.
var self = this;
var page = self.page;
var detail = page.detail;
var DAN = Wd.get("screen.name") == "danSelect";

var CARDS = 13, ABOVE = 6;   // cards, of them above the cursor
var PITCH = 54, GROW = 44;   // card spacing; the cursor's card is this much taller (its sub line)
var OPTS = ["speed", "doron", "abekobe", "random", "shinuchi"];
var OPT_NAMES = ["Speed", "Vanish", "Inverse", "Random", "Shin-uchi"];
var EXAMS = { soul_gauge: "Soul gauge", goods: "GOOD", oks: "OK", bads: "BAD", combo: "Max combo", hits: "Total hits",
    score: "Score", rolls: "Rolls" };
var CROWN = { clear: "● ", fullCombo: "★ ", dondaful: "◆ " };
var GENRES = { "pop": "jpop", "j-pop": "jpop", "pops": "jpop", "anime": "anime", "アニメ": "anime", "vocaloid": "vocaloid",
    "ボーカロイド": "vocaloid", "kids": "doyo", "children and folk": "doyo", "童謡": "doyo", "variety": "variety",
    "バラエティ": "variety", "classical": "classic", "classic": "classic", "クラシック": "classic", "game music": "game",
    "game": "game", "ゲームミュージック": "game", "namco original": "namco", "namco": "namco", "ナムコオリジナル": "namco" };
var ANY = ["jpop", "anime", "vocaloid", "doyo", "variety", "classic", "game", "namco"];

var mode = "list";
var started = false;
var askNo = false;               // the Dan prompt's cursor is on Cancel
var pick = [0, 0];               // each drum's item in course mode: a chart, then Options, then Scores
var locked = [false, false];     // that drum has picked its chart
var optRow = [-1, -1];           // each drum's options panel: its row (5 = Done), -1 closed
var optEdit = [false, false];    // the row's value is being changed (KA steps it)

function label(v) { return v == undefined ? "" : "" + v; }
function wrap(v, n) { return n <= 0 ? 0 : ((v % n) + n) % n; }
function joined(d) { return Wd.get("player.joined", d + 1) == true; }
function out(d) { return Wd.get("player.joined", d + 1) == false; } // (undefined: no session, e.g. a test start)
function two() { return joined(0) && joined(1); }
function solo() { return joined(0) || !joined(1) ? 0 : 1; }
function sound(name) { Wd.request("sound.play", name); }

// A folder's colour: its genre's when its name is one, else one picked by the name (so it stays the same).
function genreColor(name) {
    var k = label(name).toLowerCase();
    if (k == "") return "muted";
    if (GENRES[k] != undefined) return "genre." + GENRES[k];
    var h = 0;
    for (var i = 0; i < k.length; i++) h = (h * 31 + k.charCodeAt(i)) % 997;
    return "genre." + ANY[h % ANY.length];
}

Wd.tint(self.topRed, DAN ? "blue" : "red");
Wd.tint(self.botBlue, DAN ? "red" : "blue");

// ---- The list --------------------------------------------------------------------------------------------------------

var cards = []; // attached at the end, once their pointer handlers are defined
var at = 0;                // the cursor's place in the endless list
var lastRow = -1, lastCount = -1, fresh = true, want = undefined, windowFirst = -1;

function cardY(v, cursor) { return (v - cursor) * PITCH + (v > cursor ? GROW : 0); }

// Puts the cards around the cursor. from: where the cursor was; fresh: the rows changed under the cards.
function layOut(from) {
    var count = Wd.get("rows.count"), cur = Wd.get("selected.row");
    for (var v = at - ABOVE; v < at - ABOVE + CARDS; v++) {
        var c = cards[wrap(v, CARDS)];
        if (fresh || c.v != v) {
            c.v = v;
            c.row = wrap(cur + v - at, count);
            c.filled = false;
            c.waiting = 6; // ticks it keeps its old words while the engine sends the row's
            // fresh: new rows come out from under the cursor's
            var a = c.a == undefined ? 1 : c.a;
            if (!fresh) c.wheelSet(cardY(v, from), a);
            else c.wheelSet(v > at ? 0 : cardY(v, at), v > at ? 0 : a);
        }
        c.s = cardY(v, at);
        // The cursor's card on top, then the nearer the cursor the higher: rows sliding out come from behind it.
        c.swapDepths(100 - 2 * Math.abs(v - at) - (v > at ? 1 : 0));
        var h = (v == at ? 46 + GROW : 46) / 32 * 100;
        c.a = c.dim ? 0.52 : 1;
        c.wheelTo(c.s, c.a);
        c.bg.tween({ _yscale: h }, 10, "out");
        c.ribbon.tween({ _yscale: h }, 10, "out");
        c.focus._visible = c.sub._visible = v == at;
        Wd.tint(c.bg, v == at ? "paper" : "surface");
    }
    fresh = false;
}

// A song's stars per course, "3,5,6,7," -> "3 5 6 7".
function stars(levels) {
    var s = label(levels), t = "";
    for (var i = 0; i < s.length; i++) t += s.charAt(i) == "," ? " " : s.charAt(i);
    while (t.length > 0 && t.charAt(t.length - 1) == " ") t = t.substr(0, t.length - 1);
    return t;
}

// A card's words and colours, once the engine has sent its row.
function fill(c) {
    var r = c.row;
    var title = Wd.get("row.title", r);
    if (title == undefined) return;
    c.filled = true;
    var kind = Wd.get("row.kind", r);
    var crown = label(Wd.get("row.crown", r));
    c.title.text = (kind == "folder" ? (Wd.get("row.opened", r) ? "- " : "+ ") : kind == "back" ? "< " : "") + title;
    c.sub.text = kind == "folder" ? label(Wd.get("row.count", r)) + " songs" : label(Wd.get("row.subtitle", r));
    c.meta.text = "";
    if (DAN) c.meta.text = label(Wd.get("row.medal", r)) == "gold" ? "★ Gold" : Wd.get("row.medal", r) == "red" ? "● Pass" : "";
    else if (kind == "song") c.meta.text = (CROWN[crown] == undefined ? "" : CROWN[crown]) + stars(Wd.get("row.levels", r));
    Wd.tint(c.meta, CROWN[crown] == undefined ? "muted" : "crown." + crown);
    var color = kind == "back" ? "muted" : genreColor(Wd.get("row.folder", r));
    Wd.tint(c.ribbon, color);
    Wd.tint(c.focus, color);
    var depth = Wd.get("row.depth", r);
    var indent = depth > 0 ? Math.min(depth, 3) * 14 : 0;
    c.bg._x = c.ribbon._x = c.focus._x = indent; // the wheel places the card itself
    c.title._x = c.sub._x = 30 + indent;
    c.bg._xscale = c.focus._xscale = (776 - indent) / 32 * 100;
    c.dim = Wd.get("row.playable", r) == false;
    c.a = c.dim ? 0.52 : 1;
    c.wheelTo(c.s, c.a);
}

// A row's data changed (it came in, or a folder opened above it): its card fills again.
Wd.on("row.title", function(r) {
    for (var i = 0; i < CARDS; i++) if (cards[i].row == r) cards[i].filled = false;
});
Wd.on("rows.rebuilt", function() { fresh = true; mode = "list"; });

function followCursor() {
    var count = Wd.get("rows.count"), cur = Wd.get("selected.row");
    if (count == undefined || cur == undefined || count <= 0) {
        for (var h = 0; h < CARDS; h++) cards[h]._visible = false;
        return;
    }
    // Up to 200 rows the engine sends them all; past that a window around the cursor. ponytail: rows past the window
    // (the list's far end, looped round above the first row) stay blank.
    var first = count <= 200 ? 0 : Math.max(0, Math.min(count - 200, Math.floor(cur / 50) * 50 - 75));
    if (first != windowFirst || count != lastCount) {
        windowFirst = first;
        Wd.request("rows.window", first, 200);
    }
    if (count != lastCount || fresh) {
        // A folder opened or closed (or the list was rebuilt): the cards are other rows now. The cursor keeps its card
        // (at stays), so the folder row stays drawn on top of the rows coming out from under it.
        fresh = true;
        layOut(at);
        Wd.request("tween.cut");
    } else if (cur != lastRow) {
        var from = at;
        var d = wrap(cur - lastRow, count);
        // A step we asked for (a tap far down the looped list) goes that way; else the shortest way round.
        at += want != undefined && wrap(lastRow + want, count) == cur ? want : d > count / 2 ? d - count : d;
        layOut(from);
    }
    want = undefined;
    lastRow = cur;
    lastCount = count;
    for (var i = 0; i < CARDS; i++) {
        if (!cards[i].filled) fill(cards[i]);
        cards[i]._visible = cards[i].filled || cards[i].waiting-- > 0;
    }
}

function stepList(step) {
    var count = Wd.get("rows.count");
    if (count == undefined || count <= 0) return;
    want = step;
    openRow = -1; // a step cancels a tapped folder's open
    Wd.request("select.row", wrap(Wd.get("selected.row") + step, count));
    sound("ui.move");
}

// ---- Choosing --------------------------------------------------------------------------------------------------------

function start(request) {
    sound("ui.enter");
    started = Wd.request(request);
}

// Tells the engine which chart this drum has on (its scores show, song.start plays it).
function tellChart(d) {
    if (pick[d] >= Wd.get("chart.count")) return;
    Wd.request("select.course", Wd.get("chart.course", pick[d]));
    Wd.request("select.chart", pick[d], d + 1);
}

function courseMode() {
    mode = "course";
    for (var d = 0; d < 2; d++) {
        pick[d] = 0;
        locked[d] = false;
        if (!out(d)) tellChart(d);
    }
    sound("ui.decide");
}

function lockChart(d) {
    tellChart(d);
    locked[d] = true;
    sound("ui.decide");
    if ((locked[0] || !joined(0)) && (locked[1] || !joined(1))) start("song.start"); // every drum in has picked
}

function openOptions(d) {
    optRow[d] = 0;
    optEdit[d] = false;
    sound("ui.decide");
}

// DON on the cursor's row.
function decide() {
    var cur = Wd.get("selected.row");
    var kind = Wd.get("row.kind", cur);
    if (kind == "back") back();
    else if (kind == "folder") {
        var open = Wd.get("row.opened", cur) == true;
        sound(open ? "ui.cancel" : "ui.decide");
        Wd.request(open ? "row.close" : "row.open", cur);
    } else if (DAN) {
        if (Wd.get("row.playable", cur) == false) sound("ui.cancel");
        else { mode = "ask"; askNo = false; sound("ui.decide"); }
    } else if (kind == "song" && Wd.get("chart.count") > 0) courseMode();
    else if (kind == "chart") start("song.start");
}

function back() {
    if (optRow[0] >= 0 || optRow[1] >= 0) {
        optRow[0] = optRow[1] = -1;
    } else if (mode != "list") {
        mode = "list";
    } else {
        var parent = Wd.get("selected.parent");
        if (parent != undefined && parent >= 0) Wd.request("row.close", parent);
        else Wd.request("select.title");
    }
    sound("ui.cancel");
}

function hit(d, side, part) {
    if (started) return;
    if (Wd.get("songs.total") == 0) {
        if (part == "don") Wd.request("select.menu");
        return;
    }
    if (out(d)) {
        if (part == "don" && !DAN) Wd.request("select.join", d + 1);
        return;
    }
    var step = side == "left" ? -1 : 1;
    var don = part == "don";
    if (optRow[d] >= 0) {
        // KA moves between rows; DON on a row changes it (then KA steps its value, DON is done); DON on Done closes.
        if (optEdit[d]) {
            if (don) optEdit[d] = false;
            else Wd.request("options.step", OPTS[optRow[d]], step, d + 1);
        } else if (!don) optRow[d] = Math.max(0, Math.min(OPTS.length, optRow[d] + step));
        else if (optRow[d] == OPTS.length) optRow[d] = -1;
        else optEdit[d] = true;
    } else if (mode == "ask") {
        if (!don) { askNo = !askNo; sound("ui.move"); }
        else if (askNo) back();
        else start("course.start");
    } else if (mode == "course") {
        var n = Wd.get("chart.count");
        if (!don) {
            if (locked[d]) return;
            pick[d] = wrap(pick[d] + step, n + (two() ? 1 : 2));
            tellChart(d);
            sound("ui.move");
        } else if (locked[d]) { locked[d] = false; sound("ui.cancel"); }
        else if (pick[d] < n) lockChart(d);
        else if (pick[d] == n) openOptions(d);
        else sound(Wd.request("scores.show") ? "ui.decide" : "ui.cancel");
    } else if (don) decide();
    else stepList(step);
}

Wd.on("drum.hit", function(side, part) { hit(0, side, part); }, 1);
Wd.on("drum.hit", function(side, part) { hit(1, side, part); }, 2);
Wd.on("select.back", back);

// The arcade countdown ran out: play what the cursor is on, walking into folders until it is on something playable.
function timeUp() {
    var cur = Wd.get("selected.row");
    var kind = Wd.get("row.kind", cur);
    if (DAN && kind == "course") start("course.start");
    else if (kind == "song" && Wd.get("chart.count") > 0) {
        if (mode != "course") courseMode();
        for (var d = 0; d < 2; d++) if (!out(d) && !locked[d]) { if (pick[d] >= Wd.get("chart.count")) pick[d] = 0; lockChart(d); }
    } else if (kind == "folder" && !Wd.get("row.opened", cur)) Wd.request("row.open", cur);
    else Wd.request("select.row", wrap(cur + 1, Wd.get("rows.count")));
}

// ---- What shows ------------------------------------------------------------------------------------------------------

function showDetail() {
    var cur = Wd.get("selected.row");
    var kind = Wd.get("row.kind", cur);
    var color = genreColor(Wd.get("row.folder", cur));
    Wd.tint(page.pathPill, color);
    Wd.tint(page.bar, color);
    var path = label(Wd.get("selected.path"));
    page.path.text = path != "" ? path : DAN ? "Dan Dojo" : "Library";
    detail.sub.text = kind == "folder" ? label(Wd.get("row.count", cur)) + " songs" : label(Wd.get("row.subtitle", cur));

    var charts = Wd.get("chart.count");
    var songs = !DAN && kind == "song" && charts > 0;
    for (var i = 0; i < 5; i++) {
        var p = detail["c" + i];
        p._visible = songs && i < charts;
        if (!p._visible) continue;
        Wd.tint(p.bg, "course." + label(Wd.get("chart.course", i)));
        p.name.text = label(Wd.get("chart.name", i));
        p.right.text = marks(i) + "★" + label(Wd.get("chart.stars", i));
        p._alpha = mode != "course" || marks(i) != "" ? 100 : 55;
    }
    detail.options._visible = songs;
    detail.options.name.text = "Options";
    detail.options.right.text = marks(charts);
    Wd.tint(detail.options.bg, mode == "course" && marks(charts) != "" ? "gold" : "muted");
    detail.scores._visible = songs && !two();
    detail.scores.name.text = "Scores";
    detail.scores.right.text = marks(charts + 1);
    Wd.tint(detail.scores.bg, mode == "course" && marks(charts + 1) != "" ? "blue" : "muted");

    var course = DAN && kind == "course";
    for (var s = 0; s < 3; s++) {
        detail["dan" + s]._visible = course && s < charts;
        detail["dan" + s].text = (s + 1) + ".  " + label(Wd.get("chart.name", s)) + "  ★" + label(Wd.get("chart.stars", s));
    }
    var exams = course ? Wd.get("dan.exam.count") : 0;
    for (var e = 0; e < 4; e++) {
        var line = detail["exam" + e];
        line._visible = e < exams;
        if (!line._visible) continue;
        var type = label(Wd.get("dan.exam.type", e));
        var gold = Wd.get("dan.exam.gold", e);
        line.text = (EXAMS[type] == undefined ? type : EXAMS[type]) + ":  " + label(Wd.get("dan.exam.target", e))
            + (gold > 0 ? "  (gold " + gold + ")" : "");
    }
    detail.best._visible = songs;
    var ranks = songs ? Wd.get("scores.count") : 0;
    for (var r = 0; r < 3; r++) {
        detail["rank" + r]._visible = r < ranks;
        detail["rank" + r].text = (r + 1) + ".  " + label(Wd.get("scores.name", r)) + "   " + label(Wd.get("scores.score", r));
    }
}

// "1P", "2P" or both on the item each drum has on in course mode ("✓" once picked).
function marks(item) {
    var s = "";
    for (var d = 0; d < 2; d++) {
        if (mode == "course" && !out(d) && pick[d] == item) s += (d + 1) + "P" + (locked[d] ? "✓" : "") + "  ";
    }
    return s;
}

function optValue(key, d) {
    if (key == "speed") return label(Wd.get("player.speed", d + 1)) + "x";
    if (key == "random") return ["Off", "Kimagure", "Detarame"][Wd.get("player.random", d + 1)];
    var on = key == "doron" ? Wd.get("player.doron", d + 1) : key == "abekobe" ? Wd.get("player.abekobe", d + 1)
        : Wd.get("player.shinuchi", d + 1);
    return on ? "On" : "Off";
}

function showOptions(d) {
    var panel = self["opt" + (d + 1)];
    panel._visible = optRow[d] >= 0;
    if (!panel._visible) return;
    panel.title.text = (d + 1) + "P Play Options";
    for (var i = 0; i <= OPTS.length; i++) {
        var row = panel["r" + i];
        var on = optRow[d] == i;
        row.tick._visible = on;
        Wd.tint(row.tick, optEdit[d] ? "gold" : "player." + (d + 1));
        row.label.text = i < OPTS.length ? OPT_NAMES[i] : "Done";
        row.value.text = i < OPTS.length ? (on && optEdit[d] ? "< " + optValue(OPTS[i], d) + " >" : optValue(OPTS[i], d)) : "";
        Wd.tint(row.label, on ? "text" : "muted");
    }
}

function showHelp() {
    var text = "KA: browse   |   DON: choose   |   Esc: back";
    if (optRow[0] >= 0 || optRow[1] >= 0) text = "KA: move / change   |   DON: edit / done";
    else if (mode == "ask") text = "KA: switch   |   DON: confirm   |   Esc: cancel";
    else if (mode == "course") text = "KA: chart / options   |   DON: pick   |   Esc: back";
    page.hint.words.text = text;
}

function showAsk() {
    self.ask._visible = mode == "ask";
    if (mode != "ask") return;
    self.ask.title.text = label(Wd.get("selected.title"));
    self.ask.yes.text = (askNo ? "" : "▶ ") + "Start course";
    self.ask.no.text = (askNo ? "▶ " : "") + "Cancel";
}

this.onEnterFrame = function() {
    var empty = !DAN && Wd.get("songs.total") == 0;
    self.empty._visible = empty;
    page._visible = !empty;
    if (empty) return;
    followCursor();
    if (openRow >= 0 && --openIn <= 0) {
        if (Wd.get("selected.row") == openRow && mode == "list") decide();
        openRow = -1;
    }
    showDetail();
    showOptions(0);
    showOptions(1);
    showAsk();
    showHelp();
    if (!started && Wd.get("select.timeLeft") == 0) timeUp();
};
self.empty.title.text = "No songs found yet";
self.empty.yes.text = "Hit DON to open Settings";
self.ask.body._visible = self.empty.no._visible = false;

// ---- Pointer ---------------------------------------------------------------------------------------------------------

// A drag on the list moves the cursor a row per card height; a press without a drag is a tap.
var dragY = undefined, dragged = false;
function pressCard() { dragY = _root._ymouse; dragged = false; }
var dragger = new Object();
dragger.onMouseMove = function() {
    if (dragY == undefined || started) return;
    var dy = _root._ymouse - dragY;
    if (Math.abs(dy) < PITCH) return;
    dragged = true;
    mode = "list";
    dragY += dy > 0 ? PITCH : -PITCH;
    stepList(dy > 0 ? -1 : 1);
};
dragger.onMouseUp = function() { dragY = undefined; };
dragger.onMouseWheel = function(delta) {
    if (delta == 0 || started) return;
    if (mode == "list" && optRow[0] < 0 && optRow[1] < 0) stepList(delta > 0 ? -1 : 1);
    else hit(solo(), delta > 0 ? "left" : "right", "ka");
};
Mouse.addListener(dragger);

// A tap on the cursor's card chooses it; on another card moves the cursor there (a folder then opens once the list
// has scrolled to it: openIn ticks, the cards' tween).
var openRow = -1, openIn = 0;
function tapCard() {
    if (dragged || started || optRow[0] >= 0 || optRow[1] >= 0 || !this.filled) return;
    mode = "list";
    if (this.v == at) decide();
    else {
        want = this.v - at;
        Wd.request("select.row", this.row);
        sound("ui.move");
        if (Wd.get("row.kind", this.row) == "folder") { openRow = this.row; openIn = 12; }
    }
}

// The detail panel's pills: a course picks it (tapped again: plays it), Options opens the panel, Scores the board.
function tapPill(item) {
    return function() {
        if (started) return;
        var d = solo(), n = Wd.get("chart.count");
        if (item == n + 1) { sound(Wd.request("scores.show") ? "ui.decide" : "ui.cancel"); return; }
        if (item == n) { openOptions(d); return; }
        if (mode != "course") courseMode();
        if (pick[d] == item && !locked[d]) { lockChart(d); return; }
        pick[d] = item;
        locked[d] = false;
        tellChart(d);
        sound("ui.move");
    };
}
for (var p = 0; p < 5; p++) detail["c" + p].onRelease = tapPill(p);
detail.options.onRelease = function() { tapPill(Wd.get("chart.count"))(); };
detail.scores.onRelease = function() { tapPill(Wd.get("chart.count") + 1)(); };

// An options row: a tap on its left half steps the value down, on its right half up; Done closes.
function tapOption(d, i) {
    var row = self["opt" + (d + 1)]["r" + i];
    row.hit._visible = false;
    row.hitArea = row.hit;
    row.onRelease = function() {
        if (i == OPTS.length) { optRow[d] = -1; sound("ui.cancel"); return; }
        optRow[d] = i;
        optEdit[d] = true;
        Wd.request("options.step", OPTS[i], row._xmouse < 150 ? -1 : 1, d + 1);
        sound("ui.move");
    };
}
for (var o = 0; o <= OPTS.length; o++) { tapOption(0, o); tapOption(1, o); }

self.ask.yes.onRelease = function() { if (mode == "ask" && !started) start("course.start"); };
self.ask.no.onRelease = function() { if (mode == "ask") back(); };
self.empty.onRelease = function() { Wd.request("select.menu"); };
self.search._visible = self.searchIcon._visible = !DAN;
self.search.onRelease = function() { if (!started) sound(Wd.request("search.open") ? "ui.decide" : "ui.cancel"); };
self.pause.onRelease = function() { Wd.request("app.back"); };
self.bell.onRelease = function() { Wd.request("notices.open"); };
// The heart: the song under the cursor's favourite mark (favourite.toggle, as P); red while it is one. Hidden where
// there are no favourites (a cabinet).
function showHeart() {
    var marked = Wd.get("song.favourite");
    self.heart._visible = self.heartIcon._visible = marked != undefined && !DAN;
    Wd.tint(self.heartIcon, marked ? "red" : "muted");
}
self.heart.onRelease = function() { sound(Wd.request("favourite.toggle") ? "ui.decide" : "ui.cancel"); };
Wd.on("song.favourite", showHeart);
showHeart();

for (var i = 0; i < CARDS; i++) {
    var c = page.list.attachMovie("card", "c" + i, i);
    c.onPress = pressCard;
    c.onRelease = tapCard;
    cards.push(c);
}
for (var t = 0; t < 4; t++) Wd.tint(detail["exam" + t], "red");
for (var t2 = 0; t2 < 3; t2++) Wd.tint(detail["rank" + t2], "muted");

stop();
