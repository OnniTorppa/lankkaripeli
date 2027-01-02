extends RefCounted
## Este, joka antaa suojaa ja koostuu voxeleista.
## Korkealla suojalla on yksi yhteinen HP (kohta 168): kun se laskee matalan suojan HP:hen, suoja on matala.
## Voxeleita irtoaa osumakohdasta samassa suhteessa kuin HP:tä kuluu.

const Rules := preload("res://scripts/rules.gd")
const Voxels := preload("res://scripts/voxels.gd")
const VoxelProps := preload("res://scripts/voxel_props.gd")

const LEVEL_HEIGHT := 29.0 / 12.0   # seinä 27 voxelia + lattia 2
const HALF_HEIGHT := 12      # näin korkea on puolikas suoja voxeleina
const MIN_LEFT := 0.35       # osuus, joka tasosta on vielä pystyssä juuri ennen sen loppumista

enum Level { NONE, HALF, FULL }

const INDOOR := "bsckS"      # sisällä olevat eivät heitä varjoa

static var changes := 0      # kasvaa, kun jokin este muuttaa muotoaan (varjojen koonti)
static var _shade: BoxMesh
static var _shades: Dictionary = {}  # esteen tunnus -> varjomalli
static var _floor_shade := PackedVector3Array()
static var _models: Dictionary = {}  # mallin tunnus -> [voxelit, mesh], samanlaiset esteet jakavat mallin

const FLOORS := "=-_"        # lattialaudat, riippusilta ja kukkulan laki

var cell: Vector3i
var kind: String
var letter: String           # kyltin kirjain seinässä, tyhjä = ei kylttiä
var links: Array             # suunnat, joissa on toinen seinä tai ikkuna
var tone: int                # rakennuksen värisävy
var display_name: String
var level: int
var hp: float
var voxels: Dictionary = {}
var node: MeshInstance3D
var on_rails := false        # kaivosvaunun pyörät ovat kiskojen päällä

var material: String          # rules.json "materials"
var _own_hp: float           # HP alkuperäisellä tasolla (rules.json "hp", muuten materiaalista)
var _cover: String           # alkuperäinen taso
var _shown_level: int
var _shared := false         # voxelit ovat yhteisiä, kopioi ennen muuttamista
var _level_voxels := 0       # voxelien määrä nykyisen tason alussa


func _init(prop_kind: String, at: Vector3i, sign_letter := "", linked: Array = [], color_tone := 0) -> void:
	kind = prop_kind
	cell = at
	letter = sign_letter
	links = linked
	tone = color_tone
	var data: Dictionary = Rules.section("props")[kind]
	display_name = data["name"]
	material = data["material"]
	_cover = data["cover"]
	_own_hp = float(data.get("hp", Rules.section("materials")[material] * Rules.section("cover_level_hp")[_cover]))
	level = Level.FULL if data["cover"] == "full" else Level.HALF
	hp = max_hp()
	_shown_level = level


func max_hp() -> float:
	return _own_hp + (0.0 if _cover == "half" else half_hp())


## Suoja on matala, kun HP on enintään tämän verran.
func half_hp() -> float:
	if Rules.section("props")[kind].get("brittle", false):
		return 0.0   # ovi hajoaa suoraan
	return _own_hp if _cover == "half" else _own_hp * float(Rules.section("cover_level_hp")["half"])


## Kuinka paljon vauriota nykyinen taso vielä kestää.
func level_hp() -> float:
	return hp - half_hp() if level == Level.FULL else hp


## Kuinka korkealta estettä voi klikata.
func height() -> float:
	return 2.25 if supports() or kind == "o" else 0.9


## Kannattaako este yllään olevaa lattiaa.
func supports() -> bool:
	return (level == Level.FULL and kind != "o") or kind in ["I", "K"]


## Esteen alareunan paikka maailmassa. Lattian yläpinta on kerroksen korkeudella.
func _origin() -> Vector3:
	return Vector3(cell.x, cell.z * LEVEL_HEIGHT + (2.0 * Voxels.SIZE if on_rails else 0.0) - (2.0 * Voxels.SIZE if kind in FLOORS else 0.0), cell.y)


## Palauttaa true, jos suojan taso muuttui.
func damage(amount: float) -> bool:
	var before := level
	hp = maxf(0.0, hp - amount)
	level = mini(level, Level.NONE if hp <= 0.0 else Level.HALF if hp <= half_hp() else Level.FULL)
	return level != before


func build_node() -> MeshInstance3D:
	var model := _model()
	voxels = model[0]
	_shared = true
	_level_voxels = voxels.size()
	node = MeshInstance3D.new()
	node.mesh = model[1]
	node.position = _origin() + Vector3(0.5, 0.0, 0.5)
	if kind in INDOOR or kind in FLOORS:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if kind in "=_":
		# Lattian varjo piirretään yhdestä laatikosta, satojen voxelipintojen sijaan.
		if _shade == null:
			_shade = BoxMesh.new()
			_shade.size = Vector3(1.0, 2.0 * Voxels.SIZE, 1.0)
		var shade := MeshInstance3D.new()
		shade.mesh = _shade
		shade.position.y = Voxels.SIZE
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		node.add_child(shade)
	return node


## Ehjän esteen varjo yksinkertaisena mallina: shades.gd piirtää kaikki yhdellä kertaa. Tyhjä = ei varjoa tai este heittää sen itse.
func shade() -> PackedVector3Array:
	if kind in "=_":
		if _floor_shade.is_empty():
			var slab := {}
			for x in Voxels.N:
				for z in Voxels.N:
					slab[Vector3i(x, 0, z)] = true
					slab[Vector3i(x, 1, z)] = true
			_floor_shade = Voxels.shade_faces(slab)
		return _floor_shade
	if not _shared or kind in INDOOR or kind in FLOORS or kind == "o":
		return PackedVector3Array()
	# Seinien muunnelmat eroavat vain väreiltään, joten niille riittää yksi varjo.
	var key := "%s%s%s" % [kind, letter, links] if kind in ["W", "I"] else "%s%s%s%s" % [kind, letter, links, Vector2i(posmod(cell.x, 3), posmod(cell.y, 3)) if not kind in "X^" else Vector2i(posmod(cell.x + cell.y, 2), 0)]
	if not _shades.has(key):
		_shades[key] = Voxels.shade_faces(_model()[0])
	return _shades[key]


## own = este heittää varjonsa itse eikä koontivarjossa.
func cast_own_shadow(own: bool) -> void:
	if kind in "=_":
		node.get_child(0).visible = own
	elif not (kind in INDOOR or kind in FLOORS):
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if own else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Ovi kääntyy saranoillaan. part: 0 = kiinni, 1 = auki. links = [seinän suunta, suunta sisälle].
func swing(part: float) -> void:
	var along := Vector3(links[0].x, 0, links[0].y)
	var hinge := along * -0.5
	var side := -1.0 if links[0].x * links[1].y - links[0].y * links[1].x > 0 else 1.0
	node.basis = Basis(Vector3.UP, side * part * PI / 2.0)
	node.position = _origin() + Vector3(0.5, 0.0, 0.5) + hinge - node.basis * hinge


## Ovilevyn tila hiirtä varten.
func leaf_box(open: bool) -> AABB:
	var along := Vector3(links[0].x, 0, links[0].y)
	var way := Vector3(links[1].x, 0, links[1].y) if open else along
	var from := _origin() + Vector3(0.5, 0.0, 0.5) + along * -0.5
	return AABB(from, Vector3.ZERO).expand(from + way).grow(0.12).merge(AABB(from + Vector3(0, 2.1, 0), Vector3.ZERO))


## Muutama muunnelma kutakin estettä riittää, joten isokin kenttä latautuu nopeasti.
func _model() -> Array:
	var variant := Vector3i(posmod(cell.x, 3), posmod(cell.y, 3), 0) if not kind in "X^" else Vector3i(posmod(cell.x + cell.y, 2), 0, 0)
	var key := "%s%s%s%d%s" % [kind, letter, links, tone, variant]
	if not _models.has(key):
		var v: Dictionary
		if kind in VoxelProps.KINDS:
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(variant)
			v = VoxelProps.build(kind, rng, letter, links)
		else:
			v = Voxels.prop(kind, variant, letter, links, tone)
		if kind in ["R", "X"] and tone == 1:
			for p: Vector3i in v:
				var c: Color = v[p]
				v[p] = Color.from_hsv(c.h, c.s * 0.22, c.v * 0.82)
		var closed: Array = links.map(func(d: Vector2i) -> Vector3i: return Vector3i(d.x, 0, d.y)) if kind in "X^" else []
		_models[key] = [v, Voxels.build_mesh(v, Voxels.SIZE, Voxels.CENTERED, closed)]
	return _models[key]


## Palava esine tummuu vähitellen. Kutsu ennen carvea, joka päivittää mallin.
func scorch() -> void:
	if _shared:
		voxels = voxels.duplicate()
		_shared = false
	for v: Vector3i in voxels:
		voxels[v] = (voxels[v] as Color).lerp(Color("1c1512"), 0.28)


## Näyttää myös kyljet, jotka ehjä naapuri peitti.
func show_sides() -> void:
	node.mesh = Voxels.build_mesh(voxels)


## Irrottaa voxeleita nykyisen HP:n mukaan läheltä osumakohtaa (maailman koordinaatit).
## Palauttaa irronneet muodossa [[maailman paikka, väri], ...].
func carve(impact: Vector3) -> Array:
	var removed: Array = []
	changes += 1
	if _shared:
		voxels = voxels.duplicate()
		_shared = false
	if level == Level.NONE:
		for v: Vector3i in voxels:
			removed.append([_to_world(v), voxels[v]])
		voxels.clear()
		return removed

	if level != _shown_level:
		_shown_level = level
		for v: Vector3i in voxels.keys():
			if v.y >= HALF_HEIGHT - absi(hash(Vector3i(v.x, v.z, 0))) % 3:
				_remove(v, removed)
		_level_voxels = voxels.size()

	var keep := roundi(_level_voxels * lerpf(MIN_LEFT, 1.0, level_hp() / (_own_hp if level == Level.FULL else half_hp())))
	if voxels.size() > keep:
		var local := (impact - _origin()) / Voxels.SIZE
		var order: Array[Vector2] = []  # x = etäisyys, y = voxelin indeksi
		var keys := voxels.keys()
		for i in keys.size():
			var ragged := float(absi(hash(keys[i])) % 100) / 60.0
			if kind in ["T", "U", "J"] and level == Level.FULL and absi(keys[i].x - 5) <= 3 and absi(keys[i].z - 5) <= 3:
				ragged += 1000.0   # pystyssä oleva puu menettää ensin oksansa, runko kestää
			order.append(Vector2((Vector3(keys[i]) + Vector3.ONE * 0.5).distance_to(local) + ragged, i))
		order.sort()
		for i in voxels.size() - keep:
			_remove(keys[int(order[i].y)], removed)
	_drop_floating(removed)
	node.mesh = Voxels.build_mesh(voxels)
	return removed


## Palat, joilla ei ole enää yhteyttä maahan, putoavat.
func _drop_floating(removed: Array) -> void:
	var supported := {}
	var open: Array[Vector3i] = []
	for v: Vector3i in voxels:
		if v.y == 0:
			supported[v] = true
			open.append(v)
	while not open.is_empty():
		var v: Vector3i = open.pop_back()
		for s in Voxels.SIDES:
			if voxels.has(v + s) and not supported.has(v + s):
				supported[v + s] = true
				open.append(v + s)
	if supported.is_empty():
		return
	for v: Vector3i in voxels.keys():
		if not supported.has(v):
			_remove(v, removed)


func _remove(v: Vector3i, removed: Array) -> void:
	removed.append([_to_world(v), voxels[v]])
	voxels.erase(v)


func _to_world(v: Vector3i) -> Vector3:
	return _origin() + (Vector3(v) + Vector3.ONE * 0.5) * Voxels.SIZE
