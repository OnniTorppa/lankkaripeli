extends SubViewportContainer
## Yö kolmessa sekunnissa: hahmo käy makuulle, kuu vaihtuu aurinkoon ja aamu valkenee. Klikkaus ohittaa.

signal over

const Voxels := preload("res://scripts/voxels.gd")
const Looks := preload("res://scripts/looks.gd")
const Unit := preload("res://scripts/unit.gd")
const Ui := preload("res://scripts/ui.gd")
const Settings := preload("res://scripts/settings.gd")

const TIME := 3.2
const FADE := 0.25
const WOOD := Color("7a5232")
const DARK := Color("4a3020")
const HOLE := Rect2(0.75, 1.25, 1.1, 1.0)      # ikkuna takaseinässä
const BACK := -1.7
const PLACES := [0.0, -1.55, 1.55, -3.1]       # pelaaja ja toverit vierekkäin
const LYING := Vector3(0, 0.6, 0.76)
## Kohta 0-1, valon väri, valon voima, taustavalo, taivas
const SKY := [[0.0, "ffb070", 0.7, 0.5, "d8784a"], [0.32, "7090d0", 0.25, 0.16, "101a38"], [0.6, "7090d0", 0.25, 0.16, "101a38"], [0.8, "ffb880", 0.8, 0.45, "e8a878"], [1.0, "fff0d0", 1.2, 0.75, "9cc8e0"]]

static var forced := false   # testi näyttää yön, vaikka se on testeissä pois päältä

var _barn := false
var _people: Array = []
var _time := 0.0
var _done := false
var _view := SubViewport.new()
var _sun := DirectionalLight3D.new()
var _air := Environment.new()
var _heaven := StandardMaterial3D.new()
var _moon_disc: MeshInstance3D
var _sun_disc: MeshInstance3D
var _sleepers: Array[Node3D] = []
var _covers: Array[Node3D] = []
var _dark := ColorRect.new()


## Näytetäänkö yö. Testit ja botit ohittavat sen.
static func wanted() -> bool:
	return forced or not Settings.locked()


## people: ulkonäöt {"woman", "look"}, ensimmäisenä pelaaja. barn: heinissä eikä sängyssä.
func _init(people: Array, barn: bool) -> void:
	_people = people.slice(0, PLACES.size())
	_barn = barn


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_view.own_world_3d = true
	add_child(_view)
	_room()
	for i in _people.size():
		_bed(PLACES[i], _people[i], i)
	var camera := Camera3D.new()
	camera.fov = 38.0
	_view.add_child(camera)
	camera.look_at_from_position(Vector3(2.5, 3.9, 3.9), Vector3(0.15, 0.7, -0.45))
	camera.make_current()
	_sun.shadow_enabled = true
	_view.add_child(_sun)
	_sun.look_at_from_position(Vector3(2.5, 4.0, 3.0), Vector3.ZERO)
	var world := WorldEnvironment.new()
	_air.background_mode = Environment.BG_COLOR
	_air.background_color = Color("1a120c")
	_air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment = _air
	_view.add_child(world)
	_dark.color = Color.BLACK
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dark)
	get_viewport().disable_3d = true   # kaupunkia ei piirretä takana
	show_at(0.0)


func _exit_tree() -> void:
	get_viewport().disable_3d = false


func _process(delta: float) -> void:
	_time += minf(delta, 0.1)
	show_at(minf(1.0, _time / TIME))
	if _time >= TIME:
		finish()


func _input(event: InputEvent) -> void:
	if _time > 0.2 and ((event is InputEventMouseButton and event.pressed) or event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept")):
		get_viewport().set_input_as_handled()
		finish()
	elif event is InputEventKey or event is InputEventMouseButton:
		get_viewport().set_input_as_handled()


func finish() -> void:
	if _done:
		return
	_done = true
	over.emit()
	queue_free()


## Yön kohta: 0 = ilta, 1 = aamu.
func show_at(t: float) -> void:
	var down := smoothstep(0.03, 0.22, t)
	for i in _sleepers.size():
		var x: float = PLACES[i]
		_sleepers[i].rotation.x = -PI / 2.0 * down
		_sleepers[i].position = Vector3(x, 0, 1.45).lerp(Vector3(x, 0, 0) + LYING, down)
		_covers[i].visible = t > 0.2
		_covers[i].position.z = lerpf(0.9, 0.0, smoothstep(0.2, 0.3, t))
		_covers[i].scale.y = 1.0 + 0.03 * sin(t * TAU * 2.0)   # hengitys
	var k := 0
	while k < SKY.size() - 2 and t > SKY[k + 1][0]:
		k += 1
	var part := clampf(inverse_lerp(SKY[k][0], SKY[k + 1][0], t), 0.0, 1.0)
	_sun.light_color = Color(SKY[k][1]).lerp(Color(SKY[k + 1][1]), part)
	_sun.light_energy = lerpf(SKY[k][2], SKY[k + 1][2], part)
	_air.ambient_light_color = _sun.light_color
	_air.ambient_light_energy = lerpf(SKY[k][3], SKY[k + 1][3], part)
	_heaven.albedo_color = Color(SKY[k][4]).lerp(Color(SKY[k + 1][4]), part)
	var low := HOLE.position.y - 0.4
	_moon_disc.position.y = lerpf(HOLE.end.y + 0.1, low, smoothstep(0.25, 0.68, t))
	_moon_disc.visible = t > 0.22 and t < 0.66
	_sun_disc.position.y = lerpf(low, HOLE.get_center().y + 0.15, smoothstep(0.64, 1.0, t))
	_sun_disc.visible = t > 0.66
	_dark.color.a = maxf(1.0 - t * TIME / FADE, 1.0 - (1.0 - t) * TIME / FADE)


func _room() -> void:
	var floor_v := {}
	for x in range(-52, 40):
		for z in range(-21, 36):
			floor_v[Vector3i(x, 0, z)] = (WOOD if posmod(x, 6) != 0 else DARK).darkened(0.05 * float(absi(hash(Vector2i(x / 6, z / 14))) % 3))
	_add(floor_v, Vector3(0, -Voxels.SIZE, 0))
	var wall := {}
	for x in range(-52, 40):
		for y in range(0, 40):
			var at := Vector2(x + 0.5, y + 0.5) * Voxels.SIZE
			if HOLE.has_point(at):
				continue
			var frame := HOLE.grow(0.1).has_point(at)
			wall[Vector3i(x, y, 0)] = Color("e8dcc0") if frame else ((WOOD.lightened(0.12) if not _barn else WOOD.darkened(0.15)) if posmod(y, 5) != 0 else DARK)
	_add(wall, Vector3(0, 0, BACK))
	var quad := QuadMesh.new()
	quad.size = Vector2(3.5, 3.5)
	_heaven.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var heaven := MeshInstance3D.new()
	heaven.mesh = quad
	heaven.material_override = _heaven
	heaven.position = Vector3(HOLE.get_center().x, HOLE.get_center().y, BACK - 0.5)
	_view.add_child(heaven)
	_moon_disc = _disc(Color("f0ecd8"))
	_sun_disc = _disc(Color("ffd860"))


## Kulmikas kiekko, sama tyyli kuin aurinkokompassissa.
func _disc(color: Color) -> MeshInstance3D:
	var v := {}
	for x in range(-3, 3):
		for y in range(-3, 3):
			if Vector2(x + 0.5, y + 0.5).length() < 3.0:
				v[Vector3i(x, y, 0)] = color
	var out := _add(v, Vector3(HOLE.get_center().x - 0.1, 0, BACK - 0.4))
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = color
	out.material_override = glow
	return out


## Makuupaikka: sänky tai heinäkasa, nukkuja ja peitto.
func _bed(x: float, person: Dictionary, index: int) -> void:
	var v := {}
	if _barn:
		for a in range(-8, 8):
			for b in range(-13, 14):
				for h in range(0, 6 - int(absi(a) > 5) - int(absi(b) > 11) - absi(hash(Vector2i(a, b))) % 2):
					v[Vector3i(a, h, b)] = Color("d8b356").darkened(float(absi(hash(Vector3i(a, h, b / 3))) % 4) * 0.07)
	else:
		Voxels.box(v, Vector3i(-7, 2, -13), Vector3i(14, 2, 26), DARK)
		Voxels.box(v, Vector3i(-7, 4, -12), Vector3i(14, 2, 25), Color("e8dcc0"))
		Voxels.box(v, Vector3i(-5, 6, -12), Vector3i(10, 1, 5), Color("f6eedc"))
		Voxels.box(v, Vector3i(-7, 0, -14), Vector3i(14, 13, 1), WOOD)
		for a: int in [-7, 6]:
			Voxels.box(v, Vector3i(a, 0, 12), Vector3i(1, 7, 1), WOOD)
	_add(v, Vector3(x, 0, 0))
	var cloth: Color = [Color("a8402e"), Color("4a6a80"), Color("6d7f48"), Color("8a6a3a")][index]
	var cover := {}
	Voxels.box(cover, Vector3i(-8, 5, -3), Vector3i(16, 6, 17), cloth)
	Voxels.box(cover, Vector3i(-8, 5, -3), Vector3i(16, 6, 2), cloth.lightened(0.25))
	_covers.append(_add(cover, Vector3(x, 0, 0)))
	var look := Looks.model(person)
	look["hat_style"] = "ei"
	var body := Unit.new()
	body.setup("civilian", Vector3i.ZERO, Voxels.person(look), Ui.PAPER)
	var pivot := Node3D.new()
	_view.add_child(pivot)
	pivot.add_child(body)
	body.position = Vector3.ZERO
	body.rotation.y = PI
	body.hide_marker()
	_sleepers.append(pivot)


func _add(voxels: Dictionary, at: Vector3) -> MeshInstance3D:
	var node := Voxels.build(voxels, Voxels.SIZE, Vector3.ZERO, false)
	_view.add_child(node)
	node.position = at
	return node
