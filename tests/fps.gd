extends SceneTree
## Mittaa ruudunpäivityksen jokaisella kenttätyypillä: godot --path lankkaripeli --disable-vsync --script res://tests/fps.gd
const Battle := preload("res://scripts/battle.gd")
const Maps := preload("res://scripts/maps.gd")


func _initialize() -> void:
	for kind in Maps.KINDS:
		Battle.map_kind = kind
		Battle.map_seed = 11
		var t0 := Time.get_ticks_msec()
		change_scene_to_file("res://battle.tscn")
		await process_frame
		await process_frame
		var load_ms := Time.get_ticks_msec() - t0
		await create_timer(1.0).timeout
		var out := "%s: lataus %d ms" % [kind, load_ms]
		for view: Array in [["alku", 13.0], ["keskusta", 13.0], ["kaukaa", 24.0]]:
			if view[0] != "alku":
				current_scene._rig.focus(current_scene.enemies[0].position, true)
			current_scene._rig._distance = view[1]
			await create_timer(0.8).timeout
			var f0 := Engine.get_frames_drawn()
			var t1 := Time.get_ticks_msec()
			await create_timer(1.5).timeout
			out += ", %s %.0f fps" % [view[0], (Engine.get_frames_drawn() - f0) * 1000.0 / (Time.get_ticks_msec() - t1)]
		print(out)
	quit()