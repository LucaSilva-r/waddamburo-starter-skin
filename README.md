# Make your first Waddamburo skin

Starter is the authoring template bundled with [Waddamburo](https://github.com/LucaSilva-r/Waddamburo-public). This repository contains the template source under the MIT license.

Press **F7** in the Waddamburo frontend. The editor opens the skin you were playing and starts a muted game beside it. On the editor’s home page, choose **New skin…**, enter a name and author, then choose **Starter** for this warm, colorful **Festival Paper** card-list skin or **Drumhead** for its dark arcade wheel presentation. **Duplicate** makes an editable copy of a read-only template. **Open skin…** returns to an installed project.

Open **Components** and choose `song_select/song_select`. Its `movie.json` places everything: the detail panel and the play options are flex columns (`layout`), so a hidden line takes no room and the script never moves anything. Its `scripts/main.as` (about 500 lines) only says what shows: the card list (13 cards recycled and tweened around the cursor), 2P course picking, play options, the leaderboard button and Dan Dojo mode. Change a field or script and save. The running preview reloads saved packages. Use **Play**, **Stop**, **Restart** and **Muted** on the home page to control it. Scores from preview games are void.

## What Starter demonstrates

- **Full `theme.json` tinting:** Starter ships neutral white/outlined SVGs tinted via `theme.json` (`"tint": "surface"`, `Wd.tint(clip, "genre.anime")`, `Wd.color(...)`), so editing `theme.json` recolors the whole skin.
- **Blurred song backgrounds:** Entry and Song Select crossfade the song's art (`music.background`, two slots) under a paper veil. No shaders: Starter stays cheap on old phones.
- **Overlays left to the engine:** Starter ships no `indicator/settings`, `indicator/scores`, `indicator/notices` or `indicator/search`, so the engine draws its built-in settings, leaderboard, notices and search. Add one of those folders to skin it (Drumhead has all four as examples).
- **Unified Song Select & Dan Dojo:** `scenes.json` reuses `song_select/song_select` for `dani-select` and `enso_result/result` for `dani-result`, with 2P independent course selection, in-screen play options (`options.step`, `player.*`), and play-option icons on `indicator/player_name`.
- **Nine-slice cards & gameplay HUD:** Cards use 32 × 32 quads with `"slice": [10, 10, 10, 10]` so corners stay crisp at any size. `enso_system/common/lane_obi` shows animated drum hit pads, course badges, score/combo, progress bar, and live judgement tallies; `gage_don_1p_*` demonstrates dual-segment clear-line gauges.
- **Combo- & beat-animated notes:** `enso_system/common/onp_don`, `onp_don_dai`, `onp_katsu`, and `onp_katsu_dai` subscribe to `play.combo` and `play.beat` to animate 4 SVG face frames across combo tiers (still up to 50, opening once per beat past 50, twice per beat past 150, and fierce past 300).

Open the skin folder in VS Code to edit ActionScript. The engine repository’s `tools/vscode-waddamburo` extension provides names and completions. A movie reads state, subscribes to events and requests game actions. For example, a Results screen can use:

```actionscript
this.title.text = Wd.get("song.title");
Wd.on("drum.hit", function(side, part) {
    if (part == "don") Wd.request("result.continue");
}, 1);
```

Before sharing, open the **Problems** tab or run `Waddamburo.App --lint-skin=<folder>` and fix errors. The **contract** in `skin.json` identifies the names and behavior your scripts expect. Starter uses contract 2.

Choose **File → Export skin (zip)** or zip the skin folder yourself. The recipient should extract it so that `USRDIR/waddamburo/skins/<folder>/skin.json` exists, then choose **Skin** in the game’s Settings. The new skin takes effect when the game restarts.
