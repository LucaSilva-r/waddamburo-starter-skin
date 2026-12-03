// Starter settings & pause overlay (Festival Paper): supports sidebar & pages layouts via settingsLayout.
var self = this;
var TOP = 136, BOTTOM = 590, ROW = 48, HEAD = 52;
var drawn = -1;
var made = 0;
var asked;

Wd.tint(self.veil, "text", 0.38);
Wd.tint(self.panel, "surface", 0.98);
Wd.tint(self.topBar, "red");
Wd.tint(self.divider, "line");
Wd.tint(self.askCard, "surface", 0.98);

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

function row(x, y, i, selected, editing) {
    var kind = Wd.get("item.kind", i);
    if (kind == "header") {
        attach(self.page, "head", x, y).label.text = Wd.get("item.label", i);
        return;
    }
    var clip = attach(self.page, "row", x, y);
    var on = i == selected;
    clip.tick._visible = on;
    Wd.tint(clip.tick, editing && on ? "gold" : "red");
    Wd.tint(clip.line, "line");
    clip.label.text = Wd.get("item.label", i);
    Wd.tint(clip.label, Wd.get("item.alert", i) == true ? "red" : (kind == "info" || !on ? "muted" : "text"));
    var value = Wd.get("item.value", i);
    if (value == undefined) value = kind == "command" ? ">" : "";
    clip.value.text = editing && on ? "<  " + value + "  >" : value;
    Wd.tint(clip.value, (editing && on) || Wd.get("item.changed", i) == true ? "red" : (kind == "command" ? "muted" : "text"));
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
        choice.label.text = Wd.get("item.label", i);
        choice._xscale = choice._yscale = on ? 116 : 94;
        Wd.tint(choice.label, on ? "red" : "muted");
        choice.mark._visible = on;
        Wd.tint(choice.mark, "red");
    }
    y += side ? 50 : count * 50;
    var hint = selected >= 0 ? Wd.get("item.hint", selected) : undefined;
    attach(self.ask, "askNote", 0, y + 10).label.text = hint == undefined ? "" : hint;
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
    self.kicker.text = sidebar && !centred ? ("" + Wd.get("page.title")).toUpperCase() : "";
    self.railFoot.text = sidebar && !centred ? "Left / Right: sections    Shift+Esc: built-in settings" : "";
    self.legend.text = centred ? "KA: move    DON: pick    Esc: back"
        : (editing ? "KA: change    DON: set    Esc: back" : "KA: move    DON: change    Esc: back");
    if (centred) {
        drawAsk(count, selected);
        return;
    }
    var current = -1;
    for (var g = 0; g < groups; g++) {
        if (Wd.get("group.item", g) <= selected) current = g;
    }
    for (var r = 0; r < groups; r++) {
        var item = attach(self.groups, "section", 0, r * 42);
        var on = r == current;
        item.label.text = Wd.get("group.label", r);
        item.tick._visible = on;
        Wd.tint(item.tick, "red");
        Wd.tint(item.label, on ? "red" : "muted");
    }
    var first = 0, last = count;
    var title = Wd.get("page.title");
    if (current >= 0) {
        first = Wd.get("group.item", current);
        if (current + 1 < groups) last = Wd.get("group.item", current + 1);
        title = Wd.get("group.label", current);
        if (Wd.get("item.kind", first) == "header") first++;
    }
    var x = sidebar ? 420 : 250;
    var head = attach(self.page, "pageHead", x, 78);
    head.label.text = title;
    head.pos.text = current >= 0 ? (current + 1) + " / " + groups : "";
    Wd.tint(head.line, "line");
    var at = [];
    var y = 0, cursorAt = 0;
    for (var i = first; i < last; i++) {
        at.push(y);
        if (i == selected) cursorAt = y;
        y += Wd.get("item.kind", i) == "header" ? HEAD : ROW;
    }
    var win = BOTTOM - TOP;
    var scroll = Math.max(0, Math.min(cursorAt + ROW / 2 - win / 2, y - win));
    var bottom = TOP;
    for (var n = first; n < last; n++) {
        var top = TOP + at[n - first] - scroll;
        if (top < TOP - 4 || top + ROW > BOTTOM + 4) continue;
        row(x, top, n, selected, editing);
        bottom = top + ROW;
    }
    var hint = selected >= 0 ? Wd.get("item.hint", selected) : undefined;
    attach(self.page, "hintLine", x, bottom + 14).label.text = hint == undefined ? "" : hint;
}

this.onEnterFrame = function() {
    var wanted = Wd.setting("settingsLayout") == "pages" ? "pages" : "sidebar";
    if (wanted != asked) {
        asked = wanted;
        Wd.request("page.useLayout", wanted);
    }
    var revision = Wd.get("page.revision");
    if (revision != drawn) {
        draw();
        drawn = revision;
        Wd.request("page.drawn", revision);
    }
};
stop();
