// Starter song search overlay (Festival Paper): centred paper card over a dim veil, typed query on a red rule,
// match count, recent searches, Clear history, and phone screen-keyboard layout.
var self = this;
var drawn = -1;
var drawnScale = -1;
var made = 0;

Wd.tint(self.veil, "text", 0.35);
Wd.tint(self.close.bg, "surface", 0.98);
Wd.tint(self.close.label, "text");

function attach(id, y) {
    var clip = self.page.attachMovie(id, "c" + made, made);
    made++;
    clip._y = y;
    return clip;
}

function clearAll() {
    for (var i = 0; i < made; i++)
        if (self.page["c" + i] != undefined) self.page["c" + i].removeMovieClip();
    made = 0;
}

function pressable(clip, row, rest) {
    clip.hit._visible = false;
    clip.hitArea = clip.hit;
    clip.onRelease = function() { Wd.request("search.press", row); };
    clip.onRollOver = function() { Wd.tint(clip.label, "red"); };
    clip.onRollOut = function() { Wd.tint(clip.label, rest); };
}

function choice(y, text, row, selected) {
    var clip = attach("choice", y);
    var on = row == selected;
    clip.label.text = text;
    clip._xscale = clip._yscale = on ? 115 : 94;
    var rest = on ? "text" : "muted";
    Wd.tint(clip.label, rest);
    clip.mark._visible = on;
    Wd.tint(clip.mark, "red");
    pressable(clip, row, rest);
}

function draw() {
    clearAll();
    var selected = Wd.get("search.selected");
    var history = Wd.get("search.historyCount");
    var clear = Wd.get("search.clearLabel");
    var lines = Wd.get("search.legendCount");
    var grown = Wd.get("ui.scale");
    var k = grown > 1 ? grown : 1;
    var room = 720 / k - 48;
    var fixed = 32 + 64 + 42 + 40 + (clear != undefined ? 60 : 0);
    if (fixed + history * 48 + 28 + lines * 22 > room) lines = 0;
    while (history > 1 && fixed + history * 48 > room) history--;
    var height = fixed + history * 48 + (lines > 0 ? 28 + lines * 22 : 0);
    var keyboard = Wd.get("search.keyboard") == "up";
    var topY;
    if (keyboard) {
        var keyboardTop = Wd.get("search.keyboardTop");
        topY = keyboardTop == undefined ? 14 : Math.max(8, (keyboardTop / k - 128) / 2);
    } else {
        topY = Math.max(24, (room + 48) / 2 - (height + 48) / 2);
    }

    var cardH = keyboard ? 128 : height + 52;
    var bg = attach("cardBg", topY);
    Wd.tint(bg.panel, "surface", 0.98);
    Wd.tint(bg.topBar, "red");
    bg.panel._yscale = cardH / 32 * 100;
    bg.panel.onRelease = function() {};

    var y = topY + (keyboard ? 24 : 32);
    var head = attach("head", y);
    head.label.text = ("" + Wd.get("search.title")).toUpperCase();
    Wd.tint(head.label, "muted");
    y += keyboard ? 38 : 64;

    var field = attach("fieldLine", y);
    field.label.text = Wd.get("search.field");
    Wd.tint(field.label, "text");
    Wd.tint(field.bar, "red", selected == 0 ? 1 : 0.45);
    pressable(field, 0, "text");

    var screenKeyboard = Wd.get("search.keyboard");
    if (screenKeyboard != undefined) {
        var kb = attach("keyboardButton", y);
        kb._x = 316;
        kb.hit._visible = false;
        kb.hitArea = kb.hit;
        Wd.tint(kb.icon, "text", screenKeyboard == "up" ? 0.9 : 0.45);
        kb.onRelease = function() { Wd.request("search.keyboardToggle"); };
    }

    y += keyboard ? 42 : 48;
    var count = attach("countLine", y);
    count.label.text = Wd.get("search.count");
    Wd.tint(count.label, "blue");

    self.close.label.text = Wd.get("search.closeLabel");
    if (keyboard) return;

    y += 42;
    var recent = attach("head", y);
    recent.label.text = ("" + Wd.get("search.recentLabel")).toUpperCase();
    Wd.tint(recent.label, "muted");
    y += 40;
    for (var i = 0; i < history; i++) {
        choice(y, "" + Wd.get("search.history", i), i + 1, selected);
        y += 48;
    }
    if (clear != undefined) {
        y += 10;
        choice(y, ("" + clear).toUpperCase(), Wd.get("search.historyCount") + 1, selected);
        y += 48;
    }
    if (lines > 0) {
        y += 20;
        for (var l = 0; l < lines; l++) {
            var line = attach("legendLine", y + l * 22);
            line.label.text = Wd.get("search.legend", l);
            Wd.tint(line.label, l == 0 ? "muted" : "blue", 0.9);
        }
    }
}

self.close.onRelease = function() { Wd.request("search.close"); };
self.close.onRollOver = function() { Wd.tint(self.close.label, "red"); };
self.close.onRollOut = function() { Wd.tint(self.close.label, "text"); };
self.veil.onRelease = function() { Wd.request("search.close"); };

this.onEnterFrame = function() {
    var revision = Wd.get("search.revision");
    var s = Wd.get("ui.scale");
    var scale = s > 1 ? s : 1;
    if (revision != drawn || scale != drawnScale) {
        drawnScale = scale;
        draw();
        drawn = revision;
        Wd.request("search.drawn", revision);
    }
};

stop();
