// Starter player_name: warm ivory pill, player color stripe, avatar/initial, and active play option badges. In a song the
// pill grows a course badge at its right end (the course's colour, its stars inside) and the pause button sits left of
// it (the top lane's only, with two players; scenes.json places the song's top plate 51 right for it).
var self = this;
Wd.tint(self.board, "surface", 0.96);
Wd.tint(self.avBg, "surfaceHigh");

function pickInitial(text) {
    if (text == undefined) return "";
    var s = "" + text;
    for (var i = 0; i < s.length; i++) {
        var ch = s.charAt(i);
        if (" []()【】「」<>{}._-~*#@!?".indexOf(ch) < 0) return ch.toUpperCase();
    }
    return "";
}

// The name and joined flag as told (Wd.on's value: the lane's own in a song).
var name, joined;

function refresh() {
    var side = Wd.get("player.side");
    var isP2 = side == 1;
    Wd.tint(self.stripe, isP2 ? "player.2" : "player.1");
    self.tag.text = isP2 ? "2P" : "1P";
    Wd.tint(self.tag, isP2 ? "player.2" : "player.1");

    // In a song every lane has its player (lane 0 is drum 2's when it plays alone: drum 1's player.joined is false then).
    var song = Wd.get("screen.name") == "play";
    var shown = name != undefined && (joined != false || song);
    self._visible = shown;
    if (!shown) return;
    self.pause._visible = song && Wd.get("play.lane") != 1;
    var course = song ? Wd.get("play.course") : undefined;
    var badge = course != undefined;
    self.badge._visible = badge;
    self.board._xscale = badge ? 956.25 : 850; // 272 wide, 306 with the badge
    if (badge) {
        Wd.tint(self.badge.disc, "course." + course);
        var stars = Wd.get("play.level");
        self.badge.stars.text = stars == undefined ? "" : "" + stars;
    }
    self.label.text = name;
    self.initial.text = pickInitial(name);

    // Play option icons right-aligned inside the pill
    var x = badge ? 224 : 258;
    var showS = Wd.get("player.shinuchi") == true;
    self.icShinuchi._visible = showS;
    if (showS) { self.icShinuchi._x = x; Wd.tint(self.icShinuchi, "gold"); x -= 22; }

    var rnd = Wd.get("player.random");
    var showR = rnd != undefined && rnd > 0;
    self.icRandom._visible = showR;
    if (showR) { self.icRandom._x = x; Wd.tint(self.icRandom, rnd == 2 ? "red" : "gold"); x -= 22; }

    var showI = Wd.get("player.abekobe") == true;
    self.icInverse._visible = showI;
    if (showI) { self.icInverse._x = x; Wd.tint(self.icInverse, "blue"); x -= 22; }

    var showV = Wd.get("player.doron") == true;
    self.icVanish._visible = showV;
    if (showV) { self.icVanish._x = x; Wd.tint(self.icVanish, "muted"); x -= 22; }

    var sp = Wd.get("player.speed");
    var showSp = sp != undefined && sp != 1;
    self.speedText._visible = showSp;
    if (showSp) {
        self.speedText.text = (sp == Math.floor(sp) ? sp + ".0" : "" + sp) + "x";
        self.speedText._x = x - 34;
        Wd.tint(self.speedText, "red");
    }
}

Wd.on("player.joined", function(value) { joined = value; refresh(); });
Wd.on("player.name", function(value) { name = value; refresh(); });
Wd.on("player.speed", refresh);
Wd.on("player.doron", refresh);
Wd.on("player.abekobe", refresh);
Wd.on("player.random", refresh);
Wd.on("player.shinuchi", refresh);
Wd.on("screen.name", refresh);
Wd.on("play.course", refresh);
Wd.on("play.level", refresh);
Wd.on("play.lane", refresh);

// The pause button (a touch or the mouse; Escape too): app.back, the pause menu. A touch on it is the skin's, not a
// drum hit.
Wd.tint(self.pause.disc, "surface", 0.92);
Wd.tint(self.pause.ring, "line");
Wd.tint(self.pause.icon, "text", 0.9);
self.pause.onPress = function() { Wd.tint(self.pause.ring, "red"); };
self.pause.onReleaseOutside = function() { Wd.tint(self.pause.ring, "line"); };
self.pause.onRelease = function() {
    Wd.tint(self.pause.ring, "line");
    Wd.request("app.back");
};
refresh();
stop();
