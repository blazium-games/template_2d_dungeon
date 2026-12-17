# Dungeon

![Dungeon](https://raw.githubusercontent.com/blazium-games/template_2d_dungeon/master/docs/media/header.png)

![Dungeon screenshot](https://raw.githubusercontent.com/blazium-games/template_2d_dungeon/master/docs/media/screenshot.png)

[Watch the preview (MP4)](https://github.com/blazium-games/template_2d_dungeon/blob/master/docs/media/preview.mp4)

Sixteen seeded carvers. Primary cycles the carver. Leap changes the seed. A step into a wall is rejected. The exit opens the next scene only when the path joins.

Follow-on scene: `scenes/inner.tscn`.

## What you get

- A 24 by 16 grid drawn from one of sixteen seeded carvers: rooms, BSP split, caves, noise, a random walk, and ten maze algorithms.
- Pixel art from 0x72's DungeonTileset II: the map is baked into one image of floor tiles, brick wall faces, and wall caps.
- A knight that starts on the ladder (start cell, with a spinning coin: the token) and steps one floor cell per press. Walls and the edge of the map reject the step with a thud, a small shake, and a "Wall" note.
- Stairs as the exit, with a ring that pulses purple once you hold the token. The stairs open `scenes/inner.tscn` only when you hold the start token, stand on the exit, and the path from start to exit joins. Without the token you get a "sealed" note and an error tone.
- Quiet sound effects, an m5x7 pixel-font HUD in the Blazium colours, a pause overlay, and a fade on the way down.
- Pure rule code in `scripts/rules.gd` with Autowork tests, so you can change the rules without opening a window.

## How to play

1. Press F (or left click) while standing on the start ladder. That takes the token and also cycles to the next carver.
2. Walk with WASD (or the gamepad d-pad) to the stairs.
3. Press F on the stairs to go down to the inner floor. Without the token, F on the stairs just cycles the carver.
4. Space carves the same carver again with the next seed. Escape pauses.

The carver name, seed, and whether you hold the token are shown in the top left panel. Notes for rejected moves show under the map.

## Where to start editing

- `scripts/rules.gd`: the step, token, and exit rules, and the carver cycle order.
- `scripts/carvers.gd`: the sixteen generators. Add a new one in `build()` and list it in `names()` in `scripts/rules.gd`.
- `scripts/presenter.gd`: input handling, how the grid is baked from tiles (`_bake`), sounds, and the small tweens.
- `assets/`: the CC0 art, sounds, and font. See [assets/CREDITS.md](assets/CREDITS.md).
- `scenes/opener.tscn` and `scenes/inner.tscn`: the starting carver, seed, grid size, and the follow-on scene path.
- `tests/gdscript/test_loop.gd`: the Autowork tests for the rules.
- `tools/capture/capture.tscn`: a scripted demo that plays the loop and prints a PASS or FAIL line for each check. It made the preview above.

## Open

Download the editor from [blazium.app/download](https://blazium.app/download), or install it with:

```text
blazium-cli install latest-release
```

Open this folder and press Play. The main scene is `scenes/opener.tscn`.

## Controls

WASD or the gamepad d-pad steps onto a floor cell. Space or the south gamepad button carves the same carver with the next seed. Escape or Start pauses. F, left click, or the west gamepad button cycles the carver, and opens the next scene when you are standing on the exit and hold the token. The token is taken by pressing primary on the start cell.

Carvers, in cycle order: `rooms`, `span`, `split`, `cave`, `noise`, `walk`, `maze`, `prims`, `kruskal`, `aldous`, `wilson`, `hunt`, `eller`, `binary`, `sidewinder`, `growing`.

## Tests

From this folder, with `blazium` on your PATH:

```text
blazium --headless --path . -s res://run_tests.gd
python tools/check_names.py
```

To watch the scripted demo, which also checks the loop and prints `DEMO done: pass=N fail=0`:

```text
blazium --path . res://tools/capture/capture.tscn
```

Exit code 0 on both is the pass. Engine 0.6.927 can crash on shutdown after the tests finish (exit -1073740940); when that happens, the `Autowork done: ... fail=0` line is the result to trust. Crash reporting is in [docs/crash-reporting.md](docs/crash-reporting.md). How to extend this starter is in [docs/engineer.md](docs/engineer.md).

Game MCP tools: `read_dungeon, reset_dungeon, set_halt, exercise_dungeon`. `exercise_*` calls one public rule method. Pass `action` and an `args` array. Actions include `carve`, `path_joins`, `next_name`, and `may_step`. It is not eval. Headless Autowork does not start MCP unless you also pass `--enable-mcp`.

## Publish on Blazium Games

Games made from this starter can be published on [Blazium Games](https://blazium.games). Docs are at [docs.blazium.games](https://docs.blazium.games). Upload builds with `chauffeur`, from the `@blazium-games/cli` package. The Blazium engine and the Blazium Games store are independent: a game on the store does not have to use the engine, and the engine does not require the store.

## Blazium Engine

[Blazium Engine](https://blazium.app) is the free MIT game engine. The editor belongs to it. `blazium-cli` installs editors, manages projects, remote-controls a running editor, and deploys to Steam and itch.io. Two lines ship: `blazium-dev` is the Godot 4.3+ line, and `blazium_4.8` is the Godot 4.8+ line. Hub, the crash reporter, skills, and subagents track `blazium_4.8`.

## Blazium Games

[Blazium Games](https://blazium.games) is a separate store, operated by Divine Games, Inc. It is the platform for playing and publishing games, applications, mods, and assets. A game on that store does not have to be made with the Blazium engine, and the engine does not require that store. `chauffeur` is the only upload tool for Blazium Games. Docs are at [docs.blazium.games](https://docs.blazium.games).

## Community

- Official website: [https://blazium.app/](https://blazium.app/)
- IndieDB blog: [https://www.indiedb.com/engines/blazium-engine](https://www.indiedb.com/engines/blazium-engine)
- Official community: [Discord](https://blazium.app/chat)
- Docs: [docs.blazium.app](https://docs.blazium.app)

## Platform

- Docs: [docs.blazium.app](https://docs.blazium.app) and [docs.blazium.games](https://docs.blazium.games)
- Skills: `npm install @blazium-engine/skills`
- Editor MCP: http://127.0.0.1:6506/mcp for scenes, scripts, and Autowork tools
- Game MCP: http://127.0.0.1:6507/mcp for this starter only
- CLI: [blazium-cli](https://github.com/blazium-games/blazium-cli) installs the editor. It is not the Games uploader.
- Hub: [BlaziumHub](https://github.com/blazium-games/blazium-hub) opens projects in the editor
- Launcher: [BlaziumLauncher](https://github.com/blazium-games/games_launcher) plays store games. It does not open this starter.
- Support: [blazium-games/support](https://github.com/blazium-games/support/issues). Status: [status.blazium.games](https://status.blazium.games)

Run one starter at a time. Every starter uses ports 6506 and 6507.

## Support

- Bugs in this starter: open an issue on this repository.
- Engine bugs: [blazium-games/blazium](https://github.com/blazium-games/blazium/issues).
- Store, account, or payment issues: [blazium-games/support](https://github.com/blazium-games/support/issues) or [blazium.games/support](https://blazium.games/support). Email [support@blazium.games](mailto:support@blazium.games) for account and payment problems. Do not post passwords, login codes, API keys, or payment details.
- Security reports: use the private advisory on [blazium-games/support](https://github.com/blazium-games/support/security/advisories/new). Do not open a public issue.
- Status: [status.blazium.games](https://status.blazium.games).

## Credits

Art, sounds, and the font are CC0 packs from itch.io: 0x72 DungeonTileset II, obsydianx Interface SFX Pack 1, pixel-boy Ninja Adventure, and managore's m5x7. Details and file lists are in [assets/CREDITS.md](assets/CREDITS.md).

## License

Licensed under the MIT License. See [LICENSE](LICENSE).
