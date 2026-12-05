// Starter settings & pause overlay (Festival Paper): supports sidebar & pages layouts via settingsLayout,
// pointer interaction (hitArea, ‹ › steppers, sections, Close/Back), touch drag & fling, and interface size.
var self = this;
var BOTTOM = 600, ROW = 50, HEAD = 56;
var drawn = -1, drawnScale = 1;
var made = 0;
var asked;
var hovered = undefined;

Wd.tint(self.veil, "text", 0.38);
Wd.tint(self.panel, "surface", 0.98);
Wd.tint(self.topBar, "red");
Wd.tint(self.divider, "line");
Wd.tint(self.askCard, "surface", 0.98);
Wd.tint(self.close.bg, "surface", 0.98);
Wd.tint(self.close.label, "text");

function scale() {
    var s = Wd.get("ui.scale");
    return s > 1 ? s : 1;
}

function attach(holder, id, x, y) {
    var clip = holder.attachMovie(id, "c" + made, made);
    made++;
    clip._x = x;
    clip._y = y;
    return clip;
}

function clearAll() {
    var holders = [self.page, self.groups, self.ask];
    for (var i = 0; i < made; i++) {
        for (var h = 0; h < holders.length; h++) {
            if (holders[h]["c" + i] != undefined) holders[h]["c" + i].removeMovieClip();
        }
    }
    made = 0;
}

function pressable(clip, label, i, rest, stepper) {
    clip.onRelease = function() {
        if (dragged) return;
        if (!stepper) {
            Wd.request("item.press", i);
            return;
        }
        var x = this._xmouse;
        var less = this.less._x;
        var k = scale();
        Wd.request("item.press", i, !this.less._visible ? 0 : x > 746 - 20 * k ? 1 : x > less - 24 * k && x < less + 24 * k ? -1 : 0);
    };
    clip.onRollOver = function() {
        hovered = i;
        Wd.tint(label, "red");
        if (stepper) clip.less._visible = clip.more._visible = true;
    };
    clip.onRollOut = function() {
        if (hovered == i) hovered = undefined;
        Wd.tint(label, rest);
        if (stepper) clip.less._visible = clip.more._visible = clip.editing;
    };
}

function row(x, y, i, selected, editing) {
    var kind = Wd.get("item.kind", i);
    var k = scale();
    if (kind == "header") {
        var header = attach(self.page, "head", x, y);
        header.label.text = ("" + Wd.get("item.label", i)).toUpperCase();
        header.label._y = 26 * k;
        header.label._width = 740 / k;
        return;
    }
    var clip = attach(self.page, "row", x, y);
    var on = i == selected;
    clip.hit._yscale = 312.5 * k;
    clip.tick._y = 12 * k;
    clip.label._y = clip.value._y = 24 * k;
    clip.less._y = clip.more._y = 22 * k;
    clip.line._y = 48 * k;
    clip.label._width = 430 / k;
    clip.value._width = 250 / k;
    clip.tick._visible = on;
    Wd.tint(clip.tick, editing && on ? "gold" : "red");
    Wd.tint(clip.line, "line");
    clip.hit._visible = false;
    clip.hitArea = clip.hit;
    clip.label.text = Wd.get("item.label", i);
    var rest = Wd.get("item.alert", i) == true ? "red" : (kind == "info" || !on ? "muted" : "text");
    Wd.tint(clip.label, rest);
    if (kind != "info") {
        pressable(clip, clip.label, i, rest, kind == "option");
    }
    var value = Wd.get("item.value", i);
    if (value == undefined) value = kind == "command" ? ">" : "";
    clip.less.text = "<";
    clip.more.text = ">";
    clip.editing = kind == "option" && on && editing;
    clip.less._visible = clip.more._visible = clip.editing || (kind == "option" && hovered == i);
    if (hovered == i && kind != "info") Wd.tint(clip.label, "red");
    clip.value.text = value;
    clip.less._x = clip.value._x - (clip.value.textWidth + 18) * k;
    Wd.tint(clip.value, (editing && on) || Wd.get("item.changed", i) == true ? "red" : (kind == "command" ? "muted" : "text"));
    Wd.tint(clip.less, clip.editing ? "red" : "muted");
    Wd.tint(clip.more, clip.editing ? "red" : "muted");
}

function drawAsk(count, selected) {
    var message = Wd.get("page.message");
    var side = count == 2;
    var height = 22 + (message == undefined ? 0 : 62) + 30 + (side ? 50 : count * 50) + 40;
    var y = -height / 2;
    var head = attach(self.ask, "askHead", 0, y);
    head.label.text = ("" + Wd.get("page.title")).toUpperCase();
    y += 28;
    if (message != undefined) {
        attach(self.ask, "askText", 0, y + 28).label.text = message;
        y += 62;
    }
    Wd.tint(attach(self.ask, "rule", 0, y + 10).bar, "red");
    y += 46;
    for (var i = 0; i < count; i++) {
        var choice = attach(self.ask, "choice", side ? (i == 0 ? -120 : 120) : 0, side ? y : y + i * 50);
        var on = i == selected;
        choice.hit._visible = false;
        choice.hitArea = choice.hit;
        choice.label.text = Wd.get("item.label", i);
        choice._xscale = choice._yscale = on ? 116 : 94;
        var rest = on ? "red" : "muted";
        Wd.tint(choice.label, rest);
        pressable(choice, choice.label, i, rest, false);
        choice.mark._visible = on;
        Wd.tint(choice.mark, "red");
    }
    y += side ? 50 : count * 50;
    var hint = selected >= 0 ? Wd.get("item.hint", selected) : undefined;
    attach(self.ask, "askNote", 0, y + 10).label.text = hint == undefined ? "" : hint;
}

function sectionTap(at) {
    return function() {
        var count = Wd.get("item.count");
        while (at < count - 1 && (Wd.get("item.kind", at) == "header" || Wd.get("item.kind", at) == "info")) at++;
        Wd.request("item.point", at);
    };
}

function draw() {
    clearAll();
    var depth = Wd.get("page.depth");
    var shown = depth > 0;
    self._visible = shown;
    if (!shown) return;
    var count = Wd.get("item.count");
    var selected = Wd.get("item.selected");
    var editing = Wd.get("item.editing") == true;
    var groups = Wd.get("group.count");
    var sidebar = groups > 0;
    var centred = Wd.get("page.centred") == true;
    self.panel._visible = self.topBar._visible = !centred;
    self.askCard._visible = centred;
    self.divider._visible = sidebar && !centred;
    self.close.label.text = depth > 1 ? "BACK" : "CLOSE";
    self.kicker.text = sidebar && !centred ? ("" + Wd.get("page.title")).toUpperCase() : "";
    self.railFoot.text = sidebar && !centred ? "Left / Right: sections    Shift+Esc: built-in settings" : "";
    self.legend.text = centred ? "KA: move    DON: pick    Esc: back"
        : (editing ? "KA: change    DON: set    Esc: back" : "KA: move    DON: change    Esc: back");
    if (centred) {
        drawAsk(count, selected);
        return;
    }
    var k = scale();
    var current = -1;
    for (var g = 0; g < groups; g++) {
        if (Wd.get("group.item", g) <= selected) current = g;
    }
    var secStep = Math.min(44 * k, 500 / Math.max(1, groups));
    for (var r = 0; r < groups; r++) {
        var item = attach(self.groups, "section", 0, r * secStep);
        var on = r == current;
        item.hit._visible = false;
        item.hit._y = -secStep / 2;
        item.hit._yscale = secStep / 16 * 100;
        item.hitArea = item.hit;
        item.tick._y = -10 * k;
        item.label._width = 270 / k;
        item.label.text = ("" + Wd.get("group.label", r)).toUpperCase();
        item.tick._visible = on;
        Wd.tint(item.tick, "red");
        var rest = on ? "red" : "muted";
        Wd.tint(item.label, rest);
        item.onRelease = sectionTap(Wd.get("group.item", r));
        item.onRollOver = function() { Wd.tint(this.label, "red"); };
        item.onRollOut = (function(lbl, col) { return function() { Wd.tint(lbl, col); }; })(item.label, rest);
    }
    var first = 0, last = count;
    var title = Wd.get("page.title");
    if (current >= 0) {
        first = Wd.get("group.item", current);
        if (current + 1 < groups) last = Wd.get("group.item", current + 1);
        title = Wd.get("group.label", current);
        if (Wd.get("item.kind", first) == "header") first++;
    }
    var x = sidebar ? 436 : 260;
    var head = attach(self.page, "pageHead", x, 64);
    head.label.text = ("" + title).toUpperCase();
    head.label._y = 18 * k;
    head.label._width = 580 / k;
    head.pos.text = current >= 0 ? (current + 1) + " / " + groups : "";
    head.pos._x = 760 - 110 * k;
    head.pos._y = 20 * k;
    head.line._y = 48 * k;
    Wd.tint(head.line, "line");
    var top = 64 + 52 * k;
    var at = [];
    var y = 0, cursorAt = 0;
    for (var i = first; i < last; i++) {
        at.push(y);
        if (i == selected) cursorAt = y;
        y += (Wd.get("item.kind", i) == "header" ? HEAD : ROW) * k;
    }
    var win = BOTTOM - top;
    var scroll = Math.max(0, Math.min(cursorAt + ROW * k / 2 - win / 2, y - win));
    for (var j = 0; j < at.length; j++) {
        if (at[j] >= scroll - 4) {
            scroll = Math.min(at[j], cursorAt);
            break;
        }
    }
    rowsFirst = first;
    rowsLast = last;
    rowsLeft = x - 16;
    rowStep = ROW * k;
    var bottom = top;
    for (var n = first; n < last; n++) {
        var at_ = top + at[n - first] - scroll;
        if (at_ < top - 4 || at_ + ROW * k > BOTTOM + 4) continue;
        row(x, at_, n, selected, editing);
        bottom = at_ + ROW * k;
    }
    var hint = selected >= 0 ? Wd.get("item.hint", selected) : undefined;
    attach(self.page, "hintLine", x, bottom + 14).label.text = hint == undefined ? "" : hint;
}

// Dragging & flinging rows on touch screens.
var rowsFirst = 0, rowsLast = 0, rowsLeft = 0, rowStep = ROW;
var drag = undefined, dragged = false, fling = 0, flingAt = 0;

function stepCursor(n) {
    var at = Wd.get("item.selected");
    for (; n != 0; n += n > 0 ? -1 : 1) {
        var next = at;
        do next += n > 0 ? 1 : -1;
        while (next >= rowsFirst && next < rowsLast && (Wd.get("item.kind", next) == "header" || Wd.get("item.kind", next) == "info"));
        if (next < rowsFirst || next >= rowsLast) break;
        at = next;
    }
    if (at != Wd.get("item.selected")) Wd.request("item.point", at);
}

var dragger = new Object();
dragger.onMouseDown = function() {
    fling = 0;
    dragged = false;
    var page = self.page;
    drag = self._visible && Wd.get("page.centred") != true && page._xmouse > rowsLeft && !(Wd.get("item.editing") == true)
        ? { at: page._ymouse, last: page._ymouse, v: 0 } : undefined;
};
dragger.onMouseMove = function() {
    if (drag == undefined) return;
    var y = self.page._ymouse;
    drag.v = drag.v * 0.5 + (y - drag.last) * 0.5;
    drag.last = y;
    if (!dragged && Math.abs(y - drag.at) < 12) return;
    dragged = true;
    var n = (drag.at - y) / rowStep;
    n = n > 0 ? Math.floor(n) : Math.ceil(n);
    drag.at -= n * rowStep;
    stepCursor(n);
};
dragger.onMouseUp = function() {
    if (drag != undefined && dragged && Math.abs(drag.v) > 4) {
        fling = -drag.v;
        flingAt = 0;
    }
    drag = undefined;
};
Mouse.addListener(dragger);

function flingTick() {
    if (fling == 0) return;
    flingAt += fling;
    var n = flingAt / rowStep;
    n = n > 0 ? Math.floor(n) : Math.ceil(n);
    flingAt -= n * rowStep;
    stepCursor(n);
    fling *= 0.9;
    if (Math.abs(fling) < 1.5 || !self._visible) fling = 0;
}

self.close.onRelease = function() { Wd.request("app.back"); };
self.close.onRollOver = function() { Wd.tint(self.close.label, "red"); };
self.close.onRollOut = function() { Wd.tint(self.close.label, "text"); };

this.onEnterFrame = function() {
    flingTick();
    var wanted = Wd.setting("settingsLayout") == "pages" ? "pages" : "sidebar";
    if (wanted != asked) {
        asked = wanted;
        Wd.request("page.useLayout", wanted);
    }
    var revision = Wd.get("page.revision");
    if (revision != drawn || scale() != drawnScale) {
        drawnScale = scale();
        draw();
        drawn = revision;
        Wd.request("page.drawn", revision);
    }
};
stop();
