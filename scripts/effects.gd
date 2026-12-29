extends Node3D
## Luodinjäljet, tekstit, savu ja räjähdykset. Ei vaikuta sääntöihin.


const Lang := preload("res://scripts/lang.gd")

func tracer(from: Vector3, to: Vector3) -> void:
	smoke(from, 5, 0.6)
	if from.distance_to(to) < 0.1:
		return
	var box := BoxMesh.new()
	box.size = Vector3(0.05, 0.05, from.distance_to(to))
	box.material = _glow(Color("fff0c8"))
	var node := MeshInstance3D.new()
	node.mesh = box
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.look_at_from_position((from + to) / 2.0, to)
	_free_after(node, 0.12)
	_flash(from, Color("ffb070"), 4.0, 3.0, 0.12)


func text(at: Vector3, message: String, color: Color) -> void:
	var label := Label3D.new()
	label.text = Lang.t(message)
	label.modulate = color
	label.font_size = 64
	label.outline_size = 18
	label.outline_modulate = Color("20140c")
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 2
	label.outline_render_priority = 1
	label.position = at + Vector3(0, 1.4, 0)
	add_child(label)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y + 1.3, 1.5)
	tween.tween_callback(label.queue_free)


## Pulleat ruudinsavupilvet.
func smoke(at: Vector3, amount: int, spread: float) -> void:
	var ball := SphereMesh.new()
	ball.radius = 0.16
	ball.height = 0.32
	ball.radial_segments = 7
	ball.rings = 4
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("e4dccb")
	material.roughness = 1.0
	ball.material = material
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 0.5))
	shrink.add_point(Vector2(0.25, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	var particles := CPUParticles3D.new()
	particles.mesh = ball
	particles.amount = amount
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.lifetime = 1.1
	particles.direction = Vector3.UP
	particles.spread = 120.0
	particles.gravity = Vector3(0, 0.6, 0)
	particles.damping_min = 1.5
	particles.damping_max = 3.0
	particles.initial_velocity_min = spread
	particles.initial_velocity_max = spread * 2.5
	particles.scale_amount_min = 0.6
	particles.scale_amount_max = 1.5 + spread * 0.3
	particles.scale_amount_curve = shrink
	particles.position = at
	add_child(particles)
	particles.emitting = true
	_free_after(particles, 1.4)


## Viipyvä pilvi ruutujen päällä: savu tai liekit. Poista kutsumalla queue_free.
func cloud(places: Array, color: Color, height: float, size := 0.5, amount := 4) -> Node3D:
	var box := BoxMesh.new()
	box.size = Vector3.ONE * size
	box.material = _glow(Color.WHITE)
	box.material.vertex_color_use_as_albedo = true
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_colors = true
	mesh.mesh = box
	mesh.instance_count = places.size() * amount
	for i in mesh.instance_count:
		var at: Vector3 = places[i / amount] + Vector3(randf() - 0.5, 0.0, randf() - 0.5) * 0.9 + Vector3(0, 0.2 + randf() * height, 0)
		mesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (0.7 + randf() * 0.9)), at))
		mesh.set_instance_color(i, color.lightened(randf() * 0.25))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var tween := node.create_tween().set_loops()
	tween.tween_property(node, "position:y", 0.12, 0.6).set_trans(Tween.TRANS_SINE)
	tween.tween_property(node, "position:y", 0.0, 0.6).set_trans(Tween.TRANS_SINE)
	return node


## size: 1 = TNT, ruutitynnyri on isompi.
func explosion(at: Vector3, size := 1.0) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 1.5
	sphere.height = 3.0
	sphere.radial_segments = 12
	sphere.rings = 6
	sphere.material = _glow(Color(1.0, 0.62, 0.45, 0.85))
	var node := MeshInstance3D.new()
	node.mesh = sphere
	node.position = at
	node.scale = Vector3.ONE * 0.2
	add_child(node)
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector3.ONE * size, 0.12)
	tween.tween_property(node, "transparency", 1.0, 0.2)
	tween.tween_callback(node.queue_free)
	smoke(at, roundi(34 * size), 2.2 * size)
	_flash(at + Vector3(0, 1, 0), Color("ff8a50"), 12.0 * size, 8.0, 0.45)


func _flash(at: Vector3, color: Color, reach: float, energy: float, seconds: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.omni_range = reach
	light.light_energy = energy
	add_child(light)
	var tween := light.create_tween()
	tween.tween_property(light, "light_energy", 0.0, seconds)
	tween.tween_callback(light.queue_free)


func _glow(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	return material


func _free_after(node: Node, seconds: float) -> void:
	var tween := node.create_tween()
	tween.tween_interval(seconds)
	tween.tween_callback(node.queue_free)
