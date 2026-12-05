// Starter leaderboard overlay (Festival Paper): difficulty tabs, list switcher, crowns, play options, replays.
var self = this;
var ROW = 46, VISIBLE = 9, TAB = 156;
var CLOSE = -3, KIND = -2, TABS = -1;
var CROWN = { allGreat: "crown.dondaful", fullCombo: "crown.fullCombo", clear: "crown.clear", local: "muted", none: "muted" };
var drawn = -1;
var drawnScale = -1;
var made = 0;

Wd.tint(self.veil, "text", 0.35);
Wd.tint(self.block.card, "surface", 0.98);
Wd.tint(self.block.topBar, "red");
Wd.tint(self.block.rule, "line");
Wd.tint(self.block.kindTick, "red");
Wd.tint(self.block.closeTick, "red");
Wd.tint(self.block.tabTick, "red");

function attach(holder, id, x, y) {
    var clip = holder.attachMovie(id, "c" + made, made);
    made++;
    clip._x = x;
    clip._y = y;
    return clip;
}

function clearAll() {
    for (var i = 0; i < made; i++) {
        if (self.block.tabs["c" + i] != undefined) self.block.tabs["c" + i].removeMovieClip();
        if (self.block.list["c" + i] != undefined) self.block.list["c" + i].removeMovieClip();
    }
    made = 0;
}

function thousands(n) {
    var s = "" + Math.floor(n);
    var out = "";
    while (s.length > 3) {
        out = "," + s.substr(s.length - 3) + out;
        s = s.substr(0, s.length - 3);
    }
    return s + out;
}

function mods(holder, i) {
    var list = [];
    var sp = Wd.get("board.speed", i);
    if (sp != undefined && sp != 1) list.push({ id: "speed", w: 36, text: (sp == Math.floor(sp) ? sp + ".0" : "" + sp) + "x" });
    if (Wd.get("board.doron", i) == true) list.push({ id: "vanish", w: 18 });
    if (Wd.get("board.abekobe", i) == true) list.push({ id: "inverse", w: 18 });
    var rnd = Wd.get("board.random", i);
    if (rnd > 0) list.push({ id: "random", w: 18, red: rnd == 2 });
    if (Wd.get("board.shinuchi", i) == true) list.push({ id: "shinuchi", w: 18 });
    var x = 548;
    for (var m = list.length - 1; m >= 0; m--) {
        var mod = list[m];
        var icon = holder.attachMovie(mod.id, "m" + m, m * 2);
        icon._x = mod.id == "speed" ? x - 34 : x - mod.w / 2;
        if (mod.text != undefined) icon.art.text = mod.text;
        Wd.tint(icon, mod.red ? "red" : "gold");
        x -= mod.w + 8;
    }
}

function pressable(clip, part, index) {
    clip.hit._visible = false;
    clip.hitArea = clip.hit;
    clip.onRelease = function() { Wd.request("board.press", part, index); };
}

function play(i, y, selected) {
    var clip = attach(self.block.list, "play", 0, y);
    pressable(clip, "play", i);
    var on = i == selected;
    clip.tick._visible = on;
    Wd.tint(clip.tick, "red");
    Wd.tint(clip.line, "line");
    var rank = Wd.get("board.rank", i);
    clip.rank.text = rank == undefined ? "" : "#" + rank;
    clip.who.text = Wd.get("board.name", i);
    Wd.tint(clip.who, on ? "text" : "muted");
    var crown = Wd.get("board.crown", i);
    clip.crown.text = Wd.get("board.crownText", i);
    Wd.tint(clip.crown, CROWN[crown] == undefined ? "muted" : CROWN[crown]);
    clip.score.text = thousands(Wd.get("board.score", i));
    Wd.tint(clip.score, crown == "local" ? "muted" : "text");
    clip.judges.text = Wd.get("board.judges", i);
    mods(clip.mods, i);
}

function draw() {
    clearAll();
    var b = self.block;
    var selected = Wd.get("board.selected");
    var kind = ("" + Wd.get("board.listName")).toUpperCase();
    b.kind.text = selected == KIND ? "<  " + kind + "  >" : kind;
    Wd.tint(b.kind, selected == KIND ? "red" : "text");
    b.kindTick._visible = selected == KIND;
    b.close.text = Wd.get("board.close");
    Wd.tint(b.close, selected == CLOSE ? "red" : "muted");
    b.closeTick._visible = selected == CLOSE;
    b.title.text = Wd.get("board.title");
    b.tabTick._visible = selected == TABS;
    var tabs = Wd.get("board.tabCount");
    var tab = Wd.get("board.tab");
    for (var t = 0; t < tabs; t++) {
        var clip = attach(b.tabs, "tab", t * TAB, 0);
        pressable(clip, "tab", t);
        var level = Wd.get("board.tabLevel", t);
        clip.label.text = Wd.get("board.tabName", t) + (level == undefined ? "" : "  ★" + level);
        var colour = "course." + Wd.get("board.tabCourse", t);
        Wd.tint(clip.dot, colour);
        Wd.tint(clip.mark, colour);
        clip.mark._visible = t == tab;
        Wd.tint(clip.label, t == tab ? "text" : "muted");
    }
    var message = Wd.get("board.message");
    b.message.text = message == undefined ? "" : message;
    var count = message == undefined ? Wd.get("board.count") : 0;
    var grown = Wd.get("ui.scale");
    var stage = Wd.get("stage.width");
    var k = Math.max(0.65, Math.min(grown > 1 ? grown : 1, stage > 0 ? stage / 920 : 1));
    var maxBottom = Math.min(682, 38 + 666 / k);
    b.card._yscale = (maxBottom - 38) / 32 * 100;
    b.keys._y = b.legend._y = maxBottom - 46;
    var visible = Math.max(3, Math.min(VISIBLE, Math.floor((maxBottom - 240) / ROW)));
    var first = Math.max(0, Math.min(selected - Math.floor(visible / 2), count - visible));
    for (var i = first; i < count && i < first + visible; i++) {
        play(i, (i - first) * ROW, selected);
    }
    b.keys.text = Wd.get("board.keys");
    var does = selected == CLOSE ? "close" : selected == TABS ? "next difficulty" : selected == KIND ? "next list"
        : Wd.get("board.replays") == true && count > 0 ? "watch replay" : "";
    b.legend.text = "KA: move" + (does == "" ? "" : "    DON: " + does) + "    Esc: close";
}

self.block.kind.onRelease = function() { Wd.request("board.press", "kind"); };
self.block.close.onRelease = function() { Wd.request("board.press", "close"); };
self.block.card.onRelease = function() {};
self.veil.onRelease = function() { Wd.request("board.press", "close"); };
var wheel = new Object();
wheel.onMouseWheel = function(delta) {
    if (delta != 0) Wd.request("board.press", "move", delta > 0 ? -1 : 1);
};
Mouse.addListener(wheel);

this.onEnterFrame = function() {
    var revision = Wd.get("board.revision");
    var s = Wd.get("ui.scale");
    var scale = s > 1 ? s : 1;
    if (revision != drawn || scale != drawnScale) {
        drawnScale = scale;
        draw();
        drawn = revision;
        Wd.request("board.drawn", revision);
    }
};
stop();
