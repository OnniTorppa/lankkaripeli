extends SceneTree
## Mittaa raskaimpien laskujen keston millisekunteina.
const EnemyAI := preload("res://scripts/enemy_ai.gd")
func _initialize() -> void:
	var t := Time.get_ticks_usec()
	change_scene_to_file("res://battle.tscn")
	await process_frame
	await process_frame
	print("lataus %.0f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	var b := current_scene
	for round_number in 2:
		for e in b.enemies:
			t = Time.get_ticks_usec()
			EnemyAI.best_path(b.grid, e, b.player.cell, {})
			print("vihollisen päätös %.0f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	t = Time.get_ticks_usec()
	b.grid.flood(b.player.cell, INF, true)
	print("koko kentän reitit %.0f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	var prop = b.grid.props.values().filter(func(p) -> bool: return p.kind == "W")[0]
	prop.damage(200)
	t = Time.get_ticks_usec()
	prop.carve(Vector3(prop.cell.x + 0.5, 0.8, prop.cell.y + 1.0))
	print("seinän rikkominen %.0f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	t = Time.get_ticks_usec()
	b._ground.crater(Vector2i(6, 6), 1.5)
	print("kuoppa %.0f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	t = Time.get_ticks_usec()
	b.grid.unsupported()
	print("tukien tarkistus %.1f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	t = Time.get_ticks_usec()
	b._update_roofs()
	print("kattojen piilotus %.2f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	quit()