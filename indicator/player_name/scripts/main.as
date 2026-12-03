// Starter player_name: warm ivory pill, player color stripe, avatar/initial, and active play option badges.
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

function refresh() {
    var side = Wd.get("player.side");
    var isP2 = side == 1;
    Wd.tint(self.stripe, isP2 ? "player.2" : "player.1");
    self.tag.text = isP2 ? "2P" : "1P";
    Wd.tint(self.tag, isP2 ? "player.2" : "player.1");

    var name = Wd.get("player.name");
    var joined = Wd.get("player.joined");
    var shown = name != undefined && joined != false;
    self._visible = shown;
    if (!shown) return;
    self.label.text = name;
    self.initial.text = pickInitial(name);

    // Play option icons right-aligned inside the pill
    var x = 258;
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

Wd.on("player.joined", refresh);
Wd.on("player.name", refresh);
Wd.on("player.speed", refresh);
Wd.on("player.doron", refresh);
Wd.on("player.abekobe", refresh);
Wd.on("player.random", refresh);
Wd.on("player.shinuchi", refresh);
refresh();
stop();
