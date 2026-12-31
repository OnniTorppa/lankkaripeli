extends Node3D
## Pellot (kohta 150): korkea vilja, sänki ja palanut sänki. Säännöt ovat grid.crop-listassa, tämä vain piirtää.

const Voxels := preload("res://scripts/voxels.gd")

const NEAR := 10   # näin monen paikan ympäriltä vilja himmenee
const SHADER := "
shader_type spatial;
render_mode cull_disabled;
uniform vec4 near[10];
uniform float sway;
varying vec3 world;
varying vec4 tile;
void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.x += sin(TIME * 1.3 + at.x * 0.9 + at.z * 0.6) * 0.035 * sway * VERTEX.y;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tile = INSTANCE_CUSTOM;
}
void fragment() {
	float left = 1.0;
	for (int i = 0; i < 10; i++) {
		if (near[i].w > 0.0) {
			left = min(left, smoothstep(near[i].w * 0.6, near[i].w, distance(world.xz, near[i].xz)));
		}
	}
	vec2 p = mod(floor(FRAGCOORD.xy), 4.0);
	float grain = fract(p.x * 0.5 + p.y * 0.25 + mod(p.x + p.y, 2.0) * 0.375 + 0.06);
	if (world.y > 0.3 && grain > 0.12 + 0.88 * left) {
		discard;
	}
	// Vain tähkien latvat saavat ruudun värin, korret pysyvät viljan värisinä.
	ALBEDO = mix(COLOR.rgb, pow(tile.rgb, vec3(2.2)), tile.a * smoothstep(0.95, 1.35, world.y));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
"

var _cells: Dictionary = {}   # Vector2i -> "tall", "cut" tai "burnt"
var _tall: MultiMesh
var _low: MultiMesh
var _material: ShaderMaterial
var _tint: Dictionary = {}    # Vector2i -> väri: korkea vilja peittäisi muuten liikealueen ja havaintoalueet
var _plain := DisplayServer.get_name() == "headless"


func setup(cells: Dictionary) -> void:
	_cells = cells.duplicate()
	if _plain or _cells.is_empty():
		return
	_tall = _add(_stalks(26, 1.15, 1.5, true), 1.0)
	_material = get_child(0).material_override
	_low = _add(_stalks(20, 0.1, 0.2, false), 0.0)
	_draw()


## Vilja saa sen ruudun värin, joka jäisi sen alle.
func tint(tiles: Dictionary) -> void:
	if tiles == _tint:
		return
	_tint = tiles
	if _tall != null:
		_draw()


## Ruudun vilja kaatui tai paloi.
func mark(c: Vector2i, how: String) -> void:
	_cells[c] = how
	if _tall != null:
		_draw()


## places: Vector4(x, y, z, säde)
func fade(places: Array) -> void:
	if _material == null:
		return
	var out: Array[Vector4] = []
	for i in NEAR:
		out.append(places[i] if i < places.size() else Vector4.ZERO)
	_material.set_shader_parameter("near", out)


func _draw() -> void:
	for tall: bool in [true, false]:
		var mesh := _tall if tall else _low
		var list: Array = _cells.keys().filter(func(c: Vector2i) -> bool: return (_cells[c] == "tall") == tall)
		mesh.instance_count = list.size()
		for i in list.size():
			var c: Vector2i = list[i]
			var turn := Basis(Vector3.UP, (absi(hash(c)) % 4) * PI / 2.0 if tall else 0.0)
			mesh.set_instance_transform(i, Transform3D(turn, Vector3(c.x + 0.5, 0.0, c.y + 0.5)))
			var over: Color = _tint.get(c, Color.TRANSPARENT) if tall else Color.TRANSPARENT
			mesh.set_instance_custom_data(i, Color(over, 0.65 * over.a))
			mesh.set_instance_color(i, Color(0.2, 0.17, 0.16) if _cells[c] == "burnt" else Color.WHITE.darkened((absi(hash(c)) / 7 % 5) * 0.03))


func _add(mesh: ArrayMesh, sway: float) -> MultiMesh:
	var shader := Shader.new()
	shader.code = SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("sway", sway)
	var node := MultiMeshInstance3D.new()
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.use_colors = true
	node.multimesh.use_custom_data = true
	node.multimesh.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node.multimesh


## Yhden ruudun korret laatikoina ja multa niiden alla. Vain muutama sata kolmiota ruutua kohti.
func _stalks(amount: int, low: float, high: float, ears: bool) -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(tool, Vector3(-0.5, 0.0, -0.5), Vector3(1.0, 0.012, 1.0), Color("7a5a36"))
	var s := Voxels.SIZE
	for i in amount:
		var row := i % 4
		var x := -0.5 + s * (1 + row * 3) + s * dice.randi_range(0, 1)
		var z := -0.5 + s * dice.randi_range(0, 11)
		var tall := snappedf(dice.randf_range(low, high), s)
		var color := Color("cda544").darkened(dice.randf() * 0.18) if ears else Color("c9aa5c").darkened(dice.randf() * 0.2)
		_box(tool, Vector3(x, 0.0, z), Vector3(s * 0.8, tall, s * 0.8), color)
		if ears:
			_box(tool, Vector3(x - s * 0.35, tall - s * 1.0, z - s * 0.35), Vector3(s * 1.5, s * 3.2, s * 1.5), Color("e9c65a").darkened(dice.randf() * 0.12))
	return tool.commit()


func _box(tool: SurfaceTool, at: Vector3, size: Vector3, color: Color) -> void:
	for side: Array in [[Vector3.UP, Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)], [Vector3.RIGHT, Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
			[Vector3.LEFT, Vector3.ZERO, Vector3(0, 0, 1), Vector3(0, 1, 0)], [Vector3.BACK, Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)], [Vector3.FORWARD, Vector3.ZERO, Vector3(1, 0, 0), Vector3(0, 1, 0)]]:
		var a: Vector3 = at + side[1] * size
		var b: Vector3 = a + side[2] * size
		var c: Vector3 = b + side[3] * size
		var d: Vector3 = a + side[3] * size
		for p: Vector3 in [a, b, c, a, c, d]:
			tool.set_normal(Vector3.UP if side[0] == Vector3.UP else (side[0] + Vector3.UP).normalized())
			tool.set_color(color)
			tool.add_vertex(p)
