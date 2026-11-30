var panel = this;
Wd.on("play.balloon", function(value) { panel.count.text = value == undefined ? "" : "Balloon  " + value; });
stop();
