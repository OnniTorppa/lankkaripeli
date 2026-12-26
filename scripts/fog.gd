extends Node3D
## Sumu näköetäisyyden takana: kaksi läpikuultavaa tasoa, joista talojen ääriviivat nousevat esiin.
## Etäisyys lasketaan varjostimessa, joten sumu ei maksa mitään ruudukossa.

const LAYERS := [[0.35, 0.42], [1.7, 0.36]]   # [korkeus, peitto]
const SHADER := "
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, fog_disabled;
uniform vec3 eyes[12];
uniform int count = 1;
uniform vec3 tint : source_color = vec3(0.8);
uniform float density = 0.4;
varying vec2 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	float over = 1000.0;
	for (int i = 0; i < count; i++) { over = min(over, distance(at, eyes[i].xy) - eyes[i].z); }
	ALBEDO = tint;
	ALPHA = density * smoothstep(0.0, 2.6, over);
}
"

var _materials: Array[ShaderMaterial] = []


func setup(size: Vector2i) -> void:
	var shader := Shader.new()
	shader.code = SHADER
	for layer: Array in LAYERS:
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("density", layer[1])
		var plane := PlaneMesh.new()
		plane.size = Vector2(size) + Vector2(90, 90)
		plane.material = material
		var node := MeshInstance3D.new()
		node.mesh = plane
		node.position = Vector3(size.x / 2.0, layer[0], size.y / 2.0)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_materials.append(material)


## eyes: [[paikka, näköetäisyys], ...], enintään 12: hahmot ja yöllä lyhdyt.
func look(eyes: Array, tint: Color) -> void:
	var list := PackedVector3Array()
	for i in 12:
		var eye: Array = eyes[mini(i, eyes.size() - 1)]
		list.append(Vector3(eye[0].x, eye[0].z, float(eye[1]) + 0.5))
	for material in _materials:
		material.set_shader_parameter("eyes", list)
		material.set_shader_parameter("count", mini(12, eyes.size()))
		material.set_shader_parameter("tint", tint)