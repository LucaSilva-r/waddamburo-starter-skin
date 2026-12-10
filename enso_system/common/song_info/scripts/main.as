// The song's progress bar (shown with two players, movie.json "show").
var self = this;
Wd.on("song.progress", function(value) {
    self.progress._xscale = value == undefined ? 0 : Math.max(0, Math.min(1, value)) * 100;
});
stop();
