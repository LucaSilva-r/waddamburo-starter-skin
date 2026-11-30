# Make your first Waddamburo skin

Starter is the authoring template bundled with [Waddamburo](https://github.com/LucaSilva-r/Waddamburo-public). This repository contains the template source under the MIT license.

Press **F7** in the Waddamburo frontend. The editor opens the skin you were playing and starts a muted game beside it. On the editor’s home page, choose **New skin…**, enter a name and author, then choose **Starter** for this geometric skin or **Drumhead** for its arcade-style presentation. **Duplicate** makes an editable copy of a read-only template. **Open skin…** returns to an installed project.

Open **Components** and choose `song_select/song_select`. Its `movie.json` places the text fields. Its `scripts/main.as` fills them and handles drum hits. Change a field or script and save. The running preview reloads saved packages. Use **Play**, **Stop**, **Restart** and **Muted** on the home page to control it. Scores from preview games are void.

Each folder with a `movie.json` is a package. Starter includes the attract loop, player entry, tutorial, song and Dan selection, gameplay, results, cabinet indicators and transitions. Its sound cues, palette and text settings live in this repository.
The Song Select script moves cards past a fixed center and Entry scales a badge on drum hits. The intermission timelines use keyframes, `ease`, and cover/reveal labels. Open `enso_system/common/lane_obi` to see a score binding and a progress bar controlled by script. Starter supplies every movie package in the bundled catalog. It includes the complete `scenes.json` because the game picks a single scene file. You can reuse its roles when changing the layout.

The cards in Song Select demonstrate nine-slice scaling. Each card shape uses a 32 × 32 quad with `"slice": [12, 12, 12, 12]`. Change the card layer’s `scaleX` and `scaleY` to resize it. The corners retain their radius and the edges retain their border thickness.

Open the skin folder in VS Code to edit ActionScript. The engine repository’s `tools/vscode-waddamburo` extension provides names and completions. A movie reads state, subscribes to events and requests game actions. For example, a Results screen can use:

```actionscript
this.heading.text = Wd.get("song.title");
Wd.on("drum.hit", function(side, part) {
    if (part == "don") Wd.request("result.continue");
}, 1);
```

Before sharing, open the **Problems** tab and fix errors. The **contract** in `skin.json` identifies the names and behavior your scripts expect. These examples use contract 2. Check your scripts before updating it for another engine version.

Choose **File → Export skin (zip)** or zip the skin folder yourself. The recipient should extract it so that `USRDIR/waddamburo/skins/<folder>/skin.json` exists, then choose **Skin** in the game’s Settings. The new skin takes effect when the game restarts.
