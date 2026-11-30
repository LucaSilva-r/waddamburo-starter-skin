// Entry handles joining. Reserve this line for paid cabinet credits.
var panel = this;
function refreshCredits() {
    var count = Wd.get("credits.count");
    panel.credits.text = Wd.get("credits.shown") == true && Wd.get("credits.freePlay") != true && count != undefined ? "Credits  " + count : "";
}
Wd.on("credits.count", refreshCredits);
Wd.on("credits.shown", refreshCredits);
Wd.on("credits.freePlay", refreshCredits);
refreshCredits();
stop();
