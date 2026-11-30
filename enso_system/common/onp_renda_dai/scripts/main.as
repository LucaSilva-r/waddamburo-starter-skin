var note = this;
Wd.on("note.hit", function() { note.head._xscale = note.head._yscale = 112; });
this.onEnterFrame = function() { note.head._xscale = note.head._yscale = Math.max(100, note.head._xscale - 2); };
Wd.on("note.length", function(length) { if (length != undefined) { note.body._xscale = length; note.tail._x = length; } });
stop();
