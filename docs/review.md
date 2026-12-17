# Review: Dungeon starter, phase 2

## What was missing or weak

- Art: the map was one 24x16 image of flat colour pixels scaled by 16 (grey floor, near-black walls, a green start, an amber exit) and the walker was a white ColorRect. Rules were readable but it did not look like a dungeon, and the window background was the engine's default grey.
- Pixel scale: the camera zoom was 2.25, so any pixel art would render with uneven pixel widths.
- Feedback: a rejected step, a sealed exit, and taking the token all happened silently. The token state was not shown anywhere, so "why does F on the exit just change the map?" had no on-screen answer.
- Audio: none.
- HUD: one default-font label (carver and seed). No control hints, no pause overlay (Escape paused the tree with no visible change).
- README: relative media links (they break in the release zip), no publishing or credits section, and the "white square / green / amber" wording.

## What changed

- `scripts/presenter.gd` bakes the grid into one image from 0x72 DungeonTileset II tiles: floor tiles with a few seeded cracked variants, a brick face (sometimes a banner or a hole) on every wall that has floor below it, a wall cap above each face, and dark rock elsewhere. Start is a ladder, exit is stairs. All sixteen carvers use the same baker. Camera zoom is now 2 so pixels stay square; the project uses nearest filtering and the Hub base colour as the clear colour.
- The walker is an animated knight (idle/run, faces left or right). Steps slide over 0.09 s.
- Feedback for every rule: wall bump (lean into the wall, thud, 2 px camera shake, "Wall" note); sealed exit without the token (error tone, shake, red note, then the existing carver cycle); token pickup (coin pops with sparks and a coin sound, HUD coin lights up, "token held"); standing on the start without the token prompts "F: take the token"; the exit ring pulses purple once the token is held; going down plays a power-up sound and fades to the base colour before the scene change; a new carve fades the map in with a soft tone.
- HUD in m5x7 with a base #231C37 panel and #AD41DE border: carver, seed, token state, key hints, a note line under the map, a pause overlay, and a small "Made with Blazium" line.
- `tools/capture/demo_driver.gd`: new caption wording, a longer wait for the fade before the inner-scene check, and `DEMO_CLEAN=1` to hide captions for stills.
- README: absolute media URLs, header image, updated wording, "Publish on Blazium Games" and "Credits" sections. `assets/CREDITS.md` lists every copied file.
- Rules, carvers, tests, and MCP tools are unchanged. Node paths the MCP tools use (`/root/Opener`) are unchanged; the `Walker` node is now an AnimatedSprite2D and the HUD label moved to `Hud/Panel/Tag` (only the presenter used them).

## Still left

- Walls that only touch floor from the side or from above are plain dark rock; a full autotile (side edges, corners) would look better but needs a TileSet with terrain rules.
- No music. Only one walker skin; no enemies or props, since the starter has no rules for them.
- The step sound plays on every step; it is quiet (-22 dB) but some players may want it off.
- On the inner floor the exit ring still shows (grey), although that floor has no follow-on scene; F there only cycles the carver, as before.
