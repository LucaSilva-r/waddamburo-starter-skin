var panel = this;
Wd.on("play.roll", function(value) { panel.count.text = value == undefined ? "" : "Roll  " + value; });
stop();
