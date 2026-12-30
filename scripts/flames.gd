extends Node3D
## Tulen ulkoasu: kapenevat voxeliliekit, kipinät, tumma savu, lepattava valo ja mustunut maa. Ei vaikuta sääntöihin.
## Liike lasketaan varjostimessa, joten palava ruutu ei maksa mitään ruudunpäivityksessä.

const Voxels := preload("res://scripts/voxels.gd")
const Prop := preload("res://scripts/prop.gd")
const Unit := preload("res://scripts/unit.gd")

const GROUND_TONGUES := 7     # liekkiä paljaalla maalla
const PROP_TONGUES := 9       # liekkiä palavassa esineessä
const SPARKS := 4             # ruutua kohti
const PUFFS := 3
const MANY := 50              # isossa palossa jokainen ruutu piirretään kevyemmin
const PERSON_TONGUES := 8     # liekkiä palavassa hahmossa
const LIGHTS := 4             # näin monta valoa enintään, lähekkäiset ruudut jakavat valon
const LIGHT_GAP := 3.5
const GLOW := Color("ff9a4a")

const FLAME := "
shader_type spatial;
render_mode unshaded, shadows_disabled;
float rnd(float v) { return fract(sin(v * 78.233) * 43758.5453); }
void vertex() {
	float beat = floor(TIME * 9.0 + INSTANCE_CUSTOM.x * 9.0) + INSTANCE_CUSTOM.x * 91.0;
	float up = VERTEX.y;
	VERTEX.y *= 0.72 + 0.5 * rnd(beat);
	VERTEX.x += (rnd(beat + 3.1) - 0.5) * up * 0.45;
	VERTEX.z += (rnd(beat + 7.7) - 0.5) * up * 0.45;
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}
void fragment() { ALBEDO = COLOR.rgb; }
"
## Nousee, kasvaa tai kutistuu ja alkaa alusta. INSTANCE_CUSTOM: vaihe, korkeus, nopeus, ajautuminen.
const RISE := "
shader_type spatial;
render_mode unshaded, shadows_disabled%s;
uniform vec4 tint : source_color;
uniform float swell;
void vertex() {
	float t = fract(TIME * INSTANCE_CUSTOM.z + INSTANCE_CUSTOM.x);
	VERTEX *= mix(1.0 - t, sin(t * 3.1416) * (0.6 + t), swell);
	VERTEX.y += t * INSTANCE_CUSTOM.y;
	VERTEX.x += sin(t * 5.0 + INSTANCE_CUSTOM.x * 40.0) * INSTANCE_CUSTOM.w * t;
	VERTEX.z += cos(t * 4.0 + INSTANCE_CUSTOM.x * 70.0) * INSTANCE_CUSTOM.w * t;
}
void fragment() { ALBEDO = tint.rgb; %s }
"

var _spots: Dictionary = {}   # ruutu -> liekkien paikat maailmassa
var _burnt: Dictionary = {}   # mustuneet maaruudut
var _tongues: MultiMesh
var _sparks: MultiMesh
var _puffs: MultiMesh
var _soot: MultiMesh
var _lights: Array[OmniLight3D] = []
var _plain := DisplayServer.get_name() == "headless"


func _ready() -> void:
	set_process(false)
	if _plain:
		return
	var tongue := {}
	var widths := [3, 3, 3, 2, 2, 2, 1, 1]
	for y in widths.size():
		var part := float(y) / (widths.size() - 1)
		for x: int in widths[y]:
			for z: int in widths[y]:
				var edge: bool = widths[y] == 3 and (x != 1 and z != 1)
				var color := Color("fff0a0").lerp(Color("ffa030"), clampf(part * 1.7 + (0.2 if edge else 0.0) - 0.15, 0.0, 1.0)).lerp(Color("e8401c"), clampf(part * 2.6 - 1.6, 0.0, 1.0))
				tongue[Vector3i(x + int(widths[y] == 1), y, z + int(widths[y] == 1))] = color
	_tongues = _add(Voxels.build_mesh(tongue, Voxels.SIZE, Vector3(-1.5, 0, -1.5), [], false), _shader(FLAME))
	var spark := BoxMesh.new()
	spark.size = Vector3.ONE * 0.05
	var hot := _shader(RISE % ["", ""])
	hot.set_shader_parameter("tint", Color("ffc04a"))
	hot.set_shader_parameter("swell", 0.0)
	_sparks = _add(spark, hot)
	var puff := BoxMesh.new()
	puff.size = Vector3.ONE * 0.24
	var grey := _shader(RISE % [", depth_draw_never", "ALPHA = tint.a;"])
	grey.set_shader_parameter("tint", Color(0.16, 0.14, 0.13, 0.36))
	grey.set_shader_parameter("swell", 1.0)
	_puffs = _add(puff, grey)
	var patch := {}
	for x in range(-2, Voxels.N + 2):
		for z in range(-2, Voxels.N + 2):
			var far := Vector2(x - 5.5, z - 5.5).length() + float(absi(hash(Vector2i(x, z))) % 100) / 40.0
			if far < 8.2:
				patch[Vector3i(x, 0, z)] = Color("2e2018").lerp(Color("4a3426"), clampf(far / 8.2 - 0.3, 0.0, 1.0))
	_soot = _add(_flat(patch), Voxels.lit_material())
	for i in LIGHTS:
		var light := OmniLight3D.new()
		light.light_color = GLOW
		light.omni_range = 5.5
		light.visible = false
		add_child(light)
		_lights.append(light)


func _add(mesh: Mesh, material: Material) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.use_colors = true   # ilman tätä mallin väri kerrotaan mustalla
	many.mesh = mesh
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return many


static func _shader(code: String) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = Shader.new()
	out.shader.code = code
	return out


## Vain yläpinnat: noki on maan päällä ohuena kerroksena.
static func _flat(patch: Dictionary) -> ArrayMesh:
	var surface := Voxels.Surface.new()
	for v: Vector3i in patch:
		surface.add_face(Vector3(v) + Vector3(-6, -0.9, -6), Vector3.UP, patch[v], Voxels.SIZE)
	var mesh := ArrayMesh.new()
	surface.commit(mesh, Voxels.lit_material())
	return mesh


## Laskee liekkien paikat ruudulle: esineen pinnalta tai maasta. fuel: ruudun palavat esineet.
func place(c: Vector3i, fuel: Array) -> void:
	if _plain:
		return
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(c)
	var out: Array[Vector3] = []
	var floor_at := Unit.cell_to_world(c)
	for prop: Prop in fuel:
		var keys := prop.voxels.keys()
		if keys.is_empty():
			continue
		for i in PROP_TONGUES:
			# Kahdesta arvotusta ylempi: liekit painottuvat pinnan yläosaan mutta nuolevat myös kylkiä.
			var a: Vector3i = keys[luck.randi_range(0, keys.size() - 1)]
			var b: Vector3i = keys[luck.randi_range(0, keys.size() - 1)]
			out.append(prop._to_world(a if a.y > b.y else b))
	if out.is_empty():
		for i in GROUND_TONGUES:
			out.append(floor_at + Vector3(luck.randf_range(-0.42, 0.42), 0.0, luck.randf_range(-0.42, 0.42)))
	_spots[c] = out
	if c.z == 0:
		_burnt[Vector2i(c.x, c.y)] = true


func drop(c: Vector3i) -> void:
	_spots.erase(c)


## Piirtää palavat ruudut. shown: näkyykö ruutu (piilotetulla katolla tulta ei näytetä).
func refresh(shown: Callable) -> void:
	if _plain:
		return
	var cells: Array = _spots.keys().filter(shown)
	var spots: Array[Vector3] = []
	for c: Vector3i in cells:
		spots.append_array(_spots[c] if cells.size() <= MANY else _spots[c].slice(0, 5))
	_tongues.instance_count = spots.size()
	for i in spots.size():
		var seed_of := float(absi(hash(spots[i])) % 1000) / 1000.0
		_tongues.set_instance_transform(i, Transform3D(Basis(Vector3.UP, seed_of * TAU).scaled(Vector3.ONE * (0.75 + seed_of * 0.75)), spots[i]))
		_tongues.set_instance_custom_data(i, Color(seed_of, 0, 0))
		_tongues.set_instance_color(i, Color.WHITE)
	_scatter(_sparks, cells, SPARKS if cells.size() <= MANY else 2, 0.0, 1.9, 0.75, 0.35)
	_scatter(_puffs, cells, PUFFS if cells.size() <= MANY else 1, 0.9, 2.4, 0.22, 0.5)
	var middles: Array[Vector3] = []
	for c: Vector3i in cells:
		var at := Unit.cell_to_world(c) + Vector3(0, 0.9, 0)
		if middles.size() < LIGHTS and middles.all(func(m: Vector3) -> bool: return m.distance_to(at) > LIGHT_GAP):
			middles.append(at)
	for i in LIGHTS:
		_lights[i].visible = i < middles.size()
		if i < middles.size():
			_lights[i].position = middles[i]
	set_process(not middles.is_empty())
	if _soot.instance_count != _burnt.size():
		_soot.instance_count = _burnt.size()
		var i := 0
		for c: Vector2i in _burnt:
			var turn := Basis(Vector3.UP, (absi(hash(c)) % 4) * PI / 2.0)
			_soot.set_instance_transform(i, Transform3D(turn, Vector3(c.x + 0.5, 0.001 * (absi(hash(c)) % 5), c.y + 0.5)))
			_soot.set_instance_color(i, Color.WHITE)
			i += 1


func _scatter(many: MultiMesh, cells: Array, amount: int, from: float, height: float, speed: float, drift: float) -> void:
	many.instance_count = cells.size() * amount
	for i in many.instance_count:
		var c: Vector3i = cells[i / amount]
		var own: Array = _spots[c]
		var at: Vector3 = own[(i * 3) % own.size()] + Vector3(0, from, 0)
		var luck := float(absi(hash([c, i % amount, amount])) % 1000) / 1000.0
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, luck * TAU), at))
		many.set_instance_custom_data(i, Color(luck, height * (0.7 + luck * 0.5), speed * (0.8 + luck * 0.5), drift))
		many.set_instance_color(i, Color.WHITE)


## Hahmo palaa: liekit seuraavat häntä, kunnes ne sammutetaan.
func wear(unit: Node3D, on: bool) -> void:
	var old := unit.get_node_or_null("Liekit")
	if _plain or (old != null) == on:
		return
	if old != null:
		unit.remove_child(old)
		old.queue_free()
		return
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.use_colors = true
	many.mesh = _tongues.mesh
	many.instance_count = PERSON_TONGUES
	for i in PERSON_TONGUES:
		var way := Vector3.RIGHT.rotated(Vector3.UP, i * TAU * 0.382)
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 1.7).scaled(Vector3.ONE * (0.55 + 0.07 * (i % 4))), way * 0.27 + Vector3(0, 0.15 + 0.17 * i, 0)))
		many.set_instance_custom_data(i, Color(i * 0.123, 0, 0))
		many.set_instance_color(i, Color.WHITE)
	var node := MultiMeshInstance3D.new()
	node.name = "Liekit"
	node.multimesh = many
	node.material_override = _shader(FLAME)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	unit.add_child(node)


## Junan irronneet vaunut vievät tulensa ja nokensa mukanaan.
func cut(x: int) -> void:
	for c: Vector2i in _burnt.keys():
		if c.x <= x:
			_burnt.erase(c)


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for i in LIGHTS:
		_lights[i].light_energy = 1.5 + 0.22 * sin(t * 11.0 + i * 2.0) + 0.2 * sin(t * 17.3 + i)
