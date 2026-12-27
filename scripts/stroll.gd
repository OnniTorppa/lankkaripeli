extends Node3D
## Vapaa kävely ja kamera kaupungissa. Kamera seuraa hahmoa, ja hahmon peittävä rakennus muuttuu läpikuultavaksi.

signal arrived

const Grid := preload("res://scripts/grid.gd")
const Unit := preload("res://scripts/unit.gd")
const Voxels := preload("res://scripts/voxels.gd")

const WALK := 1.0 / Unit.STEP_TIME   # ruutua sekunnissa, sama tahti kuin taistelussa
const RUN := 1.8
const BODY := 0.27                   # hahmon puolikas leveys
const EYE := Vector3(0, 1.2, 0)
const GHOST := 0.22

var camera := Camera3D.new()
var player: Unit
var frozen := false                  # avoin ikkuna pysäyttää kävelyn ja kameran
var yaw := 0.0
var pitch := deg_to_rad(38.0)
var distance := 20.0
var _grid: Grid
var _path: Array[Vector3] = []
var _turning := false
var _turn_to: Tween              # Q ja E: kesken oleva käännös
var _goal := 0.0                 # ja kulma, johon se päättyy
var _ghosts: Array = []              # {box, nodes, material, alpha}


## boxes: rakennusten tilat (AABB), jotka voivat peittää hahmon.
func setup(grid: Grid, boxes: Array) -> void:
	_grid = grid
	camera.fov = 45.0
	add_child(camera)
	camera.make_current()
	for box: AABB in boxes:
		var nodes: Array[MeshInstance3D] = []
		for list: Dictionary in [grid.props, grid.floors]:
			for c: Vector3i in list:
				if list[c].node != null and box.grow(0.1).has_point(Vector3(c.x + 0.5, 0.5, c.y + 0.5)):
					nodes.append(list[c].node)
		var material: StandardMaterial3D = Voxels.lit_material().duplicate()
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
		_ghosts.append({"box": box, "nodes": nodes, "material": material, "alpha": 1.0})


func is_walking() -> bool:
	return not _path.is_empty()


func walk_to(cell: Vector3i) -> bool:
	_path.clear()
	if cell == player.cell:
		arrived.emit.call_deferred()
		return true
	for c in Grid.path_to(_grid.flood(player.cell, INF, true), cell):
		_path.append(Unit.cell_to_world(c))
	return not _path.is_empty()


func stop() -> void:
	_path.clear()
	player.stand()


## Onko rakennus juuri nyt läpikuultava.
func is_ghost(box: AABB) -> bool:
	return _ghosts.any(func(g: Dictionary) -> bool: return g["box"] == box and g["alpha"] < 0.9)


func _process(delta: float) -> void:
	if player == null or _grid == null:
		return
	if not frozen:
		_move(delta)
		if not is_inside_tree():
			return   # perillä vaihtui näkymä
	_place_camera()
	for ghost: Dictionary in _ghosts:
		var hides: bool = _hides(ghost["box"])
		var was: float = ghost["alpha"]
		ghost["alpha"] = move_toward(was, GHOST if hides else 1.0, delta * 4.0)
		if ghost["alpha"] == was:
			continue
		ghost["material"].albedo_color.a = ghost["alpha"]
		for node: MeshInstance3D in ghost["nodes"]:
			node.material_override = ghost["material"] if ghost["alpha"] < 1.0 else null


func _hides(box: AABB) -> bool:
	var body := player.position + Vector3(0, 0.9, 0)
	return box.has_point(body) or box.intersects_segment(camera.global_position, body) != null


func _move(delta: float) -> void:
	var speed := WALK * (RUN if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)
	var way := Vector3(_key(KEY_D, KEY_RIGHT) - _key(KEY_A, KEY_LEFT), 0.0, _key(KEY_S, KEY_DOWN) - _key(KEY_W, KEY_UP))
	if way != Vector3.ZERO:
		_path.clear()
		step(way.normalized().rotated(Vector3.UP, yaw) * speed * delta, delta)
		return
	if _path.is_empty():
		player.stand()
		return
	var left := speed * delta
	while left > 0.0 and not _path.is_empty():
		var to := _path[0] - player.position
		to.y = 0.0
		if to.length() <= left:
			left -= to.length()
			player.roam(to, delta)
			_path.pop_front()
		else:
			player.roam(to.normalized() * left, delta)
			left = 0.0
	if _path.is_empty():
		player.stand()
		arrived.emit()


## Askel seinää pitkin liukuen.
func step(by: Vector3, delta: float) -> void:
	for part: Vector3 in [by, Vector3(by.x, 0, 0), Vector3(0, 0, by.z)]:
		if part.length() > 0.001 and _fits(player.position + part):
			player.roam(part, delta)
			return
	player.stand()


func _fits(at: Vector3) -> bool:
	if not _open(at):
		return false
	var room := func(p: Vector3) -> bool:
		return [Vector3(BODY, 0, BODY), Vector3(BODY, 0, -BODY), Vector3(-BODY, 0, BODY), Vector3(-BODY, 0, -BODY)].all(func(d: Vector3) -> bool: return _open(p + d))
	return room.call(at) or not room.call(player.position)   # ahtaasta kulmasta pääsee aina pois


func _open(at: Vector3) -> bool:
	return _grid.is_free(Vector3i(floori(at.x), floori(at.z), 0))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		_turning = event.pressed and not frozen
	elif frozen:
		return
	elif event is InputEventMouseMotion and _turning:
		if _turn_to != null:
			_turn_to.kill()   # hiiri voittaa kesken olevan käännöksen
		yaw -= event.relative.x * 0.006
		pitch = clampf(pitch + event.relative.y * 0.005, deg_to_rad(15.0), deg_to_rad(70.0))
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: distance = maxf(5.0, distance - 1.2)
			MOUSE_BUTTON_WHEEL_DOWN: distance = minf(26.0, distance + 1.2)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_Q: _turn(-PI / 4.0)
			KEY_E: _turn(PI / 4.0)


## Nopeat painallukset lasketaan yhteen.
func _turn(by: float) -> void:
	var going := _turn_to != null and _turn_to.is_running()
	_goal = (_goal if going else yaw) + by
	if going:
		_turn_to.kill()
	_turn_to = create_tween().set_trans(Tween.TRANS_SINE)
	_turn_to.tween_property(self, "yaw", _goal, 0.25)


## Kamera ei jää rakennuksen sisään: se siirtyy taakse seinän ulkopuolelle.
func _place_camera() -> void:
	var from := player.position + EYE
	var back := Vector3(0, sin(pitch), cos(pitch)).rotated(Vector3.UP, yaw)
	var far := distance
	for i in 2:
		for ghost: Dictionary in _ghosts:
			var box: AABB = (ghost["box"] as AABB).grow(0.6)
			while box.has_point(from + back * far):
				far += 0.25
	camera.position = from + back * far
	camera.rotation = Vector3(-pitch, yaw, 0)


func _key(a: Key, b: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0