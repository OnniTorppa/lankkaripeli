extends RefCounted
## Kuvat aseista ja tavaroista. Jokainen malli kuvataan kerran, ja kuvat pysyvät muistissa pelin ajan.

const Lang := preload("res://scripts/lang.gd")
const Voxels := preload("res://scripts/voxels.gd")
const Rules := preload("res://scripts/rules.gd")

const SIDE := Vector3(40, 8, 0)      # suoraan kyljestä, piippu oikealle
const CORNER := Vector3(34, 20, 26)  # tavarat viistosti
const PIXELS := Vector2i(228, 114)


## Kuvaa voxelit annettuun näkymään. Näkymän pitää olla jo puussa.
static func fill(view: SubViewport, voxels: Dictionary, from: Vector3) -> void:
	view.own_world_3d = true
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	view.add_child(Voxels.build(voxels, 1.0, Vector3.ZERO, false))
	var bounds := AABB(Vector3(voxels.keys()[0]), Vector3.ONE)
	for v: Vector3i in voxels:
		bounds = bounds.merge(AABB(Vector3(v), Vector3.ONE))
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(camera)
	camera.look_at_from_position(bounds.get_center() + from, bounds.get_center())
	var half := Vector2.ZERO
	for i in 8:
		var p := camera.global_transform.affine_inverse() * bounds.get_endpoint(i)
		half = half.max(Vector2(absf(p.x), absf(p.y)))
	camera.size = maxf(half.y * 2.0 + 0.6, (half.x * 2.0 + 1.0) * view.size.y / view.size.x)
	var light := DirectionalLight3D.new()
	view.add_child(light)
	light.look_at_from_position(Vector3(10, 14, -4) if from == SIDE else Vector3(14, 18, 4), Vector3.ZERO)
	light.light_energy = 0.8
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("fff0dc")
	world.environment.ambient_light_energy = 0.7
	view.add_child(world)


## Aseen tai tavaran voxelit, tyhjä jos mallia ei ole.
static func model(id: String) -> Dictionary:
	var guns := Voxels.guns()
	if guns.has(id):
		return guns[id]
	if id == "trap":
		return Voxels.trap()
	return Voxels.bomb(id) if id in ["smoke", "fire", "nail"] else item(id)


## Pieni kuva listaan. id voi olla myös parannettu ase.
static func of(id: String, height := 38.0) -> TextureRect:
	var out := TextureRect.new()
	out.custom_minimum_size = Vector2(height * 2.0, height)
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	out.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	out.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if DisplayServer.get_name() != "headless":
		out.ready.connect(_show.bind(out, Rules.base(id)))
	return out


## Näkymät ovat juuressa, joten ne säilyvät, kun paikka vaihtuu.
static func _show(picture: TextureRect, id: String) -> void:
	var root := picture.get_tree().root
	var store := root.get_node_or_null(Lang.t("Kuvat"))
	if store == null:
		store = Node.new()
		store.name = Lang.t("Kuvat")
		root.add_child(store)
	var view := store.get_node_or_null(id) as SubViewport
	if view == null:
		var from := SIDE if Voxels.guns().has(id) and id != "tnt" else CORNER
		var voxels := model(id)
		if voxels.is_empty():
			return
		view = SubViewport.new()
		view.name = id
		view.size = PIXELS
		store.add_child(view)
		fill(view, voxels, from)
	picture.texture = view.get_texture()

# --- Tavaroiden mallit ---

static func item(id: String) -> Dictionary:
	var v := {}
	var steel := Color("a8b0b8")
	var brass := Color("d9a83c")
	var leather := Color("6b4326")
	var cloth := Color("e6dcc4")
	match id:
		"bandages":   # rulla, jossa on punainen risti
			_disc(v, Vector3i(0, 5, 0), 5, 6, cloth)
			_disc(v, Vector3i(6, 5, 0), 2, 1, Color("b8a888"))
			Voxels.box(v, Vector3i(0, 0, 5), Vector3i(6, 1, 6), cloth.darkened(0.08))
			Voxels.box(v, Vector3i(2, 10, -1), Vector3i(2, 1, 3), Color("c0392b"))
			Voxels.box(v, Vector3i(1, 10, 0), Vector3i(4, 1, 1), Color("c0392b"))
		"kits":   # lääkärin laukku
			Voxels.box(v, Vector3i(0, 0, 0), Vector3i(5, 8, 14), leather)
			Voxels.box(v, Vector3i(0, 7, 0), Vector3i(5, 1, 14), leather.darkened(0.3))
			Voxels.box(v, Vector3i(2, 8, 4), Vector3i(1, 3, 1), leather.darkened(0.3))
			Voxels.box(v, Vector3i(2, 8, 9), Vector3i(1, 3, 1), leather.darkened(0.3))
			Voxels.box(v, Vector3i(2, 10, 4), Vector3i(1, 1, 6), leather.darkened(0.3))
			Voxels.box(v, Vector3i(5, 1, 6), Vector3i(1, 6, 2), Color("f0e8d8"))
			Voxels.box(v, Vector3i(5, 3, 4), Vector3i(1, 2, 6), Color("f0e8d8"))
		"cloth":   # taiteltu pino
			for i in 3:
				Voxels.box(v, Vector3i(0, i * 2, 0), Vector3i(9, 2, 12), [Color("a8503c"), Color("d8c8a0"), Color("5a7288")][i])
				Voxels.box(v, Vector3i(9, i * 2, 0), Vector3i(1, 1, 12), [Color("8a3c2c"), Color("b8a880"), Color("44586c")][i])
		"powder":   # ruutitynnyri
			for y in 11:
				var r := 4 if y in [0, 10] else 5
				for x in range(-r, r + 1):
					for z in range(-r, r + 1):
						if Vector2(x, z).length() <= r + 0.3:
							v[Vector3i(x, y, z)] = Color("4a4a50") if y in [2, 8] else Color("7a5230").darkened(0.1 * (absi(z) % 2))
			for z in range(-2, 3):
				v[Vector3i(0, 11, z)] = Color("2a2624")
		"iron":   # kolme harkkoa
			for at: Vector3i in [Vector3i(0, 0, 0), Vector3i(6, 0, 0), Vector3i(3, 3, 0)]:
				Voxels.box(v, at, Vector3i(5, 2, 13), Color("6c737c"))
				Voxels.box(v, at + Vector3i(1, 2, 1), Vector3i(3, 1, 11), Color("8d959f"))
		"alcohol":   # viskipullo
			Voxels.box(v, Vector3i(0, 0, 0), Vector3i(4, 9, 4), Color("9a5a1e"))
			Voxels.box(v, Vector3i(1, 9, 1), Vector3i(2, 4, 2), Color("b87a34"))
			Voxels.box(v, Vector3i(1, 13, 1), Vector3i(2, 1, 2), Color("d8c8a0"))
			Voxels.box(v, Vector3i(4, 2, 0), Vector3i(1, 5, 4), cloth)
			Voxels.box(v, Vector3i(0, 2, 4), Vector3i(4, 5, 1), cloth)
		"ap":   # teräskärkiset luodit
			for i in 3:
				Voxels.box(v, Vector3i(0, 0, i * 4), Vector3i(3, 7, 3), brass)
				Voxels.box(v, Vector3i(0, 0, i * 4), Vector3i(3, 1, 3), brass.darkened(0.3))
				Voxels.box(v, Vector3i(0, 7, i * 4), Vector3i(3, 2, 3), steel)
				Voxels.box(v, Vector3i(1, 9, i * 4 + 1), Vector3i(1, 2, 1), steel.lightened(0.3))
		"fire_arrow", "poison_arrow":   # kolme nuolta, kärjessä tuli tai myrkky
			for i in 3:
				Voxels.box(v, Vector3i(0, 0, i * 4 + 1), Vector3i(1, 14, 1), Color("c9a66a"))
				Voxels.box(v, Vector3i(-1, 0, i * 4 + 1), Vector3i(3, 3, 1), Color("efe6cf"))
				Voxels.box(v, Vector3i(-1, 13, i * 4), Vector3i(3, 4, 3), Color("f08a2c") if id == "fire_arrow" else Color("6fbf3a"))
		"slug":   # haulikon täyteisluodit
			for i in 3:
				Voxels.box(v, Vector3i(0, 0, i * 5), Vector3i(4, 2, 4), brass)
				Voxels.box(v, Vector3i(0, 2, i * 5), Vector3i(4, 6, 4), Color("b83a2a"))
				Voxels.box(v, Vector3i(1, 8, i * 5 + 1), Vector3i(2, 1, 2), steel)
		"plate": _vest(v, Color("8d959f"), Color("6c737c"), leather)
		"liivi": _vest(v, Color("8a5a34"), Color("6b4326"), Color("d9a83c"))
		"terasliivi":
			_vest(v, Color("4a3526"), Color("8d959f"), Color("d9a83c"))
			for y: int in [3, 7]:
				Voxels.box(v, Vector3i(4, y, 2), Vector3i(1, 3, 3), steel)
				Voxels.box(v, Vector3i(4, y, 8), Vector3i(1, 3, 3), steel)
		"saappaat":
			for z: int in [0, 6]:
				Voxels.box(v, Vector3i(0, 1, z), Vector3i(4, 10, 4), leather)
				Voxels.box(v, Vector3i(4, 1, z), Vector3i(4, 3, 4), leather)
				Voxels.box(v, Vector3i(0, 0, z), Vector3i(8, 1, 4), Color("2c2018"))
				Voxels.box(v, Vector3i(0, 10, z), Vector3i(4, 1, 4), Color("a87a44"))
				v[Vector3i(-1, 2, z + 1)] = brass
				v[Vector3i(-2, 2, z + 1)] = brass
		"hansikkaat":
			for z: int in [0, 8]:
				Voxels.box(v, Vector3i(0, 0, z), Vector3i(2, 3, 6), Color("3a2c24"))
				Voxels.box(v, Vector3i(0, 3, z), Vector3i(2, 4, 6), Color("5c4636"))
				for finger in 3:
					Voxels.box(v, Vector3i(0, 7, z + finger * 2), Vector3i(2, 3 + int(finger == 1), 1), Color("5c4636"))
				Voxels.box(v, Vector3i(2, 1, z + 1), Vector3i(1, 1, 4), brass)
		"haarniska":
			_vest(v, steel, steel.darkened(0.25), brass)
			for z: int in [-2, 12]:
				Voxels.box(v, Vector3i(0, 9, z), Vector3i(5, 4, 3), steel.lightened(0.12))
		"kolikko":
			_disc(v, Vector3i(0, 7, 0), 7, 2, brass)
			_disc(v, Vector3i(2, 7, 0), 5, 1, brass.lightened(0.25))
			for at: Vector2i in [Vector2i(0, 3), Vector2i(0, 2), Vector2i(0, 1), Vector2i(0, 0), Vector2i(0, -1), Vector2i(0, -2), Vector2i(0, -3), Vector2i(1, 1), Vector2i(2, 1), Vector2i(-1, 1), Vector2i(-2, 1), Vector2i(1, -2), Vector2i(-1, -2)]:
				v[Vector3i(3, 7 + at.y, at.x)] = Color("9a6a1c")
		_:
			if Rules.section("injuries").has(id):
				_wound(v, id)
	return v


## Vamman kuva: päävammoissa pää, muissa koko hahmo. Vammakohta on punainen.
static func _wound(v: Dictionary, id: String) -> void:
	var skin := Color("e0c49a")
	var red := Color("c8281e")
	if Rules.section("injuries")[id]["place"] == "head":
		Voxels.box(v, Vector3i(0, 0, 3), Vector3i(8, 3, 4), skin.darkened(0.25))
		Voxels.box(v, Vector3i(0, 3, 0), Vector3i(10, 11, 10), skin)
		Voxels.box(v, Vector3i(0, 12, 0), Vector3i(10, 3, 10), Color("5a3a22"))
		for z: int in [2, 7]:
			Voxels.box(v, Vector3i(9, 8, z), Vector3i(1, 2, 1), Color("2a2018"))
		match id:
			"kallo": Voxels.box(v, Vector3i(4, 11, 3), Vector3i(6, 4, 4), red)
			"aivo": Voxels.box(v, Vector3i(0, 12, 0), Vector3i(10, 3, 10), red)
			"silma": Voxels.box(v, Vector3i(9, 7, 6), Vector3i(1, 4, 3), red)
			"korva": Voxels.box(v, Vector3i(3, 6, 10), Vector3i(3, 5, 1), red)
			"leuka": Voxels.box(v, Vector3i(2, 3, 0), Vector3i(8, 3, 10), red)
		return
	for part: Array in [[Vector3i(0, 0, 3), Vector3i(3, 7, 3)], [Vector3i(0, 0, 7), Vector3i(3, 7, 3)], [Vector3i(0, 7, 3), Vector3i(3, 8, 7)], [Vector3i(0, 7, 0), Vector3i(3, 8, 2)], [Vector3i(0, 7, 11), Vector3i(3, 8, 2)], [Vector3i(0, 15, 4), Vector3i(4, 5, 5)]]:
		Voxels.box(v, part[0], part[1], skin)
	var spots: Dictionary = {"kasi": [[0, 9, 11, 3, 4, 2]], "kammen": [[0, 7, 11, 3, 2, 2]], "olka": [[0, 13, 11, 3, 2, 2]], "jalka": [[0, 1, 7, 3, 5, 3]], "vatsa": [[0, 8, 4, 3, 3, 5]], "rinta": [[0, 12, 3, 3, 3, 7]],
			"kylki": [[0, 8, 8, 3, 5, 2]], "keuhko": [[0, 11, 3, 3, 3, 3], [0, 11, 7, 3, 3, 3]], "haava": [[2, 13, 3, 1, 1, 2], [2, 12, 4, 1, 1, 2], [2, 11, 5, 1, 1, 2], [2, 10, 6, 1, 1, 2], [2, 9, 7, 1, 1, 2]]}
	if id == "palo":
		for at: Vector3i in v.keys():
			if (at.x * 5 + at.y * 3 + at.z * 7) % 4 == 0:
				v[at] = Color("e8641e")
	var wood := Color("7a4c22")
	match id:
		"kasi_pois", "puukasi":
			for at: Vector3i in v.keys():
				if at.z >= 11 and at.y < 13:
					v.erase(at)
			Voxels.box(v, Vector3i(0, 12, 11), Vector3i(3, 1, 2), red if id == "kasi_pois" else wood)
			if id == "puukasi":
				Voxels.box(v, Vector3i(1, 7, 11), Vector3i(1, 5, 2), wood)
		"jalka_pois", "puujalka":
			for at: Vector3i in v.keys():
				if at.z >= 7 and at.y < 5:
					v.erase(at)
			Voxels.box(v, Vector3i(0, 4, 7), Vector3i(3, 1, 3), red if id == "jalka_pois" else wood)
			if id == "puujalka":
				Voxels.box(v, Vector3i(1, 0, 8), Vector3i(1, 4, 1), wood)
	for spot: Array in spots.get(id, []):
		Voxels.box(v, Vector3i(spot[0], spot[1], spot[2]), Vector3i(spot[3], spot[4], spot[5]), red)


## Kiekko, joka katsoo oikealle.
static func _disc(v: Dictionary, center: Vector3i, r: int, width: int, color: Color) -> void:
	for y in range(-r, r + 1):
		for z in range(-r, r + 1):
			if Vector2(y, z).length() <= r + 0.3:
				Voxels.box(v, center + Vector3i(0, y, z), Vector3i(width, 1, 1), color.darkened(0.12) if Vector2(y, z).length() > r - 0.8 else color)


static func _vest(v: Dictionary, main: Color, edge: Color, button: Color) -> void:
	Voxels.box(v, Vector3i(0, 0, 0), Vector3i(4, 10, 13), main)
	Voxels.box(v, Vector3i(0, 10, 0), Vector3i(4, 3, 4), main)
	Voxels.box(v, Vector3i(0, 10, 9), Vector3i(4, 3, 4), main)
	Voxels.box(v, Vector3i(0, 0, 0), Vector3i(4, 1, 13), edge)
	Voxels.box(v, Vector3i(3, 1, 6), Vector3i(1, 9, 1), edge)
	for y: int in [2, 5, 8]:
		v[Vector3i(4, y, 7)] = button
