// Starter online lobby. The engine says which page the lobby is on (lobby.page) and how the room stands (room.*,
// partner.*, match.turn); this lists that page's choices as rows, rims move, DON picks, and each row asks the engine
// (Wd.request). The prompt's typing is the engine's: the modal shows lobby.field. The back button is the engine's too.
var self = this;
var page = self.page;
var menu = page.menu;
var room = page.room;
var MAX = 9;
var ROW = 58;

var rows = [];      // this frame's rows: { label, act }
var cards = [];
var cursor = 0;
var dragY = undefined, dragged = false; // a finger dragging the list: a row's height moves the cursor a row
var first = 0;      // the row at the top of the list: a long list (an osu! set's charts, many rooms) scrolls
var fitRows = 0;    // how many rows fit under this page's words
var shownPage = "";

for (var i = 0; i < MAX; i++) {
    var c = menu.list.attachMovie("row", "r" + i, i);
    c._y = i * ROW;
    c.index = i;
    c.onPress = function() { dragY = _root._ymouse; dragged = false; };
    c.onRelease = function() {
        var at = first + this.index;
        if (dragged || at >= rows.length) return;
        cursor = at;
        // An option: a click changes it (its left half steps back, its right half on), no editing mode for the mouse.
        if (rows[at].step != undefined) {
            editing = -1;
            rows[at].step(this._xmouse < this._width / 2 ? -1 : 1);
            Wd.request("sound.play", "ui.move");
            return;
        }
        pick();
    };
    Wd.tint(c.focus, "red");
    cards.push(c);
}
page.path.text = "ONLINE";
page.hint.words.text = "KA: move  |  DON: select  |  Back: return";
Wd.tint(room.partnerBar, "player.2");

function row(label, act) { return { label: label, act: act }; }
function ask(name, a, b) {
    var taken = b != undefined ? Wd.request(name, a, b) : a != undefined ? Wd.request(name, a) : Wd.request(name);
    Wd.request("sound.play", taken ? "ui.confirm" : "ui.error");
}
function choiceName(c) { return c == "host" ? "Host" : c == "guest" ? "Guest" : "Take turns"; }
function nextChoice(c) { return c == "host" ? "guest" : c == "guest" ? "turns" : "host"; }

// The rows of the page the lobby is on, its heading and words.
function build(p) {
    var r = [];
    var heading = "";
    var body = "";
    if (p == "warning") {
        heading = "How online play connects";
        body = "Direct: your game connects straight to the other player's. Fastest, but they can see your IP address."
            + "\n\nRelay only: everything goes through the server, so neither of you sees the other's address. Hits arrive a little later.";
        r.push(row("Connect directly", function() { ask("lobby.connect", "direct"); }));
        r.push(row("Relay only (private)", function() { ask("lobby.connect", "relay"); }));
        r.push(row("Not now", function() { ask("lobby.answer", false); }));
    } else if (p == "share") {
        heading = "Share your song?";
        body = "The other player doesn't have this song. Send them a copy for this session? It is gone when they close the game.";
        r.push(row("Share it", function() { ask("lobby.answer", true); }));
        r.push(row("Don't share", function() { ask("lobby.answer", false); }));
    } else if (p == "home") {
        heading = "Play online";
        r.push(row("Quick play", function() { ask("lobby.quickPlay"); }));
        r.push(row("Host a room", function() { ask("room.host"); }));
        r.push(row("Public rooms", function() { ask("rooms.show", true); }));
        r.push(row("Join with a code", function() { ask("room.joinCode"); }));
        var relay = Wd.get("lobby.connection") == "relay";
        r.push(row(relay ? "Connection: relay only" : "Connection: direct", function() { ask("lobby.connect", relay ? "direct" : "relay"); }));
        r.push(row("Back", function() { ask("lobby.back"); }));
    } else if (p == "rooms") {
        heading = "Public rooms";
        var n = Wd.get("rooms.count");
        for (var k = 0; k < n; k++) {
            r.push(row(Wd.get("rooms.name", k) + (Wd.get("rooms.locked", k) == true ? "  (locked)" : ""), joinRoom(k)));
        }
        r.push(row("Back", function() { ask("rooms.show", false); }));
    } else if (p == "prompt") {
        heading = "Play online";
    } else if (p == "searching") {
        heading = "Quick play";
        r.push(row("Stop searching", function() { ask("room.leave"); }));
    } else if (p == "room" && Wd.get("pick.title") != undefined) {
        // Their song is here: this player's course for it.
        // The song as the heading, no words under it: the charts get the room (the status line says who picked it).
        heading = Wd.get("pick.title");
        var charts = Wd.get("pick.count");
        var theirs = Wd.get("pick.course");
        for (var ch = 0; ch < charts; ch++) {
            var stars = Wd.get("pick.chartStars", ch);
            var mark = Wd.get("pick.chartCourse", ch) == theirs ? "   (" + Wd.get("partner.name") + ")" : "";
            r.push(row(Wd.get("pick.chartName", ch) + (stars != undefined ? "   ★" + stars : "") + mark, playChart(ch)));
        }
        optionRows(r);
        r.push(row("Leave room", function() { ask("room.leave"); }));
    } else if (p == "room" && Wd.get("match.waiting") == true) {
        // This player's pick, waiting for the other's course.
        heading = Wd.get("match.song");
        r.push(row("Cancel pick", function() { ask("pick.cancel"); }));
        r.push(row("Leave room", function() { ask("room.leave"); }));
    } else if (p == "room") {
        heading = "In the room";
        if (Wd.get("match.turn") == "mine") r.push(row("Choose a song", function() { ask("lobby.chooseSong"); }));
        if (Wd.get("room.isHost") == true && Wd.get("room.isQuick") != true) {
            var choice = Wd.get("room.choice");
            r.push(row("Song picks: " + choiceName(choice), function() { ask("room.set", "choice", nextChoice(Wd.get("room.choice"))); }));
            var open = Wd.get("room.public") == true;
            r.push(row(open ? "Room: public" : "Room: private", function() { ask("room.set", "public", Wd.get("room.public") != true); }));
            r.push(row(Wd.get("room.locked") == true ? "Password: on" : "Password: off", function() { ask("room.set", "password"); }));
        }
        r.push(row("Leave room", function() { ask("room.leave"); }));
    }
    menu.heading.text = heading;
    menu.body.text = body;
    menu.body._visible = body != "";
    menu.list._y = body != "" ? 270 : 100;
    fitRows = body != "" ? 4 : 7;
    return r;
}

function joinRoom(k) { return function() { ask("room.join", k); }; }
function playChart(k) { return function() { ask("pick.play", k); }; }

// The play options, as rows: DON on one starts changing it (rims step it), DON again is done. The engine keeps them
// for the song (options.step; player.speed and the others follow).
var RANDOM = ["Off", "A little", "A lot"];
var editing = -1;   // the row being changed, -1 none
function onOff(v) { return v == true ? "On" : "Off"; }
function option(label, key, value) {
    var o = row(label, null);
    o.value = value;
    o.step = function(dir) { Wd.request("options.step", key, dir, 1); };
    return o;
}
function optionRows(r) {
    var speed = Wd.get("player.speed");
    r.push(option("Speed", "speed", "×" + (speed == undefined ? "1.0" : (Math.round(speed * 10) / 10 + (speed == Math.floor(speed) ? ".0" : "")))));
    r.push(option("Hidden", "doron", onOff(Wd.get("player.doron"))));
    r.push(option("Mirror", "abekobe", onOff(Wd.get("player.abekobe"))));
    var random = Wd.get("player.random");
    r.push(option("Random", "random", RANDOM[random == undefined ? 0 : random]));
    r.push(option("Shinuchi", "shinuchi", onOff(Wd.get("player.shinuchi"))));
}


// Where the cursor starts on a page: the other player's course in the course list, else the top.
function startCursor() {
    var theirs = Wd.get("pick.course");
    if (Wd.get("pick.title") == undefined || theirs == undefined) return 0;
    for (var k = 0; k < Wd.get("pick.count"); k++) {
        if (Wd.get("pick.chartCourse", k) == theirs) return k;
    }
    return 0;
}

function pick() {
    if (cursor >= rows.length) return;
    var r = rows[cursor];
    if (r.step != undefined) {
        editing = editing == cursor ? -1 : cursor;
        Wd.request("sound.play", "ui.confirm");
        return;
    }
    r.act();
}

// The room's side: who is there and whose pick it is.
function showRoom(p) {
    var inRoom = p == "room" || p == "searching";
    room.code._visible = room.rule._visible = room.partnerBar._visible = room.partner._visible = inRoom;
    room.partnerTitle._visible = room.link._visible = room.turn._visible = room.them._visible = inRoom;
    room.about._visible = !inRoom;
    room.about.text = "Quick play pairs you with the next player looking. A room of your own can be public, or private with a code to give a friend.";
    var link = Wd.get("partner.link");
    var ping = Wd.get("partner.ping");
    var dan = Wd.get("partner.dan");
    room.link.text = link == undefined ? "" : (link == "relayed" ? "Relayed" : "Direct") + (ping == undefined ? "" : "  ·  " + ping + " ms")
        + (dan == undefined ? "" : "  ·  Dan " + dan);
    var turn = Wd.get("match.turn");
    room.turn.text = turn == "mine" ? "Your turn to pick a song" : turn == "theirs" ? Wd.get("partner.name") + " is picking a song" : "";
    // What their cursor is on, live.
    var title = Wd.get("preview.title");
    room.preview._visible = inRoom && turn == "theirs" && title != undefined;
    room.preview.levels.text = levelsText(Wd.get("preview.levels"));
}

var COURSES = ["Easy", "Normal", "Hard", "Oni", "Ura"];
// "3,5,6,7," as "Easy 3 · Normal 5 · Hard 6 · Oni 7".
function levelsText(levels) {
    if (levels == undefined) return "";
    var parts = levels.split(",");
    var out = "";
    for (var i = 0; i < parts.length && i < COURSES.length; i++) {
        if (parts[i] == "") continue;
        out += (out == "" ? "" : "  ·  ") + COURSES[i] + " " + parts[i];
    }
    return out;
}

function hit(side, part) {
    if (rows.length == 0) return;
    if (part == "don") {
        pick();
        return;
    }
    if (editing >= 0 && editing < rows.length) {
        rows[editing].step(side == "left" ? -1 : 1);
        Wd.request("sound.play", "ui.move");
        return;
    }
    cursor = (cursor + (side == "left" ? -1 : 1) + rows.length) % rows.length;
    Wd.request("sound.play", "ui.move");
}
// Either drum moves the cursor (one player online, on whichever side). Per drum, as the entry and Song Select listen:
// a screen that publishes its own values is not "player 1's" movie to the provider.
Wd.on("drum.hit", hit, 1);
Wd.on("drum.hit", hit, 2);

// The mouse wheel moves the cursor too (the list scrolls with it).
var wheel = {};
wheel.onMouseWheel = function(delta) {
    if (rows.length == 0 || delta == 0) return;
    if (editing >= 0 && editing < rows.length) {
        rows[editing].step(delta > 0 ? 1 : -1);
        return;
    }
    cursor = Math.max(0, Math.min(rows.length - 1, cursor + (delta > 0 ? -1 : 1)));
};
wheel.onMouseMove = function() {
    if (dragY == undefined) return;
    var dy = _root._ymouse - dragY;
    if (Math.abs(dy) < ROW) return;
    dragged = true;
    dragY += dy > 0 ? ROW : -ROW;
    var to = Math.max(0, Math.min(rows.length - 1, cursor + (dy > 0 ? -1 : 1)));
    if (to == cursor) return;
    cursor = to;
    editing = -1;
    Wd.request("sound.play", "ui.move");
};
wheel.onMouseUp = function() { dragY = undefined; };
Mouse.addListener(wheel);

// The rows shown: a window of fitRows around the cursor. A faded first or last row says more are above or below.
function scrollTo() {
    var fit = Math.min(fitRows, MAX);
    first = Math.max(0, Math.min(cursor - Math.floor(fit / 2), rows.length - fit));
    return fit;
}

self.onEnterFrame = function() {
    var p = Wd.get("lobby.page");
    rows = build(p);
    var key = p + "|" + Wd.get("pick.title");
    if (key != shownPage) {
        shownPage = key;
        editing = -1;
        cursor = startCursor();
    }
    if (cursor >= rows.length) cursor = rows.length - 1;
    if (cursor < 0) cursor = 0;
    var fit = scrollTo();
    for (var i = 0; i < MAX; i++) {
        var c = cards[i];
        var at = first + i;
        c._visible = i < fit && at < rows.length;
        if (!c._visible) continue;
        var shown = rows[at];
        c.label.text = shown.value == undefined ? shown.label
            : shown.label + ":  " + (at == editing ? "‹ " + shown.value + " ›" : shown.value);
        c.focus._visible = at == cursor;
        c._alpha = i == 0 && first > 0 || i == fit - 1 && at < rows.length - 1 ? 45 : 100;
    }
    showRoom(p);
};

self.prompt.ok.label.text = "OK";
self.prompt.cancel.label.text = "Cancel";
self.prompt.ok.onRelease = function() { ask("lobby.submit"); };
self.prompt.cancel.onRelease = function() { ask("lobby.cancel"); };

stop();
