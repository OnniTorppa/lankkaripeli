extends Node3D
## Liikkuvan junan ulkonäkö: vaunujen alustat, veturi, kiskot ja ohi kulkeva maisema.
## Juna pysyy ruudukossa paikallaan, ja maisema liikkuu. Ei vaikuta sääntöihin.

const Voxels := preload("res://scripts/voxels.gd")
const Prop := preload("res://scripts/prop.gd")
const Biomes := preload("res://scripts/biomes.gd")

const LOW := -1.25        # maanpinta junan lattian alapuolella
const BLOCK := 0.25       # ison mallin voxelin koko
const SPEED := 13.0
const ROCK := 30.0         # tunnelin kallion kuvio toistuu näin välein
const SPAN := 150.0       # näin pitkä maisema kiertää ympäri
const SHADER := "
shader_type spatial;
render_mode specular_disabled;
uniform float shift = 0.0;
uniform vec3 low : source_color;
uniform vec3 high : source_color;
uniform vec3 line : source_color;
varying vec3 world;
float rnd(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 17.0);
}
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 v = floor(vec2(world.x + shift, world.z) * 4.0);
	vec2 p = v / 4.0;
	float t = clamp(0.5 + 0.3 * sin(p.x * 0.31 + sin(p.y * 0.23) * 1.7) + 0.28 * sin(p.y * 0.27 + sin(p.x * 0.19) * 2.1), 0.0, 1.0);
	vec3 color = mix(low, high, t);
	if (fract(p.y * 0.62 + sin(p.x * 0.35) * 0.8) < 0.1) color = mix(color, line, 0.35);
	ALBEDO = color * (1.0 - 0.14 * rnd(mod(v, 512.0)));
}
"

var _cars: Array = []            # [ensimmäinen ruutu x, malli]
var _moving: Array[Node3D] = []
var _sleepers: Node3D
var _ground: ShaderMaterial
var _rock: Node3D
var _slide := 0.0
var _shift := 0.0
var _middle := 0.0               # radan keskikohta z-suunnassa
var _length := 0.0
var _biome: Dictionary


## map: "train" {cars, gaps, mid}, "deck", "biome"
func setup(map: Dictionary, size: Vector2i) -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_biome = Biomes.of(map["biome"])
	_middle = float(map["train"]["mid"]) + 0.5
	_length = size.x
	_add_ground()
	_add_rails()
	var starts: Array = [0] + map["train"]["gaps"].map(func(x: int) -> int: return x + 1)
	for i in starts.size():
		var end: int = starts[i + 1] if i + 1 < starts.size() else size.x
		_cars.append([starts[i], _add_car(map["deck"], starts[i], end)])
	_add_engine(float(map["train"]["end"]) + 1.3)
	_add_landscape()


func _process(delta: float) -> void:
	var step := SPEED * delta
	_shift += step
	_ground.set_shader_parameter("shift", _shift)
	_sleepers.position.x = -fposmod(_shift, 1.5)
	for node in _moving:
		node.position.x -= step
		if node.position.x < _length / 2.0 - SPAN / 2.0:
			node.position.x += SPAN
	if _rock != null and _rock.visible:
		_rock.position.x = _slide - fposmod(_shift, ROCK)


## Irronneet vaunut siirretään solmuun, joka jää junasta jälkeen.
func detach(x: int, gone: Node3D) -> void:
	for car: Array in _cars.duplicate():
		if car[0] <= x:
			car[1].reparent(gone)
			_cars.erase(car)


## Tunneli: tumma kallio radan molemmin puolin niin kauan kuin juna on sisällä. Katto jätetään pois, jotta juna näkyy.
func tunnel(inside: bool) -> void:
	if not is_processing():
		return
	var far := SPAN + 60.0 + ROCK
	if inside:
		if _rock == null:
			_rock = _add_rock()
		_rock.show()
		_slide = far
		_rock.position.x = _slide
		var tween := create_tween()
		tween.tween_property(self, "_slide", 0.0, 1.0)
		tween.tween_callback(_show_landscape.bind(false))
	elif _rock != null:
		_show_landscape(true)
		var tween := create_tween()
		tween.tween_property(self, "_slide", -far, 1.0)
		tween.tween_callback(_rock.hide)


func _show_landscape(value: bool) -> void:
	for node in _moving:
		node.visible = value


## Portaittain nousevat seinämät. Kuvio toistuu ROCK ruudun välein, joten se voi liikkua loputtomiin.
func _add_rock() -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var box := BoxMesh.new()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	box.material = material
	var rock: Color = _biome["strata"][0]
	var pattern: Array = []   # [x, z, leveys, korkeus, väri]
	for side: int in [-1, 1]:
		for row: Array in [[5.6, 1.5, 1.4], [7.1, 2.0, 2.4], [9.1, 3.0, 3.8], [12.1, 5.0, 5.6], [17.1, 45.0, 8.0]]:
			for i in int(ROCK):
				pattern.append([i + 0.5, side * (row[0] + row[1] / 2.0), row[1], row[2] + 0.25 * rng.randi_range(0, 5), rock.darkened(rng.randf_range(0.35, 0.6))])
	var times := ceili((SPAN + 60.0) / ROCK) + 1
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = box
	many.instance_count = pattern.size() * times
	var left := _length / 2.0 - (SPAN + 60.0) / 2.0
	for k in times:
		for i in pattern.size():
			var p: Array = pattern[i]
			many.set_instance_transform(k * pattern.size() + i, Transform3D(Basis.from_scale(Vector3(1.0, p[3], p[2])), Vector3(left + k * ROCK + p[0], LOW + p[3] / 2.0, _middle + p[1])))
			many.set_instance_color(k * pattern.size() + i, p[4])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _block(parent: Node3D, dims: Vector3, at: Vector3, color: Color) -> void:
	var box := BoxMesh.new()
	box.size = dims
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	box.material = material
	var node := MeshInstance3D.new()
	node.mesh = box
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)


func _add_ground() -> void:
	var shader := Shader.new()
	shader.code = SHADER
	_ground = ShaderMaterial.new()
	_ground.shader = shader
	for part: String in ["low", "high", "line"]:
		_ground.set_shader_parameter(part, _biome[part])
	var plane := PlaneMesh.new()
	plane.size = Vector2(SPAN + 60.0, 120.0)
	plane.material = _ground
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.position = Vector3(_length / 2.0, LOW, _middle)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _add_rails() -> void:
	for side: float in [-1.3, 1.3]:
		_block(self, Vector3(SPAN + 60.0, 0.14, 0.14), Vector3(_length / 2.0, LOW + 0.16, _middle + side), Voxels.STEEL)
	_sleepers = Node3D.new()
	add_child(_sleepers)
	var box := BoxMesh.new()
	box.size = Vector3(0.45, 0.12, 4.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("4a3524")
	box.material = material
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = box
	many.instance_count = int((SPAN + 60.0) / 1.5)
	for i in many.instance_count:
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(_length / 2.0 - (SPAN + 60.0) / 2.0 + i * 1.5, LOW + 0.05, _middle)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sleepers.add_child(node)


## Lattialaudat, runko ja pyörät ruuduille x: from..end-1.
func _add_car(deck: Dictionary, from: int, end: int) -> Node3D:
	var car := Node3D.new()
	add_child(car)
	var v := {}
	var first := 9999
	var last := -1
	for c: Vector2i in deck:
		if c.x < from or c.x >= end:
			continue
		first = mini(first, c.x)
		last = maxi(last, c.x)
		for i in 4:
			for j in 4:
				var board := Color("8a6440").darkened(0.12 * float((c.y * 4 + j) % 2) + 0.05 * float(absi(hash(Vector2i(c.y * 4 + j, (c.x * 4 + i) / 11))) % 3))
				v[Vector3i(c.x * 4 + i, 0, c.y * 4 + j)] = board
	var mesh := Voxels.build(v, BLOCK, Vector3.ZERO)
	mesh.position.y = -BLOCK
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	car.add_child(mesh)
	if last < 0:
		return car
	var middle := (first + last + 1) / 2.0
	var length := float(last + 1 - first)
	for side: float in [-1.6, 1.6]:
		_block(car, Vector3(length - 0.6, 0.35, 0.3), Vector3(middle, -0.42, _middle + side), Voxels.IRON)
	for x: float in [first + 1.6, first + 3.2, last - 0.6, last - 2.2] if length > 6.0 else [middle]:
		for side: float in [-1.3, 1.3]:
			_wheel(car, Vector3(x, LOW + 0.68, _middle + side), 0.5)
	return car


func _wheel(parent: Node3D, at: Vector3, radius: float) -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = 0.22
	shape.radial_segments = 10
	shape.rings = 0
	var material := StandardMaterial3D.new()
	material.albedo_color = Voxels.IRON.darkened(0.2)
	shape.material = material
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.rotation.x = PI / 2.0
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)


## Hiilivaunu ja veturi, jonka savu jää jälkeen.
func _add_engine(x: float) -> void:
	var v := {}
	var black := Color("2c2c32")
	var red := Color("8c2f24")
	Voxels.box(v, Vector3i(0, 0, 0), Vector3i(14, 6, 16), black)            # hiilivaunu
	for i in 12:
		for j in 14:
			Voxels.box(v, Vector3i(1 + i, 6, 1 + j), Vector3i(1, 1 + absi(hash(Vector2i(i / 2, j / 2))) % 3, 1), Color("18181c"))
	Voxels.box(v, Vector3i(14, 0, 6), Vector3i(3, 1, 4), Voxels.IRON)
	Voxels.box(v, Vector3i(17, 0, 0), Vector3i(10, 1, 16), red)             # ohjaamo
	for side: int in [0, 15]:
		Voxels.box(v, Vector3i(17, 1, side), Vector3i(10, 5, 1), red)
		for post: int in [17, 26]:
			Voxels.box(v, Vector3i(post, 6, side), Vector3i(1, 5, 1), red)
	Voxels.box(v, Vector3i(26, 1, 0), Vector3i(1, 10, 16), red)
	Voxels.box(v, Vector3i(16, 11, -1), Vector3i(12, 1, 18), black)
	for i in range(27, 47):                                                 # kattila
		for y in 11:
			for z in 11:
				if Vector2(y - 5.0, z - 5.0).length() <= 5.4:
					v[Vector3i(i, y, z + 3)] = Voxels.BRASS if i in [31, 38, 45] else black
	Voxels.box(v, Vector3i(41, 10, 7), Vector3i(3, 7, 3), black)            # piippu
	Voxels.box(v, Vector3i(40, 16, 6), Vector3i(5, 2, 5), Voxels.IRON)
	Voxels.box(v, Vector3i(33, 10, 7), Vector3i(3, 3, 3), Voxels.BRASS)
	Voxels.box(v, Vector3i(47, 5, 7), Vector3i(1, 3, 3), Color(1.0, 0.9, 0.6))
	for i in 5:                                                             # karja-aura
		Voxels.box(v, Vector3i(47 + i, -3, 2 + i), Vector3i(1, 5 - i, 12 - i * 2), red)
	var engine := Voxels.build(v, BLOCK, Vector3.ZERO)
	engine.position = Vector3(x, -0.25, _middle - 2.0)
	add_child(engine)
	for i: float in [1.0, 2.6, 5.2, 7.4, 8.8, 10.2]:
		for side: float in [-1.3, 1.3]:
			_wheel(self, Vector3(x + i, LOW + (0.98 if i > 7.0 else 0.68), _middle + side), 0.8 if i > 7.0 else 0.5)
	var ball := SphereMesh.new()
	ball.radius = 0.35
	ball.height = 0.7
	ball.radial_segments = 7
	ball.rings = 4
	var gray := StandardMaterial3D.new()
	gray.albedo_color = Color("a8a29a")
	ball.material = gray
	var smoke := CPUParticles3D.new()
	smoke.mesh = ball
	smoke.amount = 26
	smoke.lifetime = 2.6
	smoke.preprocess = 2.0
	smoke.direction = Vector3(-1, 0.55, 0)
	smoke.spread = 9.0
	smoke.gravity = Vector3(-1.5, 0.4, 0)
	smoke.initial_velocity_min = 3.5
	smoke.initial_velocity_max = 5.0
	smoke.scale_amount_min = 0.6
	smoke.scale_amount_max = 1.5
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.position = Vector3(x + 10.6, 4.4, _middle)
	add_child(smoke)


## Kasvit, kivet ja lennätinpylväät radan molemmin puolin.
func _add_landscape() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var kinds: String = _biome["scatter"]
	for i in 80:
		var kind := kinds[rng.randi_range(0, kinds.length() - 1)]
		var node := Prop.new(kind, Vector3i(i % 7, 0, 0)).build_node()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		var away := 7.0 + pow(rng.randf(), 1.4) * 26.0
		node.position = Vector3(_length / 2.0 + rng.randf_range(-SPAN / 2.0, SPAN / 2.0), LOW, _middle + away * (1.0 if rng.randf() < 0.5 else -1.0))
		node.rotation.y = rng.randi_range(0, 3) * PI / 2.0
		_moving.append(node)
	for i in int(SPAN / 15.0):
		var pole := Node3D.new()
		add_child(pole)
		_block(pole, Vector3(0.22, 5.0, 0.22), Vector3(0, 2.5, 0), Color("5f4028"))
		_block(pole, Vector3(0.16, 0.16, 1.7), Vector3(0, 4.5, 0), Color("5f4028"))
		pole.position = Vector3(_length / 2.0 - SPAN / 2.0 + i * 15.0, LOW, _middle - 6.6)
		_moving.append(pole)
