// Only show a connectivity problem. Starter has no wall clock.
var panel = this;
Wd.on("network.state", function(state) {
    panel.status.text = state == "noInternet" || state == "unreachable" || state == "timeout" ? "Offline" : "";
});
stop();
