extends Node3D
## ============================================================
##  SPACEX: THE JOURNEY — India → Airport → Jet → America →
##  SpaceX Station → ELON FIGHT → Moon → Jupiter → Diamond House
##  3D story adventure. Controls: WASD move, Space = action/punch.
## ============================================================

enum Stage { INDIA, AIRPORT, JET, AMERICA, STATION, ELON_FIGHT, MOON, JUPITER, HOUSE, DONE }

const STAGE_NAMES := {
	Stage.INDIA: "INDIA 🇮🇳",
	Stage.AIRPORT: "AIRPORT 🛫",
	Stage.JET: "PRIVATE JET ✈️",
	Stage.AMERICA: "AMERICA 🇺🇸",
	Stage.STATION: "SPACEX STATION 🛰️",
	Stage.ELON_FIGHT: "ELON MUSK FIGHT 🥊",
	Stage.MOON: "MOON 🌕",
	Stage.JUPITER: "JUPITER 🪐 — COLLECT DIAMONDS (12)",
	Stage.HOUSE: "BUILD DIAMOND HOUSE 🏠",
	Stage.DONE: "YOU WON! 🎉",
}

const SPEED := 6.0
const DIAMONDS_NEEDED := 12
const FIGHT_HEALTH := 3

var current_stage: int = Stage.INDIA
var diamonds: int = 0
var fight_health: float = FIGHT_HEALTH
var house_built: bool = false
var _stage_timer: float = 0.0
var _player: Node3D
var _cam: Camera3D
var _hud: Label
var _prompt: Label
var _markers: Array = []
var _diamonds_left: Array = []
var _elon: Node3D = null
var _elon_flash: float = 0.0

func _ready() -> void:
	randomize()
	_build_ui()
	_setup_player()
	_enter_stage(Stage.INDIA)

func _build_ui() -> void:
	_hud = Label.new()
	_hud.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_hud.offset_left = 14
	_hud.offset_top = 10
	_hud.add_theme_font_size_override("font_size", 22)
	add_child(_hud)
	_prompt = Label.new()
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.offset_top = -70
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override("font_size", 24)
	add_child(_prompt)

func _setup_player() -> void:
	_player = Node3D.new()
	add_child(_player)
	_cam = Camera3D.new()
	_cam.position = Vector3(0, 5, 9)
	_cam.rotation_degrees = Vector3(-20, 0, 0)
	_player.add_child(_cam)

func _enter_stage(stage: int) -> void:
	current_stage = stage
	_stage_timer = 0.0
	_clear_world()
	if stage == Stage.DONE:
		_prompt.text = "🎉 TUM JEET GAYE! SpaceX journey complete!"
		return
	match stage:
		Stage.INDIA: _build_india()
		Stage.AIRPORT: _build_airport()
		Stage.JET: _build_jet()
		Stage.AMERICA: _build_america()
		Stage.STATION: _build_station()
		Stage.ELON_FIGHT: _build_elon_fight()
		Stage.MOON: _build_moon()
		Stage.JUPITER: _build_jupiter()
		Stage.HOUSE: _build_house_phase()
	_update_hud()

func _clear_world() -> void:
	for child in get_children():
		if child != _player and child is Node3D:
			child.queue_free()
	_markers.clear()
	_diamonds_left.clear()
	_elon = null
	_player.position = Vector3.ZERO

func _process(delta: float) -> void:
	_stage_timer += delta
	_handle_movement(delta)
	_handle_actions(delta)
	_handle_stage_flow()
	for m in _markers:
		m.rotate_y(delta * 2.0)

func _handle_movement(delta: float) -> void:
	var dir := Vector3.ZERO
	if Input.is_action_pressed("ui_up"): dir.z -= 1
	if Input.is_action_pressed("ui_down"): dir.z += 1
	if Input.is_action_pressed("ui_left"): dir.x -= 1
	if Input.is_action_pressed("ui_right"): dir.x += 1
	_player.position += dir.normalized() * SPEED * delta
	_player.position.x = clampf(_player.position.x, -19, 19)
	_player.position.z = clampf(_player.position.z, -45, 20)

func _handle_actions(delta: float) -> void:
	if current_stage == Stage.ELON_FIGHT and _elon:
		if _elon_flash > 0:
			_elon_flash -= delta
		if Input.is_action_just_pressed("ui_accept"):
			if _player.position.distance_to(_elon.position) < 4.0:
				fight_health -= 1
				_elon_flash = 0.15
				_prompt.text = "PUNCH! Elon HP: " + str(maxi(fight_health, 0)) + "/" + str(FIGHT_HEALTH)
				if fight_health <= 0:
					_prompt.text = "ELON HAR GAYA! → MOON 🚀"
					_enter_stage(Stage.MOON)
			else:
				_prompt.text = "Elon ke paas jao (WASD) phir Space dabao!"

func _handle_stage_flow() -> void:
	if current_stage == Stage.DONE:
		return
	# marker progression
	for i in _markers.size():
		var m: Node3D = _markers[i]
		if m and _player.position.distance_to(m.position) < 3.5:
			var next := current_stage + 1
			if current_stage == Stage.JUPITER:
				# need all diamonds first
				if diamonds >= DIAMONDS_NEEDED:
					_enter_stage(Stage.HOUSE)
				return
			_enter_stage(next)
			return
	# diamond pickup on Jupiter
	for d in _diamonds_left.duplicate():
		if _player.position.distance_to(d.position) < 2.2:
			_diamonds_left.erase(d)
			d.queue_free()
			diamonds += 1
			_update_hud()
			_prompt.text = "💎 +1 (" + str(diamonds) + "/" + str(DIAMONDS_NEEDED) + ")"
	# house phase auto-completes
	if current_stage == Stage.HOUSE and _stage_timer > 3.0:
		house_built = true
		_enter_stage(Stage.DONE)

func _update_hud() -> void:
	_hud.text = STAGE_NAMES[current_stage] + "   |   💎 " + str(diamonds) + "/" + str(DIAMONDS_NEEDED)

# ============ STAGE BUILDERS ============
func _build_india() -> void:
	_block(Vector3(0, -0.6, -10), Vector3(40, 1, 40), Color(0.35, 0.55, 0.3))
	_block(Vector3(-12, 0.5, -20), Vector3(5, 6, 5), Color(0.9, 0.7, 0.6))
	_block(Vector3(-5, 1.5, -24), Vector3(4, 8, 4), Color(0.85, 0.65, 0.5))
	_block(Vector3(4, 0.8, -18), Vector3(4, 4, 4), Color(0.8, 0.8, 0.85))
	_markers.append(_marker(Vector3(0, 1, -42), "AIRPORT →"))
	_prompt.text = "INDIA: Airport tak pahuncho (WASD) — golden marker pe jao"
	_cam.position = Vector3(0, 7, 11)

func _build_airport() -> void:
	_block(Vector3(0, -0.6, 0), Vector3(60, 1, 40), Color(0.55, 0.55, 0.6))
	_block(Vector3(-18, 2, 4), Vector3(30, 8, 2), Color(0.75, 0.78, 0.85))
	_block(Vector3(10, 1, -6), Vector3(14, 4, 2), Color(0.6, 0.65, 0.75))
	_markers.append(_marker(Vector3(0, 1, -42), "PRIVATE JET →"))
	_prompt.text = "AIRPORT: Private jet tak pahuncho"
	_cam.position = Vector3(0, 7, 11)

func _build_jet() -> void:
	_block(Vector3(0, -0.6, 0), Vector3(80, 1, 50), Color(0.75, 0.8, 0.9))
	_block(Vector3(0, 2, -8), Vector3(3, 2, 16), Color(0.9, 0.9, 0.95))
	_block(Vector3(0, 3.4, -14), Vector3(2, 1.6, 4), Color(0.9, 0.9, 0.95))
	_block(Vector3(0, 1.4, 2), Vector3(4, 1.4, 0.8), Color(0.85, 0.3, 0.3))
	_markers.append(_marker(Vector3(0, 1, -42), "AMERICA →"))
	_prompt.text = "JET: America ke liye udte chalo"
	_cam.position = Vector3(0, 7, 11)

func _build_america() -> void:
	_block(Vector3(0, -0.6, 0), Vector3(50, 1, 50), Color(0.5, 0.6, 0.5))
	_block(Vector3(-10, 1, 0), Vector3(4, 14, 4), Color(0.5, 0.55, 0.65))
	_block(Vector3(-4, 0.8, 2), Vector3(3, 9, 3), Color(0.45, 0.5, 0.6))
	_block(Vector3(8, 1, -4), Vector3(4, 16, 4), Color(0.55, 0.6, 0.7))
	_block(Vector3(2, 0.3, -12), Vector3(6, 6, 6), Color(0.55, 0.7, 0.8))
	_markers.append(_marker(Vector3(0, 1, -42), "SPACEX STATION →"))
	_prompt.text = "AMERICA: SpaceX station tak pahuncho"
	_cam.position = Vector3(0, 9, 13)

func _build_station() -> void:
	_block(Vector3(0, -0.6, 0), Vector3(70, 1, 40), Color(0.15, 0.15, 0.2))
	_block(Vector3(0, 4, -6), Vector3(5, 6, 10), Color(0.7, 0.75, 0.8))
	_block(Vector3(-10, 4, -6), Vector3(4, 2, 2), Color(0.5, 0.55, 0.65))
	_block(Vector3(10, 4, -6), Vector3(4, 2, 2), Color(0.5, 0.55, 0.65))
	_markers.append(_marker(Vector3(0, 1, -42), "ELON FIGHT →"))
	_prompt.text = "STATION: Aage badho — Elon Musk se ladhna hai"
	_cam.position = Vector3(0, 7, 11)

func _build_elon_fight() -> void:
	_block(Vector3(0, -0.6, 0), Vector3(40, 1, 40), Color(0.6, 0.55, 0.5))
	_elon = Node3D.new()
	var body := _block(Vector3(0, 0.8, -10), Vector3(2, 3, 0.8), Color(0.3, 0.3, 0.35))
	var head := _block(Vector3(0, 2.6, -10), Vector3(1.2, 1.2, 1.2), Color(0.95, 0.85, 0.7))
	_elon.position = Vector3(0, 0, -10)
	add_child(_elon)
	body.reparent(_elon)
	head.reparent(_elon)
	fight_health = FIGHT_HEALTH
	_prompt.text = "ELON FIGHT: Paas jao + Space dabao (3 punches)"
	_cam.position = Vector3(0, 5, 6)

func _build_moon() -> void:
	_block(Vector3(0, -0.6, 0), Vector3(50, 1, 50), Color(0.75, 0.75, 0.8))
	_block(Vector3(-6, 0.4, -10), Vector3(6, 3, 6), Color(0.65, 0.65, 0.7))
	_markers.append(_marker(Vector3(0, 1, -42), "JUPITER →"))
	_prompt.text = "MOON: Ab Jupiter — diamonds ke liye"
	_cam.position = Vector3(0, 7, 11)

func _build_jupiter() -> void:
	_block(Vector3(0, -0.6, 0), Vector3(60, 1, 50), Color(0.45, 0.3, 0.5))
	for i in DIAMONDS_NEEDED:
		var d := _block(Vector3(randf_range(-14, 14), randf_range(0.7, 2), randf_range(-35, -5)), Vector3(0.6, 0.6, 0.6), Color(0.2, 0.9, 0.95))
		_diamonds_left.append(d)
	_markers.append(_marker(Vector3(0, 1, -42), "HOUSE →"))
	_prompt.text = "JUPITER: 💎 diamonds chuno (12) — phir Moon pe house"
	_cam.position = Vector3(0, 8, 12)

func _build_house_phase() -> void:
	_block(Vector3(0, -0.6, 0), Vector3(50, 1, 50), Color(0.75, 0.75, 0.8))
	_block(Vector3(0, 0.4, -6), Vector3(6, 5, 6), Color(0.95, 0.9, 0.85))
	_block(Vector3(0, 3.2, -6), Vector3(8, 1.5, 4), Color(0.9, 0.7, 0.3))
	_block(Vector3(-3, 0.4, -6), Vector3(1, 3, 1), Color(0.2, 0.9, 0.95))
	_block(Vector3(3, 0.4, -6), Vector3(1, 3, 1), Color(0.2, 0.9, 0.95))
	_prompt.text = "MOON: Diamond house ban gaya! 💎🏠 (3 sec)"
	_cam.position = Vector3(0, 7, 11)

# ============ HELPERS ============
func _block(pos: Vector3, size: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi

func _marker(pos: Vector3, label: String) -> MeshInstance3D:
	var mi := _block(pos, Vector3(0.8, 2.4, 0.8), Color(1, 0.85, 0.2))
	mi.set_meta("marker", label)
	return mi
