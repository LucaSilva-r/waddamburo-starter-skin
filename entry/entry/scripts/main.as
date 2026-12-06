// Starter Entry (Festival Paper): beat-synced drum emblem, blurred song background,
// account picker with avatars, 1P/2P seat cards, Play / Dan Dojo / Online mode cards, entry.back, and music player pill.
var self = this;
var MODES = [
    { name: "Play", desc: "Browse songs and play a chart", mode: "normal", color: "red" },
    { name: "Dan Dojo", desc: "Course exams, songs back to back", mode: "dan", color: "blue" },
    { name: "Online", desc: "Play a song with someone far away", mode: "online", color: "gold" }
];
var CARDS = [self.modeCard0, self.modeCard1, self.modeCard2];
var FACES = [self.guest, self.acct0, self.acct1, self.acct2, self.acct3, self.acct4, self.acct5, self.acct6, self.acct7, self.acct8, self.acct9];

var joined = [false, false];
var setup = false;
var choosing = false;
var mode = 0;
var done = false;
var picking = false;
var picked = false;
var names = [];
var faceCount = 1;
var face = 0;
var defaulted = false;
var pulse = 0;
var rippleAge = 1;
var lastBeat = -1;
var bgAlpha = [0, 0];
self.songBg0._visible = self.songBg1._visible = false;

Wd.tint(self.bg, "background");
Wd.tint(self.paperVeil, "background", 0.72);
Wd.tint(self.topRed, "red");
Wd.tint(self.topGold, "gold");
Wd.tint(self.botBlue, "blue");
Wd.tint(self.botTeal, "genre.jpop");
Wd.tint(self.ripple, "gold");
for (var c = 0; c < CARDS.length; c++) {
    Wd.tint(CARDS[c].bg, "surface");
    Wd.tint(CARDS[c].bar, MODES[c].color);
    CARDS[c].title.text = MODES[c].name;
    CARDS[c].sub.text = MODES[c].desc;
}
Wd.tint(self.seat1.bg, "surface");
Wd.tint(self.seat2.bg, "surface");
Wd.tint(self.seat1.bar, "player.1");
Wd.tint(self.seat2.bar, "player.2");
Wd.tint(self.npGroup.npBg, "surface", 0.94);
Wd.tint(self.npGroup.npDisc, "red");
Wd.tint(self.hintBg, "surface", 0.92);

self.seat1.left.text = self.seat2.left.text = "<";
self.seat1.right.text = self.seat2.right.text = ">";

for (var f = 0; f < FACES.length; f++) {
    FACES[f]._visible = false;
    Wd.tint(FACES[f].plate, "surface");
    Wd.tint(FACES[f].ring, f == 0 ? "gold" : "blue");
}
FACES[0].initial.text = "G";

function shown(v) { return v == undefined ? "" : v; }

function initial(text) {
    for (var c = 0; c < text.length; c++) {
        var ch = text.charAt(c);
        if (" []()【】「」<>{}._-~*#@!?".indexOf(ch) < 0) return ch.toUpperCase();
    }
    return "?";
}

function faceName(i) {
    return i == 0 ? "Guest" : (names[i - 1] == undefined ? "" : names[i - 1]);
}

// Dan Dojo is one player only: greyed out while both drums are in (the engine refuses it too). Online needs one
// player with a TaikOnline account and a server (lobby.available).
function locked(i) {
    if (MODES[i].mode == "online") return Wd.get("lobby.available") != true;
    return MODES[i].mode == "dan" && joined[0] && joined[1];
}
function lockedWhy(i) { return MODES[i].mode == "online" ? "One player with a TaikOnline account" : "One player only"; }

function beginMode() {
    if (done) return;
    if (locked(mode)) {
        Wd.request("sound.play", "ui.error");
        return;
    }
    if (!Wd.request("session.start", MODES[mode].mode)) {
        Wd.request("sound.play", "ui.error");
        return;
    }
    done = true;
    Wd.request("sound.play", "enter." + (MODES[mode].mode == "dan" ? "dan" : "songs"));
}

function hit(d, side, part) {
    if (done) return;
    pulse = 14;
    rippleAge = 0;
    if (setup || Wd.get("seat.open") == true) return;
    if (picking) {
        if (part == "don") {
            if (Wd.request("account.pick", face - 1)) {
                picked = true;
                Wd.request("sound.play", "ui.confirm");
                Wd.request("player.join", d);
            }
        } else {
            face = (face + (side == "left" ? -1 : 1) + faceCount) % faceCount;
            Wd.request("sound.play", "ui.move");
        }
        return;
    }
    if (part == "don") {
        if (!joined[d - 1]) {
            Wd.request("sound.play", "ui.confirm");
            Wd.request("player.join", d);
        } else if (!choosing) {
            choosing = true;
            Wd.request("sound.play", "ui.confirm");
        } else if (locked(mode)) {
            Wd.request("sound.play", "ui.error");
        } else {
            beginMode();
        }
    } else if (choosing) {
        mode = (mode + (side == "left" ? -1 : 1) + MODES.length) % MODES.length;
        Wd.request("sound.play", "ui.move");
    }
}

Wd.on("drum.hit", function(side, part) { hit(1, side, part); }, 1);
Wd.on("drum.hit", function(side, part) { hit(2, side, part); }, 2);
Wd.on("player.joined", function(v) {
    joined[0] = v == true;
    if (joined[0] && !setup) {
        picked = false;
        choosing = true;
    }
}, 1);
Wd.on("player.joined", function(v) {
    joined[1] = v == true;
    if (joined[1] && !setup && !joined[0]) {
        picked = false;
        choosing = true;
    }
}, 2);
Wd.on("account.picking", function(v) { picking = v == true; if (!picking) picked = false; });
Wd.on("account.count", function(n) {
    faceCount = Math.min(FACES.length, (n == undefined ? 0 : n) + 1);
    for (var i = 1; i < faceCount; i++) {
        var nm = shown(Wd.get("account.name", i - 1));
        names[i - 1] = nm;
        FACES[i].initial.text = initial(nm);
    }
});
Wd.on("account.default", function(i) {
    if (!defaulted && i != undefined && i >= -1 && i + 1 < faceCount) {
        face = i + 1;
        defaulted = true;
    }
});
Wd.on("entry.setup", function(open) {
    var closed = setup && open != true;
    setup = open == true;
    if (closed && (joined[0] || joined[1])) {
        if (Wd.get("seat.next") == "songs") {
            beginMode();
        } else {
            choosing = true;
        }
    }
});
Wd.on("entry.back", function() {
    if (choosing && !done) {
        choosing = false;
        Wd.request("sound.play", "ui.back");
    }
});
Wd.on("entry.timeLeft", function(left) {
    if (left == 0 && (joined[0] || joined[1])) beginMode();
});

function updateSeat(card, d) {
    var open = Wd.get("seat.open") == true;
    card._visible = open;
    if (!open) return;
    card.tag.text = d + "P";
    var waiting = Wd.get("seat.waiting", d) == true;
    var kind = Wd.get("seat.choice", d);
    var code = Wd.get("seat.code", d);
    var ready = Wd.get("seat.ready", d) == true;
    var label = shown(Wd.get("seat.label", d));
    var message = shown(Wd.get("seat.message", d));
    var hasAv = Wd.get("seat.avatar", d) == true;
    var arrows = !waiting && !ready;
    card.left._visible = card.right._visible = card.leftBg._visible = card.rightBg._visible = arrows;
    card.avatar._visible = hasAv;
    card.initial._visible = !hasAv;
    card.initial.text = waiting ? "+" : initial(label == "" ? (d + "P") : label);
    if (waiting) {
        card.title.text = "Open seat";
        card.sub.text = "DON to join  |  KA to choose";
    } else if (code != undefined) {
        var secs = Wd.get("seat.codeSeconds", d);
        card.title.text = (kind == "signIn" ? "Sign in: " : "Join: ") + code + (secs == undefined ? "" : " (" + secs + "s)");
        card.sub.text = shown(Wd.get("seat.codeUrl", d)) + (message == "" ? "" : "  |  " + message);
    } else if (message != "") {
        card.title.text = label;
        card.sub.text = message;
    } else if (ready) {
        card.title.text = label;
        card.sub.text = "Ready!";
    } else if (kind == "signIn") {
        card.title.text = "Add account";
        card.sub.text = "DON to sign in  |  KA to change";
    } else if (kind == "code") {
        card.title.text = "Join by code";
        card.sub.text = "DON for code  |  KA to change";
    } else {
        card.title.text = label;
        card.sub.text = "DON to confirm  |  KA to change";
    }
}

this.onEnterFrame = function() {

    // Crossfade blurred song background when available
    var hasBg = Wd.get("music.background") == true;
    var slot = Wd.get("music.background.slot");
    var t0 = hasBg && slot == 0 ? 1 : 0;
    var t1 = hasBg && slot == 1 ? 1 : 0;
    bgAlpha[0] += (t0 - bgAlpha[0]) * 0.06;
    bgAlpha[1] += (t1 - bgAlpha[1]) * 0.06;
    if (bgAlpha[0] < 0.005) bgAlpha[0] = 0; else if (bgAlpha[0] > 0.995) bgAlpha[0] = 1;
    if (bgAlpha[1] < 0.005) bgAlpha[1] = 0; else if (bgAlpha[1] > 0.995) bgAlpha[1] = 1;
    self.songBg0._visible = bgAlpha[0] > 0;
    self.songBg1._visible = bgAlpha[1] > 0;
    self.songBg0._alpha = bgAlpha[0] * 100;
    self.songBg1._alpha = bgAlpha[1] * 100;
    // ponytail: the veil only tones down song art; without it the bg alone (one full-screen layer less)
    self.paperVeil._visible = bgAlpha[0] > 0 || bgAlpha[1] > 0;

    // Beat pulse
    var beat = Wd.get("music.beat");
    if (beat != undefined) {
        var b = Math.floor(beat);
        if (b != lastBeat) {
            lastBeat = b;
            pulse = Math.max(pulse, 6);
            rippleAge = 0;
        }
    }
    pulse *= 0.86;
    self.emblem._xscale = self.emblem._yscale = 100 + pulse;
    if (rippleAge < 1) {
        rippleAge = Math.min(1, rippleAge + 0.03);
        self.ripple._visible = true;
        self.ripple._xscale = self.ripple._yscale = 75 + rippleAge * 95;
        self.ripple._alpha = (1 - rippleAge) * 55;
    } else {
        self.ripple._visible = false;
    }

    var seatOpen = Wd.get("seat.open") == true;
    var anyone = joined[0] || joined[1];
    updateSeat(self.seat1, 1);
    updateSeat(self.seat2, 2);

    // Account picker strip
    for (var i = 0; i < FACES.length; i++) {
        var showFace = picking && !seatOpen && i < faceCount;
        FACES[i]._visible = showFace;
        if (!showFace) continue;
        var off = i - face;
        if (off > faceCount / 2) off -= faceCount;
        if (off < -faceCount / 2) off += faceCount;
        var active = i == face;
        FACES[i]._x += (640 + off * 124 - FACES[i]._x) * 0.25;
        FACES[i]._y = active ? 470 : 482;
        var sc = active ? 112 : 84;
        FACES[i]._xscale += (sc - FACES[i]._xscale) * 0.25;
        FACES[i]._yscale = FACES[i]._xscale;
        FACES[i]._alpha = Math.abs(off) > 3 ? 0 : (active ? 100 : 65);
        FACES[i].ring._visible = active;
    }

    // Play / Dan mode cards
    var showModes = choosing && !picking && !seatOpen;
    for (var m = 0; m < CARDS.length; m++) {
        var card = CARDS[m];
        card._visible = showModes;
        if (!showModes) continue;
        card._xscale += ((mode == m ? 104 : 94) - card._xscale) * 0.24;
        card._yscale = card._xscale;
        card._alpha = (mode == m ? 100 : 68) * (locked(m) ? 0.4 : 1);
    }

    // Status heading & hints
    if (seatOpen) {
        self.heading.text = "Who is playing?";
        self.sub.text = "Each drum chooses its player";
        self.hint.text = "KA: change  |  DON: ready";
    } else if (picking) {
        self.heading.text = faceName(face);
        self.sub.text = "Who is playing?";
        self.hint.text = "KA: choose  |  DON: play";
    } else if (choosing) {
        self.heading.text = MODES[mode].name;
        self.sub.text = locked(mode) ? lockedWhy(mode) : MODES[mode].desc;
        self.hint.text = "KA: switch  |  DON: start  |  Esc: back";
    } else {
        self.heading.text = picked ? "Joining..." : (anyone ? "Hit DON to choose mode" : "Hit DON to join");
        self.sub.text = anyone ? "1P / 2P ready" : "Each drum joins with its center hit";
        self.hint.text = anyone ? "DON: continue" : "DON: join";
    }

    // Hide subtitle and bottom-right key hint when interface size is large so nothing overlaps.
    var ui = Wd.get("ui.scale");
    var k = ui > 1 ? ui : 1;
    var sw = Wd.get("stage.width");
    if (sw == undefined || sw < 800) sw = 1280;
    self.sub._visible = !(k >= 1.35);
    var hideHint = k >= 1.35 || (360 + 440 + 80) * k > sw;
    self.hintBg._visible = self.hint._visible = !hideHint;

    // Now playing pill (bottom-left)
    var title = shown(Wd.get("music.title"));
    var artist = shown(Wd.get("music.artist"));
    var paused = Wd.get("music.paused") == true;
    self.npGroup._visible = title != "";
    self.npGroup.npTitle.text = (paused ? "Paused | " : "") + title;
    self.npGroup.npSub.text = artist + (shown(Wd.get("music.category")) == "" ? "" : "  |  " + shown(Wd.get("music.category")));
    if (!paused) self.npGroup.npDisc._rotation = (self.npGroup.npDisc._rotation + 2) % 360;
};

// ---- Pointer (mouse & touch) ----------------------------------------------------------------------------------------
function pointerDon() {
    if (setup && Wd.get("seat.open") == true) {
        Wd.request("seat.press", 1, "don");
        return;
    }
    hit(joined[0] || !joined[1] ? 1 : 2, "left", "don");
}

function seatTap(d) {
    return function() {
        // An open (waiting) seat: tap joins the player to choose their account instead of immediately readying.
        if (Wd.get("seat.waiting", d) == true || Wd.get("seat.ready", d) == true) {
            Wd.request("seat.press", d, "right");
            return;
        }
        var x = this._xmouse;
        var arrows = this.left._visible;
        Wd.request("seat.press", d, arrows && x < 0 ? "left" : arrows && x > 380 ? "right" : "don");
    };
}
self.seat1.onRelease = seatTap(1);
self.seat2.onRelease = seatTap(2);

function modeTap(i) {
    return function() {
        if (!choosing || done) return;
        if (i == mode) {
            pointerDon();
            return;
        }
        mode = i;
        Wd.request("sound.play", "ui.move");
    };
}
for (var t = 0; t < CARDS.length; t++) CARDS[t].onRelease = modeTap(t);

function faceTap(i) {
    return function() {
        if (!picking || i >= faceCount) return;
        if (i == face) {
            pointerDon();
            return;
        }
        face = i;
        Wd.request("sound.play", "ui.move");
    };
}
for (var fi = 0; fi < FACES.length; fi++) {
    FACES[fi].onRelease = faceTap(fi);
}

self.emblem.onRelease = pointerDon;

var wheel = new Object();
wheel.onMouseWheel = function(delta) {
    if (delta == 0) return;
    var side = delta > 0 ? "left" : "right";
    if (setup && Wd.get("seat.open") == true) {
        Wd.request("seat.press", self.seat2.hitTest(_root._xmouse, _root._ymouse, false) ? 2 : 1, side);
        return;
    }
    hit(joined[0] || !joined[1] ? 1 : 2, side, "ka");
};
Mouse.addListener(wheel);

// Top-right pause button (app.back) and notices bell (notices.open).
var pauseButton = self.pauseButton;
Wd.tint(pauseButton.disc, "surface");
Wd.tint(pauseButton.ring, "line");
Wd.tint(pauseButton.icon, "muted");
pauseButton.onRelease = function() { Wd.request("app.back"); };
pauseButton.onRollOver = function() { Wd.tint(pauseButton.ring, "red"); Wd.tint(pauseButton.icon, "text"); };
pauseButton.onRollOut = function() { Wd.tint(pauseButton.ring, "line"); Wd.tint(pauseButton.icon, "muted"); };

var bellButton = self.bellButton;
Wd.tint(bellButton.disc, "surface");
Wd.tint(bellButton.ring, "line");
Wd.tint(bellButton.icon, "muted");
Wd.tint(bellButton.badge, "red");
bellButton.onRelease = function() { Wd.request("notices.open"); };
bellButton.onRollOver = function() { Wd.tint(bellButton.ring, "red"); Wd.tint(bellButton.icon, "text"); };
bellButton.onRollOut = function() { Wd.tint(bellButton.ring, "line"); Wd.tint(bellButton.icon, "muted"); };
Wd.on("notices.count", function(count) { bellButton.badge._visible = count > 0; });
bellButton.badge._visible = Wd.get("notices.count") > 0;

stop();
