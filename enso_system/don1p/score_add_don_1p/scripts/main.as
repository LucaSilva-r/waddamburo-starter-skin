// Off in the skin's settings ("popups"): none shown.
this._visible = Wd.setting("popups") != false;
var panel = this, age = 42;
// On a stage narrower than 1280 the score panel starts further in (lane_obi): the points follow its left.
function fit() {
    var width = Wd.get("stage.width");
    var cut = width != undefined && width < 1280 ? (1280 - width) / 2 : 0;
    panel.delta._x = cut > 0 ? 41.3 + 0.9 * (Math.max(0, (cut - 41.3) / 0.9 + 8) + 16) : 56;
}
Wd.on("stage.width", fit);
fit();
Wd.on("score.added", function(points) { panel.delta.text = Wd.format(points, "+{,}"); age = 0; });
this.onEnterFrame = function() {
    age = Math.min(42, age + 1);
    panel.delta._alpha = Math.min(100, (42 - age) * 6);
    panel.delta._y = 186 - age * 0.45; // above the panel's top border, rising
};
stop();
