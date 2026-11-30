var panel = this;
function refreshName() {
    var name = Wd.get("player.name");
    panel.label.text = Wd.get("player.joined") == true && name != undefined ? name : "";
}
Wd.on("player.name", refreshName);
Wd.on("player.joined", refreshName);
refreshName();
stop();
