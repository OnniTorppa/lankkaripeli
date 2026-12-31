extends MultiMeshInstance3D

signal changed

## Piirtää reunoistaan hehkuvia ruutuja maan päälle (liikealue, reitti, kohde).

const Prop := preload("res://scripts/prop.gd")
const SHADER := "
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
void fragment() {
	vec2 d = abs(UV - 0.5) * 2.0;
	float edge = max(d.x, d.y);
	float glow = smoothstep(0.35, 1.0, edge);
	float line = step(0.92, edge);
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * (1.0 + line * 0.6);
	ALPHA = COLOR.a * clamp(0.22 + 0.55 * glow + 0.5 * line, 0.0, 1.0);
}
"


var shown := Callable()          # palauttaa false ruuduille, joita ei piirretä (piilotettu kerros)
var _tiles: Dictionary = {}


func _init(tile_size: float, height: float) -> void:
	var shader := Shader.new()
	shader.code = SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * tile_size
	plane.material = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = plane
	position.y = height
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## tiles: Vector3i -> Color
func show_tiles(tiles: Dictionary) -> void:
	_tiles = tiles
	changed.emit()
	refresh()


## Piirtää samat ruudut uudelleen, kun kerroksia on piilotettu tai näytetty.
func refresh() -> void:
	var cells: Array = _tiles.keys()
	if shown.is_valid():
		cells = cells.filter(shown)
	multimesh.instance_count = cells.size()
	var i := 0
	for c: Vector3i in cells:
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(c.x + 0.5, c.z * Prop.LEVEL_HEIGHT, c.y + 0.5)))
		multimesh.set_instance_color(i, _tiles[c])
		i += 1
