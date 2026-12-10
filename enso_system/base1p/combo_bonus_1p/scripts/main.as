// Off in the skin's settings ("comboSigns"): none shown.
this._visible = Wd.setting("comboSigns") != false;
// The sign at every hundredth combo, heard from the provider.
var self = this;
var left = 0; // frames the sign still shows

// Where the sign shows (it is centred at x 249, over the drum): one lane, under the score panel; two lanes, above the
// top panel's points and under the bottom panel.
function place() {
    var two = Wd.get("play.lanes") == 2, bottom = Wd.get("play.lane") == 1;
    self.word._y = !two ? 362 : bottom ? 362 : 119;
}
Wd.on("stage.width", place);
Wd.on("play.lanes", place);
Wd.on("play.lane", place);
place();

Wd.on("combo.milestone", function(combo) {
    self.word.text = combo + " combo";
    left = 90;
});
this.onEnterFrame = function() {
    if (left > 0 && --left == 0) self.word.text = "";
};

stop();
