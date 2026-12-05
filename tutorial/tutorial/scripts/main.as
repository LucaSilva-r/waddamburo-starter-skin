var elapsed = 0;
var leave = function(side, part) {
    if (elapsed >= 60 && part == "don") _global.isAllEnd = true;
};
Wd.on("drum.hit", leave, 1);
Wd.on("drum.hit", leave, 2);
this.line0.text = "How to play";
this.line1.text = "DON  ·  Hit the center for red notes";
this.line2.text = "KA   ·  Hit the rim for blue notes";
this.line3.text = "Hit DON or tap to return";
var tapped = false;
var pointer = new Object();
pointer.onMouseUp = function() { if (elapsed >= 60) tapped = true; };
Mouse.addListener(pointer);
Wd.tint(this.donDot, "don");
Wd.tint(this.kaDot, "ka");
Wd.tint(this.line1, "don");
Wd.tint(this.line2, "ka");
this.onEnterFrame = function() {
    elapsed++;
    if (elapsed >= 1800 || (elapsed >= 60 && (tapped || Key.isDown(90) || Key.isDown(67)))) _global.isAllEnd = true;
};
stop();
