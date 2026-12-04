extends Node3D
## SpaceX — 3D space dodger & shooter.
## PC (mouse+keyboard) controls. Exports to HTML5/web.
## Move with the mouse, shoot with LMB, restart with R.

const SHIP_SPEED := 6.0
const BULLET_SPEED := 40.0
const BULLET_LIFE := 2.0
const ASTEROID_COUNT := 10
const ASTEROID_SPEED := 7.0
const WIN_SCORE := 50
const SHIP_COLLISION_RADIUS := 1.5

var _score := 0
var _bullets: Array[Node3D] = []
var _asteroids: Array[Node3D] = []
var _game_over := false
var _msg_timer := 0.0

func _ready() -> void:
	randomize()
	$HUD/MsgLabel.text = ""
	$HUD/Label.text = "SCORE: 0   |   WIN: 50   |   Mouse to aim, LMB to shoot, R to restart"
	_build_asteroids()
	_show_message("CLICK TO SHOOT — REACH 50 POINTS TO WIN", 3.0)

func _process(delta: float) -> void:
	_msg_timer = maxf(_msg_timer - delta, 0.0)
	if _msg_timer <= 0.0:
		$HUD/MsgLabel.text = ""
	if _game_over:
		_update_bullets()
		return
	_aim_ship()
	for asteroid in _asteroids:
		asteroid.position.z += ASTEROID_SPEED * delta
		asteroid.rotate_y(delta * 0.8)
		if asteroid.position.z > 6.0:
			_respawn_asteroid(asteroid)
	_check_bullet_collisions()
	if not _game_over:
		_check_ship_collision()
	_update_bullets()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_fire_bullet()
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_show_message("RIGHT CLICK RESERVED", 0.8)
	if event.is_action_pressed("ui_accept"):
		_restart()

func _aim_ship() -> void:
	var mouse := get_viewport().get_mouse_position()
	var cam := $Camera3D
	var aspect := float(cam.get_viewport().get_visible_rect().size.x) / float(cam.get_viewport().get_visible_rect().size.y)
	var view_y := 2.0
	var view_x := view_y * aspect
	ship_position = Vector3(
		lerp(-view_x, view_x, mouse.x / 1080.0),
		lerp(-view_y, view_y, 1.0 - mouse.y / 600.0),
		-40.0
	)
	$Ship.position = ship_position
	$Ship.rotation = Vector3.ZERO

var ship_position := Vector3(0, 0, -40)

func _build_asteroids() -> void:
	for i in ASTEROID_COUNT:
		var shape := _random_asteroid_mesh()
		var ast := Node3D.new()
		var mi := MeshInstance3D.new()
		mi.mesh = shape
		ast.add_child(mi)
		ast.scale = Vector3.ONE * randf_range(0.6, 1.6)
		ast.set_meta("asteroid", true)
		_respawn_asteroid(ast)
		add_child(ast)
		_asteroids.append(ast)

func _random_asteroid_mesh() -> Mesh:
	var shapes: Array = [
		_box_mesh(),
		_cyl_mesh(),
		_prism_mesh(),
	]
	return shapes.pick_random()

func _box_mesh() -> Mesh:
	var m := BoxMesh.new()
	m.size = Vector3(1.2, 1.2, 1.2)
	return m

func _cyl_mesh() -> Mesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.7
	m.bottom_radius = 0.7
	m.height = 1.2
	return m

func _prism_mesh() -> Mesh:
	var m := PrismMesh.new()
	m.size = Vector3(1.2, 1.2, 1.2)
	return m

func _respawn_asteroid(ast: Node3D) -> void:
	ast.position = Vector3(
		randf_range(-14, 14),
		randf_range(-5, 5),
		randf_range(-48, -10)
	)

func _fire_bullet() -> void:
	if _game_over:
		return
	var bullet := Node3D.new()
	var mi := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = 0.12
	m.height = 0.24
	mi.mesh = m
	bullet.add_child(mi)
	bullet.position = $Ship.position
	bullet.set_meta("bullet", true)
	bullet.set_meta("start", $Ship.position)
	bullet.set_meta("fired_at", Time.get_ticks_msec())
	add_child(bullet)
	_bullets.append(bullet)

func _update_bullets() -> void:
	for bullet in _bullets.duplicate():
		var start: Vector3 = bullet.get_meta("start")
		var fired_at: int = bullet.get_meta("fired_at")
		var age := (Time.get_ticks_msec() - fired_at) / 1000.0
		bullet.position = start + Vector3(0, 0, -1) * BULLET_SPEED * age
		if age > BULLET_LIFE:
			_remove_bullet(bullet)

func _remove_bullet(b: Node3D) -> void:
	b.queue_free()
	_bullets.erase(b)

func _check_bullet_collisions() -> void:
	for bullet in _bullets.duplicate():
		for ast in _asteroids:
			if ast.position.distance_to(bullet.position) < 1.2:
				_remove_bullet(bullet)
				_respawn_asteroid(ast)
				_score += 5
				_show_message("+5  (%d)" % _score, 1.0)
				if _score >= WIN_SCORE:
					_win()
				break

func _check_ship_collision() -> void:
	for ast in _asteroids:
		if ast.position.distance_to($Ship.position) < SHIP_COLLISION_RADIUS:
			$Ship.hide()
			_show_message("GAME OVER — SCORE: %d  (R to restart)" % _score, 6.0)
			_game_over = true
			break

func _win() -> void:
	_show_message("YOU WIN! SPACEX SAVED — SCORE: %d  (R to play again)" % _score, 6.0)
	_game_over = true

func _restart() -> void:
	if not _game_over:
		return
	for b in _bullets:
		b.queue_free()
	_bullets.clear()
	for a in _asteroids:
		a.queue_free()
	_asteroids.clear()
	_build_asteroids()
	_score = 0
	_game_over = false
	$Ship.show()
	$HUD/Label.text = "SCORE: 0   |   WIN: 50   |   Mouse to aim, LMB to shoot, R to restart"
	_show_message("CLICK TO SHOOT — REACH 50 POINTS TO WIN", 3.0)

func _show_message(text: String, duration: float) -> void:
	_msg_timer = duration
	$HUD/MsgLabel.text = text
