// Both values are fractions of the rail, from zero to one.
var gauge = this;
gauge.fill._xscale = 0;
gauge.line._visible = false;
Wd.on("play.gauge", function(value) {
    gauge.fill._xscale = value == undefined ? 0 : 100 * value;
});
Wd.on("play.gaugeClearLine", function(value) {
    gauge.line._visible = value != undefined;
    if (value != undefined) gauge.line._x = 252 + 776 * value;
});
stop();
