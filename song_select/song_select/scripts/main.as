// The package places the fixed panels. A small frame loop moves the song cards past the center.
var rows = [this.row0,this.row1,this.row2,this.row3,this.row4,this.row5,this.row6,this.row7,this.row8,this.row9,this.row10,this.row11];
var plates = [this.plate0,this.plate1,this.plate2,this.plate3,this.plate4,this.plate5,this.plate6,this.plate7,this.plate8,this.plate9,this.plate10,this.plate11];
var scroll = -1;
var ranks = [this.rank0,this.rank1,this.rank2];
var firstShown = -1;
var picking = false;
var chart = 0;
var started = false;
function label(value) { return value == undefined ? "" : value; }
// White card borders pick up the category tint; the darker centers keep white titles readable.
var palette = ["#42c9ce","#ff9856","#b2bbef","#ff83b8","#a5d361","#e8bd60","#bf98fa","#ff7668"];
function categoryColor(title) {
    var key = label(title).toLowerCase();
    if (key == "") return "#99b5ca";
    if (key == "pop" || key == "j-pop") return palette[0];
    if (key == "anime" || key == "アニメ") return palette[1];
    if (key == "vocaloid" || key == "ボーカロイド") return palette[2];
    if (key == "kids" || key == "children and folk" || key == "童謡") return palette[3];
    if (key == "variety" || key == "バラエティ") return palette[4];
    if (key == "classical" || key == "クラシック") return palette[5];
    if (key == "game music" || key == "ゲームミュージック") return palette[6];
    if (key == "namco original" || key == "ナムコオリジナル") return palette[7];
    var hash = 0;
    for (var c = 0; c < key.length; c++) hash = (hash * 31 + key.charCodeAt(c)) % 360;
    return palette[hash % palette.length];
}
function tellChart() {
    if (chart >= 0) {
        Wd.request("select.course", Wd.get("chart.course", chart));
        Wd.request("select.chart", chart);
    }
}
function goBack() {
    if (picking) { picking = false; return; }
    var parent = Wd.get("selected.parent");
    if (parent != undefined && parent >= 0) Wd.request("row.close", parent);
    else Wd.request("select.title");
}
function decide() {
    var row = Wd.get("selected.row"), kind = Wd.get("row.kind", row);
    if (kind == "back") { goBack(); return; }
    if (kind == "folder") {
        Wd.request(Wd.get("row.opened", row) == true ? "row.close" : "row.open", row);
        return;
    }
    if (kind == "song" && !picking && Wd.get("chart.count") > 0) {
        picking = true; chart = 0; tellChart(); return;
    }
    if (picking && chart < 0) { picking = false; return; }
    if (!started) started = Wd.request("song.start");
}
function hit(side, part) {
    if (part == "don") { decide(); return; }
    var step = side == "left" ? -1 : 1;
    if (picking) {
        var choices = Wd.get("chart.count") + 1;
        chart = (chart + 1 + step + choices) % choices - 1;
        tellChart();
    } else {
        var count = Wd.get("rows.count");
        if (count > 0) Wd.request("select.row", (Wd.get("selected.row") + step + count) % count);
    }
}
Wd.on("drum.hit", hit, 1);
Wd.on("drum.hit", hit, 2);
Wd.on("select.back", goBack);
Wd.on("rows.rebuilt", function() { firstShown = -1; scroll = -1; picking = false; });

// The engine sends row details only for the requested window.
this.onEnterFrame = function() {
    var cur = Wd.get("selected.row"), count = Wd.get("rows.count");
    if (cur == undefined || count == undefined) return;
    var first = Math.max(0, Math.min(cur - 5, count - rows.length));
    if (first != firstShown || Wd.get("row.kind", cur) == undefined) {
        firstShown = first; Wd.request("rows.window", first, rows.length);
    }
    // Ease towards the new row. Snap on large jumps so the list doesn't slide past unloaded rows.
    if (scroll < 0 || Math.abs(cur - scroll) > 2) scroll = cur;
    scroll += (cur - scroll) * 0.28;
    for (var i = 0; i < rows.length; i++) {
        var r = first + i;
        var name = Wd.get("row.title", r);
        var depth = Wd.get("row.depth", r);
        var current = r == cur;
        // Integrate the extra height around the moving focus. Adjacent cards share the same edge calculation.
        var offset = r - scroll;
        var grow = Math.max(0, 1 - Math.abs(offset));
        var top = 269 + offset * 56 + 72 * Math.max(0, Math.min(1, offset));
        var y = top + 5 + 11 * grow;
        if (current) {
            this.selected._y = top;
            this.selected._yscale = (52 + 72 * grow) / 32 * 100;
            this.charts._y = top + 68;
            this.charts._alpha = Math.max(0, (grow - 0.7) / 0.3) * 100;
        }
        plates[i]._yscale = (52 + 72 * grow) / 32 * 100;
        var indent = current || depth == undefined ? 0 : Math.min(depth, 3) * 8;
        var visible = r < count && name != undefined && y >= 91 && y <= 568;
        if (visible) {
            var color = categoryColor(Wd.get("row.folder", r));
            Wd.tint(plates[i], color);
            if (current) {
                Wd.tint(this.selected, color);
                Wd.tint(this.details, color);
            }
        }
        rows[i]._visible = visible;
        plates[i]._visible = visible && !current;
        rows[i]._x = (current ? 386 : 401) + indent;
        rows[i]._y = y;
        plates[i]._x = 382;
        plates[i]._y = top;
        var prefix = Wd.get("row.kind", r) == "folder" ? (Wd.get("row.opened", r) ? "− " : "+ ") : "";
        rows[i].text = !visible ? "" : (current ? "▶ " : "") + prefix + name;
    }
    var path = label(Wd.get("selected.path"));
    if (Wd.get("row.kind", cur) == "folder" && Wd.get("row.opened", cur))
        path += (path == "" ? "" : " › ") + label(Wd.get("row.title", cur));
    this.pathLabel.text = path == "" ? "Library" : path;
    var separator = path.lastIndexOf(" › ");
    Wd.tint(this.pathCard, categoryColor(separator < 0 ? path : path.substring(separator + 3)));
    this.heading.text = label(Wd.get("row.folder",cur));
    var sub = label(Wd.get("row.subtitle", cur));
    if (Wd.get("row.kind",cur) == "folder") sub = label(Wd.get("row.count",cur))+" songs";
    this.subtitle.text = sub == "" ? label(Wd.get("row.folder",cur)) : sub;
    var total = Wd.get("chart.count"), start = Math.max(0, chart-1);
    var line = start > 0 ? "‹ "+start+"   " : "";
    for (var j = start; j < total && j < start+3; j++) {
        var title = label(Wd.get("chart.name", j)) + " ★" + Wd.get("chart.stars", j);
        line += picking && chart == j ? "["+title+"]   " : title+"   ";
    }
    if (total > start+3) line += (total-start-3)+" ›";
    this.charts.text = picking && chart < 0 ? "‹ Back" : line;
    var bestScore = Wd.get("best.score", 1);
    this.best.text = bestScore == undefined ? "" : "Best   " + bestScore;
    for (var k = 0; k < 3; k++) ranks[k].text = k < Wd.get("scores.count") ? (k+1)+".  "+Wd.get("scores.name", k)+"    "+Wd.get("scores.score", k) : "";
    this.help.text = picking ? "Ka · chart      Don · confirm" : "Ka · move      Don · choose";
    if (!started && Wd.get("select.timeLeft") == 0) {
        var kind = Wd.get("row.kind",cur);
        if (kind == "song") {
            if (!picking || chart < 0) chart = 0;
            tellChart(); started = Wd.request("song.start");
        } else if (kind == "back") Wd.request("select.row", Math.max(0,cur-1));
        else if (Wd.get("row.opened",cur)) Wd.request("select.row", Math.min(count-1,cur+1));
        else if (kind != undefined) decide();
    }
};
stop();
