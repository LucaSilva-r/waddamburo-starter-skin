var elapsed = 0;
var leave = function(side, part) {
    if (elapsed >= 60 && part == "don") _global.isAllEnd = true;
};
Wd.on("drum.hit", leave, 1);
Wd.on("drum.hit", leave, 2);
this.line0.text = "How to play";
this.line1.text = "Don   ·   Hit the center for a red note";
this.line2.text = "Ka   ·   Hit the rim for a blue note";
this.line3.text = "Hit Don to return";
Wd.tint(this.line1, "#ff886b");
Wd.tint(this.line2, "#70d4ee");
this.onEnterFrame = function() {
    elapsed++;
    if (elapsed >= 1800 || (elapsed >= 60 && (Key.isDown(90) || Key.isDown(67)))) _global.isAllEnd = true;
};
stop();
