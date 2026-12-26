extends MeshInstance3D
## Kaikkien ehjien esteiden ja lattioiden varjot yhtenä piirtokutsuna ja yksinkertaistettuina malleina.
## Ilman tätä jokainen seinä piirrettäisiin varjoon voxeleina, mikä vei kaupungissa kolmanneksen ruudunpäivityksestä.

const Prop := preload("res://scripts/prop.gd")
const Grid := preload("res://scripts/grid.gd")

var _state: Array = []


func _init() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


## roofs: tieto, joka vaihtuu kattojen piilotuksen muuttuessa.
func update(grid: Grid, roofs: Array) -> void:
	var now := [Prop.changes, grid.props.size(), grid.floors.size(), roofs]
	if now == _state or DisplayServer.get_name() == "headless":
		return
	_state = now
	var points := PackedVector3Array()
	for prop: Prop in grid.props.values() + grid.floors.values():
		var shade := prop.shade()
		prop.cast_own_shadow(shade.is_empty())
		if not shade.is_empty() and prop.node.visible:
			points.append_array(Transform3D(Basis.IDENTITY, prop.node.position) * shade)
	var made := ArrayMesh.new()
	if not points.is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = made
