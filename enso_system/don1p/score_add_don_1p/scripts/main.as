var panel = this, age = 42;
Wd.on("score.added", function(points) { panel.delta.text = Wd.format(points, "+{,}"); age = 0; });
this.onEnterFrame = function() {
    age = Math.min(42, age + 1);
    panel.delta._alpha = Math.min(100, (42 - age) * 6);
    panel.delta._y = 208 + age * 0.45;
};
stop();
