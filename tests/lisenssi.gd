extends SceneTree
## Kirjoittaa Godotin ja sen kirjastojen lisenssit tiedostoon, joka tulee pelipakettiin.
## Käyttö: godot --headless --path . --script res://tests/lisenssi.gd -- tiedosto


func _initialize() -> void:
	var out: PackedStringArray = [
		"This game uses Godot Engine %s, available under the following license:" % Engine.get_version_info()["string"],
		"", Engine.get_license_text().strip_edges(), "",
		"=".repeat(78), "THIRD-PARTY COMPONENTS IN GODOT ENGINE", "=".repeat(78)]
	for part: Dictionary in Engine.get_copyright_info():
		out.append("\n" + part["name"])
		for piece: Dictionary in part["parts"]:
			for owner: String in piece["copyright"]:
				out.append("  Copyright (c) " + owner)
			out.append("  License: " + piece["license"])
	out.append_array(["", "=".repeat(78), "LICENSE TEXTS", "=".repeat(78)])
	var texts := Engine.get_license_info()
	for id: String in texts:
		out.append_array(["", "--- %s ---" % id, "", String(texts[id]).strip_edges()])
	var file := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	file.store_string("\n".join(out).replace("\r", "").replace("\n", "\r\n") + "\r\n")
	file.close()
	print("LISENSSIT %d osaa, %d tekstiä" % [Engine.get_copyright_info().size(), texts.size()])
	quit()
