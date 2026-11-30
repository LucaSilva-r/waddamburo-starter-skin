var panel = this;
Wd.on("play.kusudama", function(value) { panel.count.text = value == undefined ? "" : "Kusudama  " + value; });
stop();
