extends SceneTree
## Etsii piirron pullonkaulan: kytkee osia pois yksi kerrallaan.
func _initialize() -> void:
	change_scene_to_file("res://main.tscn")
	await create_timer(1.0).timeout
	await _measure("kaikki")
	root.msaa_3d = Viewport.MSAA_DISABLED
	await _measure("ei MSAA")
	root.msaa_3d = Viewport.MSAA_2X
	var lights := current_scene.find_children("*", "OmniLight3D", true, false)
	for l in lights: l.visible = false
	await _measure("ei lyhtyjä")
	for l in lights: l.visible = true
	var sun: DirectionalLight3D = current_scene.find_children("*", "DirectionalLight3D", true, false)[0]
	sun.shadow_enabled = false
	await _measure("ei varjoja")
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	await _measure("yksi varjotaso")
	root.scaling_3d_scale = 0.75
	await _measure("+ 3D-tarkkuus 75 %")
	root.msaa_3d = Viewport.MSAA_DISABLED
	await _measure("+ ei MSAA")
	print("kolmioita ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " piirtokutsuja ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()

func _measure(what: String) -> void:
	await create_timer(0.3).timeout
	var f := Engine.get_frames_drawn()
	var t := Time.get_ticks_msec()
	await create_timer(1.5).timeout
	print("%s: %.0f FPS" % [what, (Engine.get_frames_drawn() - f) * 1000.0 / (Time.get_ticks_msec() - t)])