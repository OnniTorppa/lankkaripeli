extends MultiMeshInstance3D
## Heittokaari pieninä kuutioina kädestä kohteeseen. Heitetty esine lentää samaa rataa.

const HEIGHT := 1.5
const DOTS := 18
const SIZE := 0.09

var _material := StandardMaterial3D.new()


func _init() -> void:
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.disable_fog = true
	_material.no_depth_test = true   # kaari näkyy myös esteiden takaa
	_material.render_priority = 1
	var box := BoxMesh.new()
	box.size = Vector3.ONE * SIZE
	box.material = _material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = box
	multimesh.instance_count = DOTS
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()


## Radan piste, t = 0..1.
static func point(from: Vector3, to: Vector3, t: float) -> Vector3:
	return from.lerp(to, t) + Vector3(0, sin(t * PI) * HEIGHT, 0)


func color() -> Color:
	return _material.albedo_color


func show_arc(from: Vector3, to: Vector3, tint: Color) -> void:
	_material.albedo_color = tint
	for i in DOTS:
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, point(from, to, (i + 1.0) / DOTS)))
	show()
