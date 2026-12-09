// Note face animation driven by play.combo and play.beat:
// - combo <= 50:   still closed mouth (frame 1)
// - combo 51-150:  opens mouth once per beat (frames 1 <-> 2)
// - combo 151-300: opens mouth twice per beat (frames 1 <-> 2)
// - combo > 300:   fierce eyebrows, opens mouth twice per beat (frames 3 <-> 4)
// Each tick's play.beat puts the movie on its frame, so it stays stopped (and comes back here on frame 1: set up once).
if (this.combo == undefined) {
    var self = this;
    self.combo = 0;
    self.beat = 0;
    self.still = Wd.setting("noteMotion") == false; // the skin's "Note animation" off: the face holds still
    var show = function() {
        var frame = 1;
        if (self.combo > 300) {
            frame = ((Math.floor(self.beat * 4) % 2) + 2) % 2 == 0 ? 3 : 4;
        } else if (self.combo > 150) {
            frame = ((Math.floor(self.beat * 4) % 2) + 2) % 2 == 0 ? 1 : 2;
        } else if (self.combo > 50) {
            frame = ((Math.floor(self.beat * 2) % 2) + 2) % 2 == 0 ? 1 : 2;
        }
        if (frame != self._currentframe) self.gotoAndStop(frame);
    };
    Wd.on("play.combo", function(combo) {
        self.combo = combo == undefined ? 0 : combo;
        show();
    });
    Wd.on("play.beat", function(beat) {
        self.beat = beat == undefined || self.still ? 0 : beat;
        show();
    });
}
stop();
