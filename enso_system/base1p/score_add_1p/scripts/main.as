var panel = this, age = 60;
Wd.on("score.added", function(points) { panel.delta.text = Wd.format(points, "+{,}"); age = 0; });
this.onEnterFrame = function() {
    age = Math.min(60, age + 1);
    panel.delta._alpha = Math.min(100, (60 - age) * 5);
    panel.delta._y = 287 - age * 0.12;
};
stop();
