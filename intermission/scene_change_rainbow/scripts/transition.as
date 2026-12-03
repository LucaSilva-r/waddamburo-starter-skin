if (this.wired == undefined) {
    var self = this;
    self.wired = true;
    Wd.on("transition.phase", function(phase) {
        if (phase == undefined) return;
        var title = Wd.get("transition.title") == true;
        self.gotoAndPlay(phase == "cover" ? (title ? "in_extra" : "in") : (title ? "out_extra" : "out"));
    });
}
stop();
