extends Node2D

const Rules = preload("res://scripts/rules.gd")

const CELL := 16
const ART := "res://assets/0x72_dungeontileset_ii/"
const FLOORS := ["floor_1", "floor_2", "floor_3", "floor_5", "floor_6", "floor_7"]
const FACES := ["wall_mid", "wall_banner_red", "wall_hole_1"]
const VOID := Color(0.07, 0.05, 0.11)
const ACCENT := Color(0.678, 0.255, 0.871)
const SEALED := Color(0.55, 0.5, 0.6)

const SOUNDS := {
	"step": preload("res://assets/obsydianx_interface_sfx/cursor_style_2.ogg"),
	"bump": preload("res://assets/pixelboy_ninja_adventure/Impact.wav"),
	"token": preload("res://assets/pixelboy_ninja_adventure/Coin.wav"),
	"sealed": preload("res://assets/obsydianx_interface_sfx/error_style_1_001.ogg"),
	"carve": preload("res://assets/obsydianx_interface_sfx/back_style_2_001.ogg"),
	"deeper": preload("res://assets/pixelboy_ninja_adventure/PowerUp1.wav"),
}
# Quiet by default; BootGuard.loudness scales the master bus on top of this.
const SOUND_DB := {"step": -22.0, "bump": -12.0, "token": -10.0, "sealed": -12.0, "carve": -16.0, "deeper": -10.0}

@export var map_name: String = "rooms"
@export var seed_value: int = 3
@export var follow_path: String = "res://scenes/inner.tscn"
@export var cols: int = 24
@export var rows: int = 16

var rules = Rules.new()
var cells: PackedByteArray = PackedByteArray()
var start_cell: Vector2i = Vector2i.ZERO
var exit_cell: Vector2i = Vector2i.ZERO
var walker: Vector2i = Vector2i.ZERO
var leaving := false
var _tiles: Dictionary = {}
var _players: Dictionary = {}
var _walk_tween: Tween = null
var _note_tween: Tween = null

func _ready() -> void:
	# The presenter keeps running while paused so the pause overlay can show;
	# input and the world below it stay pausable.
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_node("Walker").process_mode = Node.PROCESS_MODE_PAUSABLE
	get_node("Token").process_mode = Node.PROCESS_MODE_PAUSABLE
	var lens: Camera2D = get_node("SheetLens")
	lens.make_current()
	_load_sounds()
	_show_map()

func _process(_delta: float) -> void:
	get_node("Hud/Paused").visible = get_tree().paused
	_sync_token()

func _unhandled_input(event: InputEvent) -> void:
	if leaving or get_tree().paused:
		return
	if event.is_action_pressed("leap"):
		seed_value += 1
		_note("New seed %d" % seed_value, Color.WHITE)
		_show_map()
		return
	if event.is_action_pressed("primary"):
		_on_primary()
		return
	var step: Vector2i = Vector2i.ZERO
	if event.is_action_pressed("stride_west"):
		step = Vector2i(-1, 0)
	elif event.is_action_pressed("stride_east"):
		step = Vector2i(1, 0)
	elif event.is_action_pressed("stride_north"):
		step = Vector2i(0, -1)
	elif event.is_action_pressed("stride_south"):
		step = Vector2i(0, 1)
	if step == Vector2i.ZERO:
		return
	_try_step(step)

func _on_primary() -> void:
	if walker == start_cell and not rules.token_held:
		rules.take_token()
		_burst_token(_cell_center(start_cell))
		_note("Token taken: the exit will open", Color(1.0, 0.85, 0.3))
	if follow_path != "" and rules.may_deeper(cells, cols, rows, start_cell, exit_cell, walker):
		_go_deeper()
		return
	if walker == exit_cell and follow_path != "":
		# Same rule as before: without the token F on the exit just cycles.
		_play("sealed")
		_shake(3.0)
		_note("Exit sealed: take the token on the start ladder first", Color(1.0, 0.45, 0.45))
	map_name = rules.next_name(map_name)
	_show_map()

func _try_step(step: Vector2i) -> void:
	var sprite: AnimatedSprite2D = get_node("Walker")
	if step.x != 0:
		sprite.flip_h = step.x < 0
	var nxt: Vector2i = walker + step
	if not rules.may_step(cells, cols, rows, nxt):
		_bump(step)
		return
	walker = nxt
	_play("step")
	_place_walker(true)
	if walker == start_cell and not rules.token_held:
		_note("F: take the token", Color(1.0, 0.85, 0.3))

func _show_map() -> void:
	var body: Dictionary = rules.carve(map_name, seed_value, cols, rows)
	if not body.get("ok", false):
		return
	cells = body["cells"]
	start_cell = body["start"]
	exit_cell = body["exit"]
	walker = start_cell
	var sheet: Sprite2D = get_node("MapSheet")
	sheet.centered = false
	sheet.scale = Vector2.ONE
	sheet.texture = ImageTexture.create_from_image(_bake())
	sheet.modulate = Color(1, 1, 1, 0.2)
	create_tween().tween_property(sheet, "modulate:a", 1.0, 0.25)
	var field: Polygon2D = get_node("Field")
	field.polygon = PackedVector2Array([Vector2(-4, -4), Vector2(cols * CELL + 4, -4), Vector2(cols * CELL + 4, rows * CELL + 4), Vector2(-4, rows * CELL + 4)])
	var lens: Camera2D = get_node("SheetLens")
	lens.position = Vector2(cols * CELL * 0.5, rows * CELL * 0.5)
	get_node("Token").position = _cell_center(start_cell) + Vector2(4, 3)
	get_node("ExitRing").position = Vector2(exit_cell * CELL)
	var tag: Label = get_node("Hud/Panel/Tag")
	tag.text = "%s  seed %d" % [map_name, seed_value]
	_play("carve")
	_place_walker(false)

# Draws the grid into one image: floor tiles, brick faces where a wall has
# floor below it, a wall cap above each face, and dark rock everywhere else.
func _bake() -> Image:
	var image: Image = Image.create(cols * CELL, rows * CELL, false, Image.FORMAT_RGBA8)
	image.fill(VOID)
	for y in rows:
		for x in cols:
			var at: Vector2i = Vector2i(x, y)
			var dst: Vector2i = at * CELL
			var noise: int = _hash(at)
			if _is_floor(at):
				var name: String = FLOORS[0]
				if noise % 9 == 0:
					name = FLOORS[1 + (noise / 9) % (FLOORS.size() - 1)]
				_stamp(image, name, dst)
			elif _is_floor(at + Vector2i(0, 1)):
				var face: String = FACES[0]
				if noise % 11 == 0:
					face = FACES[1 + (noise / 11) % 2]
				_stamp(image, face, dst)
			elif _is_floor(at + Vector2i(0, 2)):
				_stamp(image, "wall_top_mid", dst)
	_stamp(image, "floor_ladder", start_cell * CELL)
	_stamp(image, "floor_stairs", exit_cell * CELL)
	return image

func _is_floor(at: Vector2i) -> bool:
	return rules.may_step(cells, cols, rows, at)

func _hash(at: Vector2i) -> int:
	return absi((at.x * 73856093) ^ (at.y * 19349663) ^ (seed_value * 83492791)) % 1000

func _stamp(image: Image, name: String, dst: Vector2i) -> void:
	var tile: Image = _tile(name)
	image.blend_rect(tile, Rect2i(Vector2i.ZERO, tile.get_size()), dst)

func _tile(name: String) -> Image:
	if not _tiles.has(name):
		var tex: Texture2D = load(ART + name + ".png")
		var img: Image = tex.get_image()
		img.convert(Image.FORMAT_RGBA8)
		_tiles[name] = img
	return _tiles[name]

func _cell_center(at: Vector2i) -> Vector2:
	return Vector2(at * CELL) + Vector2(CELL * 0.5, CELL * 0.5)

func _place_walker(slide: bool) -> void:
	var sprite: AnimatedSprite2D = get_node("Walker")
	var target: Vector2 = _cell_center(walker)
	if _walk_tween != null:
		_walk_tween.kill()
	if not slide:
		sprite.position = target
		sprite.play("idle")
		return
	sprite.play("run")
	_walk_tween = create_tween()
	_walk_tween.tween_property(sprite, "position", target, 0.09)
	_walk_tween.tween_callback(sprite.play.bind("idle"))

# A rejected step: lean into the wall and back, a small shake and a thud.
func _bump(step: Vector2i) -> void:
	var sprite: AnimatedSprite2D = get_node("Walker")
	var home: Vector2 = _cell_center(walker)
	if _walk_tween != null:
		_walk_tween.kill()
	_walk_tween = create_tween()
	_walk_tween.tween_property(sprite, "position", home + Vector2(step) * 4.0, 0.05)
	_walk_tween.tween_property(sprite, "position", home, 0.08)
	_play("bump")
	_shake(2.0)
	_note("Wall", Color(0.85, 0.8, 0.9))

func _go_deeper() -> void:
	leaving = true
	_play("deeper")
	_note("Down to the next floor", ACCENT.lightened(0.4))
	var sprite: AnimatedSprite2D = get_node("Walker")
	var fade: ColorRect = get_node("Hud/Fade")
	var tween: Tween = create_tween()
	tween.tween_property(sprite, "scale", Vector2(0.2, 0.2), 0.25)
	tween.parallel().tween_property(fade, "color:a", 1.0, 0.3)
	tween.tween_callback(get_tree().change_scene_to_file.bind(follow_path))

func _shake(strength: float) -> void:
	var lens: Camera2D = get_node("SheetLens")
	var tween: Tween = create_tween()
	for i in 4:
		var push: Vector2 = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength
		tween.tween_property(lens, "offset", push, 0.03)
	tween.tween_property(lens, "offset", Vector2.ZERO, 0.04)

func _sync_token() -> void:
	var held: bool = rules.token_held
	get_node("Token").visible = not held
	var icon: AnimatedSprite2D = get_node("Hud/Panel/Coin")
	icon.modulate = Color.WHITE if held else Color(0.3, 0.3, 0.35)
	var state: Label = get_node("Hud/Panel/Held")
	state.text = "token held" if held else "no token"
	var ring: Line2D = get_node("ExitRing")
	var pulse: float = 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.006)
	ring.default_color = Color(ACCENT, pulse) if held else Color(SEALED, 0.5)

# Coin pops off the start ladder with a few sparks.
func _burst_token(at: Vector2) -> void:
	_play("token")
	var coin: AnimatedSprite2D = get_node("Token").duplicate()
	add_child(coin)
	coin.position = at
	coin.play("spin")
	var tween: Tween = coin.create_tween()
	tween.tween_property(coin, "position", at + Vector2(0, -22), 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_property(coin, "scale", Vector2(2.5, 2.5), 0.35)
	tween.tween_property(coin, "modulate:a", 0.0, 0.25)
	tween.tween_callback(coin.queue_free)
	var sparks: CPUParticles2D = CPUParticles2D.new()
	sparks.one_shot = true
	sparks.amount = 14
	sparks.lifetime = 0.5
	sparks.explosiveness = 1.0
	sparks.spread = 180.0
	sparks.initial_velocity_min = 30.0
	sparks.initial_velocity_max = 60.0
	sparks.gravity = Vector2(0, 90)
	sparks.scale_amount_min = 1.0
	sparks.scale_amount_max = 2.0
	sparks.color = Color(1.0, 0.85, 0.3)
	sparks.position = at
	sparks.finished.connect(sparks.queue_free)
	add_child(sparks)
	sparks.emitting = true

func _note(text: String, color: Color) -> void:
	var label: Label = get_node("Hud/Note")
	label.text = text
	label.modulate = color
	if _note_tween != null:
		_note_tween.kill()
	_note_tween = create_tween()
	_note_tween.tween_interval(1.2)
	_note_tween.tween_property(label, "modulate:a", 0.0, 0.4)

func _load_sounds() -> void:
	for key in SOUNDS:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.stream = SOUNDS[key]
		player.volume_db = SOUND_DB[key]
		add_child(player)
		_players[key] = player

func _play(key: String) -> void:
	if _players.has(key):
		_players[key].play()
