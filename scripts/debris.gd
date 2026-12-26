extends MultiMeshInstance3D
## Irronneet voxelit: lentävät, pomppaavat ja jäävät maahan romuksi.
## Kaikki yhdessä MultiMeshissä. Kun raja tulee vastaan, vanhin romu korvataan.

const LIMIT := 3500
const GRAVITY := 14.0

const Prop := preload("res://scripts/prop.gd")

var grid: RefCounted  # lattiat, joille romu jää
var _next := 0
var _resting: Dictionary = {}  # indeksi -> tila, vain yläkerroksissa lepäävät
var _moving: Dictionary = {}  # indeksi -> {pos, vel, size, spin, basis}


func _ready() -> void:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	box.material = preload("res://scripts/voxels.gd").lit_material()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = box
	multimesh.instance_count = LIMIT
	multimesh.visible_instance_count = 0
	# Romua on koko kentällä, joten näkyvyysrajoja ei tarvitse laskea uudelleen.
	custom_aabb = AABB(Vector3(-20, -2, -20), Vector3(70, 20, 70))


func throw(at: Vector3, velocity: Vector3, color: Color, size: float) -> void:
	color.a = 1.0
	multimesh.set_instance_color(_next, color)
	_resting.erase(_next)
	_moving[_next] = {
		"pos": at, "vel": velocity, "size": size, "basis": Basis.IDENTITY,
		"axis": Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized(), "spin": randf_range(3.0, 12.0),
	}
	_place(_next)
	multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, _next + 1)
	_next = (_next + 1) % LIMIT


## voxels: Array[[maailman paikka, väri]]. Voxelit lentävät poispäin pisteestä origin.
func burst(voxels: Array, size: float, origin: Vector3, strength: float, limit := 260) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var keep := minf(1.0, float(limit) / maxi(1, voxels.size()))
	for voxel: Array in voxels:
		if randf() > keep:
			continue
		var away: Vector3 = voxel[0] - origin
		away = away.normalized() if away.length() > 0.01 else Vector3.UP
		var velocity := away * strength * randf_range(0.3, 1.0) + Vector3(randf() - 0.5, randf_range(0.6, 1.4), randf() - 0.5) * strength * 0.5
		throw(voxel[0], velocity, voxel[1], size * randf_range(0.8, 1.15))


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	for i: int in _moving.keys():
		var p: Dictionary = _moving[i]
		p["vel"].y -= GRAVITY * delta
		p["pos"] += p["vel"] * delta
		p["basis"] = Basis(p["axis"], p["spin"] * delta) * p["basis"]
		var floor_y: float = _ground_under(p["pos"]) + p["size"] / 2.0
		if p["pos"].y < floor_y:
			p["pos"].y = floor_y
			if absf(p["vel"].y) < 1.5:
				p["basis"] = Basis(Vector3.UP, randf() * PI)
				_place(i)
				if floor_y > 1.0:
					_resting[i] = p
				_moving.erase(i)
				continue
			p["vel"] = Vector3(p["vel"].x * 0.5, -p["vel"].y * 0.35, p["vel"].z * 0.5)
			p["spin"] *= 0.5
		_place(i)


## Yläkerroksen romu putoaa, jos lattia sen alta on hävinnyt.
func release() -> void:
	for i: int in _resting.keys():
		var p: Dictionary = _resting[i]
		if _ground_under(p["pos"]) < p["pos"].y - 0.5:
			p["vel"] = Vector3(randf() - 0.5, 0.0, randf() - 0.5)
			_moving[i] = p
			_resting.erase(i)


func _ground_under(at: Vector3) -> float:
	var level := floori((at.y + 0.3) / Prop.LEVEL_HEIGHT)
	while level > 0:
		if grid != null and grid.floors.has(Vector3i(floori(at.x), floori(at.z), level)):
			return level * Prop.LEVEL_HEIGHT
		level -= 1
	return 0.0


func _place(i: int) -> void:
	var p: Dictionary = _moving[i]
	multimesh.set_instance_transform(i, Transform3D(p["basis"].scaled(Vector3.ONE * p["size"]), p["pos"]))
