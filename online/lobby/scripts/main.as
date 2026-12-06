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
var shownPage = "";

for (var i = 0; i < MAX; i++) {
    var c = menu.list.attachMovie("row", "r" + i, i);
    c._y = i * ROW;
    c.index = i;
    c.onRelease = function() {
        if (this.index >= rows.length) return;
        cursor = this.index;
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
        heading = "Before you play online";
        body = "Online play connects your game straight to the other player's, so they can see your IP address.";
        r.push(row("I understand", function() { ask("lobby.answer", true); }));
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
        r.push(row("Back", function() { ask("lobby.back"); }));
    } else if (p == "rooms") {
        heading = "Public rooms";
        var n = Wd.get("rooms.count");
        for (var k = 0; k < n && r.length < MAX - 1; k++) {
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
        heading = "Pick your course";
        body = Wd.get("partner.name") + " picked " + Wd.get("pick.title")
            + (Wd.get("pick.subtitle") != undefined ? "\n" + Wd.get("pick.subtitle") : "");
        var charts = Wd.get("pick.count");
        // ponytail: five charts fit under the words; an osu! set shows its first five.
        for (var ch = 0; ch < charts && r.length < 5; ch++) {
            var stars = Wd.get("pick.chartStars", ch);
            r.push(row(Wd.get("pick.chartName", ch) + (stars != undefined ? "   ★" + stars : ""), playChart(ch)));
        }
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
    menu.list._y = body != "" ? 220 : 100;
    return r;
}

function joinRoom(k) { return function() { ask("room.join", k); }; }
function playChart(k) { return function() { ask("pick.play", k); }; }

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
    if (cursor < rows.length) rows[cursor].act();
}

// The room's side: who is there and whose pick it is.
function showRoom(p) {
    var inRoom = p == "room" || p == "searching";
    room.code._visible = room.rule._visible = room.partnerBar._visible = room.partner._visible = inRoom;
    room.partnerTitle._visible = room.link._visible = room.turn._visible = inRoom;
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
    cursor = (cursor + (side == "left" ? -1 : 1) + rows.length) % rows.length;
    Wd.request("sound.play", "ui.move");
}
Wd.on("drum.hit", hit);

self.onEnterFrame = function() {
    var p = Wd.get("lobby.page");
    rows = build(p);
    var key = p + "|" + Wd.get("pick.title");
    if (key != shownPage) {
        shownPage = key;
        cursor = startCursor();
    }
    if (cursor >= rows.length) cursor = rows.length - 1;
    if (cursor < 0) cursor = 0;
    for (var i = 0; i < MAX; i++) {
        var c = cards[i];
        c._visible = i < rows.length;
        if (!c._visible) continue;
        c.label.text = rows[i].label;
        c.focus._visible = i == cursor;
    }
    showRoom(p);
};

self.prompt.ok.text = "OK";
self.prompt.cancel.text = "Cancel";
self.prompt.ok.onRelease = function() { ask("lobby.submit"); };
self.prompt.cancel.onRelease = function() { ask("lobby.cancel"); };

stop();
