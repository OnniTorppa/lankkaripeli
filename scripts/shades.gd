extends Node3D
## Ehjien esteiden ja lattioiden varjot lohkoina ja yksinkertaistettuina malleina.
## Ilman tätä jokainen seinä piirrettäisiin varjoon voxeleina, mikä vei kaupungissa kolmanneksen ruudunpäivityksestä.
## Lohkojen ansiosta näkymän ulkopuolisia varjoja ei piirretä, ja muutos rakentaa vain oman lohkonsa.

const Prop := preload("res://scripts/prop.gd")
const Grid := preload("res://scripts/grid.gd")
const AREA := 10   # lohkon sivu ruutuina

var _state: Array = []
var _parts: Dictionary = {}   # lohko -> [MeshInstance3D, sisällön tunniste]


## roofs: tieto, joka vaihtuu kattojen piilotuksen muuttuessa.
func update(grid: Grid, roofs: Array) -> void:
	var now := [Prop.changes, grid.props.size(), grid.floors.size(), roofs]
	if now == _state or DisplayServer.get_name() == "headless":
		return
	_state = now
	var found := {}   # lohko -> [[paikka, varjomalli]]
	var marks := {}   # lohko -> tunniste
	for prop: Prop in grid.props.values() + grid.floors.values():
		var shade := prop.shade()
		prop.cast_own_shadow(shade.is_empty())
		if shade.is_empty() or not prop.node.visible:
			continue
		var at: Vector3 = prop.node.position
		var area := Vector2i(floori(at.x / AREA), floori(at.z / AREA))
		if not found.has(area):
			found[area] = []
			marks[area] = 0
		found[area].append([at, shade])
		marks[area] = hash([marks[area], at, prop.kind, prop.letter, prop.links, shade.size()])
	for area: Vector2i in _parts.keys():
		if not found.has(area):
			_parts[area][0].queue_free()
			_parts.erase(area)
	for area: Vector2i in found:
		if not _parts.has(area):
			var node := MeshInstance3D.new()
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			add_child(node)
			_parts[area] = [node, 0]
		if _parts[area][1] == marks[area]:
			continue
		_parts[area][1] = marks[area]
		var points := PackedVector3Array()
		for one: Array in found[area]:
			points.append_array(Transform3D(Basis.IDENTITY, one[0]) * one[1])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		var made := ArrayMesh.new()
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_parts[area][0].mesh = made
