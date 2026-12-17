extends Node

# Scripted demo of the opener loop, for README media and a quick smoke check.
# Run: blazium --path . res://tools/capture/capture.tscn
# It feeds input actions to the real scenes and prints DEMO lines to stdout.
# Opening this scene in the editor does nothing until you press Play.
# Set DEMO_CLEAN=1 to hide the caption band (for caption-free stills).

const OPENER := "res://scenes/opener.tscn"
const INNER := "res://scenes/inner.tscn"
const STEP_GAP := 0.03

var game: Node = null
var caption: Label = null
var passed := 0
var failed := 0

func _ready() -> void:
	_build_caption()
	_start.call_deferred()

func _start() -> void:
	# The opener becomes the current scene, so change_scene_to_file swaps it
	# for the inner scene while this driver stays alive under the root.
	game = load(OPENER).instantiate()
	get_tree().root.add_child(game)
	get_tree().current_scene = game
	await _wait(0.5)
	await _run()

func _run() -> void:
	_check("opens on rooms seed 3", game.map_name == "rooms" and game.seed_value == 3)
	_say("Sixteen seeded carvers. Knight = you, ladder + coin = start token, stairs = exit.")
	await _wait(1.4)

	_say("Walk north until the wall. A step into a wall is rejected.")
	while game.rules.may_step(game.cells, game.cols, game.rows, game.walker + Vector2i(0, -1)):
		await _press("stride_north")
		await _wait(STEP_GAP * 2)
	var before: Vector2i = game.walker
	await _wait(0.3)
	await _press("stride_north")
	await _wait(0.2)
	await _press("stride_north")
	_check("wall step rejected at %s" % before, game.walker == before)
	await _wait(0.6)

	_say("Walk to the exit and press F without the start token: the exit stays shut.")
	await _walk_to_exit()
	_check("reached exit", game.walker == game.exit_cell)
	await _wait(0.3)
	await _press("primary")
	await _wait(0.1)
	_check("exit without token stays in opener", get_tree().current_scene == game)
	_check("F cycled to span instead", game.map_name == "span")
	await _wait(1.0)

	_say("Space carves the same carver with the next seed.")
	var old_seed: int = game.seed_value
	await _press("leap")
	_check("leap bumps the seed", game.seed_value == old_seed + 1 and game.map_name == "span")
	await _wait(0.8)

	_say("F on the start cell takes the token and cycles the carver.")
	await _press("primary")
	_check("token taken on start", game.rules.token_held)
	_check("cycled to split", game.map_name == "split")
	for _i in 4:
		await _wait(0.6)
		await _press("primary")
	_check("cycled to maze", game.map_name == "maze")
	await _wait(0.6)

	_say("Token held and the path joins: F on the exit opens the next scene.")
	await _walk_to_exit()
	_check("reached maze exit", game.walker == game.exit_cell)
	await _wait(0.3)
	await _press("primary")
	await _wait(0.8)
	var now: Node = get_tree().current_scene
	_check("inner scene loaded", now != null and now.scene_file_path == INNER)
	if now == null or now.scene_file_path != INNER:
		_finish()
		return
	game = now
	_say("scenes/inner.tscn: the follow-on floor, carved with span.")
	await _wait(1.2)
	await _walk_to_exit()
	_check("reached inner exit", game.walker == game.exit_cell)
	await _press("primary")
	await _wait(0.2)
	_check("inner has no follow scene, F cycles", get_tree().current_scene == game and game.map_name == "split")
	await _wait(0.8)
	_finish()

func _finish() -> void:
	print("DEMO done: pass=%d fail=%d" % [passed, failed])
	_say("Demo done: %d checks passed, %d failed." % [passed, failed])
	await _wait(1.5)
	get_tree().quit()

func _check(label: String, ok: bool) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("DEMO %s: %s" % ["PASS" if ok else "FAIL", label])

func _press(action: String) -> void:
	var down: InputEventAction = InputEventAction.new()
	down.action = action
	down.pressed = true
	Input.parse_input_event(down)
	await get_tree().process_frame
	var up: InputEventAction = InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await get_tree().process_frame

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _walk_to_exit() -> void:
	for action in _route(game.walker, game.exit_cell):
		await _press(action)
		await _wait(STEP_GAP)

# Breadth-first route over floor cells, returned as stride actions.
func _route(from: Vector2i, to: Vector2i) -> Array[String]:
	var steps: Dictionary = {
		"stride_east": Vector2i(1, 0), "stride_west": Vector2i(-1, 0),
		"stride_south": Vector2i(0, 1), "stride_north": Vector2i(0, -1),
	}
	var came: Dictionary = {from: ""}
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty():
		var at: Vector2i = queue.pop_front()
		if at == to:
			break
		for action in steps:
			var nxt: Vector2i = at + steps[action]
			if came.has(nxt) or not game.rules.may_step(game.cells, game.cols, game.rows, nxt):
				continue
			came[nxt] = action
			queue.append(nxt)
	var out: Array[String] = []
	var at: Vector2i = to
	while at != from and came.has(at):
		var action: String = came[at]
		out.push_front(action)
		at -= steps[action]
	return out

func _build_caption() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 10
	layer.visible = OS.get_environment("DEMO_CLEAN") != "1"
	add_child(layer)
	var band: ColorRect = ColorRect.new()
	band.color = Color(0, 0, 0, 0.6)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.position = Vector2(0, 664)
	band.size = Vector2(1280, 56)
	layer.add_child(band)
	caption = Label.new()
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.position = Vector2(24, 676)
	caption.size = Vector2(1232, 32)
	caption.add_theme_font_size_override("font_size", 22)
	layer.add_child(caption)

func _say(text: String) -> void:
	caption.text = text
	print("DEMO caption: " + text)
