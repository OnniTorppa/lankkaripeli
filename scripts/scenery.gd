extends Node3D
## Valaistus kellonajan mukaan ja koristeet kentän ympärillä. Ei vaikuta sääntöihin.

const Voxels := preload("res://scripts/voxels.gd")
const VoxelProps := preload("res://scripts/voxel_props.gd")
const Biomes := preload("res://scripts/biomes.gd")
const TUFT_AREA := 18   # koristeet piirretään tämän kokoisina lohkoina

const LAMP := Color("ffb060")
## tunti, auringon korkeus ja suunta, auringon väri ja teho, yleisvalo ja teho, taivas, lyhdyt 0..1
const SKY: Array = [
	[0.0, 50.0, 30.0, Color("8fa8e0"), 0.35, Color("5a6aa8"), 0.45, Color("0f1630"), 1.0],
	[5.0, 40.0, 30.0, Color("8fa8e0"), 0.35, Color("5a6aa8"), 0.45, Color("141c38"), 1.0],
	[6.5, 14.0, 80.0, Color("ffc080"), 0.7, Color("a8a0b0"), 0.5, Color("e0b090"), 0.3],
	[9.0, 38.0, 50.0, Color("fff0d8"), 0.8, Color("b4c4dc"), 0.45, Color("a8cfe0"), 0.0],
	[15.0, 52.0, -25.0, Color("fff2e0"), 0.82, Color("b4c4dc"), 0.45, Color("a0cce0"), 0.0],
	[18.0, 24.0, -60.0, Color("ffc888"), 0.85, Color("b0a8b4"), 0.46, Color("e8c498"), 0.1],
	[19.5, 12.0, -75.0, Color("ff9858"), 0.75, Color("9088a8"), 0.5, Color("c88468"), 0.7],
	[21.0, 40.0, -40.0, Color("8fa8e0"), 0.35, Color("6070a8"), 0.47, Color("1c2444"), 1.0],
	[24.0, 50.0, 30.0, Color("8fa8e0"), 0.35, Color("5a6aa8"), 0.45, Color("0f1630"), 1.0],
]

var _sun := DirectionalLight3D.new()
var _env := Environment.new()
var lamps: Array[Dictionary] = []   # {cell, at, reach, light, flame}: rikottavat lyhdyt
var _dim := 1.0        # sää himmentää auringon
var _air := Color(0, 0, 0, 0)   # sään väri taivaalla ja sumussa
var _hour := 14.0
var _cave := 0.0       # 1 = junatunnelin pimeys
var bridges: Array[Node3D] = []   # siltojen kaiteet ja palkit, katoavat sillan romahtaessa
const BEAM := Color("5e452e")
var _tint := Color.WHITE
var _fires: Array[Node3D] = []
var _fire_lights: Array[OmniLight3D] = []


## map: lights [[paikka, kantama]], lanterns [paikka], fires [ruutu], biome
func setup(size: Vector2i, hour: float, map: Dictionary) -> void:
	_sun.shadow_enabled = true
	_sun.shadow_opacity = 0.85
	_sun.directional_shadow_max_distance = 32.0
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(_sun)
	_env.background_mode = Environment.BG_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var world := WorldEnvironment.new()
	world.environment = _env
	add_child(world)

	for light: Array in map["lights"]:
		_room_lamp(light[0], light[1])
	for at: Vector3 in map["lanterns"]:
		_lantern(at)
	for bridge: Array in map.get("bridges", []):
		var rails := Node3D.new()
		add_child(rails)
		_bridge_rails(bridge[0], bridge[1], bridge[2], rails)
		bridges.append(rails)
	if map.has("gorge"):
		_gorge(map["gate"], map["bridges"][0], Biomes.of(map["biome"]))
	for fire: Vector2i in map["fires"]:
		_campfire(Vector3(fire.x + 0.5, 0, fire.y + 0.5))
	var biome := Biomes.of(map["biome"])
	_tint = biome["sun"]
	if map.has("train"):   # train.gd piirtää maiseman
		_show_hour(hour)
		return
	_scatter_tufts(size, map, biome["tufts"])
	_water_tower(Vector3(-3.0, 0, 5.0))
	_wagon(Vector3(size.x + 2.2, 0, 8.0))
	_fence(Vector3(1.0, 0, -1.0), 7)
	_fence(Vector3(8.0, 0, size.y + 0.8), 8)
	for c: Vector2i in [Vector2i(-3, 1), Vector2i(-2, 15), Vector2i(11, -3), Vector2i(16, -2),
			Vector2i(size.x + 2, 3), Vector2i(size.x + 2, 14), Vector2i(4, size.y + 2), Vector2i(17, size.y + 3),
			Vector2i(size.x - 8, -3), Vector2i(size.x / 2, size.y + 2), Vector2i(-3, size.y - 6), Vector2i(size.x + 3, size.y - 8)]:
		if biome["cactus"]:
			_cactus(c)
	_show_hour(hour)


## Sade tai hiekkamyrsky. Hiukkaset palautetaan, jotta taistelu voi siirtää ne kameran kohdalle.
func set_weather(kind: String) -> CPUParticles3D:
	if kind == "":
		return null
	var rain := kind == "rain"
	_dim = 0.6 if rain else 0.7
	_air = Color(0.5, 0.56, 0.64, 0.45) if rain else Color(0.8, 0.62, 0.38, 0.65)
	_show_hour(_hour)
	var drop := BoxMesh.new()
	drop.size = Vector3(0.025, 0.5, 0.025) if rain else Vector3(0.4, 0.035, 0.035)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.75, 0.85, 1.0, 0.5) if rain else Color(0.92, 0.76, 0.5, 0.6)
	drop.material = material
	var node := CPUParticles3D.new()
	node.mesh = drop
	node.amount = 320 if rain else 260
	node.lifetime = 0.7 if rain else 1.6
	node.preprocess = 1.0
	node.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	node.emission_box_extents = Vector3(13, 0.5, 13) if rain else Vector3(13, 2.5, 13)
	node.direction = Vector3.DOWN if rain else Vector3(1, -0.05, 0.1)
	node.spread = 2.0 if rain else 6.0
	node.gravity = Vector3.ZERO
	node.initial_velocity_min = 13.0 if rain else 9.0
	node.initial_velocity_max = 15.0 if rain else 14.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


## Rikki ammuttu lyhty sammuu pysyvästi.
func put_out(lamp: Dictionary) -> void:
	lamps.erase(lamp)
	lamp["light"].queue_free()
	lamp["flame"].queue_free()


## Sumun väri seuraa taivasta.
func fog_color() -> Color:
	return _env.background_color.lerp(Color("cbb692") * _sun.light_energy, 0.45)


## Aurinko siirtyy pehmeästi uuteen kellonaikaan. Tunnit voivat jatkua yli 24:n.
func go_to(hour: float) -> void:
	create_tween().tween_method(_show_hour, _hour, hour, 1.5)


## Tunneli: pimeää kellosta riippumatta, ja lyhdyt syttyvät.
func go_dark(dark: bool) -> void:
	create_tween().tween_method(func(value: float) -> void:
		_cave = value
		_show_hour(_hour), _cave, 1.0 if dark else 0.0, 0.8)


func _show_hour(hour: float) -> void:
	_hour = hour
	var h := fposmod(hour, 24.0)
	var i := 0
	while SKY[i + 1][0] <= h:
		i += 1
	var a: Array = SKY[i]
	var b: Array = SKY[i + 1]
	var t: float = (h - a[0]) / (b[0] - a[0])
	_sun.rotation_degrees = Vector3(-lerpf(a[1], b[1], t), lerpf(a[2], b[2], t), 0)
	_sun.light_color = a[3].lerp(b[3], t) * _tint
	_sun.light_energy = lerpf(a[4], b[4], t) * _dim
	_env.ambient_light_color = a[5].lerp(b[5], t)
	_env.ambient_light_energy = lerpf(a[6], b[6], t)
	_env.background_color = a[7].lerp(b[7], t)
	if _air.a > 0.0:
		_env.background_color = _env.background_color.lerp(Color(_air, 1.0) * clampf(_sun.light_energy + 0.25, 0.2, 1.0), _air.a)
	var glow := lerpf(a[8], b[8], t)
	if _cave > 0.0:
		var night: Array = SKY[0]
		glow = lerpf(glow, 1.0, _cave)
		_sun.light_energy = lerpf(_sun.light_energy, 0.0, _cave)
		_env.ambient_light_color = _env.ambient_light_color.lerp(night[5], _cave)
		_env.ambient_light_energy = lerpf(_env.ambient_light_energy, night[6], _cave)
		_env.background_color = _env.background_color.lerp(Color("0c0a0c"), _cave)
	for lamp in lamps:
		lamp["light"].light_energy = glow * 1.8
		lamp["light"].visible = glow > 0.02
		if lamp["flame"].get_meta("night"):
			lamp["flame"].visible = glow > 0.15


## Katosta roikkuva lyhty talon tai tornin sisällä.
func _room_lamp(at: Vector3, reach: float) -> void:
	var v := {}
	Voxels.box(v, Vector3i(5, 6, 5), Vector3i(2, 3, 2), Voxels.IRON)
	Voxels.box(v, Vector3i(4, 5, 4), Vector3i(4, 1, 4), Voxels.IRON)
	Voxels.box(v, Vector3i(4, 1, 4), Vector3i(4, 1, 4), Voxels.IRON)
	Voxels.box(v, Vector3i(5, 2, 5), Vector3i(2, 3, 2), Color(1.0, 0.85, 0.5))
	var node := _add(v, at + Vector3(0, 0.15, 0))
	node.set_meta("night", false)
	_lamp(at + Vector3(0, 0.45, 0), _light(at, reach), node, reach)


func _lamp(at: Vector3, light: OmniLight3D, flame: Node3D, reach: float) -> void:
	lamps.append({"cell": Vector3i(floori(at.x), floori(at.z), floori(at.y / (29.0 / 12.0))), "at": at, "reach": roundi(reach), "light": light, "flame": flame})


func _light(at: Vector3, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = LAMP
	light.omni_range = reach
	add_child(light)
	return light


func _add(v: Dictionary, at: Vector3) -> MeshInstance3D:
	var node := Voxels.build(v)
	node.position = at
	add_child(node)
	return node


## Öljylyhty pylväässä. Liekki palaa vain hämärässä.
func _lantern(at: Vector3) -> void:
	var v := {}
	var wood := Color("5f4028")
	Voxels.box(v, Vector3i(5, 0, 5), Vector3i(2, 28, 2), wood)
	Voxels.box(v, Vector3i(5, 26, 0), Vector3i(2, 2, 6), wood)
	Voxels.box(v, Vector3i(5, 24, 2), Vector3i(1, 2, 1), wood.darkened(0.2))
	Voxels.box(v, Vector3i(4, 24, 0), Vector3i(4, 1, 4), Voxels.IRON)
	Voxels.box(v, Vector3i(4, 19, 0), Vector3i(4, 1, 4), Voxels.IRON)
	for x: int in [4, 7]:
		for z: int in [0, 3]:
			Voxels.box(v, Vector3i(x, 19, z), Vector3i(1, 5, 1), Voxels.IRON)
	_add(v, at).rotation.y = PI
	var flame := {}
	Voxels.box(flame, Vector3i(5, 20, 1), Vector3i(2, 3, 2), Color(1.0, 0.8, 0.45, 0.5))
	var node := _add(flame, at)
	node.rotation.y = PI
	node.set_meta("night", true)
	_lamp(at + Vector3(0, 1.8, 0.35), _light(at + Vector3(0, 1.8, 0.35), 5.5), node, 5.0)


## Ruohotupsut, kivet, luut ja kiskot. Yksi piirtokutsu lajia ja lohkoa kohti.
func _scatter_tufts(size: Vector2i, map: Dictionary, kinds: Array) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(map["name"])
	var ground: Array = map["layers"][0]
	var batches := {}   # [laji, muunnelma, lohko] -> paikat
	for x in size.x:
		for y in size.y:
			var c := Vector2i(x, y)
			var kind: String = map["rails"].get(c, "")
			var spin := 0.0
			if kind == "" and ground[y][x] == "." and not map["roads"].has(c) and rng.randf() < 0.3:
				kind = kinds[rng.randi_range(0, kinds.size() - 1)]
				if kind in ["bone", "snow"] and rng.randf() < (0.93 if kind == "bone" else 0.5):
					kind = "pebble"   # harvinaisia
				spin = rng.randi_range(0, 3) * PI / 2.0
			if kind == "":
				continue
			var key := [kind, 0 if map["rails"].has(c) else rng.randi_range(0, 2), c / TUFT_AREA]
			if not batches.has(key):
				batches[key] = []
			batches[key].append(Transform3D(Basis(Vector3.UP, spin), Vector3(x + 0.5, 0, y + 0.5)))
	var meshes := {}
	for key: Array in batches:
		var model := [key[0], key[1]]
		if not meshes.has(model):
			meshes[model] = Voxels.build_mesh(VoxelProps.tuft(key[0], key[1]))
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = meshes[model]
		batch.instance_count = batches[key].size()
		for i in batches[key].size():
			batch.set_instance_transform(i, batches[key][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


## Kiviympyrä, halot, pata ja liekit. Liekit lepattavat koko ajan.
func _campfire(at: Vector3) -> void:
	var v := {}
	for x in 12:
		for z in 12:
			var d := Vector2(x - 5.5, z - 5.5).length()
			if d > 4.2 and d < 5.8:
				Voxels.box(v, Vector3i(x, 0, z), Vector3i(1, 1 + absi(hash(Vector2i(x / 2, z / 2))) % 3, 1),
						Color("8b8078") if (x / 2 + z / 2) % 2 == 0 else Color("6e655f"))
			elif d <= 4.2:
				v[Vector3i(x, 0, z)] = Color("2e2018")
	for i in 8:
		v[Vector3i(2 + i, 1 + i / 4, 5)] = Color("6e4e36")
		v[Vector3i(5, 1 + i / 4, 9 - i)] = Color("5a3d28")
	for x: int in [0, 11]:
		Voxels.box(v, Vector3i(x, 0, 6), Vector3i(1, 15, 1), Voxels.IRON)
	Voxels.box(v, Vector3i(0, 15, 6), Vector3i(12, 1, 1), Voxels.IRON)
	Voxels.box(v, Vector3i(5, 13, 6), Vector3i(1, 2, 1), Voxels.IRON)
	Voxels.box(v, Vector3i(4, 9, 5), Vector3i(4, 4, 3), Color("2c2c30"))
	_add(v, at)
	var flame := {}
	for x in range(3, 9):
		for z in range(3, 9):
			var h := 7 - int(Vector2(x - 5.5, z - 5.5).length() * 1.8) + absi(hash(Vector2i(x, z))) % 2
			for y in h:
				flame[Vector3i(x, y + 1, z)] = Color(1.0, 0.85 - y * 0.09, 0.3 - y * 0.03, 0.5)
	_fires.append(_add(flame, at))
	var light := OmniLight3D.new()
	light.position = at + Vector3(0, 0.9, 0)
	light.light_color = LAMP
	light.omni_range = 6.0
	add_child(light)
	_fire_lights.append(light)


func _process(_delta: float) -> void:
	if _fires.is_empty():
		return
	var t := Time.get_ticks_msec() / 1000.0
	var flicker := sin(t * 11.0) * 0.5 + sin(t * 17.3) * 0.5
	for i in _fires.size():
		_fires[i].scale = Vector3(1.0 - flicker * 0.05, 1.0 + flicker * 0.14, 1.0 - flicker * 0.05)
		_fire_lights[i].light_energy = 1.1 + flicker * 0.12


func _water_tower(at: Vector3) -> void:
	var v := {}
	var wood := Color("8a6440")
	for x: int in [-9, 19]:
		for z: int in [-9, 19]:
			Voxels.box(v, Vector3i(x, 0, z), Vector3i(3, 34, 3), wood.darkened(0.2))
	for i in 28:  # ristituet
		for z: int in [-8, 20]:
			v[Vector3i(-8 + i, 4 + i, z)] = wood.darkened(0.3)
			v[Vector3i(20 - i, 4 + i, z)] = wood.darkened(0.3)
	Voxels.box(v, Vector3i(-11, 34, -11), Vector3i(35, 2, 35), wood)
	for y in range(36, 70):
		for x in range(-10, 23):
			for z in range(-10, 23):
				var p := Vector2(x - 6, z - 6)
				var r := 15.5 if y < 60 else 17.0 - (y - 60) * 1.7
				if p.length() > r or (y < 60 and p.length() < r - 1.6) or (y >= 60 and p.length() < r - 2.6):
					continue
				var stave := int((p.angle() + PI) / TAU * 40.0)
				var color := wood.lightened(0.1) if stave % 2 == 0 else wood
				if y >= 60:
					color = Color("6b4630") if y % 2 == 0 else Color("7a5238")
				elif y in [39, 47, 55]:
					color = Voxels.IRON
				v[Vector3i(x, y, z)] = color
	_add(v, at)


func _wagon(at: Vector3) -> void:
	var v := {}
	var wood := Color("93683e")
	Voxels.box(v, Vector3i(0, 9, -10), Vector3i(12, 2, 34), wood)
	for x: int in [0, 11]:
		Voxels.box(v, Vector3i(x, 11, -10), Vector3i(1, 5, 34), wood.lightened(0.1))
		for z in range(-10, 24, 6):
			Voxels.box(v, Vector3i(x, 11, z), Vector3i(1, 6, 1), wood.darkened(0.3))
	for z in range(-9, 23):   # kangaskatos
		for x in 12:
			var top := 16 + int(9.0 * sqrt(maxf(0.0, 1.0 - pow((x - 5.5) / 6.0, 2.0))))
			var low := 16 if x in [0, 11] else top - 2
			for y in range(low, top + 1):
				v[Vector3i(x, y, z)] = Color("e4d6b4") if posmod(z, 8) else Color("c4b48e")
	for wheel: Vector3i in [Vector3i(-2, 7, -4), Vector3i(-2, 7, 18), Vector3i(13, 7, -4), Vector3i(13, 7, 18)]:
		for y in range(-7, 8):
			for z in range(-7, 8):
				var r := Vector2(y, z).length()
				if (r <= 7.3 and r > 5.7) or r < 1.7 or (r <= 6.0 and (y == 0 or z == 0 or absi(y) == absi(z))):
					v[wheel + Vector3i(0, y, z)] = Voxels.IRON if r > 6.6 else wood.darkened(0.25)
	_add(v, at)


## Rotkon seinät kerroksina ja pimeä pohja, sekä sillan palkit.
func _gorge(strip: Rect2i, bridge: Array, biome: Dictionary) -> void:
	var across: bool = bridge[1]
	var r: Rect2i = bridge[0]
	var from := float(r.position.y if across else r.position.x)
	var length := float(strip.size.x if across else strip.size.y)
	var block := func(along: float, span: float, v: float, wide: float, top: float, high: float, color: Color) -> void:
		var mesh := BoxMesh.new()
		mesh.size = Vector3(span, high, wide) if across else Vector3(wide, high, span)
		var paint := StandardMaterial3D.new()
		paint.albedo_color = color
		paint.roughness = 1.0
		mesh.material = paint
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.position = Vector3(along, top - high / 2.0, v) if across else Vector3(v, top - high / 2.0, along)
		(bridges[0] if color == BEAM else self).add_child(node)
	block.call(length / 2.0, length, from + 2.0, 4.0, -6.0, 0.2, Color("17110f"))
	var strata: Array = biome["strata"]
	for k in 6:
		# Porrastetut lohkot: jokainen kerros ja pätkä työntyy rotkoon hieman eri verran.
		var at := 0.0
		while at < length:
			var span := minf(2.0 + float(absi(hash([k, int(at)])) % 3), length - at)
			for edge: int in 2:
				var out := 0.06 + 0.07 * k + float(absi(hash([k, int(at), edge])) % 5) * 0.05
				block.call(at + span / 2.0, span, from + out / 2.0 if edge == 0 else from + 4.0 - out / 2.0, out, -k - 0.01, 1.0, strata[k % strata.size()].darkened(0.1 + 0.1 * k))
			at += span
	var middle := (r.position.x if across else r.position.y) + 1.5
	for d: float in [-1.35, 0.0, 1.35]:
		block.call(middle + d, 0.25, from + 2.0, 4.2, -0.03, 0.3, BEAM)


## Sillan kaiteet veden puolella. across = joki virtaa vaakaan, joten silta kulkee pystyyn.
func _bridge_rails(r: Rect2i, across: bool, wood: bool, rails: Node3D) -> void:
	var shade := Color("8d6c48") if wood else Color("8c8982")
	var length := (r.size.y if across else r.size.x) * 12
	for edge: int in [-2, (r.size.x if across else r.size.y) * 12]:
		var v := {}
		var part := func(along: int, up: int, size: Vector3i, color: Color) -> void:
			Voxels.box(v, Vector3i(edge, up, along) if across else Vector3i(along, up, edge), Vector3i(size.z, size.y, size.x) if across else size, color)
		if wood:
			for i in range(0, length + 1, 12):
				part.call(mini(i, length - 2), 0, Vector3i(2, 9, 2), shade.darkened(0.2))
			part.call(0, 7, Vector3i(length, 2, 2), shade)
		else:
			part.call(0, 0, Vector3i(length, 5, 2), shade)
			for i in range(0, length, 6):
				part.call(i, 5, Vector3i(3, 1, 2), shade.lightened(0.12))
		_add(v, Vector3(r.position.x + 0.5, 0, r.position.y + 0.5)).reparent(rails)


func _fence(at: Vector3, cells: int) -> void:
	var v := {}
	var wood := Color("8d6c48")
	for i in cells + 1:
		Voxels.box(v, Vector3i(i * 12, 0, 5), Vector3i(2, 13, 2), wood.darkened(0.2))
	for y: int in [5, 10]:
		Voxels.box(v, Vector3i(0, y, 4), Vector3i(cells * 12, 2, 1), wood)
	_add(v, at)


func _cactus(c: Vector2i) -> void:
	var v := {}
	var green := Color("5c8446")
	for part: Array in [[Vector3i(4, 0, 4), Vector3i(4, 24, 4)], [Vector3i(0, 9, 5), Vector3i(4, 3, 3)],
			[Vector3i(0, 9, 5), Vector3i(3, 9, 3)], [Vector3i(8, 12, 5), Vector3i(4, 3, 3)], [Vector3i(9, 12, 5), Vector3i(3, 8, 3)]]:
		Voxels.box(v, part[0], part[1], green)
	for p: Vector3i in v.keys():
		if (p.x + p.z) % 2 == 0:
			v[p] = green.darkened(0.18)
			if absi(hash(p)) % 7 == 0:
				v[p] = Color("e6dcae")                                     # piikki
	Voxels.box(v, Vector3i(5, 24, 5), Vector3i(2, 1, 2), Color("d8607a"))
	_add(v, Vector3(c.x + 0.5, 0, c.y + 0.5))
