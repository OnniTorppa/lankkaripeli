extends SceneTree
## Aja tests/aja.ps1, tai yksi osa: godot --path lankkaripeli --script res://tests/test.gd -- grid|combat|battle|sim [kuvakansio]
## battle käyttää oikeita hiiri- ja näppäintapahtumia, sim pelaa kokonaisia taisteluita botilla.

const Grid := preload("res://scripts/grid.gd")
const Prop := preload("res://scripts/prop.gd")
const Combat := preload("res://scripts/combat.gd")
const EnemyAI := preload("res://scripts/enemy_ai.gd")
const Unit := preload("res://scripts/unit.gd")
const Battle := preload("res://scripts/battle.gd")
const Rules := preload("res://scripts/rules.gd")
const Voxels := preload("res://scripts/voxels.gd")
const Maps := preload("res://scripts/maps.gd")
const World := preload("res://scripts/world.gd")
const Campaign := preload("res://scripts/campaign.gd")
const PauseMenu := preload("res://scripts/pause.gd")
const Cart := preload("res://scripts/cart.gd")
const Notebook := preload("res://scripts/notebook.gd")
const Facts := preload("res://scripts/facts.gd")
const Sundial := preload("res://scripts/sundial.gd")
const Foes := preload("res://scripts/foes.gd")
const Ui := preload("res://scripts/ui.gd")
const Pals := preload("res://scripts/pals.gd")
const Daily := preload("res://scripts/daily.gd")
const Carving := preload("res://scripts/carving.gd")
const Looks := preload("res://scripts/looks.gd")
const Sounds := preload("res://scripts/sounds.gd")
const Graveyard := preload("res://scripts/graveyard.gd")

const Lang := preload("res://scripts/lang.gd")
const Residents := preload("res://scripts/residents.gd")
const Night := preload("res://scripts/night.gd")
const Town := preload("res://scripts/town.gd")

const SIM_SECONDS := 30

var _failures := 0
var _finnish := {}
var _measuring := ""
var _mouse := Vector2.ZERO


func _initialize() -> void:
	Campaign.plenty = true   # panokset lasketaan vain osassa "ammo"
	_watchdog()
	_run()


## Lopettaa jumiin jääneen testin, esim. skriptivirheen jälkeen.
func _watchdog() -> void:
	# Kaikki tehtävätyypit peräkkäin vievät kuormitetulla koneella yli minuutin.
	await create_timer((120.0 if OS.get_cmdline_user_args()[0] in ["boss", "boss2", "guards", "horse", "maps", "maps2", "report", "town"] else 70.0) * maxf(1.0, float(OS.get_environment("TESTI_HIDAS"))), true, false, true).timeout
	print("VIRHE aikakatkaisu")
	quit(1)


func _run() -> void:
	var part := OS.get_cmdline_user_args()[0]
	# Testit eivät saa koskaan koskea pelaajan omaan tallennukseen tai hautausmaahan.
	Campaign.save_path = "user://testi_%d.json" % OS.get_process_id()
	Campaign.grave_path = "user://testihaudat_%d.json" % OS.get_process_id()
	# Keskeytetty testi on voinut jättää samannumeroisen prosessin tiedostot.
	for old: String in [Campaign.save_path, Campaign.grave_path, Campaign.nemesis_path(), Campaign.prologue_path()]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(old))
	if part in ["battle", "camp", "town", "arms", "graves", "foes", "craft", "boss", "boss2", "allies", "board"]:
		Rules.section("injury")["chance"] = 0.0   # vammat testataan erikseen
		Rules.section("injury")["limb_chance"] = 0.0
	if part.begins_with("hard"):
		Rules.section("campaign")["practice_difficulty"] = 3   # kolme pääkalloa
	if part != "elite":   # muut osat tarvitsevat tavalliset kentät, stress arpoo eliitit itse
		Rules.section("elite")["chance"] = 0.0
		Rules.section("named")["chance"] = {}
	Battle.map_kind = {"battle": "test", "arms": "test", "foes": "test", "smart": "test", "craft": "test", "camp": "bandit_camp"}.get(part, "")
	if OS.has_environment("TESTI_KIELI"):   # mikä tahansa osa englanniksi: listaa ruudulla näkyneet suomenkieliset tekstit
		Lang.use("en", false)
		_seen_words()
	Campaign.whole = not ["parts", "stress", "rail", "sim", "world"].any(func(p: String) -> bool: return part.begins_with(p))   # osat sotkisivat muita testejä
	match part:
		"lang": await _test_lang()
		"flags": await _test_flags()
		"clinic": await _test_clinic()
		"grid":
			_test_grid()
			_test_levels()
		"combat":
			_test_combat()
			_test_prone()
			_test_weapons()
			_test_ai()
		"battle": await _test_battle()
		"arms": await _test_arms()
		"graves": await _test_graves()
		"foes": await _test_foes()
		"smart": await _test_smart()
		"craft": await _test_craft()
		"boss": await _test_goals()
		"boss2": await _test_boss()
		"allies": await _test_allies()
		"maps": _test_maps(1)
		"maps2": _test_maps(500)
		"campaign": _test_campaign()
		"saves": await _test_saves()
		"edges": await _test_edges()
		"report": await _test_report()
		"horse": await _test_horse()
		"guards": await _test_guards()
		"nemesis": await _test_nemesis()
		"chain": await _test_chain()
		"board": await _test_board()
		"elite": await _test_elite()
		"nature": await _test_nature()
		"plots": await _test_plots()
		"prologue": await _test_prologue()
		"home": await _test_home()
		"wounds": await _test_wounds()
		"return": await _test_return()
		"surprise": await _test_surprise()
		"sneak": await _test_sneak()
		"eyes": await _test_eyes()
		"cows": await _test_cows()
		"fields": await _test_fields()
		"errands": await _test_errands()
		"treasure": await _test_treasure()
		"fire": await _test_fire()
		"fire2": await _test_fire2()
		"aflame": await _test_aflame()
		"easy": await _test_easy()
		"cross": await _test_crosses()
		"train": await _test_train()
		"daily": await _test_daily()
		"fixes": await _test_fixes()
		"betray": await _test_betray()
		"leave": await _test_leave()
		"quit": await _test_quit()
		"esc": await _test_esc()
		"music": await _test_music()
		"breach": await _test_breach()
		"doors": await _test_doors()
		"world": await _test_world()
		"pair": await _test_pair()
		"net": await _test_net()
		"jobs": await _test_jobs()
		"net_guest": await _net_guest()
		"twin", "twin2": await _test_twin(part)
		"limbs": await _test_limbs()
		"limbs2": await _test_limb_looks()
		"hills": await _test_hills()
		"parts": await _test_parts()
		"forest": await _test_forest()
		"ammo": await _test_ammo()
		"slots": await _test_slots()
		"looks": await _test_looks()
		"town": await _test_town()
		"camp": await _test_camp()
		_ when part.begins_with("skull"): await _measure(part)
		_ when part.begins_with("rail"): await _stress(int(part.trim_prefix("rail")))
		_ when part.begins_with("stress"): await _stress(int(part.trim_prefix("stress")))
		_: await _simulate(int(part.trim_prefix("sim").trim_prefix("hard")) * 1000)
	for text: String in _finnish:
		print("SUOMEA: ", text.c_escape())
	print("TULOS %s: %s" % [part, "KAIKKI OK" if _failures == 0 else "%d VIRHETTÄ" % _failures])
	for path: String in [Campaign.save_path, Campaign.grave_path, Campaign.nemesis_path()]:
		if path.contains("testi") and FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	quit(_failures)


## Kerää näkyvät tekstit, joissa on suomenkielinen sana käännöstiedoston mukaan.
func _seen_words() -> void:
	var split := RegEx.create_from_string("[A-Za-zÄÖÅäöå]{3,}")
	var known := {}
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Lang.PATH))
	for text: String in words:
		for hit in split.search_all(text):
			known[hit.get_string().to_lower()] = true
	for text: String in words.values() + Rules.all_names("men") + Rules.all_names("women") + Rules.all_names("last") + ["One Last Bounty Kieli Suomi TNT paketti"]:
		for hit in split.search_all(text):
			known.erase(hit.get_string().to_lower())
	var old := {}
	while true:
		await process_frame
		for kind: String in ["Label", "Button", "Label3D"]:
			for node: Node in root.find_children("*", kind, true, false):
				var text: String = node.text
				if old.has(text):
					continue
				old[text] = true
				if split.search_all(text).any(func(hit: RegExMatch) -> bool: return known.has(hit.get_string().to_lower())):
					_finnish[text] = true


## Kohta 153: lääkärin kauppa ja kärry, uudet tavarat, varastojen täydennys ja vanha tallennus.
func _test_clinic() -> void:
	Engine.time_scale = 4.0
	Campaign.save_path = "user://testi_%d.json" % OS.get_process_id()
	Campaign.start(false, {"last": "Lehto"})
	var s := Campaign.state
	var shop := Rules.section("shop")
	_check(shop.keys().all(func(id: String) -> bool: return Campaign.in_stock(id) == int(shop[id]["stock"])) and not ["plate", "ap", "slug", "nail"].any(func(id: String) -> bool: return shop.has(id)), "varastot alkavat täysinä, valmistettavia ei myydä")
	s["money"] = 5000
	_check(Campaign.buy_item("smoke") and not Campaign.buy_item("smoke") and Campaign.buy_item("fire") and s["smoke"] == 1 and s["fire"] == 1 and s["money"] == 4925, "savupommi ja polttopullo ilman perkkiä")
	_check(Campaign.refill_in("smoke") == 3 and Campaign.refill_in("fire") == 4 and Campaign.refill_in("tnt") == 0, "täydennys alkaa ostosta")
	s["smoke"] = 0   # tilaa muille heitettäville
	s["fire"] = 0
	# Uusi osto ei siirrä päivää
	Campaign.buy_item("tnt")
	Campaign._next_day()
	Campaign.buy_item("tnt")
	_check(Campaign.in_stock("tnt") == 1 and Campaign.refill_in("tnt") == 1 and Campaign.in_stock("smoke") == 0, "toinen osto ei siirrä täydennystä")
	Campaign.save()
	_check(Campaign.resume() and Campaign.in_stock("tnt") == 1 and Campaign.refill_in("smoke") == 2, "lataus ei täytä varastoa")
	s = Campaign.state
	Campaign._next_day()
	_check(Campaign.in_stock("tnt") == 3 and Campaign.in_stock("smoke") == 0, "TNT täydentyi kahdessa päivässä")
	Campaign._next_day()
	_check(Campaign.in_stock("smoke") == 1 and Campaign.in_stock("fire") == 0, "savupommi täydentyi kolmessa")
	Campaign._next_day()
	_check(Campaign.in_stock("fire") == 1 and s["refill"].is_empty(), "polttopullo täydentyi neljässä")
	# Myynti takaisin
	_check(Campaign.resale("shop", "kits") == 35 and Campaign.resale("shop", "smoke") == 8 and Campaign.resale("shop", "fire") == 13 and Campaign.resale("shop", "bandages") == 12, "valmistettavista ei saa puolta hintaa")
	Campaign.buy_item("fire")
	Campaign.sell_item("fire")
	_check(Campaign.in_stock("fire") == 1 and Campaign.refill_in("fire") == 0, "takaisin myyty täyttää varaston")
	# Kanta-asiakas kaksinkertaistaa määrän
	var perks: Array = s["perks"]
	s["perks"] = ["maine", "kanta"]
	_check(Campaign.full_stock("kits") == 2 * int(shop["kits"]["stock"]) and Campaign.refill_in("kits") == 1, "kanta-asiakas: kaksinkertainen varasto seuraavana päivänä")
	s["perks"] = perks
	# Vanha tallennus ilman uusia tavaroita
	Campaign.save()
	var old: Dictionary = JSON.parse_string(JSON.stringify(s))
	old.erase("refill")
	old["stock"] = {"bandages": 0, "cloth": 1, "powder": 4, "iron": 2, "alcohol": 1}
	_write_save(old)
	_check(Campaign.resume() and Campaign.in_stock("kits") == 1 and Campaign.in_stock("tnt") == 3 and Campaign.in_stock("smoke") == 1 and Campaign.in_stock("bandages") == 0 and Campaign.refill_in("bandages") == 1, "vanha tallennus saa uudet tavarat")
	Campaign._next_day()
	_check(Campaign.in_stock("bandages") == 2 and Campaign.in_stock("cloth") == 4, "vanhan tallennuksen vajaat täyttyvät yöllä")

	# Lääkärin kärry
	s = Campaign.state
	s["money"] = 3000
	s["bandages"] = 0
	s["kits"] = 0
	s["injuries"] = ["kasi", "kasi", "leuka", "vatsa"]
	var pal := Pals.roll(Campaign._dice())
	pal["hp"] = 20
	pal["injuries"] = ["silma"]
	s["pals"] = [pal]
	s["town_seen"] = true
	Campaign.save()
	change_scene_to_file("res://town.tscn")
	await _until(func() -> bool: return current_scene != null and current_scene.get("_places") != null and current_scene._player != null)
	await _wait(0.5)
	var town: Node = current_scene
	town.open("doctor")
	var cart: Object = town._cart("doctor")
	var price := Campaign.doctor_price()
	_check(cart.add("wound", "kasi") and cart.add("wound", "kasi") and not cart.add("wound", "kasi") and cart.add("wound", "leuka") and not cart.add("wound", "leuka"), "jokainen vamma kärryyn kerran")
	_check(cart.add("item", "kits") and cart.why_not("item", "kits") != "" and cart.add("item", "bandages") and cart.add("pal_wound", "silma", 0) and not cart.add("pal_wound", "silma", 0) and cart.add("care", "care", 0) and not cart.add("care", "care", 0), "tavarat ja toveri samaan kärryyn")
	var sum: int = price * 4 + Pals.treat_price() + Campaign.cost(200) + Campaign.cost(25)
	_check(cart.total() == sum and s["money"] == 3000 and s["injuries"].size() == 4, "mikään ei muutu ennen maksua: %d $" % sum)
	town.open("doctor")
	await _wait(0.4)
	_check(town._root.get_global_rect().encloses(town._panel.get_child(0).get_global_rect()), "lääkärin ikkuna mahtuu")
	await _shot("153_laakari")
	town.open("cart:doctor")
	await _wait(0.4)
	await _shot("153_karry")
	town._checkout("doctor")
	_check(s["money"] == 3000 - sum and s["injuries"] == ["vatsa"] and s["kits"] == 1 and s["bandages"] == 1 and pal_ok(s["pals"][0]) and cart.lines.is_empty(), "maksu parantaa ja ostaa kerralla, rahaa %d" % s["money"])
	# Vika 56: hoito kärryyn ennen vammaa
	s["pals"][0]["hp"] = 20
	s["pals"][0]["injuries"] = ["vatsa"]
	_check(cart.add("care", "care", 0) and cart.add("pal_wound", "vatsa", 0) and cart.pay() and s["pals"][0]["injuries"].is_empty() and int(s["pals"][0]["hp"]) == Pals.max_hp(s["pals"][0]), "toveri paranee täysiin, vaikka hoito on kärryssä ennen vammaa: %d" % int(s["pals"][0]["hp"]))
	# Oma leikkaussarja vie vamman kärrystä
	cart.add("wound", "vatsa")
	cart.add("sell_item", "kits")
	cart.add("item", "bandages")
	town._do("doctor", Campaign.use_kit.bind("vatsa"), "")
	_check(s["injuries"].is_empty() and cart.lines.size() == 1 and cart.pay() and s["bandages"] == 2, "itse hoidettu vamma ja käytetty sarja poistuvat kärrystä")
	town.open("doctor")
	await _wait(0.4)
	_check(town._panel.find_children("*", "Label", true, false).any(func(x: Label) -> bool: return x.text == "Olet terve.") and Campaign.refill_in("kits") == 6, "terveelle näkyy Olet terve, sarja täydentyy 6 päivässä")
	await _shot("153_terve")
	town.open("store")
	await _wait(0.4)
	_check(town._root.get_global_rect().encloses(town._panel.get_child(0).get_global_rect()), "kaupan ikkuna mahtuu")
	await _shot("153_kauppa")
	town.close()
	# Kaikki vammat: kuvat ja vieritys
	s["injuries"] = Rules.section("injuries").keys()
	s["kits"] = 1
	town.open("doctor")
	await _wait(0.6)
	_check(town._root.get_global_rect().encloses(town._panel.get_child(0).get_global_rect()), "lääkärin ikkuna mahtuu, vammoja %d" % s["injuries"].size())
	await _shot("153_vammat")
	for scroll: ScrollContainer in town._panel.find_children("*", "ScrollContainer", true, false):
		scroll.scroll_vertical = 480
	await _wait(0.3)
	await _shot("153_vammat2")
	town._cart("doctor").add("wound", "palo")
	town.open("doctor")
	await _wait(0.4)
	_check(town._panel.find_children("*", "ScrollContainer", true, false)[0].scroll_vertical == 480 or DisplayServer.get_name() == "headless", "lista pysyy paikallaan ostoksen jälkeen")
	town.close()


static func pal_ok(pal: Dictionary) -> bool:
	return pal["injuries"].is_empty() and int(pal["hp"]) >= Pals.max_hp(pal) - 1


## Kohta 154: liput kielten vieressä ja englanti oletuksena. Testit alkavat silti suomeksi.
func _test_flags() -> void:
	var Settings := preload("res://scripts/settings.gd")
	_check(Settings.locked() and not Lang.english() and Lang.current == "fi", "testit ovat suomeksi")
	_check(Lang.FIRST == "en", "uusi pelaaja aloittaa englanniksi")
	for id: String in ["sv", "", "EN"]:
		Lang.use(id, false)
		_check(Lang.current == "en", "tuntematon kieli '%s' on englanti" % id)
	Lang.use("fi", false)
	change_scene_to_file("res://main.tscn")
	await _until(func() -> bool: return current_scene != null and current_scene.has_method("show_main"))
	var press := func(home: Node, words: String) -> Button:
		var found := home.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.text == words and not x.is_queued_for_deletion() and x.is_visible_in_tree())
		return found[-1] if not found.is_empty() else null
	var pictures := []
	for words: String in ["Kieli: Suomi", "Language: English"]:
		await _wait(0.4)
		var knob: Button = press.call(current_scene, words)
		_check(knob != null, "valikossa on nappi %s" % words)
		var flag: TextureRect = knob.get_node("Flag")
		pictures.append(flag.texture.get_image().get_data())
		_check(knob.get_global_rect().encloses(flag.get_global_rect()), "lippu mahtuu nappiin")
		await _shot("154_valikko_%d" % pictures.size())
		knob.pressed.emit()
	_check(Lang.current == "fi" and pictures[0] != pictures[1], "lippu vaihtuu kielen mukana")
	Campaign.save_path = "user://testi_%d.json" % OS.get_process_id()
	Campaign.start(false, {"first": "Bob", "last": "", "woman": false})
	change_scene_to_file("res://town.tscn")
	await _until(func() -> bool: return current_scene != null and current_scene.has_method("go_to"))
	await _wait(0.4)
	current_scene._book("last")
	await _until(func() -> bool: return current_scene._panel is Notebook)
	var book: Notebook = current_scene._panel
	book.turn_to("last")
	for words: String in ["Kieli: Suomi", "Language: English"]:
		await _wait(0.3)
		var knob: Button = press.call(book, words)
		_check(knob != null and knob.get_global_rect().encloses(knob.get_node("Flag").get_global_rect()), "muistikirjassa %s ja lippu" % words)
		await _shot("154_kirja_%s" % Lang.current)
		knob.pressed.emit()


## Kohta 113: jokaisella tekstillä on käännös ja samat muuttuvat osat. Kaataa testin vain, kun englannin voi valita.
func _test_lang() -> void:
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Lang.PATH))
	var texts := {}
	var call := RegEx.create_from_string("Lang\\.[tf]\\(\"((?:[^\"\\\\]|\\\\.)*)\"")
	for file in DirAccess.get_files_at("res://scripts"):
		if file.ends_with(".gd") and file != "lang.gd":
			for hit in call.search_all(FileAccess.get_file_as_string("res://scripts/" + file)):
				texts[hit.get_string(1).c_unescape().strip_edges()] = file
	var gather := func(value: Variant, me: Callable, key: String) -> void:
		if value is Dictionary:
			for id: String in value:
				me.call(value[id], me, id)
		elif value is Array:
			for one: Variant in value:
				me.call(one, me, key)
		elif value is String and key in ["name", "text", "goal", "label", "act", "unit", "end", "petty"]:
			texts[value.strip_edges()] = "rules.json"
	gather.call(Rules.all(), gather, "")
	for value: Variant in Maps.NAMES.values() + Town.PLACES.values() + Campaign.PLACES + Graveyard.EPITAPHS.values() + Graveyard.CAUSES.values() + Cart.JOBS.values() + Notebook.TREES.values() + Looks.CHOICES.values().map(func(kinds: Dictionary) -> Array: return kinds.values()) + [Looks.HAIR_MEN.values(), Looks.HAIR_WOMEN.values()]:
		for text: String in (value if value is Array else [value]):
			texts[text.strip_edges()] = "vakio"
	var letters := RegEx.create_from_string("[A-Za-zÄÖäö]{2,}")
	var spot := RegEx.create_from_string("%[+0-9.]*[sdf%]")
	var missing: Array = texts.keys().filter(func(text: String) -> bool: return letters.search(spot.sub(text, "", true)) != null and not words.has(text) and Lang.NAMES.values().find(text) < 0)
	var specs := func(text: String) -> Array: return spot.search_all(text).map(func(hit: RegExMatch) -> String: return hit.get_string())
	var wrong: Array = words.keys().filter(func(text: String) -> bool: return "%s" in text + words[text] or "%d" in text + words[text]).filter(func(text: String) -> bool: return specs.call(text) != specs.call(words[text]) and texts.has(text))
	for text: String in missing:
		print("PUUTTUU %s: %s" % [texts[text], text.c_escape()])
	for text: String in wrong:
		print("OSAT: %s -> %s" % [text.c_escape(), words[text].c_escape()])
	var on := "en" in Lang.options()
	_check(texts.size() > 1000, "tekstejä löytyi %d" % texts.size())
	_check(not on or missing.is_empty(), "käännöksiä puuttuu %d" % missing.size())
	_check(not on or wrong.is_empty(), "väärät muuttuvat osat %d" % wrong.size())

	_names(words)
	_check(Lang.t("Kauppa") == "Kauppa" and Lang.f("%d ruutua", 3) == "3 ruutua", "suomi on oletus")
	var old: Array = Rules.all()["languages"]
	Rules.all()["languages"] = ["fi", "en"]
	Lang.use("en", false)
	_check(Lang.t("Kauppa") == "Store" and Lang.t("revolveri") == "revolver" and Lang.t("\nSaalis: ") == "\nLoot: ", "englanti, pienet kirjaimet ja reunat")
	_check(Lang.t("Revolveri II  1k") == "Revolver II  1h" and Lang.t("Revolveri, Haulikko") == "Revolver, Shotgun", "tasot ja luettelot: %s" % Lang.t("Revolveri II  1k"))
	_check(Lang.f("Vaatii %d toimintoa", 1) == "Needs 1 action" and Lang.f("Vaatii %d toimintoa", 2) == "Needs 2 actions", "yksikkö ja monikko")
	_check(Lang.t("Eipä ole käännetty") == "Eipä ole käännetty" and Lang.f("%s kuoli", "Bob Virtanen") == "Bob Virtanen died", "puuttuva teksti ja nimet pysyvät")
	Campaign.start(false, {"first": "Bob", "last": "", "woman": false})
	Campaign.tell("Valmistui: %s", ["talo"])
	Campaign.save()
	var saved := FileAccess.get_file_as_string(Campaign.save_path)
	_check("Valmistui: talo" in saved and not "Finished" in saved, "tallennuksessa on suomi")
	_check(Campaign.notice() == "Finished: house" and not Campaign.state.has("notice"), "ilmoitus englanniksi")
	Campaign.state["notice"] = "vanha teksti"
	_check(Campaign.notice() == "vanha teksti", "vanhan tallennuksen ilmoitus")
	Rules.all()["languages"] = ["fi"]
	Lang.use("en", false)
	_check(Lang.t("Kauppa") == "Kauppa", "kytkin pois: peli on suomeksi, vaikka englanti olisi valittu")
	Rules.all()["languages"] = old


## Kohta 116: nimiä monesta maasta
func _names(words: Dictionary) -> void:
	var lands: Array = Rules.section("social")["names"]
	var men := Rules.all_names("men")
	var women := Rules.all_names("women")
	var all: Array = men + women + Rules.all_names("last")
	var count: int = lands.reduce(func(sum: int, land: Dictionary) -> int: return sum + (land["men"].size() + land["women"].size()) * land["last"].size(), 0)
	_check(lands.size() == 10 and count == 776 and lands.reduce(func(sum: int, land: Dictionary) -> int: return sum + int(land["share"]), 0) == 100, "kymmenen maata, %d nimeä" % count)
	_check(all.all(func(one: String) -> bool: return all.count(one) == 1), "jokainen nimi on vain yhdessä listassa")
	var old := ["Jesse", "Wyatt", "Elmeri", "Silas", "Tuomas", "Amos", "Kalle", "Ezra", "Virgil", "Oskari"]
	var old_women := ["Clara", "Josie", "Aino", "Hattie", "Elma", "Ruth", "Venla", "Mabel"]
	_check(old.all(func(one: String) -> bool: return one in men) and old_women.all(func(one: String) -> bool: return one in women), "vanhat nimet ovat mukana")
	var low := words.keys().map(func(text: String) -> String: return text.to_lower())
	var same := all.filter(func(one: String) -> bool: return one.to_lower() in low)
	_check(same.is_empty(), "nimiä ei käännetä: %s" % [same])
	var odd := all.filter(func(one: String) -> bool: return Array(one.to_upper().split("")).any(func(letter: String) -> bool: return not Carving.FONT.has(Carving.BASE.get(letter, letter))))
	_check(odd.is_empty(), "kuulutuksen kirjaimet löytyvät: %s" % [odd])
	var dice := RandomNumberGenerator.new()
	dice.seed = 116
	var hits := lands.map(func(_land: Dictionary) -> int: return 0)
	var mixed := 0
	for i in 10000:
		var woman := i % 2 == 0
		var called := Rules.roll_name(dice, woman)
		var from := lands.filter(func(land: Dictionary) -> bool: return called[0] in land["women" if woman else "men"])
		if from.size() != 1 or not called[1] in from[0]["last"] or Looks.known(" ".join(called))["woman"] != woman:
			mixed += 1
		else:
			hits[lands.find(from[0])] += 1
	_check(mixed == 0, "etu- ja sukunimi ovat samasta maasta ja sukupuoli täsmää")
	_check(range(10).all(func(i: int) -> bool: return absf(hits[i] / 100.0 - float(lands[i]["share"])) < 2.0), "osuudet: %s" % [hits])


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "VIRHE ", what)
	if OS.has_environment("SUORA_LOKI"):
		printerr(what)
	if not ok:
		_failures += 1


func _grid(props: Dictionary) -> Grid:
	var g := Grid.new()
	g.size = Vector2i(20, 20)
	for c: Vector3i in props:
		g.props[c] = Prop.new(props[c], c)
	return g


func _test_grid() -> void:
	var g := _grid({})
	var cost: Dictionary = g.flood(Vector3i(5, 5, 0), 5.0)["cost"]
	_check(cost.get(Vector3i(10, 5, 0)) == 5.0 and not cost.has(Vector3i(11, 5, 0)), "5 ruutua suoraan")
	_check(cost.has(Vector3i(8, 8, 0)) and not cost.has(Vector3i(9, 9, 0)), "vinottain 3 ruutua, ei 4")
	g = _grid({Vector3i(6, 5, 0): "W"})
	cost = g.flood(Vector3i(5, 5, 0), 5.0)["cost"]
	_check(not cost.has(Vector3i(6, 5, 0)), "esteeseen ei pääse")
	_check(cost[Vector3i(6, 6, 0)] == 1.5, "kulman saa oikaista hinnalla 1,5")
	g = _grid({Vector3i(6, 5, 0): "W", Vector3i(5, 6, 0): "W"})
	_check(g.flood(Vector3i(5, 5, 0), 9.0)["cost"].get(Vector3i(6, 6, 0), INF) > 1.5, "kahden vinottaisen esteen välistä ei mahdu")
	# Vika 24: täydessä paikassa ei anneta varattua ruutua
	g = _grid({})
	for x in range(-4, 5):
		for y in range(-4, 5):
			if g.in_bounds(Vector3i(6 + x, 6 + y, 0)):
				g.units[Vector3i(6 + x, 6 + y, 0)] = true
	_check(g.is_free(g.nearest_free(Vector3i(6, 6, 0))), "tungoksessa löytyy vapaa ruutu kauempaa")
	g = _grid({})
	g.floors[Vector3i(6, 6, 1)] = Prop.new("=", Vector3i(6, 6, 1))
	g.units[Vector3i(6, 6, 1)] = true
	_check(g.nearest_free(Vector3i(6, 6, 1)) == Vector3i(6, 6, 0), "täydestä kerroksesta siirrytään alempaan")
	# Vika 26: pudonnut ei nouse takaisin ylös, vaikka katto olisi lähempänä kuin maa
	for x in g.size.x:
		for y in g.size.y:
			g.units[Vector3i(x, y, 0)] = true
	g.units.erase(Vector3i(0, 0, 0))
	g.units.erase(Vector3i(6, 6, 1))
	_check(g.nearest_free(Vector3i(6, 6, 0)) == Vector3i(0, 0, 0), "pudonnut ei nouse ylempään kerrokseen")


## 5x5 talo, jossa on katto, parveke tolpilla ja tikkaat.
func _house() -> Grid:
	var g := _grid({})
	for x in range(5, 10):
		for y in range(5, 10):
			g.floors[Vector3i(x, y, 1)] = Prop.new("=", Vector3i(x, y, 1))
			if x in [5, 9] or y in [5, 9]:
				g.props[Vector3i(x, y, 0)] = Prop.new("W", Vector3i(x, y, 0))
	for x in [3, 4]:
		for y in range(6, 9):
			g.floors[Vector3i(x, y, 1)] = Prop.new("=", Vector3i(x, y, 1))
	for y in [6, 8]:
		g.props[Vector3i(3, y, 0)] = Prop.new("K", Vector3i(3, y, 0))
	g.ladders[Vector3i(7, 10, 0)] = Vector3i(7, 9, 1)
	return g


## Kohta 97: 2. kerroksen katto 5-9 x 5-9, kyltti reunaruudussa (9, 7), kadulla x 10 ->.
func _test_roof_edge() -> void:
	var g := _grid({})
	for z in [1, 2]:
		for x in range(5, 10):
			for y in range(5, 10):
				g.floors[Vector3i(x, y, z)] = Prop.new("=", Vector3i(x, y, z))
				if x in [5, 9] or y in [5, 9]:
					g.props[Vector3i(x, y, z - 1)] = Prop.new("W", Vector3i(x, y, z - 1))
	var sign_at := Vector3i(9, 7, 2)
	var behind := Vector3i(8, 7, 2)
	var street := Vector3i(13, 7, 0)
	g.props[sign_at] = Prop.new("g", sign_at)
	_check(g.props[sign_at].level == Prop.Level.HALF, "kyltti on puolisuoja")
	g.changed()
	_check(Combat.can_see(g, behind, street) and Combat.can_see(g, street, behind), "kyltin takaa näkee kadulle ja takaisin")
	_check([10, 11, 12, 14, 16].all(func(x: int) -> bool: return Combat.can_see(g, behind, Vector3i(x, 7, 0)) == Combat.can_see(g, Vector3i(x, 7, 0), behind)), "näkyvyys on sama molempiin suuntiin")
	_check(Combat.cover_for(g, behind, street) == g.props[sign_at], "kyltti antaa yhä suojan")
	_check(not Combat.can_see(g, Vector3i(7, 7, 2), street) and Combat.roof_between(g, Vector3i(7, 7, 2), street), "kaksi ruutua reunasta: oma katto on tiellä")
	_check(not Combat.can_see(g, behind, Vector3i(8, 6, 0)) and not Combat.can_see(g, behind, Vector3i(7, 7, 1)), "katon alle ei näe")
	for x in range(10, 13):
		g.floors[Vector3i(x, 7, 1)] = Prop.new("=", Vector3i(x, 7, 1))
	g.changed()
	_check(not Combat.can_see(g, behind, Vector3i(12, 7, 0)), "alempi katto estää")
	for x in range(10, 13):
		g.floors.erase(Vector3i(x, 7, 1))
	g.smoke[Vector3i(12, 7, 0)] = 2
	g.changed()
	_check(not Combat.can_see(g, behind, street), "savu estää")
	g.smoke.clear()
	for y in range(5, 10):
		g.props[Vector3i(9, y, 2)] = Prop.new("W", Vector3i(9, y, 2))
	g.changed()
	_check(not Combat.can_see(g, Vector3i(8, 7, 2), street), "täyden suojan läpi ei kurkisteta")


func _test_levels() -> void:
	var g := _house()
	var up := Vector3i(7, 9, 1)
	var cost: Dictionary = g.flood(Vector3i(7, 10, 0), 5.0)["cost"]
	_check(cost.get(up) == 2.0, "tikkaat maksavat 2 ruutua")
	cost = g.flood(up, 5.0)["cost"]
	_check(cost.get(Vector3i(8, 10, 0)) == 3.0 and cost.get(Vector3i(7, 10, 0)) == 2.0, "reunalta voi hypätä alas")
	_check(not cost.has(Vector3i(7, 8, 0)), "katon läpi ei pääse")
	g.ladders.clear()
	_check(not g.flood(Vector3i(7, 10, 0), 50.0)["cost"].has(up), "ilman tikkaita ei pääse ylös")

	# Korkeusetu ja näkyvyys
	var edge := Vector3i(9, 7, 1)
	var down := Vector3i(14, 7, 0)
	_check(_chance(g, edge, down) == 75 and _chance(g, down, edge) == 60, "ylhäältä +2 (75 %), kerroksen verran ylöspäin -1 (60 %)")
	_check(_chance(g, edge, Vector3i(16, 7, 0)) == 75 and _chance(g, edge, Vector3i(17, 7, 0)) == 70, "katolla revolverin ihanne on 7 ruutua")
	_check(Combat.in_cone(g, edge, Vector3i(14, 7, 0), Vector3i(14, 7, 0)) and not Combat.in_cone(g, down, Vector3i(9, 7, 0), Vector3i(9, 7, 0)), "haulikko kantaa katolta 5 ruutua, maasta 4")
	_check_jump()
	_check(Combat.can_see(g, edge, down) and Combat.can_see(g, down, edge), "katon reunalta näkee alas ja takaisin")
	_check(not Combat.can_see(g, Vector3i(7, 7, 1), Vector3i(10, 7, 0)), "katon keskeltä ei näe seinän juureen")
	_check(not Combat.can_see(g, Vector3i(7, 7, 0), Vector3i(7, 6, 1)), "sisältä ei näe katon läpi")
	_check(not Combat.is_adjacent(Vector3i(7, 7, 0), Vector3i(7, 8, 1)), "eri kerros ei ole iholla")
	_check(Combat.shotgun_share(g, Vector3i(7, 7, 0), Vector3i(7, 6, 1), Vector3i(7, 6, 1)) == 0.0, "haulikko ei läpäise kattoa")

	_test_roof_edge()

	var sniper := Unit.new()
	sniper.setup("bandit", Vector3i(9, 7, 1), {"body": {}, "left": {}, "right": {}}, Color.WHITE)
	var path := EnemyAI.best_path(g, sniper, Vector3i(15, 7, 0), {})
	_check(path.is_empty() or path[-1].z == 1, "rosvo pysyy korkealla, kun sieltä voi ampua")
	sniper.free()

	# Tuet
	_check(g.unsupported().is_empty(), "ehjä talo pysyy pystyssä")
	g.props[Vector3i(3, 6, 0)].damage(249)
	_check(g.unsupported().is_empty(), "vaurioitunut tolppa kantaa vielä")
	g.props.erase(Vector3i(3, 6, 0))
	var loose := g.unsupported()
	_check(Vector3i(3, 7, 1) in loose and Vector3i(4, 7, 1) in loose and not Vector3i(5, 7, 1) in loose,
			"tolpan tuhoutuminen pudottaa parvekkeen (%d ruutua), katto jää" % loose.size())
	g = _house()
	g.props[Vector3i(9, 7, 0)].damage(500)
	_check(g.unsupported().is_empty(), "yksi rikottu seinä ei kaada kattoa")
	for x in range(5, 10):
		g.props.erase(Vector3i(x, 9, 0))
	_check(Vector3i(7, 9, 1) in g.unsupported(), "koko seinän tuhoutuminen pudottaa katon reunan")


## Kahden kerroksen hyppy on viimeinen keino, ja se satuttaa.
func _check_jump() -> void:
	var g := _grid({})
	var top := Vector3i(5, 5, 2)
	g.floors[top] = Prop.new("=", top)
	_check(g.flood(top, 6.0)["cost"].size() == 1, "vihollinen ei hyppää kahta kerrosta")
	var reach := g.flood(top, 6.0, false, true)
	_check(reach["jump"].get(Vector3i(6, 5, 0)) == 2 and reach["cost"].size() == 5, "pelaaja voi hypätä kaksi kerrosta, hyppy päättää liikkeen")
	g.floors[Vector3i(6, 5, 1)] = Prop.new("=", Vector3i(6, 5, 1))
	reach = g.flood(top, 6.0, false, true)
	_check(not reach["jump"].has(Vector3i(7, 5, 0)) and reach["cost"].has(Vector3i(7, 5, 0)), "turvallinen reitti valitaan ennen satuttavaa hyppyä")


## Arpoo kaikkia kenttätyyppejä ja tarkistaa, että ne ovat pelattavia ja erilaisia.
func _test_maps(first_seed: int) -> void:
	var seen := {}
	var bad := 0
	var attempts := 0
	var slowest := 0
	var objectives := ["kill", "boss", "loot"]
	for i in 32:
		var kind: String = Maps.KINDS[i % 4]
		var objective: String = objectives[i % 3]
		var difficulty := 1 + i % 5
		var t := Time.get_ticks_msec()
		var map := Maps.create(kind, first_seed + i, {"difficulty": difficulty, "objective": objective})
		slowest = maxi(slowest, Time.get_ticks_msec() - t)
		attempts += map.get("attempts", 1000)
		var g := Grid.new()
		var spawns := Maps.fill(map, g)
		var player: Array = spawns.filter(func(s: Array) -> bool: return s[0] == "P")
		var limits: Array = Rules.section("difficulty")[str(difficulty)]["enemies"]
		var foes := spawns.size() - 1
		var what := "%s %d %s" % [kind, first_seed + i, objective]
		if player.size() != 1 or foes < limits[0] or foes > limits[1] or spawns.any(func(s: Array) -> bool: return s[0] == "q") != (objective == "boss") or g.ladders.is_empty() or not g.unsupported().is_empty() or map.has("safe") != (objective == "loot"):
			bad += 1
			print("%s: vihollisia %d, pitäisi %s" % [what, foes, limits])
			continue
		if not _groups_ok(spawns.filter(func(s: Array) -> bool: return s[0] != "P").map(func(s: Array) -> Vector3i: return s[1])):
			bad += 1
			print("%s: ryhmät liian lähellä" % what)
		var cost := g.routes_to(player[0][1])
		for s: Array in spawns:
			if not cost.has(s[1]) or (s != player[0] and (Combat.can_see(g, s[1], player[0][1]) or Combat.distance(s[1], player[0][1]) < Maps.START_DISTANCE)):
				bad += 1
				print("%s: hahmo %s" % [what, s])
		if objective == "loot" and not Combat.ORTHOGONAL.any(func(d: Vector3i) -> bool: return cost.has(map["safe"] + d)):
			bad += 1
			print("%s: kassakaapille ei pääse" % what)
		seen[str(map["layers"])] = true
	var goals: Array = Rules.section("objectives").keys().filter(func(id: String) -> bool: return id != "prologue")   # kiinteä kenttä
	for i in goals.size() + 5:
		var goal: String = goals[i] if i < goals.size() else "boss"
		var kind: String = Maps.BOSS_KINDS.keys()[i - goals.size()] if i >= goals.size() else Rules.section("objectives")[goal].get("kinds", Maps.KINDS)[0]
		var map := Maps.create(kind, first_seed + 90 + i, {"difficulty": 5 if goal == "boss" else 1 + i % 5, "objective": goal})
		var g := Grid.new()
		var spawns := Maps.fill(map, g)
		var cost := g.routes_to(map.get("start", Vector3i.ZERO))
		if map.get("attempts", 1000) > 20 or not Maps._has_target(map) or not g.unsupported().is_empty() or spawns.any(func(s: Array) -> bool: return not cost.has(s[1])) \
				or (i >= goals.size() and not spawns.any(func(s: Array) -> bool: return Maps.ENEMIES.get(s[0], "").begins_with("boss_"))):
			bad += 1
			print("%s %s: ei kelpaa, yrityksiä %s" % [kind, goal, map.get("attempts", "?")])
	# Kohta 100: enimmäismäärä mahtuu myös ahtaimpiin kenttiin, savurotkoon (70041 ei aiemmin onnistunut) ja junaan
	var usual: Array = Rules.section("difficulty")["5"]["enemies"]
	var kinds112: Array = ["ranch", "bandit_camp", "train", "smoke_gorge", "treetops"]
	Rules.section("difficulty")["5"]["enemies"] = [12, 12]
	for tight: Array in [["smoke_gorge", 70041], ["smoke_gorge", first_seed + 1], ["smoke_gorge", first_seed + 2], ["train", first_seed], ["train", first_seed + 1], ["train", first_seed + 2]]:
		var packed := Maps.create(tight[0], tight[1], {"difficulty": 5, "objective": "train" if tight[0] == "train" else "boss"})
		var room := Grid.new()
		var gang := Maps.fill(packed, room).filter(func(who: Array) -> bool: return who[0] != "P").map(func(who: Array) -> Vector3i: return who[1])
		if not packed.has("attempts") or gang.size() != 12 or not _groups_ok(gang):
			bad += 1
			print("%s %d: 12 vihollista ei mahdu, saatiin %d" % [tight[0], tight[1], gang.size()])
	Rules.section("difficulty")["5"]["enemies"] = usual
	# Kohta 112: Vaikealla sama kenttä ja lisää vihollisia
	var missing := 0
	for i in 20:
		var kind: String = kinds112[i % kinds112.size()]
		var goal := "train" if kind == "train" else "boss" if Maps.BOSS_KINDS.has(kind) else "kill"
		var skulls := 5 if goal == "boss" else 1 + i % 5
		var with := {"difficulty": skulls, "objective": goal, "gang": ["", "tex"][i % 2], "elite": i % 7 == 6}
		var plain := Maps.create(kind, first_seed + 300 + i, with)
		var t := Time.get_ticks_msec()
		var more := Maps.create(kind, first_seed + 300 + i, with.merged({"extra": skulls}))
		slowest = maxi(slowest, Time.get_ticks_msec() - t)
		var yard := Grid.new()
		var foes := func(map: Dictionary, into: Grid) -> Array: return Maps.fill(map, into).filter(func(who: Array) -> bool: return who[0] != "P").map(func(who: Array) -> Vector3i: return who[1])
		var bare := Grid.new()
		var few: Array = foes.call(plain, bare)
		var many: Array = foes.call(more, yard)
		var hoped: int = skulls if not with["elite"] else Rules.elite_count(int(more["drawn"]) + skulls) - Rules.elite_count(int(more["drawn"]))
		missing += hoped - (many.size() - few.size())
		var ways := yard.routes_to(more["start"])
		if more["start"] != plain["start"] or many.size() > few.size() + hoped or many.size() < few.size() or not few.all(func(c: Vector3i) -> bool: return c in many) or not _groups_ok(many) or yard.ladders != bare.ladders \
				or not many.all(func(c: Vector3i) -> bool: return ways.has(c) and Combat.distance(c, more["start"]) >= Maps.START_DISTANCE):
			bad += 1
			print("%s %d: Vaikean lisäys ei kelpaa, %d -> %d" % [kind, first_seed + 300 + i, few.size(), many.size()])
	print("Vaikean lisävihollisista jäi pois %d" % missing)
	# Vika 41: tällä siemenellä lisävihollinen tuli tikkaiden alapäähän, ja tikkaat katosivat.
	var shaft := {"difficulty": 3, "objective": "message", "gang": "tex"}
	var shaft_grids: Array = [Grid.new(), Grid.new()]
	for i in 2:
		Maps.fill(Maps.create("ranch", 9137, shaft.merged({"extra": i * 3})), shaft_grids[i])
	if shaft_grids[0].ladders != shaft_grids[1].ladders:
		bad += 1
		print("ranch 9137: tikkaat katosivat lisävihollisen alta")
	# Vika 27: jokaiselle katolle, jonka vieressä on tikkaat, pääsee maasta (yksittäistä lattianpalaa ei lasketa)
	for at: Array in [[52613, "nemesis", [1]], [first_seed + 200, "kill", [3, 5]], [first_seed + 201, "loot", [3, 5]]]:
		for skulls: int in at[2]:
			var ranch := Maps.create("ranch", at[0], {"difficulty": skulls, "objective": at[1], "biome": "aavikko"})
			var yard := Grid.new()
			var people := Maps.fill(ranch, yard)
			var ways := yard.routes_to(ranch["start"])
			for level in ranch["layers"].size():
				for y in yard.size.y:
					for x in yard.size.x:
						if ranch["layers"][level][y][x] == "H":
							for d in Combat.ORTHOGONAL:
								var roof := Vector3i(x, y, level) + d - Grid.BELOW
								if yard.floors.has(roof) and not yard.props.has(roof) and not ways.has(roof) and Maps._roof(yard, roof).size() > 4:
									bad += 1
									print("tila %d: katolle %s ei pääse" % [at[0], roof])
			if not people.all(func(who: Array) -> bool: return ways.has(who[1])):
				bad += 1
				print("tila %d: joku on paikassa, johon ei pääse" % at[0])
	# Tällä siemenellä aita kulki ennen vangin ruudun yli.
	var fenced := Maps.create("bandit_camp", 305004, {"difficulty": 1, "objective": "rescue"})
	var fenced_grid := Grid.new()
	Maps.fill(fenced, fenced_grid)
	_check(fenced.has("attempts") and fenced_grid.standable(fenced["target"]) and not fenced_grid.props.has(fenced["target"]), "vangin ruudussa ei ole estettä")
	_check(bad == 0, "32 kenttää: hahmot paikoillaan, kaikkialle pääsee, kukaan ei näe pelaajaa alussa")
	_check(seen.size() == 32, "kaikki kentät ovat erilaisia")
	_check(str(Maps.create("mine", 7)["layers"]) == str(Maps.create("mine", 7)["layers"]), "sama siemen antaa saman kentän")
	print("yrityksiä keskimäärin %.1f, hitain %d ms" % [attempts / 32.0, slowest])
	if first_seed == 1:
		for kind in Maps.KINDS:
			print(kind)
			for row: Array in Maps.create(kind, 7)["layers"][0]:
				print("".join(row))

	# Torni: etummaisten maatolppien tuhoaminen vie molemmat tasot sen kulmalta
	var g := Grid.new()
	Maps.fill(Maps.create("bandit_camp", 7), g)
	var post := Vector3i.ZERO
	for p: Vector3i in g.props:
		if p.z == 1 and g.props[p].kind == "K" and p.y > post.y:
			post = p
	for p: Vector3i in g.props.keys():
		if p.z == 0 and g.props[p].kind == "K" and p.y == post.y and absi(p.x - post.x) <= 3:
			g.props.erase(p)
	while not g.unsupported().is_empty():
		for f in g.unsupported():
			g.floors.erase(f)
		for p: Vector3i in g.props.keys():
			if not g.standable(p):
				g.props.erase(p)
	_check(post != Vector3i.ZERO and not g.floors.has(post + Vector3i(0, 0, 1)), "tornin etutolppien tuhoaminen pudottaa huipun")


## Hälytys leviää 7 ruutua: yhteen ketjuun saa kuulua enintään 3 vihollista.
func _groups_ok(cells: Array) -> bool:
	var left := cells.duplicate()
	while not left.is_empty():
		var chain: Array = [left.pop_back()]
		for c: Vector3i in chain:
			for other: Vector3i in left.duplicate():
				if Combat.distance(c, other) <= 7:
					left.erase(other)
					chain.append(other)
		if chain.size() > 3:
			return false
	return true


## Seikkailun tila ilman grafiikkaa: raha, kokemus, perkit, vammat ja tallennus.
func _test_campaign() -> void:
	Campaign.save_path = "user://testi_%d.json" % OS.get_process_id()
	Campaign.grave_path = "user://testihaudat_%d.json" % OS.get_process_id()
	Campaign.start(true)
	var s := Campaign.state
	var names: Array = [["Bob", "Virtanen", false], ["Bob ", "", false], ["", "Virtanen", false], ["", " Virtanen", true], [" ", "", true]].map(func(n: Array) -> String: return Campaign.name_of({"person": {"first": n[0], "last": n[1], "woman": n[2]}}))
	_check(names == ["Bob Virtanen", "Bob", "Herra Virtanen", "Rouva Virtanen", ""], "nimet: %s" % [names])
	_check(Rules.section("testers").values().map(func(t: Dictionary) -> int: return t["perks"].size()) == [0, 16, 32] and Graveyard.EPITAPHS.values().all(func(a: Array) -> bool: return a.size() > 1), "testihahmot ja hautakirjoitukset")
	_check(s["missions"].size() == 8 and s["missions"].filter(func(m: Dictionary) -> bool: return m["series"] != "" and m["difficulty"] == 1).size() == 5 and Campaign.has_save(), "uusi seikkailu: 5 tarinaa, 3 sivutehtävää ja tallennus")
	_check(not Campaign.learn("sitkea"), "ilman pistettä ei opi")
	Campaign.add_xp(180 + 210)
	_check(Campaign.number("level") == 3 and Campaign.number("points") == 2 and Campaign.number("xp") == 0, "390 XP nostaa tasolle 3")
	_check(not Campaign.can_learn("hp1") and not Campaign.can_learn("siteet"), "perkki vaatii edeltävän perkin")
	_check(Campaign.learn("sitkea") and Campaign.can_learn("hp1") and Campaign.can_learn("siteet") and not Campaign.can_learn("hp2") and Campaign.max_hp() == 120 and Campaign.number("hp") == 120, "Sitkeä: 120 HP")
	s["money"] = 670
	s["tnt"] = 1
	_check(Campaign.buy_item("tnt") and Campaign.buy_item("tnt") and not Campaign.buy_item("tnt"), "TNT:tä mahtuu 3")
	_check(Campaign.buy_gear("liivi") and not Campaign.buy_gear("liivi") and Campaign.number("money") == 240, "varuste ostetaan kerran")
	s["injuries"].append("vatsa")
	_check(Campaign.max_hp() == 90 and Campaign.heal_injury("vatsa") and Campaign.max_hp() == 120, "lääkäri parantaa vatsavamman")
	_check(not Campaign.heal_injury("vatsa") and Campaign.number("money") == 90, "parannus maksaa 150")
	# Valmistus ja kauppiaan varasto
	s["money"] = 200
	_check(Campaign.buy_item("bandages") and Campaign.buy_item("bandages") and Campaign.number("bandages") == 3, "kauppiaalla on 2 sidettä")
	s["bandages"] = 1
	_check(not Campaign.buy_item("bandages"), "side loppui varastosta")
	Campaign.sleep_rough()
	_check(Campaign.in_stock("bandages") == 2, "yö täyttää varaston")
	for i in 4:
		Campaign.buy_item("cloth")
	_check(Campaign.number("cloth") == 4 and not Campaign.buy_item("cloth") and not Campaign.craft("bandages"), "4 kangasta, valmistus vaatii perkin")
	_check(Campaign.learn("siteet") and Campaign.craft("bandages") and Campaign.number("bandages") == 2 and Campaign.number("cloth") == 2, "side valmistuu kahdesta kankaasta")
	s["perks"] = ["sitkea", "siteet", "sarja"]
	s["iron"] = 2
	s["alcohol"] = 1
	_check(Campaign.craft("kits") and Campaign.number("bandages") == 1 and Campaign.number("iron") == 0, "leikkaussarja valmistuu")
	s["injuries"] = ["jalka"]
	s["hp"] = 50
	_check(Campaign.use_kit("jalka") and s["injuries"].is_empty() and Campaign.number("hp") == 74 and Campaign.number("healed") == 2, "leikkaussarja: vamma pois ja 20 % HP:sta")
	s["perks"].append("kadet")
	_check(Campaign.parts_of("bandages")["cloth"] == 1 and Campaign.kit_heal(120, Campaign.effects()) == 30, "Taitavat kädet: 1 kangas, 25 % HP:sta")
	s["perks"] = ["sitkea", "hp1", "hp2", "hp3"]
	_check(Campaign.max_hp() == 200, "HP-haara: 200 HP")
	s["perks"].append("arpinen")
	s["healed"] = 9
	_check(Campaign.max_hp() == 225, "Arpinen: 225 HP")
	s["injuries"] = ["vatsa"]
	_check(Campaign.max_hp() == 195, "vatsavamma vähennetään viimeisenä")
	s["injuries"] = []
	s["healed"] = 0
	s["perks"] = ["sitkea"]
	s["money"] = 90
	s["hp"] = 100
	var mission: Dictionary = s["missions"][0]
	mission.merge({"objective": "kill", "challenge": ""}, true)   # pankin suojelu antaisi lisäksi korkoa
	Campaign.travel(mission)
	Campaign.state = {}
	_check(Campaign.resume() and Campaign.state["mission"]["place"] == mission["place"] and Campaign.max_hp() == 120, "tallennus latautuu samanlaisena")
	var day := Campaign.number("day")
	s = Campaign.state
	s["clock"] = 10.0
	var out := Campaign.finish({"turns": 30, "outcome": "win", "kills": 3, "hp": 50, "tnt": 1, "bandages": 0, "kits": 0, "healed": 1, "injuries": ["kasi"]})
	_check(out["money"] == int(mission["reward"]) and out["xp"] == Campaign.mission_xp(int(mission["difficulty"])) and Campaign.number("money") == 90 + out["money"], "voitto antaa palkkion ja kokemuksen")
	_check(Campaign.number("day") == day and is_equal_approx(Campaign.state["clock"], 11.0) and Campaign.number("hp") == 50 and Campaign.state["mission"].is_empty(), "30 vuoroa vie tunnin, HP jää")
	_check(Campaign.in_stock("bandages") == 2 and Campaign.number("healed") == 1, "voitto täyttää varaston")
	Campaign.state["kills"] = 11
	Campaign.travel(Campaign.state["missions"][0])
	out = Campaign.finish({"outcome": "flee", "kills": 14, "hp": 50, "tnt": 1, "bandages": 0, "kits": 0, "healed": 0, "injuries": []})
	_check(out["kill_points"] == 2 and Campaign.number("kill_points") == 2 and out["xp"] == 0, "piste 12 taposta, paosta ei XP:tä")
	# Vanha tallennus: poistetut perkit muuttuvat pisteiksi
	for key: String in ["kits", "cloth", "iron", "alcohol", "healed", "kill_points", "stock", "arms", "stash", "knives", "tally", "earned"]:
		Campaign.state.erase(key)
	Campaign.state["perks"] = ["tarkka", "sitkea", "jalat", "rauta"]
	Campaign.state["points"] = 1
	Campaign.save()
	_check(Campaign.resume() and Campaign.state["perks"] == ["sitkea"] and Campaign.number("points") == 4 and Campaign.number("kill_points") == 2 and Campaign.in_stock("cloth") == 4,
			"vanha tallennus avautuu, poistettujen perkkien pisteet palautuvat")
	Campaign.rest()
	_check(Campaign.number("hp") == Campaign.max_hp(), "yö saluunassa parantaa")
	Campaign.travel(Campaign.state["missions"][0])
	Campaign.state["perks"] = ["sitkea", "taito", "taito", "poistettu"]
	Campaign.finish({"outcome": "death", "kills": 2, "killer": "Rosvo, revolveri", "tally": {"shots": 4, "hits": 3, "hardest": 88, "by": {"knife": 2}}})
	_check(not Campaign.has_save(), "ironman: kuolema poistaa tallennuksen")
	var grave: Dictionary = Campaign.graves()[-1]
	_check(grave["killer"] == "Rosvo, revolveri" and grave["perks"].size() == 4 and int(grave["tally"]["hardest"]) == 88 and grave["arms"]["one"] == "revolver", "hahmo on haudassa perkkeineen, aseineen ja tilastoineen")
	var words := Graveyard.story(grave)
	_check("75 %" in words and "puukko, 2 tappoa" in words, "hautakiven tarina: " + words.replace("\n", " | "))
	Campaign.start(false)
	Campaign.travel(Campaign.state["missions"][0])
	Campaign.finish({"outcome": "death"})
	_check(Campaign.graves().size() == 1 and Campaign.resume() and not Campaign.state["mission"].is_empty(), "vapaa tallennus: tehtävän voi yrittää uudelleen, hautaa ei synny itsestään")
	Campaign.bury("Oma TNT", {})
	_check(Campaign.graves()[-1]["killer"] == "Oma dynamiitti", "vanhan haudan teksti käyttää uutta nimeä")
	_check(Campaign.graves().size() == 2 and not Campaign.has_save(), "vapaan tallennuksen hahmon voi haudata")
	Campaign.start(false)
	for i in 30:
		Campaign.roll_missions()
		for m: Dictionary in Campaign.state["missions"]:
			if m["difficulty"] < 1 or m["difficulty"] > 5 or (m["objective"] == "boss" and m["difficulty"] != 5):
				_check(false, "vaikeus %s" % m["difficulty"])
	_test_buying()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Campaign.save_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Campaign.grave_path))

	# Vammat ja perkit hahmolla
	var u := Unit.new()
	u.setup("player", Vector3i(5, 10, 0), {}, Color.WHITE)
	u.equip({}, ["kasi", "kasi", "jalka", "rinta", "kammen"])
	_check(u.stat("hit") == -4 and u.move_range == 2.0 and u.capacity("revolver") == 6 and u.ammo["revolver"] == 6, "vammat: osumat -4, liike 2, lipas täynnä")
	var loads: Array = []
	for gun: String in ["revolver", "pistol", "rifle", "shotgun", "sawnoff", "elephant", "bow"]:
		for hands in 3:
			u.injuries = []
			for k in hands:
				u.injuries.append("kammen")
			u.ammo[gun] = 0
			u.rounds[Rules.weapon(gun)["rounds"]] = 99
			u.reload(gun)
			loads.append(u.ammo[gun])
			u.reload(gun)
			_check(u.ammo[gun] == u.capacity(gun), "toinen lataus täyttää: %s, vammoja %d" % [gun, hands])
	_check(loads == [6, 5, 3, 11, 9, 6, 4, 3, 2, 2, 2, 1, 2, 2, 1, 1, 1, 1, 6, 5, 3], "kämmenvamma vähentää yhtä latausta: %s" % [loads])
	_check(Rules.injury_text("kammen", ["kammen"]).contains("75 %") and Rules.injury_text("kammen", ["kammen", "kammen"]).contains("50 %"), "kahdella kämmenvammalla oma teksti")
	u.injuries = ["kasi", "kasi", "jalka", "rinta", "kammen"]
	var g := _grid({})
	var t := Vector3i(10, 10, 0)
	var info := Combat.hit_info(g, u.cell, t, true, u.stats("revolver"))
	_check(info["dice"] == 3 and info["total"] == 3 - 4 - 2, "rintavamma ja pää: 3 noppaa")
	u.equip({}, ["silma"])
	_check(Combat.optimal_range("revolver", u.cell, u.stats("revolver")) == 3, "silmävamma puolittaa optimietäisyyden")
	u.equip({}, ["silma", "silma"])
	_check(Combat.optimal_range("revolver", u.cell, u.stats("revolver")) == 0, "molemmat silmät: optimietäisyys 0")
	u.equip({"hit": 1, "range": 2, "head": 2}, [])
	_check(Combat.hit_info(g, u.cell, t, true, u.stats("revolver"))["total"] == 4, "perkit: +1 osumiin, +2 päähän")
	var guard := u.stats("revolver")
	guard["guard"] = 2
	_check(Combat.hit_info(_grid({Vector3i(9, 10, 0): "B"}), u.cell, t, false, guard)["total"] == -3, "suojautuja vähentää suojassa 2")
	u.equip({"regen": 0.05, "max_hp": 100}, [])
	u.hp = 95
	_check(u.start_turn() == 5 and u.start_turn() == 0 and u.hp == 100, "toipuminen vain puoleen max HP:sta")
	u.rally_turns = 2
	u.start_turn()
	_check(u.actions == 3 and u.move_range == 4.0 and u.shots_left == 2, "suojan tuhoutuminen: 3 toimintoa, liike 4, laukaukset ennallaan")
	u.start_turn()
	u.start_turn()
	_check(u.actions == 2 and u.move_range == 3.0, "hyöty kestää kaksi vuoroa")
	u.free()


## Hahmon ulkonäkö: arvot, luontiruutu, tallennus, kaupunki, taistelu ja hauta.
func _test_looks() -> void:
	# Kaikki vaihtoehdot rakentuvat, eikä mikään muuta sääntöjä tai jätä asetta kehon sisään.
	var dice := RandomNumberGenerator.new()
	dice.seed = 74
	var fine := true
	for i in 200:
		var woman := i % 2 == 0
		var rolled := Looks.roll(dice, woman)
		fine = fine and Looks.clean(rolled, woman) == rolled and Voxels.person(Looks.model({"woman": woman, "look": rolled})).has("body")
	_check(fine, "200 arvottua hahmoa on kelvollisia")
	for woman: bool in [false, true]:
		for row: Array in Looks.ROWS:
			for id: String in Looks.options(row[1], woman):
				var one := Looks.standard(woman)
				one[row[1]] = id
				fine = fine and Voxels.person(Looks.model({"woman": woman, "look": one}))["body"].size() > 100
	_check(fine, "jokainen vaihtoehto rakentuu")
	# Vika 25: koristeet ja pitkä tukka ovat kiinni kehossa
	for build: String in ["thin", "medium", "large"]:
		for top: String in ["takki", "nahka", "liivi", "poncho"]:
			for flair: String in ["kello", "luukoru", "panosvyot"]:
				var suit := Looks.model({"woman": true, "look": Looks.standard(true).merged({"build": build, "top": top, "hair": "pitka"}, true)})
				suit.merge({"flair": [flair], "stage": 1, "skulls": 0}, true)
				var body: Dictionary = Voxels.person(suit)["body"]
				var reached := {Vector3i(5, 15, 5): true}
				var edge: Array = reached.keys()
				while not edge.is_empty():
					var from: Vector3i = edge.pop_back()
					for step: Vector3i in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.UP, Vector3i.DOWN, Vector3i.FORWARD, Vector3i.BACK]:
						if body.has(from + step) and not reached.has(from + step):
							reached[from + step] = true
							edge.append(from + step)
				var loose: Array = body.keys().filter(func(at: Vector3i) -> bool: return not reached.has(at))
				_check(loose.is_empty(), "%s, %s, %s: irrallaan %s" % [build, top, flair, loose])
	_check(Looks.clean({"hair": "pitka", "beard": 7, "skin": "zzz", "hat": null, "legs": "hame", "roska": 1}, false) == Looks.standard(false), "tuntemattomat arvot korvataan oletuksella")
	_check(Looks.clean("rikki", true) == Looks.standard(true), "rikkinäinen ulkonäkö korvataan oletuksella")
	# Kohta 78: jokainen näyttää erilaiselta, mutta tyypin tuntomerkit pysyvät
	Engine.time_scale = 6.0
	var women := 0
	var firm := true
	var faces: Array = []
	for number: int in [139, 139]:
		var b := await _open_battle("bandit_camp", "kill", number, {"difficulty": 5})
		var seen: Array = b.enemies.map(func(e: Unit) -> Dictionary: return e.person)
		for k in seen.size():
			firm = firm and seen.find(seen[k]) == k
		_check(firm and seen.size() >= 5 and (faces.is_empty() or seen == faces), "%d vihollista, ei kahta samannäköistä, uusi yritys näyttää samat" % seen.size())
		faces = seen
	for i in 500:
		var who := Looks.stranger(dice)
		women += int(who["woman"])
		firm = firm and Looks.marked("sniper", who)["top"] == "poncho" and Looks.marked("bandit", who)["top"] != "poncho" and Looks.marked("gang_tex", who)["scarf"] == Looks.GANGS["gang_tex"] \
				and Looks.marked("bandit", who)["mask"] and not Looks.marked("farmer", who).get("mask", false) and not Looks.marked("named", who.merged({"kind": "bandit"})).get("mask", false) and Looks.marked("named", who.merged({"flair": ["sulka"], "stage": 0}))["hat_style"] in ["lieri", "matala", "knalli"] and Looks.marked("nemesis", who)["scarf"] == Looks.GOLD
	_check(firm and women > 160 and women < 240, "tuntomerkit pysyvät, naisia %d / 500" % women)
	_check(Battle.enemy_look("boss_jack") == Battle.BOSS_LOOKS["boss_jack"], "pomojen asut eivät muutu")
	_check(Looks.options("beard", true).is_empty() and not Looks.options("legs", false).has("hame"), "parta vain miehellä, hame vain naisella")
	_check(Looks.roll_seed(5, true) == Looks.roll_seed(5, true), "toverin ulkonäkö pysyy samana")
	for build: String in ["thin", "medium", "large"]:
		var u := Unit.new()
		var figure := Voxels.person(Looks.model({"look": Looks.standard(false).merged({"build": build}, true)}))
		u.setup("player", Vector3i.ZERO, figure, Color.WHITE)
		var back := 0
		for v: Vector3i in figure["body"]:
			if v.y in range(14, 20) and v.x == 7:
				back = maxi(back, v.z + 1)
		_check(u._stored("shotgun")["at"].z + 6.0 >= back + 1.0, "ase on selän ulkopuolella: %s" % build)
		u.free()

	# Luontiruutu valikosta oikeaan peliin
	change_scene_to_file("res://main.tscn")
	await _wait(0.8)
	var menu: Node = current_scene
	menu.create({"first": "Aino", "last": "Salo", "woman": true}, menu.begin.bind(false))
	await _wait(0.2)
	var creator: Node = menu._panel
	creator.step("hair", 1)
	_check(creator.look["hair"] == "letti", "nuoli vaihtaa hiukset")
	creator.step("build", -1)
	creator.step("build", -1)
	_check(creator.look["build"] == "large", "valinnat kiertävät ympäri")
	creator.shuffle()
	creator.reset()
	_check(creator.look == Looks.standard(true), "Palauta tuo alkuperäisen")
	creator.paint("hair_color", Looks.HAIRS[4])
	_check(creator.look["beard_color"] == Looks.standard(true)["beard_color"], "oma parran väri ei vaihdu hiusten mukana")
	creator.step("top", -1)
	var made: Dictionary = creator.look
	creator.cancelled.emit()
	await _wait(0.2)
	_check(menu.find_children("first", "LineEdit", true, false)[-1].text == "Aino", "Takaisin säilyttää nimen")
	menu.create({"first": "Aino", "last": "Salo", "woman": true, "look": made}, menu.begin.bind(false))
	await _wait(0.2)
	menu._panel.finish()
	await _wait(1.0)
	var look: Dictionary = Campaign.state["person"]["look"]
	_check(look["hair_color"] == Looks.HAIRS[4] and look["top"] == "poncho", "ulkonäkö siirtyy seikkailuun")
	Campaign.save()
	_check(Campaign.resume() and Campaign.state["person"]["look"] == look, "ulkonäkö säilyy tallennuksessa")

	# Kaupunki: myöhemmin vain hiukset ja vaatteet, vanha tallennus kerran kokonaan
	var town: Node = current_scene
	town.open("person")
	town._wardrobe()
	await _wait(0.2)
	_check(town._panel._limited, "kaupungissa voi vaihtaa vain hiukset ja vaatteet")
	for i in 20:
		town._panel.shuffle()
		fine = fine and town._panel.look["skin"] == look["skin"] and town._panel.look["face"] == look["face"] and town._panel.look["build"] == look["build"]
	_check(fine, "arvonta kaupungissa ei muuta pysyviä osia")
	town._panel.look["hat"] = "knalli"
	town._panel.finish()
	await _wait(0.2)
	_check(Campaign.state["person"]["look"]["hat"] == "knalli" and is_instance_valid(town._player) and town._panel != null, "uudet vaatteet päälle kaupungissa")
	Campaign.state["person"].erase("look")
	_check(Looks.model(Campaign.state["person"])["hat_style"] == "lieri", "vanhan tallennuksen hahmo näyttää samalta kuin ennen")
	town._wardrobe()
	await _wait(0.2)
	_check(not town._panel._limited, "vanhan hahmon voi muokata kerran kokonaan")
	town._panel.look["build"] = "large"
	town._panel.finish()
	await _wait(0.2)
	town._wardrobe()
	_check(town._panel._limited, "toisella kerralla enää hiukset ja vaatteet")
	town.close()

	# Hauta muistaa ulkonäön
	Campaign.bury("Testi", {}, "", false)
	var graves: Array = JSON.parse_string(FileAccess.get_file_as_string(Campaign.grave_path))
	_check(graves[-1]["person"]["look"]["build"] == "large", "hauta muistaa ulkonäön")


## Hahmo tielle paikan edustalle ja kamera kohti rakennusta.
func _stand_in_town(town: Node, id: String) -> void:
	var door: Vector3i = town._map["doors"][id]
	var south: bool = id in ["map", "guns"]
	town._stroll.stop()
	town._player.cell = Vector3i(door.x, 15, 0)
	town._player.position = Unit.cell_to_world(town._player.cell)
	town._stroll.yaw = PI if south else 0.0
	town._stroll.pitch = deg_to_rad(38.0)
	town._stroll.distance = 16.0


## Muistikirja: Tab avaa ja sulkee, viimeisin sivu muistetaan ja tiedot tulevat vasta kohdattaessa.
func _test_notebook(town: Node) -> void:
	var tab := func() -> void:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_TAB
		key.pressed = true
		Input.parse_input_event(key)
	await _wait(0.2)
	tab.call()
	await _until(func() -> bool: return town._panel is Notebook)
	_check(town._panel is Notebook, "Tab avaa muistikirjan")
	_check(town._icon.ribbon, "nauha pilkottaa, kun perkin voi valita")
	var keep: Dictionary = Campaign.state.duplicate(true)
	Campaign.state["known"] = []
	for id: String in ["person", "arms", "craft", "info", "last", "quit"]:
		town._panel.turn_to(id)
		await _wait(0.2)
		await _shot("36_kirja_" + id)
	_check(Facts.all().size() == 23 and Facts.all()[0][0] == "alku" and Notebook.topic == "alku", "oppaassa on heti kaikki aiheet, pomot puuttuvat")
	for topic: String in ["yo", "saa_rain", "eliitti", "juna", "vammat", "toverit", "tnt", "smoke", "fire", "vartijat", "farmi", "boss_kalkkaro"]:
		Campaign.meet(topic)
	town._panel.turn_to("info")
	await _wait(0.2)
	await _shot("36_kirja_tiedot_kaikki")
	await _check_guide(town._panel)
	_check(Facts.all().any(func(f: Array) -> bool: return f[0] == "boss_kalkkaro"), "pomon vihje näkyy taistelun jälkeen")
	tab.call()
	await _until(func() -> bool: return town._panel == null)
	_check(town._panel == null, "Tab sulkee muistikirjan")
	await _wait(0.2)
	tab.call()
	await _until(func() -> bool: return town._panel is Notebook)
	_check(town._panel is Notebook and Notebook.page == "info", "kirja aukeaa viimeksi luetulta sivulta")
	# Kohta 107: Lopeta-merkki avaa sivun, eikä kirja aukea siltä uudelleen
	town._panel.turn_to("quit")
	_check(town.is_inside_tree() and town._panel._content.find_children("*", "Button", true, false).any(func(x: Button) -> bool: return x.text == "Tallenna ja lopeta"), "Lopeta-sivulla on nappi")
	town.close()
	await _wait(0.1)
	# Kohta 108: uusi taso syttyy kuvakkeeseen ja Perkit-merkkiin
	Campaign.state["injuries"] = []
	_check(not Campaign.has_sun("icon"), "ennen tasoa ei ole aurinkoa")
	Campaign.add_xp(Campaign.xp_needed() - Campaign.number("xp") + 1)
	town._refresh()
	_check(town._icon.sun.visible and not town._icon.dusk.visible, "uusi taso: aurinko kirjan takana")
	Campaign._light_sun(["dusk_icon", "dusk_tree"])
	town._refresh()
	_check(town._icon.sun.visible and town._icon.dusk.visible, "taso ja tappopiste näkyvät yhtä aikaa")
	await _wait(0.2)
	await _shot("108_molemmat")
	town._icon.sun.hide()
	await _wait(0.2)
	await _shot("108_tappopiste")
	town._refresh()
	await _wait(0.4)
	await _shot("108_kuvake")
	town.open("book")
	_check(Notebook.page == "info" and not town._icon.sun.visible and not Campaign.has_sun("icon") and Campaign.has_sun("perks") and town._panel._marks.get_child(0) is Notebook.Sun, "kirja aukeaa edelliseltä sivulta, aurinko on Perkit-merkin takana")
	await _wait(0.4)
	await _shot("108_kirja")
	Notebook.tree = "survival"
	town._panel.turn_to("perks")
	await _wait(0.3)
	await _shot("108_puu")
	_check(Campaign.has_sun("dusk_tree"), "punainen aurinko odottaa tappopuuta")
	town._panel.show_tree("kill")
	_check(not Campaign.has_sun("dusk_tree") and not Campaign.has_sun("dusk_icon"), "tappopuu sammuttaa punaisen auringon")
	Notebook.tree = "survival"
	_check(not Campaign.has_sun("perks") and not town._panel._marks.get_child(0) is Notebook.Sun, "Perkit-sivu sammuttaa auringon")
	town._panel.turn_to("info")
	town.close()
	Campaign.state = keep
	# Taistelussa vain luettavaksi
	var book := Notebook.new(true, "craft")
	town._root.add_child(book)
	await _wait(0.1)
	_check(Notebook.page == "person" and book._marks.get_children().filter(func(b: Node) -> bool: return b is Button).size() == 3, "taistelussa kirjassa on vain luettavat sivut")
	book.queue_free()
	await _wait(0.2)


## Kohta 84: vapaa kävely ja kamera.
func _test_stroll(town: Node) -> void:
	var st: Node3D = town._stroll
	_stand_in_town(town, "store")
	var from: Vector3 = town._player.position
	st.step(Vector3(0.3, 0, -0.2), 0.05)
	_check(town._player.position.distance_to(from + Vector3(0.3, 0, -0.2)) < 0.01, "kävely ei seuraa ruudukkoa")
	for i in 400:
		st.step(Vector3(0.05, 0, -0.1), 0.05)
	_check(town._grid.is_free(town._player.cell) and town._player.position.z > 0.0 and town._player.position.x < town._grid.size.x, "seinät ja reuna pysäyttävät: %s" % town._player.position)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var stuck := 0
	var way := Vector3.RIGHT
	for i in 6000:
		if i % 40 == 0:
			way = Vector3(1, 0, 0).rotated(Vector3.UP, rng.randf() * TAU)
		st.step(way * 0.12, 0.05)
		stuck += int(not town._grid.is_free(town._player.cell))
	_check(stuck == 0, "harhailu ei vie koskaan esteen sisään")
	# F ovella
	town._player.cell = town._map["doors"]["doctor"]
	town._player.position = Unit.cell_to_world(town._player.cell) + Vector3(0.4, 0, 0.3)
	await _wait(0.2)
	_check(town._near == "doctor" and "F: avaa" in town._prompt.text, "ovella näkyy nimi ja F")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F
	key.pressed = true
	town._unhandled_input(key)
	_check(town._panel != null, "F avaa paikan")
	key.physical_keycode = KEY_E
	town.close()
	await _wait(0.2)
	var began: float = st.yaw
	st._unhandled_input(key)
	await process_frame
	st._unhandled_input(key)
	await _wait(1.0)
	_check(absf(angle_difference(st.yaw, began + PI / 2.0)) < 0.01, "kaksi nopeaa E:tä kääntää 90 astetta")
	st.yaw = began
	town.open("doctor")
	var yaw: float = st.yaw
	await _wait(0.2)
	key.physical_keycode = KEY_Q
	st._unhandled_input(key)
	_check(st.frozen and st.yaw == yaw, "ikkuna pysäyttää kameran")
	town.close()
	# Rakennuksen takana: läpikuultava, ja klikkaus osuu maahan
	town._player.cell = Vector3i(18, 2, 0)
	town._player.position = Unit.cell_to_world(town._player.cell)
	st.pitch = deg_to_rad(25.0)
	await _wait(0.6)
	await _shot("36_talon_takana")
	_check(st.is_ghost(town._boxes["store"]) and not st.is_ghost(town._boxes["doctor"]), "peittävä talo on läpikuultava")
	for turn in 8:
		st.yaw = turn * PI / 4.0
		for tilt: float in [15.0, 40.0, 70.0]:
			for far: float in [5.0, 12.0, 26.0]:
				st.pitch = deg_to_rad(tilt)
				st.distance = far
				st._place_camera()
				if st._ghosts.any(func(g: Dictionary) -> bool: return g["box"].has_point(st.camera.position)) or st.camera.position.y < 0.5:
					stuck += 1
	_check(stuck == 0, "kamera ei mene taloon eikä maahan")
	st.distance = 14.0
	st.pitch = deg_to_rad(30.0)
	for turn in 4:
		_stand_in_town(town, "store")
		st.yaw = turn * PI / 2.0
		st.pitch = deg_to_rad(20.0)
		await _wait(0.6)
		await _shot("37_suunta_%d" % turn)
	town._player.cell = Vector3i(7, 2, 0)
	town._player.position = Unit.cell_to_world(town._player.cell)
	st.yaw = PI
	await _wait(0.6)
	await _shot("38_takaseinat")
	_stand_in_town(town, "store")
	town._walk_to_point(town._camera.unproject_position(Vector3(22.5, 0, 15.5)))
	await _until(func() -> bool: return not st.is_walking())
	_check(town._player.cell == Vector3i(22, 15, 0), "maan klikkaus kävelee siihen: %s" % town._player.cell)


## Kohta 83: ostoskärry. Rahat ja varasto muuttuvat vasta maksettaessa.
func _test_cart(town: Node) -> void:
	var kept: Dictionary = Campaign.state.duplicate(true)
	var s := Campaign.state
	s["money"] = 1000
	s["bandages"] = 0
	s["stock"]["bandages"] = 2
	s["stock"]["tnt"] = 9
	s["tnt"] = 0
	town.open("store")
	var cart: Object = town._cart("store")
	_check(cart.add("item", "bandages") and cart.add("item", "bandages") and cart.why_not("item", "bandages") == "Loppu" and not cart.add("item", "bandages"), "kärryyn ei saa varastoa enempää")
	while cart.add("item", "tnt"):
		pass
	_check(cart.count("item", "tnt") == Campaign.max_of("tnt") and cart.why_not("item", "tnt") == "Täynnä", "kantoraja pätee kärryssä")
	var gear: String = Rules.section("gear").keys().filter(func(id: String) -> bool: return not Rules.section("gear")[id].get("rare", false) and not id in s["gear"])[0]
	_check(cart.add("gear", gear) and cart.why_not("gear", gear) == "Kärryssä", "varuste vain kerran")
	var price: int = cart.total()
	_check(s["money"] == 1000 and s["bandages"] == 0 and s["stock"]["bandages"] == 2, "raha ja varasto odottavat maksua")
	town.open("store")
	await _wait(0.4)
	await _shot("34e_karry")
	# Kohta 109: kärry on oma ikkunansa, ja vasta hyväksyntä ostaa
	var press := func(at: Vector2) -> void:
		for down: bool in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.position = at
			click.global_position = at
			click.pressed = down
			Input.parse_input_event(click)
			await process_frame
	var trolley: Button = town._panel.find_child("karry", true, false)
	_check(trolley.text == "%d tavaraa, %d $" % [2 + Campaign.max_of("tnt") + 1, price], "kärryn nappi: %s" % trolley.text)
	var spot := trolley.get_global_rect().get_center()
	await press.call(spot)
	await press.call(spot)
	await _wait(0.4)
	await _shot("109_karry")
	_check(town._cart_of == "store" and s["money"] == 1000 and cart.total() == price, "tuplaklikkaus avaa kärryn eikä osta")
	var named := func(text: String) -> Button: return town._panel.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.text == text)[0]
	_check(not named.call("Hyväksy ostos").get_global_rect().has_point(spot), "hyväksyntä on eri kohdassa")
	named.call("−").pressed.emit()
	_check(town._cart_of == "store" and cart.count("item", "bandages") == 1, "miinus poistaa yhden ja kärry jää auki")
	cart.add("item", "bandages")
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	Input.parse_input_event(esc)
	await _wait(0.2)
	_check(town._cart_of == "" and town._panel != null and cart.total() == price, "Esc palaa kauppaan, kärry säilyy")
	town.open("cart:store")
	named.call("Hyväksy ostos").pressed.emit()
	_check(s["money"] == 1000 - price and s["bandages"] == 2 and s["stock"]["bandages"] == 0 and gear in s["gear"] and cart.lines.is_empty(), "kaikki maksetaan kerralla: %d $" % price)
	s["money"] = Campaign.cost(Rules.section("shop")["cloth"]["price"]) - 1
	s["cloth"] = 0
	_check(cart.why_not("item", "cloth") == "Ei varaa", "rahat eivät riitä")
	# Asekaupan kaksi hyllyasetta: paikat eivät sekoitu
	s["money"] = 100000
	s["guns"]["guns"] = ["rifle~1~hit=1", "revolver", "rifle~1~hit=1"]
	var guns: Object = town._cart("guns")
	_check(guns.add("guns", "rifle~1~hit=1", 0) and not guns.add("guns", "rifle~1~hit=1", 0) and guns.add("guns", "rifle~1~hit=1", 2), "sama yksilö vain kerran")
	town.open("cart:guns")
	await _wait(0.4)
	await _shot("34f_asekarry")
	var stash: int = Campaign.owned("rifle~1~hit=1")
	_check(guns.pay() and s["guns"]["guns"] == ["revolver"] and Campaign.owned("rifle~1~hit=1") == stash + 2, "hyllystä lähtivät oikeat aseet")
	# Hyllyn parannellut puukot lasketaan samaan rajaan
	s["knives"] = [Campaign.new_knife()]
	s["guns"]["blades"] = ["knife~1", "knife~2", "knife~1"]
	for i in 3:
		guns.add("blades", s["guns"]["blades"][i], i)
	guns.add("knife", "knife")
	_check(guns._knives() + 1 == Campaign.max_of("knife") and guns.why_not("knife", "knife") == "Täynnä" and guns.pay() and s["knives"].size() == Campaign.max_of("knife"), "puukkoja mahtuu kärryyn vain rajaan asti: %d" % s["knives"].size())
	# Kauppa kertoo, jos ase tuli suoraan käyttöön
	var had_two: String = s["arms"]["two"]
	s["arms"]["two"] = ""
	s["guns"]["guns"] = ["rifle"]
	var cash: int = s["money"]
	guns.add("guns", "rifle", 0)
	town._checkout("guns")
	_check(s["arms"]["two"] == "rifle" and s["money"] == cash - Campaign.cost(Rules.weapon("rifle")["price"]), "ostettu kivääri on heti käytössä")
	await _wait(0.3)
	await _shot("104_kaupassa")
	s["arms"]["two"] = had_two
	# Kohta 110: kauppa ostaa puoleen hintaan, takaisinosto täydellä
	var all: Dictionary = s.duplicate(true)
	town.close()
	cart = town._cart("store")
	s["money"] = 0
	s["tnt"] = 0
	s["cloth"] = 2
	s["stock"]["cloth"] = 1
	s["gear"] = ["liivi"]
	s["bandages"] = 1
	_check(cart.add("sell_item", "cloth") and cart.add("sell_item", "cloth") and not cart.add("sell_item", "cloth") and cart.add("sell_gear", "liivi") and not cart.add("sell_gear", "liivi") and cart.total() == -181, "myynti kärryyn: %d" % cart.total())
	_check(cart.add("item", "tnt") and not Cart.JOBS.has("item") and s["cloth"] == 2, "myynnillä voi maksaa ostoksen")
	town.open("store")
	await _wait(0.3)
	await _shot("110_kauppa")
	town.open("cart:store")
	await _wait(0.3)
	await _shot("110_karry")
	var had_tnt: int = s["tnt"]
	town._checkout("store")
	_check(s["cloth"] == 0 and s["stock"]["cloth"] == 3 and s["gear"].is_empty() and s["tnt"] == had_tnt + 1 and s["money"] == 181 - Campaign.cost(40), "myyty kangas menee varastoon, rahaa %d" % s["money"])
	_check(Campaign.resale("shop", "bandages") == 12 and Campaign.resale("shop", "iron") == 7 and Campaign.resale("gear", "saappaat") == 225, "puolikkaat pyöristetään alas")
	town.close()
	s.clear()
	s.merge(all)
	guns = town._cart("guns")
	# Asesepän työt ja myynti samassa kärryssä: mitään ei tapahdu ennen hyväksyntää
	var held: Dictionary = s.duplicate(true)
	town.close()
	guns = town._cart("guns")
	s["perks"] = Rules.section("perks").keys().filter(func(id: String) -> bool: return Rules.section("perks")[id]["effects"].has("smith"))
	s["arms"]["one"] = "revolver"
	s["arms"]["two"] = ""
	s["stash"] = ["shotgun", "rifle~1~hit=1", "sawnoff"]
	s["guns"]["guns"] = ["bow"]
	s["money"] = Campaign.upgrade_price("revolver") + Campaign.reroll_price()
	_check(guns.add_job("up", ["arms", "one"]) and not guns.add_job("reroll", ["arms", "one"], "hit") and guns.add_job("reroll", ["stash", 1], "hit") and guns.left() == 0, "sama ase vain yhdellä rivillä")
	_check(not guns.add("guns", "bow", 0), "rahat eivät riitä jouseen")
	_check(guns.add_job("sell", ["stash", 0]) and guns.add_job("sell", ["stash", 2]) and guns.left() == Campaign.sell_price("shotgun") + Campaign.sell_price("sawnoff"), "myynti vähentää yhteishintaa")
	s["money"] += Campaign.cost(Rules.weapon("bow")["price"])
	_check(guns.add("guns", "bow", 0) and s["stash"].size() == 3 and s["arms"]["one"] == "revolver", "aseet odottavat hyväksyntää")
	town.open("smith")
	await _wait(0.3)
	await _shot("109_seppa")
	town.open("cart:guns")
	await _wait(0.3)
	await _shot("109_asekarry")
	var rest: int = guns.left()
	town._checkout("guns")
	_check(s["money"] == rest and Rules.tier(s["arms"]["one"]) == 1 and s["arms"]["two"] == "bow" and s["stash"].size() == 1 and Rules.base(s["stash"][0]) == "rifle" and guns.lines.is_empty(), "työt, myynnit ja osto kerralla: %s %s" % [s["arms"], s["stash"]])
	_check(town._pages["guns"] == "smith" and town._panel != null, "hyväksynnän jälkeen palataan asesepälle")
	town.close()
	s.clear()
	s.merge(held)
	guns = town._cart("guns")
	# Vika 37: myynti onnistuu, vaikka kärry on miinuksella
	s["money"] = 0
	s["arms"]["one"] = "revolver"
	s["stash"] = ["rifle", "shotgun"]
	s["guns"]["guns"] = ["bow"]
	_check(guns.add_job("sell", ["stash", 0]) and guns.add("guns", "bow", 0), "ostos maksetaan myynnillä")
	guns.lines.remove_at(0)
	_check(guns.left() < -Campaign.sell_price("shotgun") and guns.add_job("sell", ["stash", 1]) and not guns.add_job("up", ["arms", "one"]) and not guns.pay(), "miinuskärryyn voi lisätä vain myynnin: jää %d" % guns.left())
	guns.lines.clear()
	# Kaksi asetta samaan tyhjään paikkaan: ensin valittu tulee käyttöön
	for picks: Array in [[0, 2], [2, 0]]:
		s["money"] = 5000
		s["arms"]["two"] = ""
		s["stash"] = []
		s["guns"]["guns"] = ["rifle", "revolver", "shotgun"]
		for i: int in picks:
			guns.add("guns", s["guns"]["guns"][i], i)
		var first: String = s["guns"]["guns"][picks[0]]
		var second: String = s["guns"]["guns"][picks[1]]
		_check(guns.pay() and s["arms"]["two"] == first and s["stash"] == [second] and s["guns"]["guns"] == ["revolver"], "ensin valittu ase käyttöön: %s, %s" % [s["arms"], s["stash"]])
	s.clear()
	s.merge(held.duplicate(true))
	# Vanhentunut kärry ei osta mitään
	s["knives"] = [Campaign.new_knife()]
	guns.add("guns", "revolver", 0)
	guns.add("knife", "knife")
	s["guns"]["guns"] = []
	var before: Dictionary = Campaign.state.duplicate(true)
	_check(not guns.pay() and Campaign.state["money"] == before["money"] and Campaign.state["knives"].size() == before["knives"].size(), "kärry ostetaan kokonaan tai ei ollenkaan")
	town.close()
	_check(town._carts.is_empty(), "sulkeminen tyhjentää kärryn")
	Campaign.state = kept
	town._refresh()


## Kohta 101: jokaisen ikkunan kulmassa on raksi, ja oikea klikkaus siihen sulkee ikkunan.
func _cross_of(node: Node) -> Array:
	return node.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x is Ui.Cross and not x.is_queued_for_deletion() and x.is_visible_in_tree())


func _press_cross(node: Node, what: String, gone: Callable) -> void:
	await _wait(0.3)
	var found := _cross_of(node)
	_check(not found.is_empty(), "raksi on ikkunassa: %s" % what)
	if found.is_empty():
		return
	var cross: Button = found[-1]
	var area := cross.get_global_rect()
	_check(cross.get_viewport_rect().encloses(area) and area.size.x >= 40.0 and area.size.y >= 40.0, "raksi mahtuu ruudulle: %s %s" % [what, area])
	_check(not node.find_children("*", "Button", true, false).any(func(x: Button) -> bool: return x.text in ["Sulje", "Takaisin kaupunkiin"]), "ei turhaa sulkunappia: %s" % what)
	await _shot("101_" + what)
	_mouse = root.get_final_transform() * area.get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = _mouse
	Input.parse_input_event(motion)
	await process_frame
	_click()
	await _until(gone)
	_check(gone.call(), "raksi sulkee: %s" % what)


func _test_crosses() -> void:
	Campaign.save_path = "user://testi_%d.json" % OS.get_process_id()
	Campaign.grave_path = "user://testihaudat_%d.json" % OS.get_process_id()
	change_scene_to_file("res://main.tscn")
	await _wait(0.6)
	var menu: Node = current_scene
	_check(_cross_of(menu).is_empty(), "päävalikossa ei ole raksia")
	for id: String in ["choose_mode", "choose_daily", "choose_practice", "choose_scene", "edit_perks"]:
		if id == "edit_perks":
			menu.edit_perks("kill")
		else:
			menu.call(id)
		await _press_cross(menu._panel, "valikko_" + id, func() -> bool: return _cross_of(menu).is_empty())
	menu.license(menu.begin.bind(false))
	await _wait(0.2)
	_check(_cross_of(menu).is_empty(), "luvassa ei ole raksia")

	Campaign.start(false, {"first": "Aino", "last": "Salo", "woman": true})
	Campaign.state["money"] = 900
	Campaign.state["perks"] = ["toveri", "pimea"]
	Campaign.state["town_seen"] = true
	Campaign.save()
	change_scene_to_file("res://town.tscn")
	await _until(func() -> bool: return current_scene != null and current_scene.get("_places") != null and current_scene._player != null)
	await _wait(0.5)
	var town: Node = current_scene
	for id: String in ["saloon", "pals", "store", "black", "doctor", "guns", "smith", "map", "board", "book", "forge"]:
		town.open(id)
		await _press_cross(town._panel, id, func() -> bool: return town._panel == null)
		_check(town._carts.is_empty(), "kärryt tyhjenevät: %s" % id)
	# Kohta 103: hinta näkyy myös ilman rahaa, ja aseen nimessä on 1k tai 2k
	Campaign.state["injuries"] = ["kasi"]
	Campaign.state["guns"]["guns"] = ["sawnoff", "rifle~1~hit=1", "elephant"]
	Campaign.state["guns"]["black"] = ["shotgun~2~hit=1"]
	Campaign.state["guns"]["blades"] = ["axe", "machete", "knife~1"]
	Campaign.state["stash"] = ["shotgun"]
	Campaign._settle_in({})
	for cash: int in [0, 5000]:
		Campaign.state["money"] = cash
		for id: String in ["store", "black", "guns", "smith", "doctor", "pals", "saloon"] + (["forge"] if not Campaign.has_room("forge") else []):
			town.open(id)
			await _wait(0.2)
			var deals: Array = town._panel.find_children("hinta*", "Label", true, false)
			var fine := id == "smith" or not deals.is_empty()
			for tag: Label in deals:
				var buy: Button = tag.get_parent().get_child(1)
				fine = fine and tag.text.ends_with(" $") and tag.get_theme_color("font_color") == (Ui.GOLD if cash > 0 else Ui.SHORT)
				fine = fine and (cash > 0 or (buy.disabled and buy.text in ["Ei varaa", "Loppu", "Täynnä", "Et ole väsynyt", "Tarvikkeita puuttuu"]))
			_check(fine, "hinnat näkyvät, rahaa %d: %s %s" % [cash, id, deals.map(func(tag: Label) -> String: return "%s %s" % [tag.text, tag.get_parent().get_child(1).text])])
			_check(town._root.get_global_rect().encloses(town._panel.get_child(0).get_global_rect()), "ikkuna mahtuu ruudulle: %s" % id)
			await _shot("103_%s_%d" % [id, cash])
			town.close()
	_check(Rules.title("sawnoff").ends_with(" 1k") and Rules.title("rifle~1~hit=1").ends_with(" 2k") and Rules.title("axe") == "Kirves" and Rules.title("bow").ends_with(" 2k"), "aseen kädet nimen perässä")
	var hall: Object = town._cart("guns")
	Campaign.state["money"] = Campaign.cost(Rules.weapon("sawnoff")["price"])
	hall.add("guns", "sawnoff", 0)
	town.open("guns")
	_check(town._panel.find_children("hinta*", "Label", true, false).all(func(tag: Label) -> bool: return tag.get_theme_color("font_color") == Ui.SHORT), "kärryn sisältö vähennetään rahoista")
	town.close()
	town.open("arms")
	await _shot("103_kirja")
	town.close()
	# Suurennettu lappu: raksi palaa tauluun
	town.open("posters")
	await _wait(0.3)
	var sheets := get_nodes_in_group("laput")
	_check(not sheets.is_empty(), "taululla on lappuja")
	if not sheets.is_empty():
		var tap := InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.pressed = true
		sheets[0].gui_input.emit(tap)
		await _wait(0.2)
		await _press_cross(get_nodes_in_group("zoomaus")[0], "lappu", func() -> bool: return get_nodes_in_group("zoomaus").is_empty())
		_check(town._panel != null, "lapusta palataan tauluun")
	town.close()

	var b := await _open_battle("ranch", "kill", 12, {"difficulty": 3})
	b.show_info(b.enemies[0])
	await _press_cross(b._hud._choice, "vihollinen", func() -> bool: return b._hud._choice == null)
	b._hud.toggle_help()
	await _press_cross(b._hud._help, "ohje", func() -> bool: return b._hud._help == null)
	_check(b.state == b.State.PLAYER and b.player.cell == b._start, "raksin klikkaus ei liikuta pelaajaa")
	# Kohta 102
	var names: Array = Rules.section("units").values().map(func(u: Dictionary) -> String: return u.get("name", ""))
	_check(not names.any(func(n: String) -> bool: return n.ends_with(" mies") or n.ends_with(" nainen")) and Rules.unit("gang_tex")["name"] == "Texin jengiläinen", "jengiläisiä ei nimetä sukupuolen mukaan")
	for number in 6:
		b = await _open_battle("bandit_camp", "kill", 60 + number, {"difficulty": 4, "gang": "tex"})
		if b.enemies.any(func(e: Unit) -> bool: return e.unit_id == "gang_tex" and e.person.get("woman", false)):
			break
	var gang: Array = b.enemies.filter(func(e: Unit) -> bool: return e.unit_id == "gang_tex")
	_check(gang.any(func(e: Unit) -> bool: return e.person.get("woman", false)) and gang.all(func(e: Unit) -> bool: return e.display_name == "Texin jengiläinen"), "Texin jengi: %s" % [gang.map(func(e: Unit) -> String: return e.display_name)])


## Valikko, kaupunki ja kassakaappitehtävä alusta loppuun oikealla grafiikalla.
func _test_town() -> void:
	Campaign.save_path = "user://testi_%d.json" % OS.get_process_id()
	Engine.time_scale = 3.0
	change_scene_to_file("res://main.tscn")
	await _wait(1.0)
	await _shot("30_valikko")
	current_scene.choose_mode()
	await _wait(0.2)
	var ways: Array = current_scene._panel.find_children("*", "Button", true, false).map(func(knob: Button) -> String: return knob.text)
	_check(ways.find("Pelaa vapaasti") >= 0 and ways.find("Pelaa yhdellä elämällä") > ways.find("Pelaa vapaasti") and not ways.has("Valitse"), "tallennustavan napit kertovat, mitä ne aloittavat: %s" % [ways])
	await _shot("31_tila")
	current_scene.license(current_scene.begin.bind(false))
	await _wait(0.2)
	var last: LineEdit = current_scene.find_children("last", "LineEdit", true, false)[-1]
	last.text = " Mäkelä "
	last.text_changed.emit(last.text)
	await _shot("31b_lupa")
	var paper: Control = current_scene._panel
	paper._sheet.find_children("*", "Button", true, false)[1].pressed.emit()
	_check(paper.person["woman"] and paper._signature.text == "Rouva Mäkelä", "allekirjoitus seuraa valintoja: %s" % paper._signature.text)
	paper._sheet.find_children("*", "Button", true, false)[0].pressed.emit()
	last.text_submitted.emit(last.text)
	await process_frame
	_check(paper._stamp.visible and current_scene._panel == paper, "leima lyödään ennen kuin jatketaan")
	await _shot("31c_leima")
	await _until(func() -> bool: return current_scene._panel.has_method("finish"))
	await _wait(0.3)
	current_scene._panel.finish()   # luontiruutu: valmis hahmo kelpaa heti
	await _wait(1.0)
	_check(current_scene._player.display_name == "Herra Mäkelä", "nimi näkyy kaupungissa")
	var town: Node = current_scene
	await _until(func() -> bool: return town._tags.values().all(func(t: Label) -> bool: return t.modulate.a > 0.5))
	await _shot("32_kaupunki")
	_check(Campaign.weapons() == ["revolver"] and Campaign.number("tnt") == 0 and Campaign.state["knives"].size() == 1, "alussa vain revolveri ja puukko")
	_check(town._tags.values().all(func(t: Label) -> bool: return t.modulate.a > 0.5), "ensikäynnillä kaikki nimet näkyvät")
	await _until(func() -> bool: return town._tags.values().all(func(t: Label) -> bool: return t.modulate.a < 0.1))
	_check(town._tags.values().all(func(t: Label) -> bool: return t.modulate.a < 0.1), "nimet häipyvät")
	Campaign.state["money"] = 400
	Campaign.state["points"] = 2
	Campaign.state["injuries"] = ["kasi", "silma"]
	Campaign.state["perks"] = ["sitkea", "suojassa", "siteet"]
	Campaign.state["kits"] = 1
	town.open("perks")
	town._panel.show_tree("kill")
	await _wait(0.3)
	await _shot("34c_tappopuu")
	town.close()
	await _test_notebook(town)
	await _test_cart(town)
	town.open("guns")
	await _wait(0.3)
	await _shot("34d_asehylly")
	town.close()
	await _wait(0.1)
	for id: String in ["saloon", "store", "doctor", "map"]:
		# Oikea klikkaus rakennuksen seinään
		var tag: Label = town._tags[id]
		_stand_in_town(town, id)
		await _wait(0.5)
		var middle: Vector2 = town._camera.unproject_position((town._boxes[id] as AABB).get_center())
		_check(Rect2(Vector2.ZERO, tag.get_viewport_rect().size).encloses(tag.get_global_rect()), "nimi on kokonaan ruudulla: %s" % id)
		_mouse = root.get_final_transform() * middle
		var motion := InputEventMouseMotion.new()
		motion.position = _mouse
		Input.parse_input_event(motion)
		# Oikea osoitin voi osua testi-ikkunan päälle, joten paikka lähetetään uudelleen.
		var hover := func() -> void: Input.parse_input_event(motion.duplicate())
		await _until(func() -> bool:
				hover.call()
				return town._hovered == id)
		town.set_process_input(false)   # oikea hiiri ei siirrä osoitinta tarkistuksen aikana
		var alone := [false]
		await _until(func() -> bool:
				town._mouse = middle
				alone[0] = tag.modulate.a > 0.9 and town._tags.values().filter(func(t: Label) -> bool: return t.modulate.a > 0.5).size() == 1
				return alone[0])
		_check(alone[0], "vain hiiren alla olevan paikan nimi näkyy: %s%s" % [id, "" if alone[0] else ", hiirellä %s, päällä %s, paneeli %s, matkalla %s, näkyvissä %s" % [town._hovered, town.get_viewport().gui_get_hovered_control(), town._panel, town._going, town._tags.values().map(func(t: Label) -> float: return snappedf(t.modulate.a, 0.1))]])
		town.set_process_input(true)
		if id == "saloon":
			await _shot("33a_nimi")
		_click()
		await _until(func() -> bool: return town._panel != null)
		await _wait(0.3)
		_check(town._panel != null and town._player.cell == town._map["doors"][id], "kaupungissa pääsee: %s" % id)
		if id == "map":
			town._panel.select(1)
			await _wait(0.2)
		await _shot("33_" + id)
		town.close()
		await _wait(0.4)   # suljettu paneeli poistuu ruudunpäivityksen lopussa
	await _test_stroll(town)
	town.open("perks")
	await _wait(0.3)
	town._panel.show_perk("maihin")
	await _wait(0.3)
	await _shot("34_perkit")
	var learned: Array = Campaign.state["perks"].duplicate()
	Campaign.state["points"] = 9
	for i in 3:
		_check(Campaign.learn("nopeat") == (i < 2) and Campaign.learn("heitto"), "Nopeat jalat ja Heittokäsi, taso %d" % (i + 1))
	_check(not Campaign.can_learn("nopeat") and not Campaign.can_learn("heitto") and Campaign.number("points") == 4 and Campaign.effects()["move"] == 2 and Campaign.effects()["throw"] == 3, "Nopeissa jaloissa 2 tasoa, Heittokädessä 3")
	town.close()
	town.open("perks")
	await _wait(0.3)
	town._panel.show_perk("heitto")
	await _wait(0.3)
	await _shot("34d_heittokasi")
	Campaign.state["perks"] = learned
	town.close()
	town.open("craft")
	await _wait(0.3)
	await _shot("34b_valmistus")
	town.close()
	town.open("person")
	await _wait(0.3)
	await _shot("35_hahmo")
	Campaign.state["injuries"] = []
	Campaign.state["perks"] = ["sitkea"]
	Campaign.state["kits"] = 0

	# Kassakaappitehtävä: koodi kantajalta, saalis ja paluu
	var mission: Dictionary = Campaign.state["missions"][5]
	mission.merge({"objective": "loot", "kind": "ranch", "difficulty": 2, "seed": 77}, true)
	town.travel(mission)
	await _wait(1.8)
	var b: Node = current_scene
	_check(b._goal() == "loot" and b._safe != b.NO_CELL and b._is_quiet(), "tehtävässä on kassakaappi, kukaan ei tiedä pelaajasta")
	_check(b._action_here() == "flee", "lähtöpaikalta voi paeta")
	await _shot("36_tehtava")
	var beside: Vector3i = Combat.ORTHOGONAL.map(func(d: Vector3i) -> Vector3i: return b._safe + d).filter(func(c: Vector3i) -> bool: return b.grid.standable(c) and not b.grid.props.has(c))[0]
	for e: Unit in b.enemies.duplicate():
		if e != b._code_holder:
			e.last_breath_used = true
			b._hurt(e, 9999)
	if b.grid.units.has(beside):
		_place(b, b.grid.units[beside], b.grid.nearest_free(beside))
	var start: Vector3i = b.player.cell
	_place(b, b.player, beside)
	b._refresh_player_view()
	_check(b._action_here() == "", "ilman koodia kassakaappi ei aukea")
	b._hurt(b._code_holder, 9999)
	_check(b._has_code and b.state == b.State.PLAYER and b._action_here() == "loot", "koodi löytyy kantajalta, tehtävä jatkuu")
	Rules.section("injury")["chance"] = 1.0
	b._hurt(b.player, 60, false, "head")
	_check(b.player.injuries.size() == 1 and Rules.section("injuries")[b.player.injuries[0]]["place"] == "head", "60 vauriota päähän antaa pään vamman")
	b._hurt(b.player, 10)
	_check(b.player.injuries.size() == 1, "pieni osuma ei vammauta")
	var before: int = b.player.hp
	await b.try_heal()
	_check(b.player.hp == before + 35 and b.player.bandages == 0, "side parantaa 35 HP")
	b._watchers = b._look_out()
	_check(b.grid.routes_to(b.player.cell).keys().all(func(c: Vector3i) -> bool: return b._glimpsed(c) == b._in_sight(c)), "piirtäminen näkee samat ruudut kuin säännöt")
	b.player.actions = 2
	b._rig.focus(b.player.position, true)
	b._refresh_player_view()
	await _wait(0.5)
	await _shot("37_kassakaappi")
	await b.act()
	_check(b._looted and b.state == b.State.PLAYER, "saalis mukana, pitää vielä palata")
	_place(b, b.player, start)
	var money := Campaign.number("money")
	b._drop_knife(b.player.cell + Vector3i(1, 0, 0), b.player.knives.pop_front(), true)
	b._finish_player_action()
	await _go_home(b)
	_check(Campaign.state["knives"].size() == 1, "heitetty puukko palaa voiton jälkeen")
	await _wait(0.4)
	await _go_home(b)
	_check(b.state == b.State.OVER and Campaign.number("money") == money + int(mission["reward"]), "paluu lähtöpaikalle voittaa ja tuo palkkion")
	await _shot("38_voitto")

	# Kassakaappi aukeaa myös kahdella tai kolmella TNT:llä
	var safe := Prop.new("S", Vector3i.ZERO)
	safe.damage(1400)
	var first := safe.level
	safe.damage(800)
	_check(first == Prop.Level.FULL and safe.level < Prop.Level.FULL, "yksi TNT ei riitä kassakaappiin, kaksi riittää")

	# Jokainen kenttätyyppi kuvaan
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Campaign.save_path))
	Battle.mission = {}
	var hours := [9.0, 13.0, 17.5, 11.0]
	for i in 4:
		Battle.map_kind = Maps.KINDS[i]
		Battle.map_seed = 11 + i
		change_scene_to_file("res://battle.tscn")
		await _wait(1.2)
		var m: Node = current_scene
		m._set_hour(hours[i])
		await _shot("40_%s_alku" % Maps.KINDS[i])
		m._rig.focus(m.enemies[0].position, true)
		m._rig._distance = 24.0
		await _wait(0.9)
		await _shot("41_%s" % Maps.KINDS[i])
		m._rig._distance = 11.0
		m._rig.focus(m.enemies[-1].position, true)
		await _wait(0.7)
		await _shot("42_%s_lahi" % Maps.KINDS[i])

## Rosvoleiri oikealla grafiikalla: kuvat, tornin tikkaat ja hyppy.
func _test_camp() -> void:
	Engine.time_scale = 2.0
	Battle.map_seed = 7
	change_scene_to_file("res://battle.tscn")
	await _wait(0.8)
	var b: Node = current_scene
	b.player.max_hp = 100000
	b.player.hp = 100000
	await _shot("20_leiri_alku")
	for e: Unit in b.enemies:
		e.alert = true   # testi liikkuu taistelun tahtiin
	b._rig.focus(b.enemies[0].position, true)
	b._rig._distance = 24.0
	await _wait(1.0)
	await _shot("21_leiri")
	b._rig._distance = 11.0
	var tower: Vector3i = b.grid.floors.keys().filter(func(c: Vector3i) -> bool: return c.z == 2)[0]
	b._rig.focus(Unit.cell_to_world(tower), true)
	await _wait(0.8)
	await _shot("22_torni")
	var fire: Vector3i = b.grid.blocked.keys()[0]
	b._rig.focus(Unit.cell_to_world(fire), true)
	b._set_hour(21.5)
	await _wait(1.0)
	await _shot("23_nuotio_yo")
	b._set_hour(38.0)

	# Torniin: jokainen askel tikkailla ylös, sitten hyppy kaksi kerrosta alas
	for e: Unit in b.enemies:
		_place(b, e, Vector3i(0 + b.enemies.find(e), 0, 0))
		e.idle_turns = 0
	var foot: Vector3i = b.grid.ladders.keys().filter(func(c: Vector3i) -> bool: return b.grid.ladders.has(b.grid.ladders[c] + Vector3i(0, 1, 0)))[0]
	var top: Vector3i = b.grid.ladders[foot]
	_place(b, b.player, foot)
	b._rig._yaw = deg_to_rad(105.0)
	b._rig.focus(b.player.position + Vector3(0, 1.4, 0), true)
	b._rig._distance = 6.0
	b._refresh_player_view()
	b.player.actions = 100
	b.player.move_range = 3.0
	b._refresh_player_view()
	await _wait(0.5)
	Engine.time_scale = 1.0
	b.try_move(top)
	for i in 6:
		await _wait(0.3)
		await _shot("24_kiipeaa_%d" % i)
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	_check(b.player.cell == top, "tornin alatasolle pääsee tikkaita")
	await _wait(0.5)
	b._rig.focus(Unit.cell_to_world(foot) + Vector3(0, 1.4, 0), true)
	b.try_move(foot)
	for i in 6:
		await _wait(0.28)
		await _shot("25_laskeutuu_%d" % i)
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	_check(b.player.cell == foot, "samoja tikkaita pääsee alas")
	b.try_move(top)
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	Engine.time_scale = 2.0
	var second: Vector3i = b.grid.ladders[top + Vector3i(0, 1, 0)]
	b.try_move(second)
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	_check(b.player.cell == second, "toiset tikkaat vievät tornin huipulle")
	await _wait(0.5)
	await _shot("26_huipulla")
	var jumps: Dictionary = b.grid.flood(second, 6.0, false, true)["jump"]
	_check(not jumps.is_empty(), "huipulta voi hypätä suoraan maahan")
	b.player.actions = 2
	b._refresh_player_view()
	var target: Vector3i = b._reach["jump"].keys()[0]
	b._hover = target
	b._refresh_hover()
	await _shot("27_hyppy")
	var hp: int = b.player.hp
	b._rig.focus(Unit.cell_to_world(target) + Vector3(0, 2.4, 0), true)
	b._rig._distance = 9.0
	Engine.time_scale = 1.0
	b.try_move(target)
	for i in 4:
		await _wait(0.2)
		await _shot("28_hyppy_%d" % i)
	await _until(func() -> bool: return b.player.cell == target and b.player.hp < hp)
	_check(hp - b.player.hp >= 40 and hp - b.player.hp <= 80, "kahden kerroksen hyppy: 40-80 vauriota (%d)" % (hp - b.player.hp))


func _chance(g: Grid, from: Vector3i, to: Vector3i, head := false) -> int:
	return roundi(Combat.hit_info(g, from, to, head)["chance"] * 100)


func _test_combat() -> void:
	var t := Vector3i(10, 10, 0)
	var from := Vector3i(5, 10, 0)
	var open := _grid({})
	var half := _grid({Vector3i(9, 10, 0): "B"})
	var full := _grid({Vector3i(9, 10, 0): "W"})
	_check(_chance(open, from, t) == 65 and _chance(open, from, t, true) == 30, "avoin 65 %, pää 30 %")
	_check(_chance(half, from, t) == 40 and _chance(half, from, t, true) == 9, "half 40 %, pää 9 %")
	_check(_chance(full, from, t) == 15 and _chance(full, from, t, true) == 0, "full 15 %, pää 0 %")
	_check(_chance(open, Vector3i(4, 10, 0), t) == 65 and _chance(open, Vector3i(2, 10, 0), t) == 55, "yli 6 ruutua -1 / ruutu")
	_check(_chance(full, Vector3i(10, 5, 0), t) == 65 and _chance(full, Vector3i(15, 10, 0), t) == 65, "sivusta ja takaa suoja ei auta")
	_check(Combat.can_see(full, from, t), "yksittäisen seinän takaa kurkistetaan")
	var wall := {}
	for y in range(5, 16):
		wall[Vector3i(8, y, 0)] = "W"
	_check(not Combat.can_see(_grid(wall), from, t), "pitkä seinä estää näkyvyyden")
	_check(Combat.can_see(_grid(wall), from, Vector3i(8, 10, 0)), "seinää itseään voi ampua")

	_check(Combat.hit_info(open, from, t, true, {"disadvantage": 1})["dice"] == 3
			and roundi(Combat.hit_info(open, from, t, true, {"disadvantage": 1})["chance"] * 100) == 17, "vamma + pää: 3 noppaa, 17 %")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for disadvantage in 3:
		var info := Combat.hit_info(open, from, t, true, {"disadvantage": disadvantage})
		var hits := 0
		for i in 20000:
			hits += int(Combat.roll_d20(rng, info["dice"]).min() >= info["needed"])
		_check(absf(hits / 20000.0 - info["chance"]) < 0.015, "heitot vastaavat näytettyä prosenttia (%d noppaa: %.1f %%)" % [info["dice"], hits / 200.0])

	_check(_chance(open, Vector3i(9, 10, 0), t) == 55 and _chance(open, Vector3i(9, 9, 0), t) == 55, "iholla -2 (55 %)")
	_check(_chance(open, Vector3i(8, 10, 0), t) == 65, "kahden ruudun päässä ei -2")

	var carved := Prop.new("W", t)
	var node := carved.build_node()
	var before := carved.voxels.size()
	carved.damage(100)
	var gone := carved.carve(Vector3(10.0, 0.8, 10.5)).size()
	_check(gone > 0 and carved.voxels.size() == before - gone and carved.level == Prop.Level.FULL,
			"seinästä irtoaa voxeleita (%d / %d), suoja pysyy" % [gone, before])
	_check(not carved.voxels.has(Vector3i(0, 9, 5)) and carved.voxels.has(Vector3i(11, 9, 5)), "reikä syntyy osumapuolelle")
	carved.damage(200)
	carved.carve(Vector3(10.0, 0.8, 10.5))
	var top := 0
	for v: Vector3i in carved.voxels:
		top = maxi(top, v.y)
	_check(carved.level == Prop.Level.HALF and top < Prop.HALF_HEIGHT, "full -> half katkaisee seinän")
	carved.damage(250)
	carved.carve(Vector3(10.0, 0.8, 10.5))
	_check(carved.voxels.is_empty(), "tuhoutuneesta ei jää voxeleita")
	node.free()

	var plank := Prop.new("B", t)
	_check(plank.hp == 60.0 and not plank.damage(59) and plank.damage(1) and plank.level == Prop.Level.NONE, "laatikko kestää 60")
	var log_wall := Prop.new("W", t)
	log_wall.damage(290)
	_check(log_wall.level == Prop.Level.HALF and log_wall.hp == 70.0, "hirsiseinä: 290 vauriota -> half, ylimenevä jatkuu")
	log_wall.damage(70)
	_check(log_wall.level == Prop.Level.NONE, "hirsiseinä yhteensä 360")
	# Kohta 121: esinekohtaiset HP:t, muut materiaalista
	var hps := {"W": 240, "T": 200, "J": 200, "U": 140, "s": 60, "M": 400, "R": 300, "n": 300, "t": 200, "K": 200, "p": 140, "I": 120, "L": 120, "V": 80, "c": 80, "Y": 70, "B": 60, "Z": 60, "b": 40, "k": 40, "O": 40, "f": 30, "g": 25, "h": 120, "y": 40,
			"S": 1500, "X": 1000, "j": 750, "l": 750, "N": 500, "w": 200, "=": 100, "x": 100, "C": 30, "D": 20, "v": 10, "A": 10, "-": 10, "r": 10, "o": 40, "^": 2000, "_": 400}   # ovi: 40 * 1,5 = 60 HP, ei puolikasta vaihetta
	var wrong: Array = Rules.section("props").keys().filter(func(k: String) -> bool: return Prop.new(k, t).hp != float(hps.get(k, -1)) * (1.5 if Rules.section("props")[k]["cover"] == "full" else 1.0))
	_check(wrong.is_empty(), "suojien HP:t taulukon mukaan: %s" % [wrong])

	_check(Combat.in_cone(open, t, Vector3i(14, 10, 0), Vector3i(14, 11, 0)), "kartioon mahtuu 14 astetta sivussa")
	_check(not Combat.in_cone(open, t, Vector3i(14, 10, 0), Vector3i(12, 11, 0)), "27 astetta sivussa ei osu")
	_check(not Combat.in_cone(open, t, Vector3i(15, 10, 0), Vector3i(15, 10, 0)), "haulikon kantama 4")
	_check(Combat.shotgun_pass(null) == 1.0 and Combat.shotgun_pass(half.props[Vector3i(9, 10, 0)]) == 0.25
			and Combat.shotgun_pass(full.props[Vector3i(9, 10, 0)]) == 0.0, "haulikko: avoin 100 %, half 25 %, full 0 %")
	# Critti: vain 1,5 x optimietäisyyden sisällä, ei vaikuta osumiseen
	_check(Combat.crit_chance("revolver", Vector3i(1, 10, 0), t) == 0.1 and Combat.crit_chance("revolver", Vector3i(0, 10, 0), t) == 0.0,
			"revolverin critti 9 ruutuun asti, ei 10")
	_check(is_equal_approx(Combat.hit_info(open, from, t, false)["chance"], 0.65)
			and Combat.hit_info(open, from, t, false)["crit"] == 0.1, "critti ei nosta osumatodennäköisyyttä")

	# Haulikko: ensimmäinen esine ottaa täyden vaurion, takana olevat kuin suojassa
	var s := Vector3i(6, 10, 0)
	var row := _grid({Vector3i(8, 10, 0): "B", Vector3i(9, 10, 0): "B"})
	var hit := Combat.shotgun_props(row, s, Vector3i(9, 10, 0))
	_check(hit.get(Vector3i(8, 10, 0)) == 1.0 and hit.get(Vector3i(9, 10, 0)) == 0.25, "kaksi laatikkoa: 100 % ja 25 %")
	_check(Combat.shotgun_share(row, s, t, t) == 0.0625, "hahmo kahden laatikon takana 6,25 %")
	row = _grid({Vector3i(8, 10, 0): "W", Vector3i(9, 10, 0): "B"})
	hit = Combat.shotgun_props(row, s, Vector3i(8, 10, 0))
	_check(hit.get(Vector3i(8, 10, 0)) == 1.0 and not hit.has(Vector3i(9, 10, 0)), "full cover pysäyttää haulit")
	row = _grid({Vector3i(7, 10, 0): "B"})
	_check(Combat.shotgun_share(row, s, Vector3i(9, 10, 0), Vector3i(9, 10, 0)) == 1.0, "oman laatikon yli ammutaan esteettä")
	_check(Combat.shotgun_share(row, s, Vector3i(8, 10, 0), Vector3i(8, 10, 0)) == 0.25, "saman laatikon takana oleva on suojassa")
	_own_cover()

	# Ikkuna pitkässä seinässä
	wall[Vector3i(8, 10, 0)] = "I"
	var windowed := _grid(wall)
	_check(Combat.can_see(windowed, from, t), "ikkunasta näkee ja voi ampua läpi")
	_check(not Combat.can_see(windowed, Vector3i(5, 6, 0), Vector3i(11, 6, 0)), "ikkunan vierestä seinän läpi ei näe")
	_check(_chance(windowed, from, Vector3i(9, 10, 0)) == 40 and not windowed.is_free(Vector3i(8, 10, 0)), "ikkuna antaa half coverin eikä siitä kävellä")

	_check(Combat.blast_cells(open, t).size() == 9, "räjähdys on 3x3 ruutua")


## Kohta 118: vapautetut elävät kaupungissa
func _freed_folk() -> void:
	var s := Campaign.state
	var town: Node = current_scene
	var freed := Campaign.freed()
	_check(freed.size() == 3 and town._residents.folk.size() == 3 and s["deeds"]["barman"] == freed[0]["name"] and s["deeds"]["friend"] == freed[2]["name"], "vangista, tuomitusta ja matkalaisesta tulee asukkaita: %s" % [freed.map(func(p: Dictionary) -> String: return p["name"])])
	_check(freed.all(func(p: Dictionary) -> bool: return Looks.known(p["name"])["woman"] == p["woman"] and p["look"] == Looks.clean(p["look"], p["woman"])), "nimi sopii sukupuoleen")
	Campaign.save()
	Campaign.resume()
	_check(JSON.stringify(Campaign.freed()) == JSON.stringify(freed), "asukkaat säilyvät tallennuksessa")
	s = Campaign.state
	var told: Dictionary = Looks.stranger(Campaign._dice())
	Campaign._settle_in(told)
	_check(Campaign.freed()[3]["look"] == told["look"] and Campaign.freed()[3]["woman"] == told["woman"], "vapautettu näyttää samalta kuin tehtävässä")
	var old: Dictionary = s["deeds"].duplicate(true)
	s["deeds"] = {"friend": "Aino Lehto"}
	_check(Campaign.freed().size() == 1 and Campaign.freed()[0]["name"] == "Aino Lehto" and Campaign.freed()[0]["woman"], "vanhan tallennuksen ystävä muuttaa kaupunkiin")
	s["deeds"] = old
	while Campaign.freed().size() < 11:
		Campaign._settle_in({})
	var names := Campaign.freed().map(func(p: Dictionary) -> String: return p["name"])
	_check(names.all(func(n: String) -> bool: return names.count(n) == 1), "ei kahta samannimistä")
	var met := {}
	for day in 11:
		var crowd := Residents.today(Campaign.freed(), day)
		_check(crowd.size() == 8, "kadulla enintään 8")
		for p: Dictionary in crowd:
			met[p["name"]] = true
	_check(met.size() == 11, "joukko vaihtuu päivittäin")
	# Viisi minuuttia elämää: kaikki tilat, ei seinien sisällä, kaupunki pysyy käveltävänä
	var r := Residents.new()
	town.add_child(r)
	var blocked: int = town._grid.blocked.size()
	r.setup(town._grid, town._map, Campaign.freed(), 1, 12.0, town._player)
	r.set_process(false)
	_check(Residents._hidden(Vector3i(4, 11, 0)) and not Residents._hidden(Vector3i(9, 11, 0)), "ilmoitustaulun taakse ei istuta")
	var moods := {}
	var bad := 0
	for i in 6000:
		r._process(0.05)
		for one: Dictionary in r.folk:
			moods[one["mood"]] = true
			bad += int(not town._grid.is_free(one["unit"].cell))
			bad += int(one["unit"].visible == (one["mood"] == "in"))
	_check(moods.size() == 5 and bad == 0 and town._grid.blocked.size() == blocked, "kävelee, seisoo, istuu, juttelee ja käy sisällä: %s, virheitä %d" % [moods.keys(), bad])
	var shown: Dictionary = r.folk.filter(func(one: Dictionary) -> bool: return one["unit"].visible)[0]
	for i in 3:
		await process_frame   # kamera asettuu paikalleen
	shown["unit"].position = town._player.position + Vector3(2, 0, 0)
	var hit := r.at(town._camera.unproject_position(shown["unit"].position + Vector3(0, 0.9, 0)), town._camera)
	var miss := r.at(Vector2(-50, -50), town._camera)
	_check(hit != null and miss == null, "nimi löytyy hiirellä: %s, ohi %s, hahmo %s, kamera %s" % [hit, miss, shown["unit"].position, town._camera.global_position])
	r.queue_free()
	await _night()


## Kohta 119: yö näytetään, klikkaus ohittaa, ja lepo tapahtuu kerran
func _night() -> void:
	var s := Campaign.state
	var town: Node = current_scene
	_check(not Night.wanted(), "testeissä yö ohitetaan")
	s["money"] = 600
	var pal := Pals.roll(Campaign._dice())
	s["pals"] = [pal]
	for skip: bool in [false, true]:
		s["slept"] = false
		s["hp"] = 20
		var day := Campaign.number("day")
		var money := Campaign.number("money")
		Night.forced = true
		town._sleep("saloon", town._rest if not skip else town._sleep_rough, "Nukuit hyvin")
		Night.forced = false
		var night: Array = town._root.get_children().filter(func(n: Node) -> bool: return n is Night)
		_check(night.size() == 1 and Campaign.number("day") == day + 1 and Campaign.number("hp") > 20 and night[0]._sleepers.size() == 2, "yö alkaa, lepo on jo tallessa ja toveri nukkuu vieressä")
		if night.is_empty():
			break
		if skip:
			while night[0]._time < 0.8:
				await process_frame
			await _shot("119_talli")
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = true
			night[0]._input(click)
		else:
			await night[0].over
		await _wait(0.1)
		_check(not town._root.get_children().any(func(n: Node) -> bool: return n is Night) and not root.disable_3d and town._panel != null and Campaign.number("day") == day + 1, "aamulla palataan saluunaan, vain yksi yö")
		_check(money - Campaign.number("money") == (0 if skip else 40), "hinta peritään kerran")
	s["slept"] = true
	Night.forced = true
	town._sleep("saloon", town._rest, "")
	Night.forced = false
	_check(not town._root.get_children().any(func(n: Node) -> bool: return n is Night), "toista yötä ei näytetä")
	s["pals"] = []
	town.close()


## Kohta 117: haulikko ei vaurioita ampujan omaa suojaa. {suoja, laji, vihollinen, osuus vihollisesta}
func _own_cover() -> void:
	var s := Vector3i(6, 10, 0)
	for one: Array in [[Vector3i(1, 0, 0), "W", Vector3i(3, 0, 0), 1.0], [Vector3i(1, 0, 0), "W", Vector3i(4, 0, 0), 1.0], [Vector3i(1, 0, 0), "W", Vector3i(4, 1, 0), 1.0],
			[Vector3i(1, 0, 0), "B", Vector3i(3, 0, 0), 1.0], [Vector3i(1, 0, 0), "B", Vector3i(2, 0, 0), 0.25], [Vector3i(1, 1, 0), "B", Vector3i(2, 2, 0), 0.25],
			[Vector3i(1, 1, 0), "B", Vector3i(2, 1, 0), 0.25], [Vector3i(1, 1, 0), "B", Vector3i(3, 2, 0), 1.0], [Vector3i(1, 1, 0), "B", Vector3i(3, 3, 0), 1.0]]:
		var g := _grid({s + one[0]: one[1]})
		var aim: Vector3i = s + one[2]
		var share := Combat.shotgun_share(g, s, aim, aim)
		_check(Combat.can_see(g, s, aim) and Combat.is_own_cover(s, s + one[0], aim) and Combat.shotgun_props(g, s, aim).is_empty() and share == one[3], "oma suoja %s %s, vihollinen %s: %.2f, esteet %s" % [one[1], one[0], one[2], share, Combat.shotgun_props(g, s, aim)])
		_check(Combat.shotgun_props(g, s, s + one[0]).get(s + one[0]) == 1.0, "omaan suojaan tähdätty laukaus vaurioittaa sitä")
	var both := _grid({s + Vector3i(1, 0, 0): "B", s + Vector3i(3, 0, 0): "B"})
	_check(Combat.shotgun_props(both, s, s + Vector3i(4, 0, 0)) == {s + Vector3i(3, 0, 0): 1.0} and Combat.shotgun_share(both, s, s + Vector3i(4, 0, 0), s + Vector3i(4, 0, 0)) == 0.25, "vihollisen oma suoja vaurioituu ja suojaa kuten ennenkin")


## Maassa suoja on tasoa parempi, paitsi avoimessa läheltä.
func _test_prone() -> void:
	var t := Vector3i(10, 10, 0)
	var from := Vector3i(5, 10, 0)
	var low := {"prone": true, "hidden": true}
	var open := _grid({})
	var half := _grid({Vector3i(9, 10, 0): "B"})
	var full := _grid({Vector3i(9, 10, 0): "W"})
	var chance := func(g: Grid, at: Vector3i, stats: Dictionary) -> int: return roundi(Combat.hit_info(g, at, t, false, stats)["chance"] * 100)
	_check(chance.call(open, from, low) == 40 and chance.call(half, from, low) == 15 and chance.call(full, from, low) == 2, "maassa: avoin 40 %, half 15 %, full 2 %")
	_check(chance.call(full, from, {"prone": true}) == 15, "maasta ampuminen vie lisänopan hyödyn")
	_check(chance.call(open, Vector3i(8, 10, 0), low) == 65 and chance.call(half, Vector3i(8, 10, 0), low) == 15, "2 ruudun päästä avoimessa ei auta, suojan takana auttaa")
	_check(chance.call(open, from, {"lying": true}) == 55, "maasta ampuessa -2")
	_check(Combat.shotgun_share_unit(open, Vector3i(7, 10, 0), t, t, low) == 0.25 and Combat.shotgun_share_unit(open, Vector3i(8, 10, 0), t, t, low) == 1.0
			and Combat.shotgun_share_unit(half, Vector3i(7, 10, 0), t, t, low) == 0.0, "haulikko maassa olevaan: 25 %, läheltä 100 %, suojassa 0 %")


## Terve lähestyy, haavoittunut perääntyy, eikä kukaan tule iholle.
func _test_ai() -> void:
	var g := _grid({})
	var player := Vector3i(10, 10, 0)
	for id: String in ["bandit", "shotgun_bandit"]:
		var enemy := Unit.new()
		enemy.setup(id, Vector3i(10, 18, 0), {"body": {}, "left": {}, "right": {}}, Color.WHITE)
		var healthy := _walk_ai(g, enemy, player)
		_check(healthy < 8.0 and healthy >= 2.0, "%s terveenä lähestyy, jää %.1f ruudun päähän" % [id, healthy])
		enemy.cell = Vector3i(10, 13, 0)
		enemy.hp = 30
		var wounded := _walk_ai(g, enemy, player)
		_check(wounded > healthy and wounded > 6.0, "%s haavoittuneena perääntyy %.1f ruudun päähän" % [id, wounded])
		_check(EnemyAI.fear(enemy) > 0.7, "%s: pelko kasvaa vaurioista (%.2f)" % [id, EnemyAI.fear(enemy)])
		enemy.free()


func _walk_ai(g: Grid, enemy: Unit, player: Vector3i) -> float:
	for i in 7:
		var path := EnemyAI.best_path(g, enemy, player, {})
		if not path.is_empty():
			enemy.cell = path[-1]
	return Combat.plan(enemy.cell - player).length()


func _place(b: Node, unit: Unit, c: Vector3i) -> void:
	b.grid.units.erase(unit.cell)
	b.grid.units[c] = unit
	unit.cell = c
	unit.position = Unit.cell_to_world(c)


func _test_battle() -> void:
	Engine.time_scale = 4.0  # nopeuttaa animaatioita, ei muuta sääntöjä
	change_scene_to_file("res://battle.tscn")
	await _wait(0.5)
	var b: Node = current_scene
	b.rng.seed = 3
	b.player.max_hp = 100000
	b.player.hp = 100000
	_check(b.player.actions == 2 and b.enemies.size() == 2, "alussa 2 toimintoa ja 2 vihollista")

	# Liike hiirellä
	var start: Vector3i = b.player.cell
	await _hover(b, start + Vector3i(1, -1, 0), 0.0)
	await _shot("1_liike")
	_click()
	await _until(func() -> bool: return b.state == b.State.PLAYER and b.player.actions == 1)
	_check(b.player.cell == start + Vector3i(1, -1, 0) and b.player.actions == 1, "klikkaus siirtää, maksaa 1 toiminnon")

	# Revolveri näppäimellä ja hiirellä
	var bandit: Unit = b.enemies.filter(func(e: Unit) -> bool: return e.weapons[0] == "revolver")[0]
	var brute: Unit = b.enemies.filter(func(e: Unit) -> bool: return e.weapons[0] == "shotgun")[0]
	_place(b, bandit, Vector3i(5, 12, 0))
	bandit.hp = 1000  # onnekas pääosuma ei saa tappaa testin kohdetta
	_key(KEY_1)
	await _until(func() -> bool: return b.weapon == "revolver")
	_key(KEY_H)
	await _until(func() -> bool: return b.mode == "head")
	_check(b.weapon == "revolver" and b.mode == "head", "1 valitsee revolverin, H tähtää päähän")
	await _hover(b, bandit.cell, 0.9)
	_check(b._hover == bandit.cell, "hiiri vihollisen päällä valitsee vihollisen")
	await _shot("2_revolveri")
	_click()
	await b.player_turn_started
	print("rosvon HP päälaukauksen jälkeen: %d / 1000" % bandit.hp)
	_check(b.player.ammo["revolver"] == 5, "laukaus kuluttaa panoksen, viimeinen toiminto päättää vuoron")
	_check(b.player.actions == 2 and b.turn_number == 2, "uusi vuoro palauttaa toiminnot")

	# Haulikko, molemmat piiput, kaksi kohdetta avoimessa maastossa
	for c: Vector3i in b.grid.props.keys():
		if c.y > 7 and c.y < 14 and c.x < 11:
			b.grid.props[c].node.queue_free()
			b.grid.props.erase(c)
	b.grid.changed()
	_place(b, b.player, Vector3i(3, 10, 0))
	_place(b, bandit, Vector3i(6, 10, 0))
	_place(b, brute, Vector3i(7, 11, 0))
	bandit.hp = 1000
	brute.hp = 1000
	b.weapon = "shotgun"
	b.player.hold("shotgun")
	b.mode = "both"
	b._rig.focus(b.player.position, true)
	b._refresh_player_view()
	await _hover(b, bandit.cell, 0.9)
	await _shot("3_haulikko")
	b._rig._distance = 5.0
	await _wait(0.6)
	await _shot("3b_lahi")
	b._rig.focus(Vector3(6, 0, 5))
	b._rig._distance = 9.0
	await _wait(0.8)
	await _shot("3c_talo")
	b._rig._distance = 13.0
	b._rig.focus(b.player.position, true)
	await _wait(0.6)
	await _hover(b, bandit.cell, 0.9)
	_click()
	await _until(func() -> bool: return b.state == b.State.PLAYER and b.player.actions == 1)
	_check(bandit.hp <= 920 and brute.hp <= 920, "haulikko osuu molempiin kartiossa")
	_check(b.player.ammo["shotgun"] == 0 and not b._can_use("shotgun"), "molemmat piiput tyhjenevät")
	_check(b.weapon == "shotgun", "ammuttu haulikko jää valituksi")
	b._on_command("cancel")
	b._on_command("shotgun")
	_check(b.weapon == "shotgun" and b._aim_info(bandit.cell)["hint"].begins_with("Ase on tyhjä"), "tyhjän aseen voi valita, vihje kehottaa lataamaan")
	_check(not await b.try_attack(bandit.cell), "tyhjällä ei voi ampua")
	await _wait(0.3)
	await _shot("3d_tyhja")
	b.try_reload("shotgun")
	await b.player_turn_started
	_check(b.player.ammo["shotgun"] == 2, "lataus täyttää haulikon ja maksaa toiminnon")

	# Räjähdys: suojan takana puolet, suoja tuhoutuu
	var center := Vector3i(8, 10, 0)
	_place(b, b.player, Vector3i(1, 9, 0))
	_place(b, bandit, center + Vector3i(1, 0, 0))
	_place(b, brute, center + Vector3i(-1, 1, 0))
	for c: Vector3i in [center + Vector3i(0, 1, 0), center + Vector3i(0, -1, 0)]:
		b.grid.props[c] = Prop.new("B", c)
		b.add_child(b.grid.props[c].build_node())
	b.grid.changed()
	bandit.hp = 1000
	brute.hp = 1000
	b.explode(center)
	var open_damage := 1000 - bandit.hp
	var covered_damage := 1000 - brute.hp
	_check(open_damage >= 80 and open_damage <= 140, "TNT avoimessa 80-140 (%d)" % open_damage)
	_check(covered_damage >= 40 and covered_damage <= 70, "TNT suojan takana puolet (%d)" % covered_damage)
	_check(not b.grid.props.has(center + Vector3i(0, 1, 0)), "TNT tuhoaa laatikon")
	await _wait(0.06)
	await _shot("4_rajahdys")

	# TNT:n heitto ja sytytyslanka
	b._refresh_player_view()
	b._on_command("tnt")
	var threw: bool = await b.try_attack(Vector3i(3, 12, 0))
	_check(threw and b.player.tnt == 2 and b.tnt_list.size() == 1, "TNT:n heitto")
	var fuse: int = b.tnt_list[0]["turns"]
	_check(fuse >= 1 and fuse <= 4, "viive 1-4 vuoroa (nyt %d)" % fuse)
	for i in fuse:
		_check(b.tnt_list.size() == 1, "TNT odottaa, vuoro %d" % (i + 1))
		b.end_turn()
		await b.player_turn_started
	_check(b.tnt_list.is_empty(), "TNT räjähtää viiveen jälkeen")

	# Parveke romahtaa: päällä oleva putoaa ja alla oleva saa vaurion
	_place(b, b.player, Vector3i(9, 9, 0))
	_place(b, bandit, Vector3i(11, 12, 1))
	_place(b, brute, Vector3i(12, 11, 0))
	bandit.hp = 1000
	brute.hp = 1000
	b._refresh_player_view()
	b._rig.focus(Vector3(12, 1, 12), true)
	await _wait(0.4)
	await _shot("7_parveke")
	var post: Prop = b.grid.props[Vector3i(11, 11, 0)]
	b._damage_prop(post, 400, b.player.cell)
	b._settle()
	await _wait(0.15)
	await _shot("8_romahdus")
	await _wait(0.8)
	await _shot("9_romahduksen_jalkeen")
	_check(bandit.cell.z == 0 and 1000 - bandit.hp >= 20 and 1000 - bandit.hp <= 40, "parvekkeelta putoaa, 20-40 vauriota (%d)" % (1000 - bandit.hp))
	_check(1000 - brute.hp >= 15 and 1000 - brute.hp <= 30, "romahduksen alle jäävä saa 15-30 vauriota (%d)" % (1000 - brute.hp))
	_check(b.grid.unsupported().is_empty() and b.grid.units.get(bandit.cell) == bandit, "romahduksen jälkeen kenttä on ehjä")
	# Hiirellä katolle
	_place(b, b.player, Vector3i(2, 3, 0))
	b._rig.focus(b.player.position, true)
	b._refresh_player_view()
	await _wait(0.3)
	await _hover(b, Vector3i(3, 3, 1), 0.0)
	_check(b._hover == Vector3i(3, 3, 1), "hiiri valitsee katon ruudun")
	_click()
	await _until(func() -> bool: return b.state == b.State.PLAYER and b.player.cell.z == 1)
	_check(b.player.cell == Vector3i(3, 3, 1), "tikkaita pääsee katolle")
	await _wait(0.5)
	await _shot("10_katolla")

	await _test_survival(b, bandit, brute)

	# Voitto ja uudelleenaloitus
	b._hurt(bandit, 5000)
	_check(b.enemies.size() == 1 and b.state != b.State.OVER, "yksi vihollinen kuoli, taistelu jatkuu")
	b._hurt(brute, 5000)
	_check(b.state == b.State.OVER, "kaikki kuolleet: voitto")
	await _wait(0.3)
	await _shot("5_voitto")
	for hour: float in [19.3, 23.0]:
		b._set_hour(hour)
		await _wait(0.8)
		await _shot("6_klo_%d" % int(hour))
	_key(KEY_F5)
	await _wait(0.5)
	_check(current_scene != null and current_scene != b and current_scene.turn_number == 1, "F5 aloittaa alusta")


## Survival-perkit oikeassa taistelussa: maihinmeno, suojasta suojaan, suojan tuhoutuminen, hengähdys ja leikkaussarja.
func _test_survival(b: Node, bandit: Unit, brute: Unit) -> void:
	var p: Unit = b.player
	p.effects = {"prone": 1, "dash": 1, "rally": 1, "last_breath": 1}
	for x in range(1, 9):
		for y in range(8, 14):
			var c := Vector3i(x, y, 0)
			if b.grid.props.has(c):
				b.grid.props[c].node.queue_free()
				b.grid.props.erase(c)
	for c: Vector3i in [Vector3i(1, 11, 0), Vector3i(8, 11, 0)]:
		b.grid.props[c] = Prop.new("B", c)
		b.add_child(b.grid.props[c].build_node())
	_place(b, p, Vector3i(1, 10, 0))
	_place(b, bandit, Vector3i(6, 9, 0))
	_place(b, brute, Vector3i(16, 2, 0))
	bandit.hp = 1000
	b.grid.changed()
	p.actions = 2
	p.move_range = 3.0
	b._refresh_player_view()
	_check(b._reach["cost"].has(Vector3i(8, 10, 0)) and b._move_price(Vector3i(8, 10, 0)) == 2
			and not b._reach["cost"].has(Vector3i(7, 12, 0)), "suojasta suojaan pääsee ruudun pidemmälle, avoimeen ei")

	b._rig.focus(p.position, true)
	await _wait(0.3)
	_mouse = root.get_final_transform() * b._rig.camera.unproject_position(bandit.position + Vector3(0, 0.9, 0))
	_click(MOUSE_BUTTON_RIGHT)
	await _until(func() -> bool: return b._hud._choice != null)
	_check(b._hud._choice != null, "oikea nappi avaa vihollisen tiedot")
	await _wait(0.2)
	await _shot("11_tiedot")
	_key(KEY_ESCAPE)
	await _until(func() -> bool: return b._hud._choice == null)
	_check(b._hud._choice == null and b.state == b.State.PLAYER, "Esc sulkee tiedot")

	_key(KEY_X)
	await _until(func() -> bool: return b.state == b.State.PLAYER and p.actions == 1)
	_check(p.prone and b._reach["cost"].size() == 1, "maihinmeno maksaa toiminnon, maassa ei voi liikkua")
	b._rig._distance = 6.0
	b._rig.focus(p.position, true)
	await _wait(0.7)
	await _shot("12_maassa")
	b.weapon = "shotgun"
	p.hold("shotgun")
	await _wait(0.5)
	await _shot("12b_maassa_haulikko")
	b.weapon = ""
	p.actions = 2
	b._refresh_player_view()
	await b.try_prone()
	_check(not p.prone and p.actions == 1, "nouseminen maksaa toiminnon")

	# Vain vihollisen rikkoma suoja antaa hyödyn
	var box: Prop = b.grid.props[Vector3i(1, 11, 0)]
	b._attacker = p
	box.hp = 1000.0
	b._check_rally(box)
	_check(p.rally_turns == 0, "oma laukaus ei anna hyötyä")
	b._attacker = bandit
	box.hp = 10.0
	b._damage_prop(box, 50, bandit.cell)
	b._settle()
	_check(p.rally_turns == 2 and b._attacker == null, "vihollisen rikkoma suoja antaa kaksi vuoroa")
	p.rally_turns = 0

	p.injuries = ["jalka", "kasi"]
	p.kits = 1
	p.actions = 2
	b._refresh_player_view()
	b.choose_injury()
	await _wait(0.2)
	await _shot("13_leikkaussarja")
	_check(await b.try_kit("jalka") and p.injuries == ["kasi"] and p.kits == 0 and p.healed == 1, "leikkaussarja parantaa valitun vamman")
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	p.hp = 30
	b._hurt(p, 500)
	_check(p.hp == 1 and p.injuries.size() == 2 and b.state != b.State.OVER, "viimeinen hengähdys: 1 HP ja varma vamma")
	p.max_hp = 100000
	p.hp = 100000
	b._rig._distance = 13.0


## Botti pelaa pelaajan puolta samalla ajattelulla kuin viholliset.
func _simulate(first_seed: int) -> void:
	Engine.time_scale = 100.0
	var deadline := Time.get_ticks_msec() + SIM_SECONDS * 1000
	var wins := 0
	var games := 0
	var turns := 0
	while Time.get_ticks_msec() < deadline:
		Battle.map_seed = first_seed + games
		change_scene_to_file("res://battle.tscn")
		await process_frame
		await process_frame
		var b: Node = current_scene
		b.rng.seed = first_seed + games
		while b.state != b.State.OVER and b.turn_number < 90 and Time.get_ticks_msec() < deadline + 15000:
			if b.state != b.State.PLAYER:
				await process_frame
				continue
			await _bot_action(b)
			if b.grid.units.size() != b.enemies.size() + b.friends.size() + int(b.player.hp > 0):
				_check(false, "ruudukon varaukset eivät täsmää")
				return
		if b.state != b.State.OVER and b.turn_number < 90:
			break
		games += 1
		turns += b.turn_number
		wins += int(b.enemies.is_empty())
		if b.state != b.State.OVER:
			_check(false, "peli %d ei ratkennut 90 vuorossa: pelaaja %s, viholliset %s" % [games, b.player.cell, b.enemies.map(func(e: Unit) -> Array: return [e.cell, e.weapons, e.ammo, e.hp, e.idle_turns, "näkee" if Combat.can_see(b.grid, e.cell, b.player.cell) else "ei näe", b.player.hp, b.player.ammo, b.grid.routes_to(e.cell).get(b.player.cell, -1.0)])])
	if _measuring != "":
		print("MITTAUS %s pelit=%d voitot=%d vuorot=%.1f" % [_measuring, games, wins, float(turns) / games])
	print("botti: %d taistelua, %d voittoa, keskimäärin %.1f vuoroa" % [games, wins, float(turns) / games])
	_check(games > 0, "taistelut pelattiin loppuun")


## Lähietäisyydellä molemmat piiput, muuten revolverilla paras odotusarvo. Suojassa odotetaan.
func _bot_action(b: Node) -> void:
	var p: Unit = b.player
	var best: Unit = null
	var value := 0.0
	var head := false
	for enemy: Unit in b.enemies:
		if not b._seen(enemy):
			continue
		if b._can_use("shotgun") and Combat.in_cone(b.grid, p.cell, enemy.cell, enemy.cell) \
				and Combat.cover_for(b.grid, enemy.cell, p.cell) == null:
			b.weapon = "shotgun"
			b.mode = "both" if p.ammo["shotgun"] == 2 else ""
			await b.try_attack(enemy.cell)
			return
		if Combat.can_see(b.grid, p.cell, enemy.cell):
			for aim_head: bool in [false, true]:
				var v: float = Combat.hit_info(b.grid, p.cell, enemy.cell, aim_head)["chance"] * (3.0 if aim_head else 1.0)
				if v > value:
					best = enemy
					value = v
					head = aim_head
	var walks: bool = p.actions <= 0 and not b._rest.is_empty()   # kohta 167: enää loppumatka jäljellä
	if p.ammo["shotgun"] < p.capacity("shotgun") and not walks:
		await b.try_reload("shotgun")
	elif p.ammo["revolver"] == 0 and not walks:
		await b.try_reload("revolver")
	elif best != null and p.shots_left > 0 and not walks:
		b.weapon = "revolver"
		b.mode = "head" if head else ""
		await b.try_attack(best.cell)
	else:
		var target := p.cell
		var wait: bool = not b._is_quiet() and b.turn_number % 12 < 7
		for c: Vector3i in b._reach["cost"]:
			if wait and _bot_safety(b, c) > _bot_safety(b, target):
				target = c
		if target == p.cell and (b.turn_number % 2 == 0 or not wait):
			var distance: Dictionary = b.grid.routes_to(b.enemies[0].cell)
			for c: Vector3i in b._reach["cost"]:
				if b._reach["cost"][c] <= p.move_range * b._pace() and distance.get(c, INF) < distance.get(target, INF):
					target = c
			if target == p.cell and b._is_quiet():
				# Katolle pääsee vain tikkaita: kuljetaan pelaajan omaa reittiä.
				for c in Grid.path_to(b.grid.flood(p.cell, INF, true), b.enemies[0].cell):
					if b._reach["cost"].has(c):
						target = c
		if not await b.try_move(target):
			b.end_turn()


func _bot_safety(b: Node, c: Vector3i) -> int:
	var total := 0
	for enemy: Unit in b.enemies:
		if not b._seen(enemy):
			continue   # piilossa olevan paikkaa ei tiedä
		var cover := Combat.cover_for(b.grid, c, enemy.cell)
		total += 0 if cover == null else cover.level
	return total

func _hover(b: Node, c: Vector3i, height: float) -> void:
	_mouse = root.get_final_transform() * b._rig.camera.unproject_position(Unit.cell_to_world(c) + Vector3(0, height, 0))
	var motion := InputEventMouseMotion.new()
	motion.position = _mouse
	Input.parse_input_event(motion)
	await _until(func() -> bool: return b._hover == c)


func _click(which := MOUSE_BUTTON_LEFT) -> void:
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = which
		click.position = _mouse
		click.pressed = pressed
		Input.parse_input_event(click)


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout


## Odottaa ehtoa enintään 15 sekuntia, joten hidas kone ei riko testiä.
## Suoritetun tehtävän jälkeen pelaaja palaa kaupunkiin napista.
func _go_home(b: Node) -> void:
	await _until(func() -> bool: return b.state in [b.State.PLAYER, b.State.OVER])
	if b.state == b.State.OVER:
		return
	_check(b._done and b._hud._buttons["return"].visible, "tehtävä on suoritettu ja nappi näkyy")
	b._filming = false
	b._on_command("return")


func _until(condition: Callable) -> void:
	var deadline := Time.get_ticks_msec() + 15000
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await process_frame


func _shot(shot_name: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[1].path_join(shot_name + ".png"))


# --- Aseet, lähitaistelu ja tappopuu ---

func _soldier(id: String, c: Vector3i, effects := {}) -> Unit:
	var u := Unit.new()
	u.setup(id, c, {}, Color.WHITE)
	u.equip(effects, [])
	return u


func _test_weapons() -> void:
	var g := _grid({})
	var t := Vector3i(10, 10, 0)
	var u := _soldier("player", Vector3i(9, 10, 0))
	var expected := {25: 25, 26: 40, 45: 40, 46: 60, 70: 60, 71: 75, 100: 75, 101: 85, 125: 85, 126: 100}
	var right := true
	for hp: int in expected:
		u.hp = hp
		right = right and roundi(Combat.hit_info(g, u.cell, t, false, u.stats("knife"))["chance"] * 100) == expected[hp]
	_check(right, "lähitaistelun osumat HP:n mukaan 25 / 40 / 60 / 75 / 85 / 100 %")
	u.hp = 100
	var chance := func(id: String, from: Vector3i, mode := "", extra := 0, head := false) -> int:
		return roundi(Combat.hit_info(g, from, t, head, u.stats(id, mode, extra))["chance"] * 100)
	_check(chance.call("pick", u.cell) == 65 and chance.call("machete", u.cell, "", -7) == 40, "hakku -2, macheten kaksi iskua -7")
	_check(chance.call("pistol", Vector3i(5, 10, 0)) == 75, "pistooli +2 osumiin")
	_check(chance.call("rifle", Vector3i(8, 10, 0)) == 55 and chance.call("rifle", Vector3i(6, 10, 0)) == 65 and chance.call("rifle", Vector3i(2, 10, 0)) == 65 and chance.call("rifle", Vector3i(1, 10, 0)) == 60, "kivääri: paras 4-8 ruutua, alle ja yli -1 / ruutu")
	_check(chance.call("bow", Vector3i(5, 10, 0)) == 65 and chance.call("bow", Vector3i(4, 10, 0)) == 60, "jousen optimi 5")
	_check(chance.call("revolver", Vector3i(7, 10, 0), "fan") == 65 and chance.call("revolver", Vector3i(6, 10, 0), "fan", -4) == 40, "Fanhammer: optimi 3, vähennykset")
	_check(Combat.crit_chance("knife", u.cell, t, false, u.stats("knife")) == 0.1 and Combat.crit_chance("knife", u.cell, t, false, u.stats("knife", "throw")) == 0.4
			and Combat.crit_chance("axe", u.cell, t, false, u.stats("axe", "sweep")) == 0.0 and Combat.crit_chance("elephant", u.cell, t) == 0.0, "critit: puukko 10 %, heitto 40 %, kaari ja norsupyssy 0")
	var covered := _grid({Vector3i(10, 9, 0): "W", Vector3i(9, 10, 0): "B"})
	_check(roundi(Combat.hit_info(covered, Vector3i(9, 9, 0), t, false, u.stats("knife"))["chance"] * 100) == 75 and not Combat.can_strike(covered, Vector3i(9, 9, 0), t), "suoja ei auta lyöntiin, mutta kulman läpi ei lyödä")
	_check(roundi(Combat.hit_info(_grid({Vector3i(9, 10, 0): "B"}), Vector3i(7, 10, 0), t, false, u.stats("knife", "throw"))["chance"] * 100) == 50, "heittoon suoja vaikuttaa")
	_check(Combat.sweep_cells(g, u.cell, t).size() == 3 and Vector3i(10, 9, 0) in Combat.sweep_cells(g, u.cell, t) and Vector3i(10, 11, 0) in Combat.sweep_cells(g, u.cell, t), "kirveen kaari on kolme ruutua")
	_check(Combat.in_cone(g, t, Vector3i(12, 10, 0), Vector3i(12, 12, 0), u.stats("sawnoff")) and not Combat.in_cone(g, t, Vector3i(14, 10, 0), Vector3i(14, 10, 0), u.stats("sawnoff")), "sahattu haulikko: 90 astetta, 3 ruutua")
	u.equip({"shotgun_range": 1, "shotgun_spread": 0.25, "shotgun_damage": 0.15, "rifle_range": 4, "rifle_aim": 1, "steady": 3, "pistol_head": 5, "pistooli_head_multiplier": 2, "pistol_crit": 0.15}, [])
	var wall := _grid({Vector3i(9, 10, 0): "W"})
	_check(is_equal_approx(Combat.shotgun_pass(wall.props[Vector3i(9, 10, 0)], u.stats("shotgun")), 0.25) and Combat.shotgun_range(t, u.stats("shotgun")) == 5 and Combat.shotgun_range(t, u.stats("sawnoff")) == 4, "Hajonta: kantama +1, full päästää 25 %")
	_check(is_equal_approx(u.stats("shotgun")["damage"], 0.15) and u.stats("revolver")["damage"] == 0.0, "Kova ruuti koskee vain haulikoita")
	var aimed := Combat.hit_info(g, Vector3i(2, 10, 0), t, true, u.stats("rifle"))
	_check(aimed["dice"] == 1 and aimed["total"] == 3 + 3 - 2, "Tarkka tähtäys: pää yhdellä nopalla, vakaa käsi +3")
	u.moved = true
	u.aim_used = true
	_check(Combat.hit_info(g, Vector3i(2, 10, 0), t, true, u.stats("rifle"))["dice"] == 2 and u.stats("rifle")["steady"] == 0, "toinen päälaukaus ja liike vievät hyödyt")
	_check(Combat.hit_info(g, Vector3i(5, 10, 0), t, true, u.stats("pistol"))["total"] == 3 + 2 - 2 + 5 and u.stats("pistol")["head_multiplier"] == 2 and u.stats("revolver")["head_multiplier"] == 0, "pistoolin pääperkit")
	_check(Combat.in_watch(g, t, Vector3i(14, 10, 0), Vector3i(14, 12, 0), u.stats("revolver")) and not Combat.in_watch(g, t, Vector3i(14, 10, 0), Vector3i(12, 12, 0), u.stats("revolver")), "overwatch 60 astetta")
	_check(Combat.passes_through(g, Vector3i(5, 10, 0), Vector3i(8, 10, 0), Vector3i(11, 10, 0)) and not Combat.passes_through(g, Vector3i(5, 10, 0), Vector3i(8, 10, 0), Vector3i(11, 12, 0)), "luoti jatkaa samalla linjalla")
	u.free()


## Aseiden osto, vaihto ja myynti sekä tappopuun pisteet.
func _test_buying() -> void:
	var s := Campaign.state
	s["money"] = 920
	s["arms"]["two"] = "shotgun"
	_check(Campaign.weapons() == ["revolver", "shotgun"] and s["knives"].size() == 1, "alussa revolveri, haulikko ja puukko")
	_check(not Campaign.carry_knives() and Campaign.buy_weapon("machete") and s["arms"]["melee"] == "" and s["stash"] == ["machete"], "machete menee varastoon, kun paikalla on puukko")
	_check(Campaign.carry("machete", "melee") and s["arms"]["melee"] == "machete" and s["knives"].size() == 1, "machete vaihtuu puukon tilalle, puukko jää varastoon")
	_check(Campaign.carry_knives() and s["arms"]["melee"] == "" and s["stash"] == ["machete"] and Campaign.carry("machete", "melee"), "puukot voi ottaa takaisin")
	_check(Campaign.buy_weapon("rifle") and s["stash"] == ["rifle"], "kivääri menee varastoon")
	_check(Campaign.carry("rifle", "two") and Campaign.weapons() == ["revolver", "rifle"] and s["stash"] == ["shotgun"], "kivääri vaihtuu haulikon tilalle")
	# Kohta 104: saatu ase tulee tyhjälle paikalle, täydeltä paikalta varastoon
	var before_empty: Dictionary = s.duplicate(true)
	s["arms"] = {"one": "revolver", "one2": "", "two": "", "melee": ""}
	s["stash"] = []
	s["knives"] = []
	s["money"] = 5000
	_check(Campaign.buy_weapon("bow") and s["arms"]["two"] == "bow" and Campaign.buy_weapon("rifle") and s["stash"] == ["rifle"], "ensimmäinen 2h käteen, toinen varastoon")
	_check(Campaign.buy_weapon("axe") and s["arms"]["melee"] == "axe" and Campaign.buy_weapon("revolver") and s["arms"]["one2"] == "" and s["stash"] == ["rifle", "revolver"], "kirves tyhjälle paikalle, toinen revolveri ilman perkkiä varastoon")
	s["arms"]["two"] = ""
	s["stash"] = []
	s["perks"] = s["perks"] + Rules.section("perks").keys().filter(func(id: String) -> bool: return Rules.section("perks")[id]["effects"].has("dual"))
	Campaign._keep_loot({"guns": ["rifle~1~hit=1", "sawnoff"]})
	_check(s["arms"]["two"] == "rifle~1~hit=1" and s["arms"]["one2"] == "sawnoff" and s["stash"].is_empty(), "löydetyt aseet tulevat käyttöön: %s" % [s["arms"]])
	s.clear()
	s.merge(before_empty)
	_check(Campaign.sell_weapon("shotgun") and Campaign.number("money") == 515 and s["guns"]["guns"][-1] == "shotgun" and not Campaign.sell_weapon("rifle"), "haulikosta saa puolet eli 125 $, ja se jää hyllyyn; mukana olevaa ei voi myydä")
	_check(Campaign.buy_weapon("knife") and Campaign.buy_weapon("knife") and not Campaign.buy_weapon("knife"), "puukkoja mahtuu 3")
	_check(Campaign.buy_weapon("revolver") and not Campaign.carry("revolver", "one2"), "toinen revolveri vaatii perkin")
	s["perks"] = []
	s["kill_points"] = 20
	s["points"] = 0
	_check(not Campaign.can_learn("voima") and Campaign.learn("taito") and Campaign.learn("taito") and Campaign.learn("taito") and not Campaign.learn("taito") and Campaign.effects()["hit"] == 3, "Asetaito: 3 tasoa, +3 osumiin")
	_check(Campaign.learn("voima") and Campaign.learn("kaksi") and Campaign.carry("revolver", "one2") and Campaign.weapons() == ["revolver", "revolver:2", "rifle"], "ensimmäisen tason jälkeen voi jatkaa, kaksi revolveria")
	for id: String in ["parry", "isku", "tera", "rynnakko", "murskaus"]:
		Campaign.learn(id)
	_check(Campaign.level_of("murskaus") == 1 and not Campaign.is_open("verenvuoto", Campaign.state["perks"]) and not Campaign.is_open("puukkosade", Campaign.state["perks"]), "haaran lopusta voi valita vain yhden")
	_check(Campaign.number("kill_points") == 10 and Campaign.number("points") == 0, "tappopuu käyttää vain omia pisteitään")
	Campaign.save()
	_check(Campaign.resume() and Campaign.level_of("taito") == 3 and Campaign.number("points") == 0, "tasot säilyvät tallennuksessa")


## Uudet aseet ja tekniikat oikeassa taistelussa.
func _test_arms() -> void:
	Engine.time_scale = 4.0
	change_scene_to_file("res://battle.tscn")
	await _wait(0.5)
	var b: Node = current_scene
	b.rng.seed = 5
	var p: Unit = b.player
	var a: Unit = b.enemies[0]
	var c: Unit = b.enemies[1]
	_check((b.enemies + b.friends).all(func(u: Unit) -> bool: return u.weapons.all(func(id: String) -> bool: return u.spare(id) > 0)), "jokaisella on varapanoksia")
	for cell: Vector3i in b.grid.props.keys():
		if cell.y > 7 and cell.y < 14 and cell.x < 11:
			b.grid.props[cell].node.queue_free()
			b.grid.props.erase(cell)
	b.grid.changed()
	var setup := func(weapons: Array, melee: String, effects: Dictionary, weapon: String, mode: String, at: Vector3i, other := Vector3i(16, 2, 0)) -> void:
		for unit: Unit in [p, a, c]:
			unit.max_hp = 100000
			unit.hp = 100000
			unit.weapons = unit.weapons
		p.arm(weapons, melee, [Campaign.new_knife(), Campaign.new_knife()], Battle.Voxels.guns())
		effects["hit"] = 30   # varma osuma
		p.effects = effects
		p.actions = 2
		p.shots_left = 2
		p.fired.clear()
		p.watch = {}
		_place(b, p, Vector3i(4, 10, 0))
		_place(b, a, at)
		_place(b, c, other)
		b._slam = false
		b._slam_used = false
		b._next = false
		b._run_shot = false
		b._run_used = false
		b.state = b.State.PLAYER
		b.weapon = weapon
		b.mode = mode
		p.hold(weapon)
		b._rig._distance = 7.0
		b._rig.focus(p.position + Vector3(1, 0, 0), true)
		b._refresh_player_view()
	var near := Vector3i(5, 10, 0)
	var guns := ["revolver", "shotgun"]
	var lost := func(unit: Unit) -> int: return 100000 - unit.hp

	for pose: Array in [["knife", ""], ["axe", ""], ["pick", ""], ["machete", ""], ["pistol", ""], ["sawnoff", ""], ["bow", ""], ["elephant", ""], ["rifle", ""]]:
		var id: String = pose[0]
		var melee: bool = Rules.has_tag(id, "melee")
		var one: bool = Rules.weapon(id)["class"] == "one"
		setup.call(guns if melee else ([id, "shotgun"] if one else ["revolver", id]), id if melee and id != "knife" else "", {}, id, "", near if melee else Vector3i(8, 10, 0))
		await _wait(0.6)
		await _hover(b, a.cell, 0.9)
		await _shot("50_" + id)

	setup.call(guns, "", {}, "knife", "throw", Vector3i(7, 10, 0))
	_check(await b.try_attack(a.cell) and lost.call(a) >= 20 and p.knives.size() == 1 and b._dropped.size() == 1, "puukon heitto: vaurio, puukko jää maahan")
	await _shot("51_puukko_maassa")

	# Heittokäsi: kaikki heitettävät yltävät pidemmälle, heittokoukku ei. Nopeat jalat: 3 -> 5 ruutua.
	setup.call(guns, "", {"throw": 2}, "knife", "throw", Vector3i(10, 10, 0))
	_check(b._aim_info(a.cell)["ok"], "puukko yltää 6 ruutuun Heittokäden tasolla 2")
	p.effects = {"throw": 1}
	_check(not b._aim_info(a.cell)["ok"] and "5" in b._aim_info(a.cell)["hint"], "tasolla 1 ei yllä, ja vihje kertoo oikean kantaman")
	for bomb: String in ["tnt", "smoke", "fire", "nail", "trap"]:
		_check(b._throw_range(p, bomb) == 6, "%s: kantama 6" % bomb)
	p.effects = {"throw": 3}
	b.weapon = "tnt"
	b.mode = ""
	_place(b, a, Vector3i(16, 4, 0))
	var goal := Vector3i(12, 10, 0)
	_check(b._aim_info(goal)["ok"] and b._aim_info(goal)["color"] == b.THROW_OK, "TNT yltää 8 ruutuun ja alue on vihreä: %s" % b._aim_info(goal)["hint"])
	p.effects = {"throw": 2}
	_check(not b._aim_info(goal)["ok"], "tasolla 2 sama ruutu on liian kaukana")
	p.equip({"move": 2}, [])
	_check(p.move_range == 5.0, "Nopeat jalat tasolla 2: 5 ruutua")
	p.equip({"move": 2.5}, ["jalka"])
	_check(p.move_range == 4.5, "saappaat ja jalkavamma lasketaan mukaan")
	p.equip({}, [])
	setup.call(guns, "", {}, "knife", "throw", Vector3i(7, 10, 0))
	p.knives.pop_back()   # toinen on yhä maassa
	_place(b, a, Vector3i(9, 13, 0))
	b.weapon = ""
	b._refresh_player_view()
	_check(await b.try_move(Vector3i(7, 10, 0)) and p.knives.size() == 2 and b._dropped.is_empty(), "puukko poimitaan ohi kulkiessa")

	await _until(func() -> bool: return b.state == b.State.PLAYER)
	setup.call(guns, "", {}, "knife", "kick", near)
	_check(await b.try_attack(near) and a.cell == Vector3i(7, 10, 0) and lost.call(a) >= 10 and lost.call(a) <= 45 and p.knives.size() == 2, "potku siirtää kohdetta 2 ruutua")
	setup.call(guns, "", {}, "knife", "kick", near, Vector3i(6, 10, 0))
	_check(await b.try_attack(near) and a.cell == near, "toinen hahmo pysäyttää työnnön")
	# Ase ja tapa pysyvät valittuina oman vuoron ajan.
	var ready_again := func() -> bool: return b.state == b.State.PLAYER
	setup.call(guns, "", {}, "revolver", "head", Vector3i(8, 10, 0))
	_check(await b.try_attack(a.cell), "laukaus päähän")
	await _until(ready_again)
	_check(b.weapon == "revolver" and b.mode == "head" and await b.try_attack(a.cell), "sama laukaus onnistuu heti uudelleen")
	await _until(ready_again)
	setup.call(guns, "", {}, "shotgun", "both", Vector3i(6, 10, 0))
	_check(await b.try_attack(a.cell), "kaksi piippua")
	await _until(ready_again)
	_check(b.weapon == "shotgun" and b.mode == "" and p.ammo["shotgun"] == 0, "tyhjä haulikko jää valituksi, tapa vaihtuu tavalliseen")
	_check(await b.try_reload("shotgun") and b.weapon == "shotgun", "lataus heti perään")
	await _until(ready_again)
	setup.call(guns, "", {}, "knife", "throw", Vector3i(7, 10, 0))
	p.actions = 3
	p.shots_left = 3
	_check(await b.try_attack(a.cell) and b.weapon == "knife" and b.mode == "throw", "seuraava puukko valmiina heittoon")
	await _until(ready_again)
	_check(await b.try_attack(a.cell) and b.weapon == "fists" and b.mode == "", "viimeisen puukon jälkeen nyrkit")
	await _until(ready_again)
	setup.call(guns, "", {}, "revolver", "head", Vector3i(8, 10, 0))
	b.end_turn()
	_check(b.weapon == "" and b.mode == "", "vuoron loppu nollaa valinnan")
	await _until(ready_again)
	_check(b.weapon == "" and b.mode == "", "uusi vuoro alkaa ilman valintaa")
	for item: Dictionary in b._dropped:
		item["node"].queue_free()
	b._dropped.clear()
	setup.call(["revolver", "revolver:2", "shotgun"], "", {}, "", "", near)
	_check(b._arsenal() == [["1", "revolver"], ["2", "revolver:2"], ["3", "shotgun"], ["4", "knife"], ["5", "tnt"], ["6", "bandage"]], "näppäimet 1-6: %s" % [b._arsenal()])
	for blade: String in ["machete", "axe", "pick"]:
		setup.call(["revolver", "shotgun"], blade, {}, blade, "kick", near)
		_check(p.knives.is_empty() and b._arsenal() == [["1", "revolver"], ["3", "shotgun"], ["4", blade], ["5", "tnt"], ["6", "bandage"]], "%s: ei puukkoja, paikat eivät siirry" % blade)
		_check("kick" in b._modes(blade) and await b.try_attack(near) and a.cell == Vector3i(7, 10, 0) and lost.call(a) <= 45, "%s: potku toimii" % blade)
		await _until(func() -> bool: return b.state == b.State.PLAYER)
	setup.call(guns, "machete", {}, "", "", Vector3i(9, 13, 0))
	b._drop_knife(Vector3i(5, 10, 0), Campaign.new_knife(), false)
	b._refresh_player_view()
	_check(await b.try_move(Vector3i(6, 10, 0)) and p.knives.is_empty() and b._spare.size() == 1 and p.best_melee() == "machete", "macheten kanssa poimittu puukko menee varastoon")
	b._spare.clear()
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	for foe: String in ["boss_kalkkaro", "gang_kalkkaro", "gang_rautaleuka"]:
		_check(int(Rules.unit(foe)["knives"]) == 0, "%s: ei puukkoja lyömäaseen lisäksi" % foe)
	setup.call(guns, "axe", {}, "axe", "sweep", near, Vector3i(5, 11, 0))
	_check(await b.try_attack(near) and lost.call(a) >= 40 and lost.call(c) >= 40, "kirveen kaari osuu kahteen")
	setup.call(guns, "machete", {"machete_bleed": 1}, "machete", "double", near)
	_check(await b.try_attack(near) and lost.call(a) >= 70 and a.bleed == 3, "machete: kaksi iskua, vuotaa verta")
	var before: int = a.hp
	await b._bleed()
	_check(before - a.hp == 5 and a.bleed == 2, "verenvuoto 5 vuorossa")
	var post := Vector3i(5, 9, 0)
	b.grid.props[post] = Prop.new("W", post)
	b.add_child(b.grid.props[post].build_node())
	b.grid.changed()
	setup.call(guns, "pick", {}, "pick", "", Vector3i(9, 13, 0))
	_check(await b.try_attack(post) and b.grid.props[post].hp <= 135.0, "hakku tekee seinään 5x vaurion (%d / 360)" % b.grid.props[post].hp)
	b._damage_prop(b.grid.props[post], 5000, p.cell)

	setup.call(["revolver", "revolver:2", "shotgun"], "", {"dual": 1}, "revolver", "dual", Vector3i(8, 10, 0))
	_check("dual" in b._modes("revolver") and b._aim_info(a.cell)["ok"], "kahdella aseella voi ampua yhtä aikaa")
	b.try_attack(a.cell)
	await _until(func() -> bool: return p.ammo["revolver"] == 5)
	await _shot("52_kaksi_asetta")
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	_check(p.ammo["revolver:2"] == 5 and p.actions == 1 and p.shots_left == 1 and lost.call(a) >= 50, "kaksi laukausta yhdellä toiminnolla")
	setup.call(guns, "", {"fan": 1}, "revolver", "fan", Vector3i(7, 10, 0))
	_check(await b.try_attack(a.cell) and p.ammo["revolver"] == 3 and p.actions == 1 and lost.call(a) >= 75, "Fanhammer: 3 laukausta")
	setup.call(guns, "", {"slamfire": 1, "shotgun_push": 1, "shock": 1}, "shotgun", "both", Vector3i(6, 10, 0))
	_check(await b.try_attack(a.cell) and a.cell == Vector3i(7, 10, 0) and a.stunned == 1 and b._slam, "haulikko: työntö, järkytys ja slamfire")
	a.stunned = 0
	setup.call(["sawnoff", "shotgun"], "", {"run_shot": 1}, "", "", Vector3i(8, 10, 0))
	p.actions = 1
	b._refresh_player_view()
	_check(await b.try_move(Vector3i(6, 10, 0)) and b.state == b.State.PLAYER and b._can_use("sawnoff") and not b._can_use("shotgun"), "Juoksuammunta: liikkeen jälkeen ilmainen laukaus")
	b.weapon = "sawnoff"
	p.shots_left = 0
	_check(not b._can_use("sawnoff"), "Juoksuammunta ei ylitä hyökkäysrajaa")
	p.shots_left = 2
	_check(await b.try_attack(a.cell) and lost.call(a) >= 35 and p.shots_left == 1 and p.actions == 0, "sahattu haulikko osuu liikkeen jälkeen ja kuluttaa rajaa")
	await _until(func() -> bool: return b.state == b.State.PLAYER or b.state == b.State.ENEMY)
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	setup.call(["revolver", "shotgun"], "machete", {}, "machete", "double", Vector3i(5, 10, 0))
	p.actions = 3
	_check(await b.try_attack(a.cell) and p.shots_left == 1, "kaksoislyönti on yksi hyökkäys")
	b.weapon = "machete"
	b.mode = ""
	_check(await b.try_attack(a.cell) and p.shots_left == 0 and p.actions == 1 and not b._can_use("machete"), "kolmatta lyöntiä ei saa, vaikka toimintoja on")
	b.weapon = "machete"
	_check(b._aim_info(a.cell)["hint"] == "Ei hyökkäyksiä jäljellä tällä vuorolla", "peli kertoo, miksi ei voi lyödä")
	setup.call(["revolver", "shotgun"], "", {"next": 1, "slamfire": 1}, "revolver", "", Vector3i(8, 10, 0))
	p.shots_left = 0
	b._next = true
	b._slam = true
	_check(b._can_use("revolver") and b._can_use("shotgun"), "Seuraava! ja Slamfire eivät kuluta rajaa")
	await _until(func() -> bool: return b.state == b.State.PLAYER)

	setup.call(["revolver", "elephant"], "", {"shrapnel": 1}, "elephant", "", Vector3i(8, 10, 0), Vector3i(8, 11, 0))
	_check(b._can_use("elephant"), "norsupyssy tarvitsee 2 toimintoa")
	p.actions = 1
	_check(not b._can_use("elephant") and b._aim_info(a.cell)["hint"] == "Vaatii 2 toimintoa", "yhdellä toiminnolla ei voi ampua")
	p.actions = 2
	b.weapon = "elephant"
	b.try_attack(a.cell)
	await _until(func() -> bool: return lost.call(a) > 0)
	_check(lost.call(a) >= 80 and lost.call(c) >= 40, "norsupyssy 80-120, sirpaleet puolet")
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	setup.call(["revolver", "rifle"], "", {"pierce": 1}, "rifle", "", Vector3i(8, 10, 0), Vector3i(10, 10, 0))
	_check(await b.try_attack(a.cell) and lost.call(c) >= 20 and lost.call(c) < lost.call(a), "Läpi meni: puolet seuraavaan")
	setup.call(["revolver", "bow"], "", {}, "bow", "", Vector3i(8, 10, 0))
	_check(await b.try_attack(a.cell) and not b._can_use("bow") and b._can_use("revolver"), "jousella yksi laukaus vuorossa")

	# Seuraava!
	setup.call(guns, "", {"next": 1}, "revolver", "", Vector3i(8, 10, 0))
	b._kills = 0
	var third: Unit = b._spawn("bandit", Vector3i(6, 12, 0), {}, Color.WHITE)
	b.enemies.append(third)
	b.weapon = "revolver"
	_check(await b.try_attack(third.cell) or true, "")
	if third.hp > 0:
		b._blame(p, "revolver")
		b._hurt(third, 999)
	b._next = true
	p.actions = 0
	_check(b._can_use("revolver") and not b._can_use("shotgun") and b.tally["by"].get("revolver", 0) == 1, "Seuraava!: ilmainen laukaus, tappo kirjautui revolverille")
	_check(b._dropped.size() == 1, "kaatunut rosvo pudottaa puukon")

	# Overwatch: vihollinen kävelee alueelle
	setup.call(["revolver", "rifle"], "", {"overwatch": 1, "watcher": 1}, "rifle", "", Vector3i(9, 13, 0))
	b._on_command("watch")
	_check(b.mode == "watch" and b._aim_info(Vector3i(9, 10, 0))["ok"], "overwatch: suunta valitaan")
	await _hover(b, Vector3i(9, 10, 0), 0.0)
	await _shot("53_overwatch")
	p.watch = {"weapon": "rifle", "aim": Vector3i(9, 10, 0), "seen": {}}
	b.state = b.State.ENEMY
	var path: Array[Vector3i] = [Vector3i(9, 12, 0), Vector3i(9, 11, 0), Vector3i(9, 10, 0), Vector3i(9, 9, 0)]
	a.alert = true
	await b._move_unit(a, path, 1)
	_check(p.ammo["rifle"] == 3 and lost.call(a) >= 40 and a.cell != Vector3i(9, 9, 0), "overwatch ampuu kerran, Väijyjä pysäyttää")
	b.state = b.State.PLAYER

	# Sama pelaajan kautta: vuoro päättyy, paikallaan olevaa ei ammuta, ja uusi vuoro alkaa
	setup.call(["revolver", "rifle"], "", {"overwatch": 1}, "rifle", "watch", Vector3i(9, 13, 0))
	var turn: int = b.turn_number
	_check(await b.try_attack(Vector3i(9, 10, 0)) and b.state == b.State.ENEMY and not p.watch.is_empty(), "overwatch päättää vuoron")
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	_check(b.turn_number == turn + 1 and p.watch.is_empty(), "vuoro palaa ja vartio loppuu")

	# Parry molempiin suuntiin
	setup.call(guns, "machete", {"parry": 1}, "", "", near)
	await b._strike(a, p, "knife")
	_check(p.hp == 100000 and lost.call(a) >= 35, "parry torjuu ja lyö takaisin")
	setup.call(guns, "machete", {"parry": 1}, "", "", near)
	p.effects["hit"] = -30
	await b._strike(a, p, "knife")
	_check(100000 - p.hp >= 30 and a.hp == 100000, "hävitty parry: osuma ja +10")
	p.parry_on = false
	b._refresh_player_view()
	await _shot("54_parry")

	# Vihollinen lyö iholla puukolla
	setup.call(guns, "", {}, "", "", near)
	p.parry_on = true
	a.hp = a.max_hp
	a.rounds[Rules.weapon(a.weapons[0])["rounds"]] = 10   # edelliset vaiheet kuluttivat panokset
	a.reload(a.weapons[0])
	_check(b._prefers_melee(a, a.weapons[0]) == (a.weapons[0] == "revolver"), "rosvo vaihtaa iholla puukkoon")
	# Työntö katolta
	setup.call(guns, "", {}, "knife", "kick", Vector3i(11, 13, 1))
	var roof: Array = b.grid.floors.keys().filter(func(f: Vector3i) -> bool: return b.grid.is_free(f) and b.grid.is_free(f + Vector3i(1, 0, 0)) == false and not b.grid.floors.has(f + Vector3i(1, 0, 0)) and b.grid.in_bounds(f + Vector3i(1, 0, 0)) and b.grid.is_free(f - Vector3i(1, 0, 0)))
	_place(b, a, roof[0])
	_place(b, p, roof[0] - Vector3i(1, 0, 0))
	_check(await b.try_attack(a.cell) and a.cell.z < roof[0].z and lost.call(a) >= 30, "potku pudottaa katolta")
	_check(b._killer() is String and b.tally["shots"] >= b.tally["hits"] and b.tally["hits"] > 5, "tilastot kertyvät: %s" % [b.tally])


## Asetierit, asepaja, reseptit, saalis ja uudet heitettävät.
func _test_craft() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var right := true
	for id: String in Rules.section("weapons"):
		if not Rules.section("weapons")[id].has("price"):
			continue
		for level in 4:
			var made := Rules.roll_weapon(dice, id, level)
			var data := Rules.weapon(made)
			right = right and Rules.base(made) == id and Rules.tier(made) == level and data["price"] == Rules.weapon(id)["price"] * [1, 2, 3, 3][level]
			right = right and (Rules.mods(made).size() == level) and Rules.mods(made).keys().all(func(m: String) -> bool: return Rules.fits(m, id))
			right = right and Rules.weapon(made + ":2") == data
	_check(right, "jokainen ase saa tierin verran sopivia parannuksia")
	var gun := Rules.make_id("revolver", 2, {"capacity": 2, "damage": 20})
	var u := _soldier("player", Vector3i(5, 5, 0), {"damage": 0.15})
	u.arm([gun], "", [{"tier": 1, "mods": {"assassin": 50}}], {})
	_check(u.capacity(gun) == 8 and is_equal_approx(u.stats(gun)["damage"], 0.35) and Rules.weapon(gun)["name"] == "Revolveri II", "parannus ja perkki lasketaan yhteen, lipas 8")
	_check(u.full_id("knife") == "knife~1~assassin=50" and Rules.weapon("pick~1~balance=3")["hit"] == 0 and Rules.weapon("machete~1~balance=3")["double_hit"] == -4 and Rules.weapon("pick~1~breaker=100")["prop_multiplier"] == 10, "puukon ja lyömäaseiden parannukset")
	u.free()

	# Kaupunki
	Campaign.start(false, {"first": "Aino", "last": "", "woman": true})
	var s := Campaign.state
	_check(s["guns"]["guns"].size() == 3 and s["guns"]["blades"].size() == 3, "asekaupassa 3 + 3 asetta")
	# Kohdat 88 ja 94: kaupat vaihtuvat joka vuorokausi, ja tehtävien välissä nukutaan vain kerran
	var nights: Dictionary = s.duplicate(true)
	s["stock"]["bandages"] = 0
	s["money"] = 100
	var shelf: Array = [s["guns"]["guns"].duplicate(), s["guns"]["blades"].duplicate()]
	_check(Campaign.sleep_rough() and [s["guns"]["guns"], s["guns"]["blades"]] != shelf and s["stock"]["bandages"] > 0, "yö vaihtaa hyllyn ja täyttää varaston")
	var today: int = Campaign.number("day")
	_check(not Campaign.can_sleep() and not Campaign.sleep_rough() and not Campaign.rest() and Campaign.number("day") == today and s["money"] == 100, "toista yötä ei saa ennen tehtävää, eikä huoneesta veloiteta")
	Campaign.travel(s["missions"][0])
	Campaign.finish({"outcome": "flee", "kills": 0, "healed": 0, "hp": 50, "tnt": 0, "bandages": 0, "kits": 0, "injuries": []})
	_check(Campaign.can_sleep() and Campaign.rest() and s["money"] == 60, "paon jälkeen saa taas nukkua, huone maksaa 40 $")
	Campaign.travel(s["missions"][0])
	Campaign.finish({"outcome": "flee", "kills": 0, "healed": 0, "hp": 50, "tnt": 0, "bandages": 0, "kits": 0, "injuries": [], "knives": [], "loot": {"guns": ["knife~1~throw=1"]}})
	_check(s["knives"].size() == 1 and int(s["knives"][0]["tier"]) == 1, "saaliin puukko jää talteen: %s" % [s["knives"]])
	s.clear()
	s.merge(nights)
	s["money"] = 5000
	s["guns"]["guns"][0] = "rifle~1~hit=1"
	s["arms"]["two"] = "shotgun"
	_check(Campaign.buy_from_shelf("guns", 0) and s["guns"]["guns"].size() == 2 and s["stash"] == ["rifle~1~hit=1"] and s["money"] == 4100, "tier I -kivääri maksaa 900 $")
	_check(not Campaign.can_upgrade(Campaign.gun_at(["stash", 0])), "tierin nosto vaatii perkin")
	s["perks"] = ["paja", "muutos", "mestari", "ap", "slug", "kototnt", "poltto", "naula", "lanka", "levy", "levy2", "koukku", "taskut", "sitkea", "siteet", "suojassa", "suojaan", "savu", "lootti", "lootti2"]
	_check(Campaign.upgrade_price("rifle~1~hit=1") == 675 and Campaign.upgrade(["stash", 0]) and Rules.tier(s["stash"][0]) == 2 and Rules.mods(s["stash"][0]).get("hit") == 1 and not Campaign.can_upgrade(s["stash"][0]), "I -> II maksaa 675 $ ja vanha parannus säilyy")
	_check(Campaign.reroll(["stash", 0], "hit") and s["money"] == 3350 and Rules.mods(s["stash"][0]).size() == 2, "yhden parannuksen arpominen 75 $")
	s["stash"].append("shotgun~1~range=1")
	_check(Campaign.saw(1) and Rules.base(s["stash"][1]) == "sawnoff" and Rules.mods(s["stash"][1]).size() == 1 and not Rules.mods(s["stash"][1]).has("range"), "haulikon sahaus vaihtaa sopimattoman parannuksen")
	_check(Campaign.upgrade(["knives", 0]) and int(s["knives"][0]["tier"]) == 1 and Campaign.sell_knife(0) and s["knives"].is_empty() and Campaign.buy_weapon("knife") and not Campaign.sell_knife(0), "puukon parannus ja myynti")
	_check(Campaign.max_of("knife") == 5 and Campaign.throw_slot() == 5, "Isommat taskut")
	for id: String in ["cloth", "powder", "iron", "alcohol"]:
		s[id] = 9
	s["tnt"] = 2
	var made_all := true
	for id: String in Rules.section("recipes"):
		if Rules.section("recipes")[id]["perk"] in s["perks"]:
			made_all = made_all and Campaign.craft(id)
	_check(made_all and s["tnt"] == 2 and s["ap"] == 6 and s["slug"] == 4 and s["plate"] == 1 and s["nail"] == 1, "kaikki reseptit toimivat")
	_check(Campaign.resume() and Campaign.state["ap"] == 6 and Campaign.state["stash"].size() == 2, "tallennus säilyttää parannukset")
	s = Campaign.state
	s["stash"].append("bow~2~hit=1~injury=20")
	change_scene_to_file("res://town.tscn")
	await _wait(1.0)
	await _shot("80_kaupunki")
	for view: Array in [["guns", "81_asekauppa"], ["smith", "82_aseseppa"], ["arms", "83_aseet"], ["craft", "84_valmistus"], ["store", "85_kauppa"]]:
		current_scene.open(view[0])
		await _wait(0.3)
		await _shot(view[1])
	current_scene.open("perks")
	current_scene._panel.show_tree("craft")
	await _wait(0.3)
	await _shot("86_crafting")

	# Taistelu
	Campaign.active = false
	Engine.time_scale = 6.0
	Battle.mission = {}
	Battle.practice = {}
	change_scene_to_file("res://battle.tscn")
	await _wait(0.5)
	var b: Node = current_scene
	b.rng.seed = 5
	var p: Unit = b.player
	var a: Unit = b.enemies[0]
	_place(b, b.enemies[1], Vector3i(1, 16, 0))
	b.enemies[1].alert = false
	b.enemies[1].hp = 5000
	var ready := func(effects: Dictionary, mine: Vector3i, his: Vector3i) -> void:
		b.state = b.State.PLAYER
		p.equip(effects, [])
		p.max_hp = 100000
		p.hp = 100000
		p.start_turn()
		p.actions = 9
		p.shots_left = 9
		a.max_hp = 5000
		a.hp = 5000
		a.plate = 0
		_place(b, p, mine)
		_place(b, a, his)
		b.weapon = ""
		b.mode = ""
	var idle := func() -> bool: return b.state == b.State.PLAYER
	ready.call({}, Vector3i(8, 8, 0), Vector3i(8, 13, 0))
	p.items = {"smoke": 2, "fire": 2, "nail": 2, "ap": 6, "slug": 4}
	b._on_command("tnt")
	b._on_command("tnt")
	_check(b.weapon == "smoke", "3 vaihtaa seuraavaan heitettävään")
	_check(await b.try_attack(Vector3i(8, 11, 0)) and not Combat.can_see(b.grid, p.cell, a.cell) and p.count("smoke") == 1, "savu estää näkemisen")
	await _until(idle)
	await _shot("87_savu")
	await b._tick_tnt()
	await b._tick_tnt()
	_check(b.smokes.is_empty() and Combat.can_see(b.grid, p.cell, a.cell), "savu hälvenee 2 vuorossa")

	b.weapon = "fire"
	_check(await b.try_attack(Vector3i(8, 12, 0)) and 5000 - a.hp >= 15 and 5000 - a.hp <= 25, "polttopullo polttaa heti 15-25")
	await _until(idle)
	await _shot("88_tuli")
	var hp := a.hp
	await b._tick_tnt()
	_check(a.hp == hp and not b.fires.is_empty(), "tuli palaa seuraavaan vuoroon")
	_place(b, a, Vector3i(8, 15, 0))
	await b._move_unit(a, [Vector3i(8, 14, 0), Vector3i(8, 13, 0)] as Array[Vector3i], 0)
	_check(a.hp < hp, "tuleen kävely polttaa")
	hp = a.hp
	await b._tick_tnt()
	await b._tick_tnt()
	_check(a.hp < hp and not b.fires.has(Vector3i(8, 13, 0)), "tuli polttaa yhä ja sammuu 3 kierroksessa")
	b._put_off(a)
	a.injuries.clear()   # palovamma ei sotke seuraavia lukuja

	b.weapon = "nail"
	b._fuse = 0
	_check(await b.try_attack(Vector3i(8, 12, 0)) and b.tnt_list[-1]["kind"] == "nail", "naulapommin heitto")
	await _until(idle)
	hp = a.hp
	b.tnt_list[-1]["turns"] = 1
	await b._tick_tnt()
	_check(hp - a.hp >= 25 and hp - a.hp <= 80, "naulapommi 50-80, suojan takana puolet")

	ready.call({"fuse": 1, "wire": 1}, Vector3i(8, 8, 0), Vector3i(8, 15, 0))
	p.tnt = 3
	b.weapon = "tnt"
	b._fuse = -1
	_check(await b.try_attack(Vector3i(8, 12, 0)) and b.tnt_list[-1]["wire"], "ansalangan viritys")
	await _until(idle)
	await b._tick_tnt()
	hp = a.hp
	await _shot("89_lanka")
	await b._move_unit(a, [Vector3i(8, 14, 0), Vector3i(8, 13, 0), Vector3i(8, 12, 0)] as Array[Vector3i], 0)
	_check(a.hp < hp and a.cell == Vector3i(8, 13, 0) and b.tnt_list.is_empty(), "lanka räjähtää, kun vihollinen astuu viereen")

	ready.call({"hit": 40}, Vector3i(8, 8, 0), Vector3i(8, 13, 0))
	b._fuse = 0
	b.weapon = "shotgun"
	b.mode = "slug"
	hp = a.hp
	p.reload("shotgun")
	_check(b._modes("shotgun").has("slug") and await b.try_attack(a.cell) and hp - a.hp >= 60 and p.count("slug") == 3 and p.ammo["shotgun"] == 1, "täyteisluoti 5 ruudun päähän")
	await _until(idle)
	p.ap_on = true
	_check(p.stats("revolver")["steel"] == 3 and p.stats("shotgun")["steel"] == 0, "läpäisevä luoti vähentää half coverin -5 -> -2")
	b.weapon = "revolver"
	b.mode = ""
	p.reload("revolver")
	await b.try_attack(a.cell)
	await _until(idle)
	_check(p.count("ap") == 5, "läpäisevä luoti kuluu")

	a.plate = 1
	hp = a.hp
	b._hurt(a, 100, false, "torso", 1.0)
	_check(hp - a.hp == 50 and a.plate == 0 and a.injuries.is_empty(), "rintalevy puolittaa eikä anna vammaa")
	b._hurt(a, 100, false, "head")
	_check(hp - a.hp == 150, "levy ei auta pääosumaan")

	ready.call({"hook": 1}, Vector3i(12, 13, 0), Vector3i(8, 15, 0))
	b._on_command("hook")
	_check(b.weapon == "hook" and await b.try_attack(Vector3i(13, 13, 1)) and p.cell == Vector3i(13, 13, 1), "heittokoukku nostaa katolle")
	await _until(idle)

	ready.call({"hit": 40}, Vector3i(8, 8, 0), Vector3i(8, 9, 0))
	p.arm(["revolver~1~reload=1", "shotgun"], "", [{"tier": 1, "mods": {"hook": 2}}, {"tier": 0, "mods": {}}], Voxels.guns())
	b.weapon = "knife"
	b._on_command("knife")
	_check(b.weapon == "knife" and p.full_id("knife") == "knife", "4 vaihtaa puukkoa")
	b._on_command("knife")
	await b.try_attack(a.cell)
	await _until(idle)
	a.start_turn()
	_check(a.move_range == 2.0, "koukkuterä hidastaa")
	p.ammo["revolver~1~reload=1"] = 0
	var actions := p.actions
	_check(await b.try_reload("revolver~1~reload=1") and p.actions == actions, "nopea lataus on ilmainen")
	await _until(idle)

	# Saalis
	p.effects = {"loot": 1.0, "workshop": 1}
	a.bandages = 1
	a.weapons = ["revolver~1~hit=2"]
	a.effects = {}
	_place(b, a, Vector3i(8, 12, 0))
	b._blame(p, "revolver")
	b._hurt(a, 99999)
	_check(b._bags.size() == 1 and b._bags[0]["loot"]["bandages"] >= 1 and b._bags[0]["loot"]["guns"] == ["revolver~1~hit=2!0"], "kaatuneelta jää esineet ja parannettu, rikkinäinen ase")
	await _wait(0.5)
	await _shot("90_saalis")
	b._pick_up([Vector3i(8, 12, 0)] as Array[Vector3i])
	_check(b._bags.is_empty() and b.loot["guns"].size() == 1, "saalis poimitaan")
	var kept := Campaign._keep_loot({"iron": 50, "guns": ["revolver~1~hit=2"]})
	_check(kept["iron"] == Campaign.max_of("iron") - 6 or kept["iron"] > 0, "saalista mahtuu enimmäismäärään asti")


## Vihollisten perkit, dynamiitti, norsupyssy, overwatch ja sumu.
func _test_foes() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 7
	var all := Rules.section("perks")
	var right := true
	var kinds := {}
	for i in 400:
		var gun: String = ["revolver", "shotgun", "rifle", "elephant"][i % 4]
		for kill: bool in [false, true]:
			var got := Foes.roll(luck, gun, kill, 6)
			right = right and got.size() == 6
			for id: String in got:
				kinds[id] = true
				var before := Foes.need(id, gun)
				right = right and Foes.usable(id, gun) and (all[id]["tree"] == "kill") == kill and (before == "" or before in got) and got.count(id) <= int(all[id].get("levels", 1))
	_check(right, "vihollisen perkit noudattavat esivaatimuksia ja asetta")
	var useless := {"revolver": ["parry", "isku", "tera", "slug", "hajonta", "pitka"], "shotgun": ["parry", "isku", "tera", "taito", "ap", "kaksin", "sormi", "fan", "pitka"],
			"rifle": ["parry", "isku", "tera", "sormi", "kaksi", "ruuti", "slug", "sirpale"], "elephant": ["parry", "isku", "tera", "sormi", "raateleva", "ruuti"]}
	for gun: String in useless:
		_check(useless[gun].all(func(id: String) -> bool: return not Foes.usable(id, gun)), "%s: ei hyödyttömiä perkkejä" % gun)
	_check(Foes.usable("taito", "rifle") and Foes.usable("ap", "revolver") and Foes.usable("isku", "machete") and Foes.usable("vartio", "shotgun"), "hyödylliset perkit ovat yhä arvonnassa")
	var throws := 0
	var fair := true
	for i in 300:
		var got := Foes.roll(luck, "revolver", false, 8)
		throws += int("heitto" in got)
		fair = fair and (not "heitto" in got or Foes.BOMBS.any(func(id: String) -> bool: return id in got))
	_check(fair and throws > 0, "Heittokäsi vain vihollisille, joilla on heitettävää (%d/300)" % throws)
	_check(range(100).any(func(_i: int) -> bool: return "heitto" in Foes.roll(luck, "revolver", false, 4, [], [], "", true)), "dynamiittirosvo voi saada Heittokäden")
	_check(kinds.size() >= 25, "arvonta antaa %d eri perkkiä" % kinds.size())
	var counts := func(setting: String, skulls: int) -> Array:
		var seen: Array = []
		for i in 300:
			seen.append(Foes.count_for(luck, setting, skulls))
		return [seen.min(), seen.max()]
	_check(counts.call("easy", 1) == [0, 0] and counts.call("normal", 1) == [1, 1] and counts.call("normal", 3) == [1, 3] and counts.call("normal", 4) == [1, 4] and counts.call("easy", 5) == [0, 2] and counts.call("normal", 5) == [1, 5] and counts.call("hard", 1) == [3, 3] and counts.call("hard", 3) == [3, 5] and counts.call("hard", 5) == [3, 7], "perkkien määrät vaikeuden ja pääkallojen mukaan")
	# Vaikean viiden pääkallon eliitti: sopivien perkkien loppuessa arvonta antaa sen, mitä löytyy
	var most := {}
	for gun: String in ["revolver", "shotgun", "rifle", "elephant"]:
		most[gun] = [Foes.roll(luck, gun, false, 200).size(), Foes.roll(luck, gun, true, 200).size()]
	_check(most.values().all(func(n: Array) -> bool: return n.min() >= 6 and n.max() < 200), "perkkien loppuminen ei jumita arvontaa: %s" % most)
	var amounts: Array = []
	var fits := true
	for id: String in ["bandit", "gunner", "sniper", "medic", "dynamiter", "gang_jack", "gang_rautaleuka", "gang_tex", "gang_kalkkaro", "gang_hopea"]:
		if not Rules.section("units").has(id):
			continue
		for i in 20:
			var one := Unit.new()
			one.setup(id, Vector3i.ZERO, {}, Color.WHITE)
			Foes.prepare(one, "hard", 5, luck, {}, true)
			amounts.append(one.perks.size())
			fits = fits and one.hp > 0 and one.perks.all(func(perk: String) -> bool: return one.perks.count(perk) <= int(all[perk].get("levels", 1)))
			one.free()
	_check(fits and amounts.size() >= 100 and amounts.max() >= 20, "vaikean eliitit: %d arvontaa, perkkejä %d-%d" % [amounts.size(), amounts.min(), amounts.max()])
	var boss := Unit.new()
	boss.setup("boss", Vector3i.ZERO, {}, Color.WHITE)
	Foes.prepare(boss, "easy", 5, luck, {})
	_check(boss.max_hp >= 200 and boss.stat("last_breath") == 1.0, "pomolla vähintään 200 HP perkeistä")
	boss.free()

	Engine.time_scale = 6.0
	change_scene_to_file("res://battle.tscn")
	await _wait(0.5)
	var b: Node = current_scene
	b.rng.seed = 5
	var p: Unit = b.player
	var a: Unit = b.enemies[0]
	_place(b, b.enemies[1], Vector3i(1, 16, 0))
	b.enemies[1].alert = false
	var setup := func(id: String, effects: Dictionary, at: Vector3i, mine: Vector3i) -> void:
		b.state = b.State.PLAYER
		for tnt: Dictionary in b.tnt_list:
			tnt["node"].queue_free()
		b.tnt_list.clear()
		p.max_hp = 100000
		p.hp = 100000
		a.data = Rules.unit(id)
		a.arm(a.data["weapons"].duplicate(), "", [], Voxels.guns())
		a.equip(effects, [])
		a.max_hp = 1000
		a.hp = 1000
		a.tnt = int(a.data["tnt"])
		a.idle_turns = 0
		a.watch = {}
		a.aiming = null
		_place(b, p, mine)
		_place(b, a, at)
	setup.call("dynamiter", {}, Vector3i(8, 12, 0), Vector3i(8, 9, 0))
	p.prone = true
	await b._run_unit(a)
	_check(a.tnt == 2 and b.tnt_list.size() == 1 and b.tnt_list[0]["cell"] == p.cell and b.tnt_list[0]["turns"] in [2, 3, 4], "dynamiittirosvo heittää makaavaa kohti, viive 2-4")
	_check(not a.cell in Combat.blast_cells(b.grid, p.cell), "heittäjä ei jää räjähdysalueelle")
	p.prone = false
	await _shot("70_dynamiitti")
	for reach: int in [0, 3]:
		setup.call("dynamiter", {"throw": reach}, Vector3i(8, 16, 0), Vector3i(8, 9, 0))
		_check(b._ai_wants_tnt(a, p, 0.0, {}) == (reach == 3), "Heittokäsi %d: heittää 7 ruudun päähän %s" % [reach, reach == 3])
	var before := p.hp
	b.explode(p.cell, "tnt", a)
	_check(p.hp < before and b._killer() != "Oma dynamiitti" or b._attacker == null, "vihollisen TNT satuttaa")

	setup.call("hunter", {}, Vector3i(8, 14, 0), Vector3i(8, 8, 0))
	await b._run_unit(a)
	var tries := 0
	while a.aiming == null and tries < 4:
		tries += 1
		await b._run_unit(a)
	_check(a.aiming == p and p.hp == 100000 and a.ammo["elephant"] == 1, "norsupyssy tähtää ensin vuoron")
	b._refresh_player_view()
	await _shot("71_norsupyssy")
	await b._run_unit(a)
	_check(a.aiming == null and a.ammo["elephant"] == 0, "seuraavalla vuorolla laukaus")

	setup.call("sniper", {"overwatch": 1, "hit": 40}, Vector3i(8, 14, 0), Vector3i(8, 8, 0))
	a.watch = {"weapon": "rifle", "aim": Vector3i(8, 8, 0), "seen": {}}
	b._refresh_player_view()
	await _shot("72_vihollisen_vartio")
	_check(b._danger_overlay.multimesh.instance_count > 5, "vihollisen overwatch-alue näkyy")
	p.start_turn()
	b._enter_player_state()
	_check(await b.try_move(Vector3i(8, 9, 0)) and p.hp < 100000 and a.ammo["rifle"] == 3, "liike vartioidulla alueella laukaisee laukauksen")
	await _until(func() -> bool: return b.state == b.State.PLAYER)

	# Sumu
	setup.call("sniper", {}, Vector3i(8, 15, 0), Vector3i(8, 8, 0))
	EnemyAI.view = 4
	b._update_fog()
	b.weapon = "revolver"
	_check(not b._seen(a) and not a.visible and not b._aim_info(a.cell)["ok"], "sumussa olevaa ei näe eikä voi ampua")
	await _shot("73_sumu")
	_check(EnemyAI.sight(a, a.cell) == 8 and EnemyAI.sight(p, p.cell) == 4, "kivääri kasvattaa näköetäisyyttä")
	var plain: Dictionary = a.effects
	a.effects = plain.merged({"rifle_range": 20}, true)
	var far: int = EnemyAI.sight(a, a.cell)
	EnemyAI.loud = 7
	var stormy: int = EnemyAI.sight(a, a.cell)
	var shot: float = EnemyAI.shot_value(b.grid, a, Vector3i(8, 18, 0), Vector3i(8, 10, 0))
	a.unit_id = "boss_tex"
	var tex: int = EnemyAI.sight(a, a.cell)
	a.unit_id = "sniper"
	a.side = 0
	var own: int = EnemyAI.sight(a, a.cell)
	a.side = 1
	a.effects = plain
	EnemyAI.loud = 14
	_check(far == 14 and stormy == 7 and shot == 0.0 and tex == 28 and own == 28, "vihollinen näkee enintään laukauksen kuuluvuuden päähän: %s" % [[far, stormy, shot, tex, own]])
	b._blame(a, "rifle")
	b._spend_shot(a, "rifle", 1, p.cell)
	b._update_fog()
	_check(b._seen(a) and a.visible and b._aim_info(a.cell)["targets"] == [a], "laukaus paljastaa ampujan vuoroksi")
	a.revealed = false
	EnemyAI.view = 12

	# Side ja maihinmeno
	setup.call("bandit", {}, Vector3i(8, 14, 0), Vector3i(8, 8, 0))
	a.bandages = 1
	a.hp = 300
	_check(b._ai_treat(a, 0.0) and a.hp == 335 and a.bandages == 0, "haavoittunut rosvo sitoo haavansa")
	b.show_info(a)
	await _shot("74_tiedot")


## Kohta 123: suojaan asettuminen näkyy, mutta ei muuta sääntöjä.
func _poses(b: Node, a: Unit, walls: Callable, setup: Callable) -> void:
	var g: Grid = b.grid
	var p: Unit = b.player
	var settled := func() -> void:
		await _wait(0.9)
		b._take_covers()
		await _wait(0.9)
	var crate := Vector3i(8, 11, 0)
	walls.call([])
	g.props[crate] = Prop.new("B", crate)
	b.add_child(g.props[crate].build_node())
	g.changed()
	setup.call("bandit", Vector3i(8, 12, 0), Vector3i(8, 6, 0), "normal", ["memory"])
	a.alert = false
	a.hold(a.weapons[0])
	await settled.call()
	_check(a.pose == "", "tietämätön seisoo laatikon vieressä")
	a.alert = true
	b._look(a)
	var chance: float = EnemyAI.shot_value(g, p, p.cell, a.cell)
	await settled.call()
	_check(a.pose == "crouch" and a._stance.position.y < -0.2, "matalan suojan takana kyykyssä")
	_check(is_equal_approx(chance, EnemyAI.shot_value(g, p, p.cell, a.cell)), "asento ei muuta osumista")
	a.start_turn()
	a.face(p.cell)
	await a.draw(a.weapons[0])
	_check(a.pose == "" and a._stance.position.length() < 0.02 and absf(a._stance.rotation.y) < 0.02, "nousee ampumaan: %s" % a._stance.position)
	var tip: Vector3 = a.muzzle()
	_check(tip.y - a.position.y > 0.8 and tip.z < a.position.z - 0.4, "piippu on suojan yläpuolella: %s" % (tip - a.position))
	await settled.call()
	_check(a.pose == "crouch", "palaa kyykkyyn")
	g.props[crate] = Prop.new("W", crate)
	b.add_child(g.props[crate].build_node())
	g.changed()
	await settled.call()
	_check(a.pose == "press" and Vector2(sin(a._stance.rotation.y + a._model.rotation.y), cos(a._stance.rotation.y + a._model.rotation.y)).distance_to(Vector2(0, -1)) < 0.05, "korkeaa suojaa vasten selkä edellä")
	g.props.erase(crate)
	g.changed()
	await settled.call()
	_check(a.pose == "" and a._stance.position.length() < 0.02, "suoja tuhoutui: nousee seisomaan")
	g.props[crate] = Prop.new("B", crate)
	b.add_child(g.props[crate].build_node())
	g.changed()
	await settled.call()
	var way: Array[Vector3i] = [Vector3i(9, 12, 0), Vector3i(10, 12, 0)]
	await a.walk(way)
	_check(a.pose == "" and a._stance.position.length() < 0.02 and absf(a._knees[0].rotation.x) < 0.02, "kävelee suorana")
	a.set_prone(true)
	await settled.call()
	_check(a.pose == "", "maassa makaava ei kyykisty")
	a.set_prone(false)
	await _wait(0.5)


## Kohta 122: perääntyvä menee oikeasti pois, ampuu matkalla suojasta, hoitaa itsensä ja palaa.
func _withdrawals(b: Node, a: Unit, walls: Callable, setup: Callable) -> void:
	var g: Grid = b.grid
	var p: Unit = b.player
	var size: Vector2i = g.size
	g.size = Vector2i(44, 24)
	var mates: Array = []
	for i in 3:
		var mate: Unit = b._spawn("bandit", Vector3i(40, 18 + 2 * i, 0), {}, Color.WHITE)
		b.enemies.append(mate)
		mates.append(mate)
	# Seinä kaukana antaa piilon, laatikkorivi matkalla suojan
	var wall: Array = range(6, 20).map(func(y: int) -> Vector3i: return Vector3i(24, y, 0))
	var run := func(unit: Unit, turns: int) -> Array:
		var trail: Array = [unit.cell]
		for i in turns:
			await b._run_unit(unit)
			trail.append(unit.cell)
			if unit.flight == 2:
				break
		return trail
	walls.call(wall)
	setup.call("bandit", Vector3i(10, 12, 0), Vector3i(4, 12, 0), "easy", ["memory", "retreat"])
	a.hp = 30
	a.bandages = 2
	a.shots_left = 0
	var trail: Array = await run.call(a, 9)
	var gaps: Array = trail.map(func(c: Vector3i) -> float: return Combat.plan(c - p.cell).length())
	_check(a.flight == 2 and gaps[-1] >= 12.0 and not Combat.can_see(g, p.cell, a.cell), "perääntyy piiloon ja 12 ruudun päähän: %s" % [trail])
	_check(range(1, gaps.size() - 1).all(func(i: int) -> bool: return gaps[i] >= minf(gaps[i - 1] + 2.0, 12.0)), "joka vuorolla vähintään 2 ruutua kauemmas: %s" % [gaps.map(func(d: float) -> String: return "%.1f" % d)])
	for i in 2:
		if a.flight == 2:
			await b._run_unit(a)
	_check(a.hp > 45 and a.bandages < 2 and a.flight == 0 and a.ammo[a.weapons[0]] == a.capacity(a.weapons[0]), "sitoo haavansa, lataa ja palaa taisteluun: HP %d" % a.hp)
	a.hp = 20
	_check(not b._may_withdraw(a) and not b._shies(a), "vihollinen perääntyy vain kerran")

	# Ilman siteitä palaa viimeistään neljän vuoron päästä
	setup.call("bandit", Vector3i(30, 12, 0), Vector3i(4, 12, 0), "easy", ["memory", "retreat"])
	a.hp = 30
	a.flight = 2
	a.flights = 1
	a.flight_eyes = {p: p.cell}
	a.informed = true
	a.known = {p: {"cell": p.cell, "news": 1}}
	var waited := 0
	while a.flight == 2 and waited < 10:
		waited += 1
		await b._run_unit(a)
	_check(waited == 4, "palaa viimeistään 4 vuoron päästä: %d" % waited)

	# Laukaus matkalla: suoja kauempana ja näköyhteys
	walls.call(wall)
	var crate := Vector3i(14, 12, 0)
	g.props[crate] = Prop.new("B", crate)
	b.add_child(g.props[crate].build_node())
	g.changed()
	setup.call("bandit", Vector3i(13, 11, 0), Vector3i(6, 10, 0), "normal", ["memory", "retreat"])
	a.hp = 30
	a.ammo[a.weapons[0]] = a.capacity(a.weapons[0])
	var from: float = Combat.plan(a.cell - p.cell).length()
	await b._run_unit(a)
	_check(a.flight == 1 and a.ammo[a.weapons[0]] < a.capacity(a.weapons[0]) and Combat.cover_for(g, a.cell, p.cell) != null and Combat.plan(a.cell - p.cell).length() >= from + 2.0, "ampuu matkalla suojasta: %s" % a.cell)
	var stop: Vector3i = a.cell
	await b._run_unit(a)
	_check(a.cell != stop, "jatkaa matkaa seuraavalla vuorolla: %s -> %s" % [stop, a.cell])

	# Kun jäljellä on kolme, kesken oleva perääntyminen loppuu. Vieressä oleva estää lähdön.
	mates[0].hp = 0
	await b._run_unit(a)
	_check(a.flight == 0 and not b._shies(a), "kolme jäljellä: perääntyminen loppuu")
	mates[0].hp = 60
	walls.call(wall)
	setup.call("bandit", Vector3i(10, 12, 0), Vector3i(9, 12, 0), "easy", ["memory", "retreat"])
	a.hp = 30
	await b._run_unit(a)
	_check(a.flights == 0, "vastustaja vieressä: ei käännä selkäänsä")

	# Toveri: niin monta kertaa kuin voi parantaa itseään, muuten kerran
	setup.call("bandit", Vector3i(14, 12, 0), Vector3i(20, 3, 0), "easy", ["memory", "retreat"])
	var pal: Unit = b._add_friend("farmer", Vector3i(19, 12, 0))
	pal.hp = roundi(pal.max_hp * 0.3)
	pal.bandages = 0
	_check(b._may_withdraw(pal), "toveri voi perääntyä")
	await run.call(pal, 8)
	_check(pal.flights == 1 and Combat.plan(pal.cell - a.cell).length() > 7.0, "toveri perääntyy: %s" % pal.cell)
	b._end_flight(pal)
	pal.hp -= 5
	_check(not b._may_withdraw(pal), "toveri ilman siteitä perääntyy vain kerran")
	pal.bandages = 1
	_check(b._may_withdraw(pal), "side riittää uuteen perääntymiseen")
	pal.bandages = 0
	pal.effects = {"regen": 0.05}
	_check(b._may_withdraw(pal), "itsestään parantava perkki riittää uuteen perääntymiseen")
	pal.hp = pal.flight_hp
	_check(not b._may_withdraw(pal), "uudestaan vasta uuden osuman jälkeen")
	b.friends.erase(pal)
	g.units.erase(pal.cell)
	pal.queue_free()
	for mate: Unit in mates:
		b.enemies.erase(mate)
		g.units.erase(mate.cell)
		mate.queue_free()
	g.size = size
	g.changed()


## Kohta 111: vihollisten opitut käytökset, jokainen kytkimen kanssa ja ilman.
func _test_smart() -> void:
	Engine.time_scale = 8.0
	Battle.mission = {}
	change_scene_to_file("res://battle.tscn")
	await _wait(0.5)
	var b: Node = current_scene
	b.rng.seed = 9
	EnemyAI.view = 12
	var p: Unit = b.player
	var a: Unit = b.enemies[0]
	var g: Grid = b.grid
	var ai: Dictionary = Rules.section("ai")
	var smart: Dictionary = ai["smart"].duplicate()
	while b.enemies.size() > 1:
		var extra: Unit = b.enemies.pop_back()
		g.units.erase(extra.cell)
		extra.queue_free()
	g.floors.clear()
	g.ladders.clear()
	var walls := func(cells: Array) -> void:
		g.props.clear()
		for c: Vector3i in cells:
			g.props[c] = Prop.new("W", c)
		g.sight.clear()
		g._routes.clear()
	var setup := func(id: String, at: Vector3i, mine: Vector3i, setting: String, only: Array) -> void:
		b.practice = {"setting": setting}
		for what: String in smart:
			ai["smart"][what] = smart[what] if what in only else 9
		b.state = b.State.PLAYER
		p.max_hp = 100000
		p.hp = 100000
		a.data = Rules.unit(id)
		a.arm(a.data["weapons"].duplicate(), "", [], Voxels.guns())
		a.equip({}, [])
		a.max_hp = 100
		a.hp = 100
		a.tnt = 0
		a.bandages = 0
		a.idle_turns = 0
		a.watch = {}
		a.aiming = null
		a.retreat_shown = true
		a.flight = 0
		a.flights = 0
		a.flight_turns = 0
		a.flight_hp = 1 << 30
		a.flight_eyes = {}
		a.injuries = []
		a.alert = true
		a.known = {}
		a.informed = false
		a.hunt = 0
		_place(b, p, mine)
		_place(b, a, at)
	var row := func(y: int, from: int, to: int) -> Array: return range(from, to + 1).map(func(x: int) -> Vector3i: return Vector3i(x, y, 0))
	# Tasot
	setup.call("bandit", Vector3i(8, 14, 0), Vector3i(8, 6, 0), "easy", smart.keys())
	var known := func() -> Array: return smart.keys().filter(func(what: String) -> bool: return b._smart(a, what))
	_check(known.call() == ["memory", "retreat"], "Helppo: muisti ja perääntyminen: %s" % [known.call()])
	b.practice = {"setting": "normal"}
	_check(known.call().size() == 7, "Normaali: kaikki seitsemän")
	b.practice = {"setting": "hard"}
	_check(known.call().size() == 7, "Vaikea: kaikki seitsemän")

	# 1. Muisti: pelaaja siirtyy seinän taakse, vihollinen menee viimeksi nähtyyn paikkaan
	walls.call(row.call(9, 1, 11))
	setup.call("bandit", Vector3i(8, 14, 0), Vector3i(13, 7, 0), "easy", ["memory"])
	b._look(a)
	_check(a.known[p]["cell"] == p.cell, "hälytetty tietää aluksi lähtöpaikan")
	a.known[p]["cell"] = Vector3i(13, 11, 0)
	_place(b, p, Vector3i(3, 6, 0))
	_check(b._aim_at(a, p) == Vector3i(13, 11, 0) and not b._spies(a, p.cell), "seinän takana olevan paikkaa ei tiedä")
	b._look(a)
	_check(a.known.is_empty() and a.search_at == Vector3i(13, 11, 0), "tyhjäksi nähty paikka unohtuu")
	_check(b._pick_target(a) == null, "ilman tietoa ei ole kohdetta")
	var before := a.cell
	await b._run_unit(a)
	_check(a.cell != before and p.hp == 100000, "kadottanut lähtee etsimään")
	var turns := 0
	while a.known.is_empty() and turns < 60:
		turns += 1
		await b._run_unit(a)
	_check(not a.known.is_empty() and a.known[p]["cell"] == p.cell, "etsintä laajenee ja löytää paikallaan olevan pelaajan, %d vuoroa" % turns)
	# Liike näkyvissä ja ääni
	setup.call("bandit", Vector3i(8, 14, 0), Vector3i(3, 6, 0), "easy", ["memory"])
	a.informed = true
	a.known = {}
	b._noise(p.cell, 14, p)
	_check(a.known[p]["cell"] == Vector3i(3, 6, 0), "laukauksen ääni kertoo paikan")
	var walk: Array[Vector3i] = [Vector3i(13, 10, 0), Vector3i(13, 8, 0), Vector3i(10, 6, 0)]
	b._track(p, walk)
	_check(a.known[p]["cell"] in walk.slice(0, 2), "viimeinen näkyvä askel jää muistiin: %s" % a.known[p]["cell"])
	setup.call("bandit", Vector3i(8, 14, 0), Vector3i(3, 6, 0), "easy", [])
	_check(b._pick_target(a) == p and b._aim_at(a, p) == p.cell, "kytkin pois: vanha käytös")

	# 2. Perääntyminen: avoimella ei juosta, suojaan mennään
	walls.call([])
	setup.call("bandit", Vector3i(8, 12, 0), Vector3i(8, 6, 0), "easy", ["retreat"])
	a.hp = 30
	a.start_turn()
	_check(EnemyAI.is_retreating(a) and not EnemyAI.can_hide(g, a, [p.cell], {}), "avoimella ei ole piiloa")
	before = a.cell
	await b._run_unit(a)
	_check(a.shots_left == 0, "viimeinen vihollinen jää taistelemaan haavoittuneenakin")
	walls.call(row.call(13, 7, 9))
	setup.call("bandit", Vector3i(8, 12, 0), Vector3i(8, 6, 0), "easy", ["retreat"])
	a.hp = 30
	await b._run_unit(a)
	_check(EnemyAI.is_retreating(a) and not b._shies(a) and a.flights == 0, "viimeiset kolme eivät peräänny")
	await _withdrawals(b, a, walls, setup)
	await _poses(b, a, walls, setup)

	# 3. Suojasta suojaan
	walls.call(row.call(9, 4, 12) + [Vector3i(8, 13, 0)])
	setup.call("bandit", Vector3i(8, 17, 0), Vector3i(8, 6, 0), "normal", ["careful"])
	var bold := EnemyAI.best_path(g, a, p.cell, {})
	var shy := EnemyAI.best_path(g, a, p.cell, {}, {"careful": true})
	_check(not shy.is_empty() and Combat.cover_for(g, shy[-1], p.cell) != null, "varovainen pysähtyy suojaan: %s, rohkea %s" % [shy, bold])

	# 4. Lataus
	setup.call("bandit", Vector3i(8, 17, 0), Vector3i(8, 6, 0), "normal", ["reload"])
	var gun: String = a.weapons[0]
	a.ammo[gun] = 1
	await b._run_unit(a)
	_check(a.ammo[gun] == a.capacity(gun), "vajaa ase ladataan piilossa")
	walls.call([Vector3i(8, 12, 0)])
	setup.call("bandit", Vector3i(9, 13, 0), Vector3i(8, 6, 0), "normal", ["reload"])
	a.ammo[gun] = 0
	await b._run_unit(a)
	_check(a.ammo[gun] > 0 and EnemyAI.threat(g, a.cell, p.cell) < EnemyAI.threat(g, Vector3i(9, 13, 0), p.cell), "tyhjä ase ladataan suojassa: %s" % a.cell)

	# 5. Viimeistely
	walls.call([])
	var pal: Unit = b._add_friend("farmer", Vector3i(11, 7, 0))
	setup.call("bandit", Vector3i(8, 12, 0), Vector3i(8, 6, 0), "normal", ["finish"])
	_place(b, pal, Vector3i(11, 6, 0))
	pal.hp = 5
	var pick: Unit = b._pick_target(a)
	ai["smart"]["finish"] = 9
	_check(pick == pal and b._pick_target(a) == p, "heikko toveri houkuttelee vain viimeistelijää")
	_check(EnemyAI.kill_chance(gun, pal) == 1.0 and EnemyAI.kill_chance(gun, p) == 0.0, "tappomahdollisuus lasketaan HP:stä")

	# 7. Koko vaara
	setup.call("bandit", Vector3i(8, 12, 0), Vector3i(8, 6, 0), "hard", ["danger"])
	pal.hp = 100
	_check(b._eyes(a, p.cell).size() == 2, "näkee vaaran molemmista")
	p.watch = {"weapon": p.weapons[0], "aim": a.cell, "seen": {}}
	_check(b._watched_by(a).size() > 5, "varoo overwatchia")
	p.watch = {}
	b.practice = {"setting": "easy"}
	_check(b._eyes(a, p.cell) == [p.cell], "Helpolla vain kohde")
	b.friends.erase(pal)
	g.units.erase(pal.cell)
	pal.queue_free()

	# 6. Ammu ja siirry
	walls.call([Vector3i(9, 12, 0)])
	for only: Array in [["step"], []]:
		setup.call("bandit", Vector3i(8, 11, 0), Vector3i(8, 6, 0), "hard", only)
		a.effects = {"hit": 10}
		var full: int = a.ammo[a.weapons[0]]
		await b._run_unit(a)
		var hid := EnemyAI.threat(g, a.cell, p.cell) < 0.5 * EnemyAI.threat(g, Vector3i(8, 11, 0), p.cell)
		_check(full - a.ammo[a.weapons[0]] == 1, "yksi laukaus vuorossa: %s" % [only])
		if not only.is_empty():
			_check(hid and a.actions == 0, "laukauksen jälkeen suojaan: %s" % a.cell)
	ai["smart"].merge(smart, true)
	b.practice = {}

	# Vika 39: muistissa ollut toveri kuolee, etsintä alkaa hänen paikaltaan
	walls.call(row.call(9, 0, 12))
	setup.call("bandit", Vector3i(8, 14, 0), Vector3i(3, 6, 0), "easy", smart.keys())
	var lost: Unit = b._add_friend("farmer", Vector3i(13, 14, 0))
	a.informed = true
	a.known = {lost: {"cell": lost.cell, "news": 1}}
	b.friends.erase(lost)
	g.units.erase(lost.cell)
	lost.free()
	b._look(a)
	_check(a.known.is_empty() and a.hunt_goal == Vector3i(13, 14, 0), "kuollut toveri unohtuu: %s" % a.hunt_goal)
	await b._run_unit(a)
	_check(Combat.distance(a.cell, Vector3i(13, 14, 0)) < 5, "etsii toverin paikalta: %s" % a.cell)

	# Vika 40: toverit väistävät umpikujan suulta
	var tunnel: Array = [Vector3i(1, 6, 0)] + row.call(5, 1, 9) + row.call(7, 1, 9)
	walls.call(tunnel)
	_place(b, p, Vector3i(2, 6, 0))
	_place(b, a, Vector3i(14, 19, 0))
	a.alert = false
	_check(not b._boxed_in(), "tyhjä käytävä ei ole tukossa")
	var pals: Array = [3, 4].map(func(x: int) -> Unit: return b._add_friend("farmer", Vector3i(x, 6, 0)))
	_check(b._boxed_in(), "toverit tukkivat käytävän")
	var rounds := 0
	while b._boxed_in() and rounds < 6:
		rounds += 1
		for one: Unit in pals:
			await b._run_friend(one)
	_check(rounds > 0 and rounds <= 3, "tie aukeaa %d vuorossa: %s" % [rounds, pals.map(func(f: Unit) -> Vector3i: return f.cell)])
	for one: Unit in pals:
		b.friends.erase(one)
		g.units.erase(one.cell)
		one.queue_free()
	var spot: Vector3i = b._pal_spot()
	_check(not b._boxed_in(null, spot), "aloituspaikka ei tuki tietä: %s" % spot)


func _test_graves() -> void:
	Engine.time_scale = 3.0
	var old_graves := Campaign.grave_path
	Campaign.save_path = "user://testi_%d.json" % OS.get_process_id()
	Campaign.grave_path = "user://testihaudat_%d.json" % OS.get_process_id()
	_check(old_graves.contains("testi") and Campaign.graves().is_empty(), "testi ei koske oikeaan hautausmaahan")
	change_scene_to_file("res://graveyard.tscn")
	await _wait(0.8)
	await _shot("60_tyhja_hautausmaa")
	for i in 19:
		Campaign.start(false, {"first": ["", "Bob", "Aino"][i % 3], "last": ["", "Virtanen", "", "Mäkelä"][i % 4], "woman": i % 3 == 2})
		Campaign.state["level"] = 1 + i % 9
		Campaign.state["kills"] = i * 4
		Campaign.state["perks"] = ["sitkea", "suojassa", "taito", "taito", "voima", "kaksi", "sormi"]
		Campaign.bury("Rosvo, revolveri", {"shots": 40, "hits": 23, "heads": 5, "hardest": 120, "longest": 9, "injuries": 2, "own_tnt": 1, "by": {"revolver": 9, "tnt": 3}}, ["tnt", "fall", "revolver", "axe", ""][i % 5])
	change_scene_to_file("res://graveyard.tscn")
	await _wait(0.8)
	var g: Node = current_scene
	_check(g._spots.size() == 18 and not g._name.visible, "18 hautaa ensimmäisellä sivulla, nimiä ei näy")
	await _shot("61_hautausmaa")
	# Kohta 98: nimi näkyy vain hiirellä, koko hauta on klikattavissa
	var right := true
	for spot: Dictionary in g._spots:
		var stone_at: Vector3 = spot["node"].position
		for part: Vector3 in [Vector3(0, 0.8, 0.1), Vector3(0, 0.1, 1.0)]:
			right = right and g._spot_at(g._camera.unproject_position(stone_at + part)).get("number") == spot["number"]
	_check(right, "kivi ja kumpu osoittavat oikeaa hautaa")
	var first: Dictionary = g._spots[0]
	_mouse = root.get_final_transform() * g._camera.unproject_position(first["node"].position + Vector3(0, 0.8, 0.1))
	var motion := InputEventMouseMotion.new()
	motion.position = _mouse
	await _until(func() -> bool:
			Input.parse_input_event(motion.duplicate())
			return g._name.visible)
	_check(g._name.visible and g._name.text == Graveyard.name_at(first["number"], g._graves[first["number"]]), "nimi ilmestyy hiirellä: %s" % g._name.text)
	await _shot("61b_nimi")
	_click()
	await _until(func() -> bool: return g._panel != null)
	_check(g._panel != null, "kiven klikkaus avaa hahmon tarinan")
	await _wait(0.1)
	_check(not g._name.visible, "nimi ei näy ikkunan takana")
	await _wait(0.2)
	await _shot("62_hauta")
	g.open_grave(18)
	await _press_cross(g._panel, "hauta", func() -> bool: return g._panel == null)
	g.open_perks(18, "kill", "kaksi")
	await _wait(0.3)
	await _shot("63_haudan_perkit")
	g.close()
	g.show_page(1)
	_check(g._spots.size() == 1, "vanhin hauta on toisella sivulla")
	change_scene_to_file("res://main.tscn")
	await _wait(0.6)
	current_scene.choose_practice()
	await _wait(0.2)
	await _shot("64_harjoitus")
	current_scene._next_tester()
	current_scene._next_tester()
	await _shot("64b_testihahmo")
	current_scene.edit_perks("kill", "fan")
	await _wait(0.2)
	await _shot("64c_perkit")
	_check(not "seuraava" in Campaign.forget("sormi", current_scene._choice["perks"]) and "taito" in Campaign.forget("sormi", current_scene._choice["perks"]), "perkin poisto poistaa siitä riippuvat")
	current_scene._next_weapon("melee")
	current_scene.practice()
	await _wait(1.5)
	var b: Node = current_scene
	_check(b.player.weapons.map(Rules.base) == ["revolver", "revolver", "shotgun"] and Rules.mods(b.player.weapons[0]).size() == 2 and b.player.count("ap") == 6 and b.player.plate == 1 and b.player.melee_weapon != "" and b.player.stat("fan") == 1.0 and b.player.max_hp == 225 and b.player.tnt == 2, "harjoitus alkaa valituilla aseilla ja perkeillä")
	await _shot("65_harjoitus")
	# Kuolema ilman ironmania: valinta latauksen ja hautaamisen välillä
	Campaign.start(false, {"last": "Virtanen", "woman": true})
	Campaign.travel(Campaign.state["missions"][0].merged({"objective": "kill", "kind": "ranch"}, true))   # joissain tehtävissä viholliset saapuvat vasta myöhemmin
	Battle.mission = Campaign.state["mission"]
	change_scene_to_file("res://battle.tscn")
	await _wait(1.5)
	b = current_scene
	_check(b.player.display_name == "Rouva Virtanen", "nimi näkyy taistelussa")
	await _shot("67_nainen")
	b._blame(b.enemies[0], b.enemies[0].weapons[0])
	b._kills = 3
	b._hurt(b.player, 9999)
	await _wait(0.4)
	await _shot("66_kuolema")
	_check(Campaign.has_save() and Campaign.graves().size() == 19, "kuolema ilman ironmania ei vielä hautaa")
	b._bury()
	await _wait(0.8)
	_check(not Campaign.has_save() and Campaign.graves().size() == 20 and current_scene.name == "Graveyard", "hautaaminen vie hautausmaalle")
	_check(int(Campaign.graves()[-1]["kills"]) == 3, "hautakivessä ovat myös viimeisen taistelun tapot")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Campaign.grave_path))


## Käynnistää taistelun harjoituksena annetulla tehtävällä.
func _open_battle(kind: String, objective: String, seed_value: int, more := {}) -> Node:
	Battle.mission = {}
	Battle.practice = {"weapons": ["revolver", "shotgun"], "melee": "", "perks": [], "kind": kind, "objective": objective, "difficulty": 1, "tnt": 3, "bandages": 1, "knives": 1}.merged(more, true)
	Battle.map_kind = kind
	Battle.map_seed = seed_value
	change_scene_to_file("res://battle.tscn")
	await process_frame
	await _until(func() -> bool: return current_scene != null and current_scene.get("state") != null and current_scene.state == current_scene.State.PLAYER)
	return current_scene


## Osa 5: tehtävätyypit alusta loppuun.
func _test_goals() -> void:
	Engine.time_scale = 8.0
	Campaign.save_path = "user://testi_%d.json" % OS.get_process_id()
	Campaign.grave_path = "user://testihaudat_%d.json" % OS.get_process_id()
	var b: Node
	var goals: Dictionary = Rules.section("objectives")
	for id: String in goals:
		if id in ["kill", "boss", "loot", "prologue"] or goals[id]["group"] == "passage":   # osat: _test_parts
			continue
		var kind: String = goals[id].get("kinds", ["bandit_camp"])[0]
		b = await _open_battle(kind, id, 11 + goals.keys().find(id))
		var group: String = goals[id]["group"]
		var ready := true
		if group == "fetch":
			ready = b._target != b.NO_CELL
		elif group == "destroy":
			ready = b._marks.size() > 0
		elif group == "defend":
			ready = b._ward != null and b.friends.size() == 1
		elif group == "faction":
			ready = b.friends.size() >= 2
		_check(ready and b.state == b.State.PLAYER, "tehtävä alkaa: %s" % id)
		b._rig.focus(b.player.position if group in ["defend", "faction"] or b._target == b.NO_CELL else Unit.cell_to_world(b._target), true)
		b._fog.hide()
		await _wait(0.6)
		await _shot("80_" + id)
		if group in ["fetch", "rescue"]:
			for e: Unit in b.enemies.duplicate():
				e.last_breath_used = true
				b._hurt(e, 9999)
			if id == "bank":
				b._has_code = true
			var near: Array = Grid.DIRS.map(func(d: Vector3i) -> Vector3i: return b._target + d).filter(func(c: Vector3i) -> bool: return b.grid.is_free(c))
			_place(b, b.player, near[0])
			b.player.actions = 2
			await b.act()
			_check(b._looted and b.state == b.State.PLAYER, "%s: kohde mukana" % id)
			if group == "rescue":
				_place(b, b._prisoner, b.grid.nearest_free(b._start + Vector3i(1, 0, 0)))
			_place(b, b.player, b._start if b.grid.is_free(b._start) else b.grid.nearest_free(b._start))
			b._check_over()
		elif group == "destroy":
			for c: Vector3i in b._marks.duplicate():
				b._damage_prop(b.grid.props[c], 9999, c)
			b._check_over()
			_check(b._looted, "tarvikkeet tuhottu")
			_place(b, b.player, b.grid.nearest_free(b._start))
			b._check_over()
		elif group == "capture":
			b._hurt(b._wanted, 9999)
			_check(b._bodies.size() == 1 and b.state == b.State.PLAYER, "etsintäkuulutettu tyrmätään, ei tapeta")
			_place(b, b.player, b.grid.nearest_free(b._target))
			b.player.actions = 2
			await b.act()
			_place(b, b.player, b.grid.nearest_free(b._start))
			b._check_over()
		elif group == "message":
			_place(b, b.player, b.grid.nearest_free(b._target))
			b._check_over()
		elif group == "ambush":
			_check(b.enemies.is_empty() and b._waiting.size() > 0, "väijytyksessä viholliset saapuvat myöhemmin")
			b._arrive()
			for e: Unit in b.enemies.duplicate():
				e.last_breath_used = true
				b._hurt(e, 9999)
		elif group == "boss":
			b._boss.last_breath_used = true
			b._hurt(b._boss, 9999)
			b._check_over()
		elif group == "defend":
			b.player.hp = 9000
			b._ward.hp = 9000
			b.end_turn()
			await _until(func() -> bool: return b.state in [b.State.PLAYER, b.State.OVER])
			_check(b.state == b.State.PLAYER and b.turn_number == 2, "puolustus jatkuu vuoron jälkeen")
			b._hurt(b._ward, 99999)
		elif group == "faction":
			b.player.hp = 9000
			b.end_turn()
			await _until(func() -> bool: return b.state in [b.State.PLAYER, b.State.OVER])
			for e: Unit in b.enemies.duplicate():
				e.last_breath_used = true
				b._hurt(e, 9999)
		await _wait(0.3)
		_check(b.state == b.State.OVER and (b._hud.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == ("Tehtävä epäonnistui" if group == "defend" else "Voitit!"))), "%s päättyy oikein" % id)


## Pomot, muistelu ja eläke.
func _test_boss() -> void:
	Engine.time_scale = 8.0
	Campaign.save_path = "user://testi_%d.json" % OS.get_process_id()
	Campaign.grave_path = "user://testihaudat_%d.json" % OS.get_process_id()
	var b: Node
	for kind: String in Maps.BOSS_KINDS:
		b = await _open_battle(kind, "boss", 21, {"difficulty": 5})
		_check(b._boss != null and b._boss.max_hp == 200 and b._boss.display_name == Rules.section("bosses")[Maps.BOSS_KINDS[kind]]["name"], "%s: %d HP, %d vihollista" % [b._boss.display_name, b._boss.max_hp, b.enemies.size()])
		b._fog.hide()
		for e: Unit in b.enemies:
			e.show()
		b._rig.focus(b._boss.position, true)
		await _wait(0.6)
		await _shot("81_" + kind)
		b.player.hp = 9000
		_place(b, b.player, b.grid.nearest_free(Vector3i(b._boss.cell.x + 5, b._boss.cell.y + 2, 0)))
		b._boss.alert = true
		for i in 2:
			if b.state == b.State.PLAYER:
				b.end_turn()
				await _until(func() -> bool: return b.state in [b.State.PLAYER, b.State.OVER])
		await _shot("82_" + kind)
		b._boss.last_breath_used = true
		b._hurt(b._boss, 99999)
		_check(b.state == b.State.OVER, "%s: pomon kuolema voittaa" % kind)
	# Eläke ja muistelu
	Campaign.start(true, {"first": "Aino", "last": "", "woman": true})
	for id: String in Campaign.state["story"]:
		Campaign.state["story"][id] = {"done": Campaign.story_length(), "won": false}
	Campaign.roll_missions()
	_check(Campaign.state["missions"].filter(func(m: Dictionary) -> bool: return m["objective"] == "boss" and m["difficulty"] == 5).size() == 5, "sarjojen lopussa on viisi pomoa")
	var out := {}
	Campaign.state["road"] = Campaign.state["story"].keys()   # väijytykset on testattu osassa home
	for i in 5:
		Campaign.travel(Campaign.state["missions"][0])
		out = Campaign.finish({"outcome": "win", "kills": 3, "hp": 50, "tnt": 1, "bandages": 0, "kits": 0, "healed": 1, "injuries": []})
	_check(out["victory"] and Campaign.beaten() == 5 and Campaign.state["missions"].size() == 3, "viidennen pomon jälkeen tarina on voitettu")
	Campaign.state["perks"] = ["sitkea", "poistettu"]
	Campaign.active = true
	change_scene_to_file("res://town.tscn")
	await _wait(3.0)
	current_scene.open("map")
	await _wait(0.5)
	await _shot("83_voitettu")
	current_scene._panel.retired.emit()
	await _wait(3.0)
	var g: Node = current_scene
	_check(g.name == "Graveyard" and g._retired.size() == 1 and g._dead.is_empty(), "eläkeläinen on kuistilla")
	var sitter: Dictionary = g._spots[0]
	_check(g._spots.size() == 1 and g._spot_at(g._camera.unproject_position(sitter["node"].position + Vector3(0, 1.0, 0))).get("number") == 0, "eläkeläistä voi klikata")
	g._point_at(sitter)
	await _shot("84b_kuistin_nimi")
	g.open_porch()
	await _wait(0.5)
	await _shot("84_kuisti")
	g.remember(0)
	g._scene["kind"] = "treetops"
	g.remember(0)
	await _wait(0.5)
	await _shot("85_muistelu")
	g.start_memory(0)
	await _wait(6.0)
	b = current_scene
	_check(b._boss != null and b.player.display_name == "Aino" and b.player.max_hp == 120 and b.player.hp == 120, "muistelu alkaa täysillä HP:illa")
	b._hurt(b.player, 9999)
	await _wait(1.0)
	_check(Campaign.graves().size() == 1, "muistelussa kuoleminen ei muuta hautaa")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Campaign.grave_path))


## Osa 6: Social-puu, toverit ja vihollisten versiot perkeistä.
func _test_allies() -> void:
	Engine.time_scale = 8.0
	Campaign.save_path = "user://testi_%d.json" % OS.get_process_id()
	Campaign.start(false, {"last": "Lehto"})
	var s := Campaign.state
	_check(Pals.limit() == 0 and Rules.section("perks").values().filter(func(p: Dictionary) -> bool: return p["tree"] == "social").size() == 13, "Social-puussa on 13 perkkiä, toveria ei saa ilman perkkiä")
	s["money"] = 3000
	s["perks"] = ["maine", "tinkija", "kanta", "pimea", "palkkion"]
	Campaign.restock()
	_check(Campaign.cost(100) == 80 and Campaign.in_stock("bandages") == 4 and s["guns"]["black"].size() == 1 and Rules.tier(s["guns"]["black"][0]) == 1, "Kaupankäynti: hinnat, varasto ja takahuone")
	_check(Campaign.reward_of({"reward": 100, "objective": "kill"}) == 110 and Campaign.reward_of({"reward": 100, "objective": "boss"}) == 160, "Maine ja Palkkionmetsästäjä nostavat palkkiota")
	s["perks"] = ["maine", "toveri", "toinenase", "koulutus"]
	_check(Pals.candidates().is_empty() and s["missions"].filter(func(m: Dictionary) -> bool: return m["objective"] in Campaign.RESCUES).size() >= 1, "kukaan ei ole palkattavissa, pelastustehtävä on tarjolla")
	var counts := {}
	for i in 60:
		Campaign.roll_missions()
		counts[s["missions"].filter(func(m: Dictionary) -> bool: return m["objective"] in Campaign.RESCUES).size()] = true
	_check(not counts.has(0) and counts.has(1) and counts.keys().max() <= 2, "pelastustehtäviä 1-2: %s" % [counts.keys()])
	for i in 3:
		Campaign._settle_in({})
	var pal: Dictionary = Pals.candidates()[0]
	_check(Pals.candidates().size() == 3 and pal["perks"].size() >= 2 and pal["perks"].size() <= 8 and Campaign.name_of(pal) == Campaign.freed()[0]["name"] and pal["person"]["look"] == Campaign.freed()[0]["look"], "pelastetut ovat ehdokkaita omalla nimellään ja ulkonäöllään")
	_check(Pals.price(pal) == 200 + 25 * pal["perks"].size(), "palkka perkkien mukaan: %d" % Pals.price(pal))
	s["money"] = Pals.price(pal) - 1
	_check(not Pals.join(0) and s["pals"].is_empty(), "ilman rahaa ei palkata")
	s["money"] = 3000 + Pals.price(pal)
	_check(Pals.join(0) and not Pals.join(0) and s["money"] == 3000 and Pals.candidates().size() == 2 and Campaign.freed().size() == 3, "yksi lähtee mukaan palkkaa vastaan")
	counts.clear()
	for i in 60:
		Campaign.roll_missions()
		counts[s["missions"].filter(func(m: Dictionary) -> bool: return m["objective"] in Campaign.RESCUES).size()] = true
	_check(counts.has(0) and counts.keys().max() <= 2, "toverin kanssa pelastuksia ei taata: %s" % [counts.keys()])
	s["perks"].append("seriffi")
	var half := Pals.price(Pals.candidates()[0])
	_check(half == roundi((200 + 25 * Pals.candidates()[0]["perks"].size()) * 0.5) and Pals.join(0) and s["pals"].size() == 2 and s["money"] == 3000 - half, "Sheriffi: toinen toveri puoleen hintaan")
	s["money"] = 3000
	# Kohta 181: kehitys
	pal["xp"] = 0
	pal["level"] = 1
	pal["kills"] = 13
	var owned: int = pal["perks"].size()
	var news := Pals.grow(Campaign.xp_needed(1) + 10)
	_check(pal["level"] == 2 and int(pal["xp"]) == 10 and pal["points"] == 1 and pal["kill_points"] == 1 and pal["kills"] == 1 and pal["perks"].size() == owned and news.size() == 2 and news[0]["choose"], "Koulutus: pisteet odottavat valintaa")
	var open_ones: Array = Rules.section("perks").keys().filter(func(id: String) -> bool: return Pals.can_learn(pal, id))
	_check(not open_ones.is_empty() and Pals.learn(0, open_ones[0]) and pal["perks"].size() == owned + 1 and pal["perks"][-1] == open_ones[0], "pelaaja valitsee toverin perkin")
	s["perks"].erase("koulutus")
	news = Pals.grow(0)
	_check(Pals.points(pal) == 0 and pal["perks"].size() == owned + 2 and not news[0]["choose"] and pal["perks"].all(func(id: String) -> bool: return Foes.usable(id, "revolver")), "ilman Koulutusta toveri valitsee itse: %s" % [news])
	s["perks"].append("koulutus")
	var growth: int = pal["perks"].size()
	Pals.dismiss(0)
	_check(s["pals"].size() == 1 and Pals.candidates().size() == 2 and Campaign.resume() and Pals.candidates().any(func(one: Dictionary) -> bool: return one["perks"].size() == growth), "kaupunkiin jäänyt säilyttää perkkinsä myös tallennuksessa")
	s = Campaign.state
	_check(Pals.join(Pals.candidates().find_custom(func(one: Dictionary) -> bool: return Campaign.name_of(one) == Campaign.name_of(pal))), "jäänyt toveri lähtee uudelleen mukaan")
	_check(s["money"] == 3000, "paluusta ei makseta uudestaan")
	var swap: Dictionary = s["pals"][1]
	swap["perks"] = ["sitkea", "taito", "taito", "voima"]
	_check(not Pals.train(1, ["sitkea"]) and Pals.train(1, ["sitkea", "hp1", "taito", "voima"]) and not Pals.train(1, ["sitkea", "hp1", "taito", "taito"]) and swap["perks"][1] == "hp1", "Koulutus: kaikki perkit vaihtuvat kerran")
	# Vanhan tallennuksen palkattu toveri
	var hired := Pals.roll(Campaign._dice())
	for key: String in ["xp", "level", "points", "kills", "kill_points"]:
		hired.erase(key)
	hired["trained"] = true
	s["pals"] = [hired, s["pals"][1]]
	Pals.grow(Campaign.xp_needed(1))
	_check(hired["level"] == 2 and Pals.points(hired) == 1, "vanhan tallennuksen toveri kehittyy")
	hired["points"] = 0
	s["stash"] = ["rifle", Rules.roll_weapon(Campaign._dice(), "bow", 1)]
	_check(Pals.guns_for() == ["", "rifle"], "vain tavallinen ase kelpaa toverille")
	Pals.give_gun(0, "rifle")
	_check(s["pals"][0]["gun"] == "rifle" and s["stash"].size() == 1, "toveri sai kiväärin")
	s["pals"][0]["injuries"] = ["kasi"]
	_check(Pals.heal(0, "kasi") and s["pals"][0]["injuries"].is_empty(), "lääkäri hoitaa toverin")
	# Kohta 77: lääkäri hoitaa HP:t, talli antaa vähän ja saluuna kaikki
	var second: Dictionary = s["pals"][1]
	var full := Pals.max_hp(second)
	second["hp"] = 10
	var money: int = s["money"]
	var day: int = s["day"]
	_check(Pals.weak() == [second] and Pals.treat(1) and int(second["hp"]) == full and s["money"] == money - Pals.treat_price() and s["day"] == day and not Pals.treat(1), "lääkäri parantaa toverin HP:t hintaan %d $, päivä ei vaihdu" % Pals.treat_price())
	second["hp"] = 10
	Pals.rough()
	_check(int(second["hp"]) == 35 and Pals.weak().size() == 1, "yö tallissa: toverille +25 HP")
	s["money"] = 0
	_check(not Pals.treat(1) and int(second["hp"]) == 35, "ilman rahaa ei hoitoa")
	s["money"] = money
	Pals.rest()
	_check(int(second["hp"]) == full and Pals.weak().is_empty(), "huone saluunassa parantaa toverit")
	s["pals"][1]["hp"] = 60
	change_scene_to_file("res://town.tscn")
	await _wait(4.0)
	var town: Node = current_scene
	town.open("pals")
	await _wait(0.8)
	await _shot("90_toverit")
	s["pals"][0]["hp"] = 20
	s["pals"][0]["injuries"] = ["kasi"]
	town.open("doctor")
	await _wait(0.4)
	await _shot("90b_laakari")
	town._leave(s["missions"][5])
	await _wait(0.4)
	_check(current_scene == town and town._panel != null, "peli varoittaa ennen lähtöä")
	await _shot("90c_varoitus")
	town.close()
	await _wait(0.3)
	await _shot("90d_kaupunki")
	s["pals"][0]["injuries"] = []
	s["pals"][0]["hp"] = Pals.max_hp(s["pals"][0])
	s["pals"][0]["points"] = 1
	town._train(0, "social")
	await _wait(0.3)
	await _shot("91b_valinta")
	s["pals"][0]["trained"] = false
	town._retrain(0, "social", "", true)
	await _wait(0.8)
	await _shot("91_koulutus")
	s["perks"] = ["maine", "tinkija", "kanta", "pimea", "toveri", "toinenase", "koulutus", "seriffi"]
	town.open("black")
	await _wait(0.8)
	await _shot("92_takahuone")
	town.open("perks")
	town._panel.show_tree("social")
	await _wait(0.8)
	await _shot("93_social")
	# Toverit taistelussa
	var mission: Dictionary = s["missions"][5]
	mission.merge({"objective": "kill", "kind": "ranch", "difficulty": 1, "seed": 31}, true)
	town.travel(mission)
	await _wait(1.0)
	await _until(func() -> bool: return current_scene.get("state") != null and current_scene.state == current_scene.State.PLAYER)
	var b: Node = current_scene
	var a: Unit = b.friends[0]
	_check(b.friends.size() == 2 and a.display_name == Campaign.name_of(s["pals"][0]) and Rules.base(a.weapons[0]) == "rifle" and b.friends[1].hp == 60, "toverit tulevat mukaan omilla HP:illaan")
	await _wait(0.8)
	await _shot("94_toverit_mukana")
	b.end_turn()
	await _until(func() -> bool: return b.state != b.State.ENEMY and b.state != b.State.BUSY)
	_check(b.enemies.size() == b.enemies.filter(func(e: Unit) -> bool: return e.hp == e.max_hp or "haava" in e.injuries).size(), "toverit eivät aloita taistelua")
	b._hurt(b.friends[1], 9999)
	if b.friends.size() == 2:
		b._hurt(b.friends[1], 9999)   # Viimeinen hengähdys
	for e: Unit in b.enemies.duplicate():
		e.last_breath_used = true
		b._hurt(e, 9999)
		if e.hp > 0:
			e.last_breath_used = true
			b._hurt(e, 9999)
	await _wait(0.8)
	await _go_home(b)
	_check(b.state == b.State.OVER and Campaign.state["pals"].size() == 1 and Campaign.freed().size() == 2, "kuollut toveri poistuu myös kaupungista, elävä palaa: %d" % Campaign.freed().size())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Campaign.save_path))
	# Pelottelu
	b = await _open_battle("test", "kill", 5, {"perks": ["maine", "pahamaine", "kadetylos", "kaksin", "legenda"], "plain": true})
	var foe: Unit = b.enemies[0]
	var p: Unit = b.player
	_check(is_equal_approx(EnemyAI.scare, 0.1), "Paha maine nostaa perääntymisrajan")
	foe.hp = roundi(foe.max_hp * 0.5)
	_check(EnemyAI.is_retreating(foe), "vihollinen perääntyy jo 50 % HP:ssä")
	foe.retreat_at = 0.30
	_check(not EnemyAI.is_retreating(foe), "vihollisen Paha maine pitää ryhmän koossa")
	_check(p.defence_from(foe).get("legend", 0) == -2, "Legenda: -2, kun vihollinen ei ole osunut")
	b._blame(foe, "revolver")
	b._hurt(p, 5)
	_check(not p.defence_from(foe).has("legend"), "Legenda loppuu, kun juuri hän osuu")
	var spot := Combat.ORTHOGONAL.map(func(q: Vector3i) -> Vector3i: return p.cell + q * 2).filter(func(c: Vector3i) -> bool: return b.grid.is_free(c) and Combat.can_see(b.grid, p.cell, c))
	_place(b, foe, spot[0])
	b._update_fog()
	b._on_command("duel")
	var actions: int = p.actions
	_check(await b.try_attack(foe.cell) and p.actions == actions and foe.duel == p and p.defence_from(foe).get("open", false), "kaksintaistelu alkaa ilman toimintoa")
	b._on_command("duel")
	_check(b.weapon != "duel", "kaksintaistelun voi aloittaa kerran")
	b._on_command("hands")
	_check(not b._aim_info(foe.cell)["ok"], "50 % HP:ssä vihollinen ei antaudu")
	foe.hp = int(foe.max_hp * 0.2)
	var left: int = b.enemies.size()
	await b.try_attack(foe.cell)
	_check(b.enemies.size() == left - 1 and b._ransom == 15 and b._kills == 1, "Kädet ylös: antautuu, 15 $ ja tappo")
	# Vihollisten versiot
	var other: Unit = b.enemies[0]
	other.perks = ["palkkion", "kadetylos"]
	other.effects = Campaign.effects_of(other.perks)
	_check(p.defence_from(other).get("bounty", 0) == 1, "vihollisen Palkkionmetsästäjä: +1 pelaajaa vastaan")
	var luck := RandomNumberGenerator.new()
	luck.seed = 3
	b._lay_wire(other, luck)
	var wire: Dictionary = b.tnt_list[-1]
	_check(not wire["node"].visible and b._wire_cells().is_empty(), "vihollisen ansalanka on aluksi piilossa")
	var beside: Array = b.grid.flood(wire["cell"], 3.0)["cost"].keys().filter(func(c: Vector3i) -> bool: return Combat.distance(c, wire["cell"]) == 2 and b.grid.is_free(c) and Combat.can_see(b.grid, c, wire["cell"]))
	_place(b, p, beside[0])
	_check(b._notice_wires() and wire["node"].visible and b._wire_cells().size() == 5, "pelaaja huomaa langan läheltä")



## Etsii virheitä: satunnainen tehtävä, vaikeus, perkit, aseet ja tarvikkeet, ja botti, joka painelee mitä sattuu.
func _stress(round_number: int) -> void:
	Engine.time_scale = 100.0
	var dice := RandomNumberGenerator.new()
	var deadline := Time.get_ticks_msec() + 50000
	var games := 0
	var endings := {}
	var goals: Array = Rules.section("objectives").keys()
	if OS.get_cmdline_user_args()[0].begins_with("rail"):
		goals = ["train"]   # vain junia
	while Time.get_ticks_msec() < deadline:
		var number := round_number * 1000 + games
		dice.seed = number
		var goal: String = goals[(number + round_number) % goals.size()]
		var kinds: Array = Rules.section("objectives")[goal].get("kinds", Maps.KINDS)
		var kind: String = Maps.BOSS_KINDS.keys()[dice.randi_range(0, 4)] if goal == "boss" else kinds[dice.randi_range(0, kinds.size() - 1)]
		var tier := dice.randi_range(0, 3)
		var perks: Array = []
		for i in dice.randi_range(0, 45):
			var open: Array = Rules.section("perks").keys().filter(func(id: String) -> bool: return Campaign.is_open(id, perks))
			if not open.is_empty():
				perks.append(open[dice.randi_range(0, open.size() - 1)])
		var gun := func(which: String) -> String:
			var options: Array = Rules.section("weapons").keys().filter(func(id: String) -> bool: return Rules.weapon(id).get("class", "") == which and Rules.section("weapons")[id].has("price"))
			return Rules.roll_weapon(dice, options[dice.randi_range(0, options.size() - 1)], tier)
		var weapons: Array = [gun.call("one"), gun.call("two")]
		if Campaign.effects_of(perks).has("dual"):
			var second: String = gun.call("one")
			weapons.insert(1, second + (":2" if second == weapons[0] else ""))
		var items := {}
		for id: String in ["smoke", "fire", "nail", "ap", "slug", "plate"]:
			items[id] = dice.randi_range(0, 3)
		var what := "peli %d %s %s" % [number, kind, goal]
		print("ok    alkaa ", what)
		var b := await _open_battle(kind, goal, number + 1, {"weapons": weapons, "melee": gun.call("melee"), "perks": perks, "items": items, "difficulty": dice.randi_range(1, 5), "setting": ["easy", "normal", "hard"][dice.randi_range(0, 2)] if Rules.section("settings").has("hard") else "normal",
				"elite": goal not in ["boss", "nemesis", "prologue"] and number % 3 == 0, "named": goal not in ["boss", "nemesis", "prologue"] and number % 4 < 2,
				"tnt": dice.randi_range(0, 5), "bandages": 2, "kits": 1, "knives": dice.randi_range(1, 3), "pals": range(dice.randi_range(0, 2)).map(func(_i: int) -> Dictionary: return Pals.roll(dice))})
		b.rng.seed = number
		if dice.randf() < 0.6:   # kestävä pelaaja, jotta taistelu ehtii pitkälle
			b.player.effects["max_hp"] = 3000
			b.player.refresh_stats()
			b.player.heal(9999)
		var steps := 0
		while b.state != b.State.OVER and b.turn_number < 26 and Time.get_ticks_msec() < deadline + 8000:
			if b.state == b.State.PLAYER:
				steps += 1
				await _stress_action(b, dice)
				var bad := _broken(b)
				if "näkyy" in bad:   # satakertaisella nopeudella kävely voi olla vielä kesken
					for i in 30:
						await process_frame
					bad = _broken(b)
				if bad != "":
					_check(false, "%s, vuoro %d: %s" % [what, b.turn_number, bad])
					break
				if steps > 400:
					_check(false, "%s: vuoro ei etene, %d toimintoa" % [what, steps])
					break
			else:
				var since := Time.get_ticks_msec()
				while not b.state in [b.State.PLAYER, b.State.OVER]:
					await process_frame
					if not b.state in [b.State.PLAYER, b.State.OVER] and Time.get_ticks_msec() - since > 15000:
						_check(false, "%s, vuoro %d: jumissa tilassa %d" % [what, b.turn_number, b.state])
						return
				if Time.get_ticks_msec() - since > 4000:
					print("ok    hidas vuoro %d: %d ms, palaa %d, vihollisia %d" % [b.turn_number, Time.get_ticks_msec() - since, b.fires.size(), b.enemies.size()])
		var ending: String = "kesken"
		if b.state == b.State.OVER:
			ending = "kuolema" if b.player.hp <= 0 else "ohi"
		endings[ending] = endings.get(ending, 0) + 1
		games += 1
	print("rasitus: %d peliä, %s" % [games, endings])


func _stress_action(b: Node, dice: RandomNumberGenerator) -> void:
	var p: Unit = b.player
	if dice.randf() < 0.3 and b.enemies.any(func(e: Unit) -> bool: return e.alert):
		for command: String in [["ap", "parry", "heal", "prone", "reload", "alt", "cancel"], ["watch", "alt"], ["hands"], ["duel"], ["hook"], ["tnt", "tnt", "alt"]][dice.randi_range(0, 5)]:
			if dice.randf() < 0.6:
				b._on_command(command)
			if b.state != b.State.PLAYER:
				return
	else:
		b._on_command("cancel")
		var slots: Array = b._arsenal()
		if dice.randf() < 0.75:
			b._on_command(slots[dice.randi_range(0, slots.size() - 1)][1])
			for i in dice.randi_range(0, 4):
				b._on_command("alt")
	if b._action_here() == "loot":
		await b.act()
		return
	if p.kits > 0 and not p.injuries.is_empty() and p.actions >= 2 and dice.randf() < 0.2:
		await b.try_kit(p.injuries[0])
		return
	if b.weapon != "":
		var aims: Array = []
		for e: Unit in b.enemies:
			aims.append(e.cell)
		var near: Array = b.grid.props.keys().filter(func(c: Vector3i) -> bool: return Combat.distance(c, p.cell) <= 5)
		for i in 4:
			if not near.is_empty():
				aims.append(near[dice.randi_range(0, near.size() - 1)])
			aims.append(p.cell + Vector3i(dice.randi_range(-4, 4), dice.randi_range(-4, 4), dice.randi_range(0, 1)))
		for c: Vector3i in aims:
			if b.grid.in_bounds(c) and b._aim_info(c)["ok"]:
				await b.try_attack(c)
				return
	b._on_command("cancel")
	var goal: Vector3i = b._start if b._looted else (b._target if b._target != b.NO_CELL else (b.enemies[0].cell if not b.enemies.is_empty() else p.cell))
	var distance: Dictionary = b.grid.routes_to(b.grid.nearest_free(goal))
	var best := p.cell
	var spots: Array = b._reach["cost"].keys()
	if dice.randf() < 0.25 and not spots.is_empty():
		best = spots[dice.randi_range(0, spots.size() - 1)]
	else:
		for c: Vector3i in spots:
			if distance.get(c, INF) < distance.get(best, INF):
				best = c
	if best == p.cell or not await b.try_move(best):
		if b.state == b.State.PLAYER:
			b.end_turn()


## Mitkä asiat ovat rikki juuri nyt. "" = kaikki kunnossa.
func _broken(b: Node) -> String:
	if b.state != b.State.PLAYER:
		return ""
	var all: Array = b.enemies + b.friends + ([b.player] if b.player.hp > 0 else [])
	if b.grid.units.size() != all.size():
		return "ruudukossa %d hahmoa, pitäisi olla %d" % [b.grid.units.size(), all.size()]
	for unit: Unit in all:
		if b.grid.units.get(unit.cell) != unit:
			return "%s ei ole omassa ruudussaan %s" % [unit.display_name, unit.cell]
		if unit.hp <= 0 or unit.hp > unit.max_hp:
			return "%s HP %d / %d" % [unit.display_name, unit.hp, unit.max_hp]
		if not b.grid.standable(unit.cell) or b.grid.props.has(unit.cell):
			return "%s on ilmassa tai esteen sisällä %s" % [unit.display_name, unit.cell]
		if unit.position.distance_to(Unit.cell_to_world(unit.cell)) > 0.6:
			return "%s näkyy väärässä paikassa %s %s" % [unit.display_name, unit.position, Unit.cell_to_world(unit.cell)]
		for id: String in unit.ammo:
			if unit.ammo[id] < 0 or unit.ammo[id] > unit.capacity(id):
				return "%s: %s panoksia %d" % [unit.display_name, id, unit.ammo[id]]
		for id: String in unit.items:
			if unit.items[id] < 0:
				return "%s: %s %d" % [unit.display_name, id, unit.items[id]]
	if not b.grid.unsupported().is_empty():
		return "lattia leijuu %s" % [b.grid.unsupported().slice(0, 3)]
	if b.player.actions < 0 or b.player.tnt < 0 or b.player.bandages < 0:
		return "toimintoja %d, TNT %d, siteitä %d" % [b.player.actions, b.player.tnt, b.player.bandages]
	return ""


## Botin voittoprosentti pääkalloittain: skull3k7 = 3 pääkalloa, keskivaiheen hahmo, siemen 7.
func _measure(part: String) -> void:
	var who: String = {"a": "aloittelija", "k": "keskivaihe", "l": "loppuvaihe"}.get(part[6], Rules.section("testers").keys()[0])
	if not Rules.section("testers").has(who):
		who = Rules.section("testers").keys()[["a", "k", "l"].find(part[6])]
	_measuring = part.left(7)
	Battle.practice = {"weapons": ["revolver", "shotgun"], "melee": "", "perks": Rules.section("testers")[who]["perks"], "difficulty": int(part[5]), "tnt": 3, "bandages": 1, "knives": 1}
	await _simulate(int(part.substr(7)) * 1000)


## Vanhat tallennukset ja pitkälle edennyt seikkailu: jokainen näkymä, uudelleenlataus, taistelu ja paluu.
func _test_saves() -> void:
	Engine.time_scale = 8.0
	var saves: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/vanhat_tallennukset.json"))
	Campaign.start(false, {"first": "Bob", "last": "", "woman": false})
	Campaign.state["money"] = 5000
	Campaign.state["day"] = 40
	Campaign.state["perks"] = ["maine", "toveri"]
	Campaign.state["injuries"] = ["kasi", "silma", "kallo"]
	Campaign.state["gear"] = Rules.section("gear").keys()
	Campaign.state["arms"] = {"one": "revolver~2~crit=3", "one2": "", "two": "rifle~1", "melee": "axe"}
	Campaign.state["stash"] = ["shotgun~2~bell=1", "revolver~1", "sawnoff"]
	for id: String in Campaign.state["story"]:
		Campaign.state["story"][id]["done"] = Campaign.story_length() - 1
	Campaign.roll_missions()
	Campaign.state["pals"] = [Pals.roll(Campaign._dice()), Pals.roll(Campaign._dice())]
	saves.append(JSON.parse_string(JSON.stringify(Campaign.state)))
	for i in saves.size():
		var what := "tallennus %d" % (i + 1)
		_write_save(saves[i])
		_check(Campaign.resume(), what + " aukeaa")
		var s := Campaign.state
		_check(s["missions"].size() == 8 and s["story"].size() == 5 and s.has("pals") and s.has("stock") and s["hp"] > 0, what + ": puuttuvat tiedot täydentyvät")
		change_scene_to_file("res://town.tscn")
		await _wait(1.0)
		for id: String in ["map", "saloon", "pals", "black", "store", "doctor", "perks", "arms", "guns", "smith", "craft", "person"]:
			current_scene.open(id)
			await _wait(0.2)
			_check(current_scene._panel != null, "%s: näkymä %s" % [what, id])
			current_scene.close()
		Campaign.save()
		var before := JSON.stringify(Campaign.state)
		_check(Campaign.resume() and JSON.parse_string(JSON.stringify(Campaign.state)) == JSON.parse_string(before), what + ": uudelleenlataus ei muuta mitään")
		# Kesken tehtävän suljettu peli: tehtävä on tallessa.
		var mission: Dictionary = Campaign.state["missions"][5 + i % 3]
		mission.erase("way")   # moniosainen tehtävä päättyisi vasta viimeiseen osaan
		var days := Campaign.number("day")
		Campaign.state["road"] = Campaign.state["story"].keys()   # väijytys ei vaihda päivää
		current_scene.travel(mission)
		await process_frame
		await _until(func() -> bool: return current_scene != null and current_scene.get("state") != null and current_scene.state == current_scene.State.PLAYER)
		_check(Campaign.resume() and not Campaign.state["mission"].is_empty(), what + ": kesken jäänyt tehtävä on tallessa")
		_check(current_scene.friends.filter(func(f: Unit) -> bool: return not f.pal.is_empty()).size() == Campaign.state["pals"].size(), what + ": toverit ovat mukana")
		var kills := Campaign.number("kills")
		current_scene._finish("win")
		await _wait(0.5)
		_check(Campaign.state["mission"].is_empty() and Campaign.number("day") <= days + 1 and Campaign.number("wins") > 0 and Campaign.number("kills") >= kills, what + ": tehtävä päättyy")
		_check(Campaign.resume() and Campaign.state["missions"].size() == 8, what + ": tilanne on tallessa tehtävän jälkeen")
	FileAccess.open(Campaign.save_path, FileAccess.WRITE).store_string("{\"missions\": [")
	_check(not Campaign.resume(), "rikkinäinen tallennus ei kaada peliä")


## Hevosen vihellys, F1-ohje ja vihollisen vuoron nopeutus oikeassa tehtävässä.
func _test_horse() -> void:
	_check(Rules.section("story")["skulls"] == [1.0, 1.0, 1.0, 2.0, 2.0, 3.0, 3.0, 4.0, 4.0, 5.0], "pomosarjan pääkallot")
	var throwers := [0, 0]
	for i in 40:
		for part in 2:
			var made := Maps.create(Maps.KINDS[i % Maps.KINDS.size()], 900 + i, {"difficulty": 2 + part, "objective": "kill"})
			throwers[part] += Maps.fill(made, Grid.new()).filter(func(s: Array) -> bool: return Maps.ENEMIES.get(s[0], "") == "dynamiter").size()
	_check(throwers[0] == 0 and throwers[1] > 0, "dynamiittirosvoja vasta 3 pääkallosta: %s" % [throwers])

	Engine.time_scale = 4.0
	Campaign.start(false, {"first": "Bob", "last": "", "woman": false})
	var b: Node
	var p: Unit
	var open := func(kind: String, number: int) -> Node:
		var mission: Dictionary = Campaign.state["missions"][5]
		mission.merge({"objective": "kill", "kind": kind, "difficulty": 1, "seed": number}, true)
		Campaign.travel(mission)
		Battle.mission = mission
		change_scene_to_file("res://battle.tscn")
		await process_frame
		await _until(func() -> bool: return current_scene != null and current_scene.get("state") != null and current_scene.state == current_scene.State.PLAYER)
		return current_scene
	for kind: String in Maps.KINDS:
		b = await open.call(kind, 41)
		p = b.player
		var c: Vector3i = b._nearest_edge()
		_check(c != b.NO_CELL and b.grid.routes_to(p.cell).has(c), "%s: hevonen löytää reunan %s" % [kind, c])
		var differ := 0   # nopea päättely on samaa mieltä koko kentän haun kanssa
		for edge: Vector3i in b.grid.routes_to(p.cell).keys().filter(func(e: Vector3i) -> bool: return e.z == 0 and (e.x == 0 or e.y == 0) and b.grid.is_free(e)).slice(0, 25):
			var quick: bool = b._shuts_in(edge)
			var before: int = b.grid.routes_to(p.cell).size()
			b.grid.blocked[edge] = ""
			b.grid.changed()
			differ += int(quick != (b.grid.routes_to(p.cell).size() < before / 2))
			b.grid.blocked.erase(edge)
			b.grid.changed()
		_check(differ == 0, "%s: reitin katkeaminen päätellään oikein" % kind)
	# Vika 46: hevonen ei saa tukkia ainoaa reittiä ulos kentän reunan kolosta
	var stood: Vector3i = p.cell
	var row: int = range(6, b.grid.size.y - 6).filter(func(y: int) -> bool: return range(y - 1, y + 4).all(func(at: int) -> bool: return b.grid.is_free(Vector3i(0, at, 0))) and b.grid.routes_to(p.cell).has(Vector3i(0, y, 0)))[0]
	var rocks: Array = [Vector3i(0, row - 1, 0), Vector3i(1, row - 1, 0), Vector3i(1, row, 0), Vector3i(1, row + 1, 0)].filter(func(c: Vector3i) -> bool: return b.grid.is_free(c))
	for c: Vector3i in rocks:
		b.grid.blocked[c] = "koe"
	b.grid.changed()
	_place(b, p, Vector3i(0, row, 0))
	var gate := Vector3i(0, row + 1, 0)
	_check(b._nearest_edge() == gate and b._shuts_in(gate) and b.grid.is_free(gate), "lähin reuna on kolon ainoa uloskäynti")
	var clock := Time.get_ticks_usec()
	var stall: Vector3i = b._horse_edge()
	print("MITTA hevosen paikka %.1f ms" % ((Time.get_ticks_usec() - clock) / 1000.0))
	_check(stall != b.NO_CELL and stall != gate and not b._shuts_in(stall), "hevonen jättää reitin auki: %s, ei %s" % [stall, gate])
	b._horse_cell = gate
	b._bring_horse()
	_check(b._horse_cell == stall and b.grid.routes_to(p.cell).has(stood), "myös saapuessa tarkistetaan reitti")
	b.grid.blocked.erase(b._horse_cell)
	b._horse.queue_free()
	b._horse = null
	b._horse_cell = b.NO_CELL
	for c: Vector3i in rocks:
		b.grid.blocked.erase(c)
	b.grid.changed()
	_place(b, p, stood)
	var actions: int = p.actions
	_key(KEY_M)
	await _until(func() -> bool: return b._whistled and b.state == b.State.PLAYER)
	var called: int = b.turn_number
	_check(b._whistled and p.actions == actions - 1 and b._horse == null, "vihellys maksaa toiminnon")
	await b.try_whistle()
	_check(p.actions == actions - 1, "toista kertaa ei voi viheltää")
	b._rig.focus(Unit.cell_to_world(b._horse_cell), true)
	await _wait(0.3)
	await _shot("95_vihellys")

	_key(KEY_F1)
	await _until(func() -> bool: return b._hud.help_open())
	await _wait(0.2)
	await _shot("96_ohje")
	_key(KEY_SPACE)
	await _wait(0.2)
	_check(b._hud.help_open() and b.turn_number == called and b.state == b.State.PLAYER, "F1 avaa ohjeen, eivätkä muut näppäimet toimi sen alla")
	_key(KEY_F1)
	await _until(func() -> bool: return not b._hud.help_open())
	_check(not b._hud.help_open(), "F1 sulkee ohjeen")

	# Välilyönti alas pelaajan vuorolla ja pohjassa seuraavan vuoron alkuun asti. Rosvot hereillä, jotta vuoro kestää.
	p.max_hp = 100000
	p.hp = 100000
	b._wake_all()
	for e: Unit in b.enemies:
		_place(b, e, b.grid.nearest_free(p.cell + Vector3i(3, 0, 0)))
	var hold := InputEventKey.new()
	hold.physical_keycode = KEY_SPACE
	hold.keycode = KEY_SPACE
	hold.pressed = true
	Input.parse_input_event(hold)
	await _until(func() -> bool: return b.state == b.State.ENEMY and Engine.time_scale > 4.0)
	_check(is_equal_approx(Engine.time_scale, 12.0), "vihollisen vuoro 3x: %.1f" % Engine.time_scale)
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	var echo := hold.duplicate() as InputEventKey
	echo.echo = true
	Input.parse_input_event(echo)
	await _wait(0.3)
	_check(b.turn_number == called + 1 and b.state == b.State.PLAYER and is_equal_approx(Engine.time_scale, 4.0), "pohjassa pidetty välilyönti ei päätä seuraavaa vuoroa, nopeus palautuu")
	hold.pressed = false
	Input.parse_input_event(hold)
	_check(b._horse == null, "hevonen ei ole vielä täällä")
	b.end_turn()
	await _until(func() -> bool: return b.state == b.State.PLAYER and b.turn_number == called + 2)
	_check(b._horse != null and b.grid.blocked.has(b._horse_cell), "hevonen saapuu 2 vuoron päästä")
	var spot: Vector3i = Grid.DIRS.map(func(d: Vector3i) -> Vector3i: return b._horse_cell + d).filter(func(c: Vector3i) -> bool: return b.grid.is_free(c))[0]
	_place(b, p, spot)
	b._refresh_player_view()
	b._rig.focus(p.position, true)
	await _wait(0.3)
	await _shot("97_hevonen")
	var money := Campaign.number("money")
	var knives: int = p.knives.size()
	b._drop_knife(b.grid.nearest_free(p.cell), p.knives.pop_front(), true)
	await b.act()
	_check(b.state == b.State.PLAYER and b._flee_asked, "pako kysyy vahvistuksen")
	await b.act()
	_check(b.state == b.State.OVER and Campaign.number("money") == money and Campaign.state["knives"].size() == knives - 1 and Campaign.state["mission"].is_empty(), "pako hevosella: ei palkkiota, maahan jäänyt puukko katoaa")

	b = await _open_battle("ranch", "kill", 5)
	b._on_command("horse")
	_check(not b._whistled and b._action_here() == "", "harjoituksessa ei ole hevosta")


func _write_save(what: Dictionary) -> void:
	FileAccess.open(Campaign.save_path, FileAccess.WRITE).store_string(JSON.stringify(what))


## Reunatapaukset: esteet työnnön tiellä, sama vuoro monta vaikutusta, viimeinen vihollinen, lipas ja romahdus.
func _test_edges() -> void:
	Engine.time_scale = 6.0
	Rules.section("injury")["chance"] = 0.0
	Rules.section("injury")["limb_chance"] = 0.0
	Battle.map_kind = "test"
	var b: Node
	var p: Unit
	var a: Unit
	var here := Vector3i(4, 10, 0)
	var near := Vector3i(5, 10, 0)
	var fresh := func(effects: Dictionary, melee := "") -> void:
		Battle.mission = {}
		Battle.practice = {"weapons": ["revolver", "shotgun"], "melee": "", "perks": [], "difficulty": 1, "tnt": 3, "bandages": 1, "knives": 2}
		change_scene_to_file("res://battle.tscn")
		await process_frame
		await _until(func() -> bool: return current_scene != null and current_scene.get("state") != null and current_scene.state == current_scene.State.PLAYER)
		b = current_scene
		b.rng.seed = 5
		p = b.player
		a = b.enemies[0]
		for cell: Vector3i in b.grid.props.keys():
			if cell.z == 0 and cell.y > 7 and cell.y < 14 and cell.x < 11:
				b.grid.props[cell].node.queue_free()
				b.grid.props.erase(cell)
		b.grid.changed()
		b._settle()
		p.arm(["revolver", "shotgun"], melee, [Campaign.new_knife(), Campaign.new_knife()], Battle.Voxels.guns())
		for unit: Unit in [p, a]:
			unit.max_hp = 1000
			unit.hp = 1000
		p.effects = effects.merged({"hit": 30})
		_place(b, p, here)
		_place(b, a, near)
		_place(b, b.enemies[1], Vector3i(16, 2, 0))
		b._refresh_player_view()
	var whole := func(what: String) -> void:
		await _wait(0.6)
		var problem := _broken(current_scene)
		_check(problem == "", "%s: kenttä on ehjä %s" % [what, problem])

	# Työntö: seinä, kentän reuna, TNT:n ruutu ja toisen päälle putoaminen.
	await fresh.call({})
	b = current_scene
	p = b.player
	a = b.enemies[0]
	var post := Vector3i(6, 10, 0)
	b.grid.props[post] = Prop.new("W", post)
	b.add_child(b.grid.props[post].build_node())
	b.grid.changed()
	b._push(a, here, 2)
	_check(a.cell == near, "seinä pysäyttää työnnön")
	await whole.call("työntö seinään")
	_place(b, a, Vector3i(0, 10, 0))
	b._push(a, near, 2)
	_check(a.cell == Vector3i(0, 10, 0), "kentän reuna pysäyttää työnnön")
	_place(b, a, Vector3i(3, 10, 0))
	await b._throw_item(p, Vector3i(2, 10, 0), "tnt", 4)
	b._push(a, here, 1)
	_check(a.cell == Vector3i(2, 10, 0) and b.tnt_list.size() == 1, "TNT:n ruutuun voi työntää")
	await whole.call("työntö TNT:n päälle")
	var roof: Array = b.grid.floors.keys().filter(func(f: Vector3i) -> bool:
			var out: Vector3i = f + Vector3i(1, 0, 0)
			return f.z == 1 and b.grid.is_free(f) and b.grid.in_bounds(out) and not b.grid.floors.has(out) and b.grid.is_free(out + Grid.BELOW) and b.grid.is_free(f - Vector3i(1, 0, 0)))
	var other: Unit = b.enemies[1]
	_place(b, a, roof[0])
	_place(b, other, roof[0] + Vector3i(1, 0, -1))
	var hp: int = a.hp
	b._push(a, roof[0] - Vector3i(1, 0, 0), 2)
	_check(a.cell.z == 0 and a.cell != other.cell and a.hp < hp, "toisen päälle putoava päätyy viereiseen ruutuun")
	_check(not a.fallen, "yhden kerroksen putoaminen ei vie vuoroa")
	await whole.call("putoaminen toisen päälle")

	# Kahden kerroksen putoaminen vie seuraavan vuoron ja näyttää vihollisen sumun läpi.
	await fresh.call({})
	b = current_scene
	p = b.player
	a = b.enemies[0]
	b._wake_all()
	_place(b, a, near + Vector3i(4, 0, 2))
	a.watch = {"weapon": a.weapons[0], "aim": p.cell, "seen": {}}
	b._start_aiming(a, p)
	b._fall(a)
	_check(a.cell.z == 0 and a.hp > 0 and a.fallen and a.revealed, "kaksi kerrosta pudonnut menettää vuoron ja näkyy")
	_check(a.watch.is_empty() and a.aiming == null, "pudonneen vahti ja tähtäys päättyvät heti")
	EnemyAI.view = 1
	EnemyAI.lit_view = 1
	_check(b._seen(a) and not b._in_sight(a.cell), "pudonnut näkyy sumun läpi")
	b._set_sight()
	_place(b, a, near + Vector3i(4, 0, 2))
	b._fall(a)
	var landed: Vector3i = a.cell
	var bullets: Dictionary = a.ammo.duplicate()
	b.end_turn()
	await b.player_turn_started
	_check(a.cell == landed and a.ammo == bullets and a.actions == 0 and not a.fallen, "pudonnut vihollinen ei tee vuorollaan mitään, ja vuoroja menee vain yksi")
	_check(a.revealed, "pudonnut näkyy vielä pelaajan seuraavalla vuorolla")
	b.end_turn()
	await b.player_turn_started
	_check((a.cell != landed or a.ammo != bullets or a.actions > 0 or not a.watch.is_empty()) and a.shown_until < b.turn_number, "sitä seuraavalla vuorolla hän toimii taas")
	var pal: Unit = b._add_friend("deputy", b.grid.nearest_free(p.cell))
	_place(b, pal, near + Vector3i(4, 0, 2))
	b._fall(pal)
	landed = pal.cell
	await b._run_friend(pal)
	_check(pal.cell == landed and pal.actions == 0 and not pal.fallen, "toverikin menettää vuoronsa")
	b._fall_damage(p, 2, "hyppäsi")
	_check(not p.fallen, "oma hyppy ei vie vuoroa")
	_place(b, p, here + Vector3i(0, 0, 2))
	p.watch = {"weapon": "revolver", "aim": a.cell, "seen": {}}
	b._fall(p)
	_check(p.watch.is_empty(), "pudonneen pelaajankin vahti päättyy")
	p.hp = 1000
	var turn: int = b.turn_number
	_check(p.fallen and p.actions > 0, "pelaajan meneillään oleva vuoro jatkuu")
	b.end_turn()
	await b.player_turn_started
	_check(b.turn_number == turn + 2 and p.actions > 0 and not p.fallen, "pelaajan vuoro jää kerran väliin (%d -> %d)" % [turn, b.turn_number])
	await fresh.call({})
	b = current_scene
	p = b.player
	a = b.enemies[0]
	# Tikkaiden alapää
	if not b.grid.ladders.is_empty():
		var foot: Vector3i = b.grid.ladders.keys()[0]
		_place(b, a, foot)
		b._push(a, foot + Vector3i(1, 0, 0), 1)
		await whole.call("työntö tikkailta")

	# Regeneraatio, viimeinen hengähdys ja verenvuoto samalla vuorolla.
	await fresh.call({"regen": 0.1, "last_breath": 1})
	b = current_scene
	p = b.player
	a = b.enemies[0]
	p.hp = 3
	p.bleed = 2
	await b._bleed()
	_check(p.hp == 1 and p.last_breath_used and b.state != b.State.OVER, "viimeinen hengähdys pelastaa verenvuodolta kerran")
	p.start_turn()
	_check(p.hp > 1 and p.hp <= p.max_hp, "regeneraatio jatkuu sen jälkeen (%d)" % p.hp)
	p.hp = 1
	await b._bleed()
	_check(p.hp == 0 and b.state == b.State.OVER, "vuotoon voi kuolla vihollisen vuorolla")

	# Viimeinen vihollinen kuolee vuotoon tai parryn kostoiskuun: taistelu päättyy kerran ja siististi.
	await fresh.call({})
	b = current_scene
	p = b.player
	a = b.enemies[0]
	b._hurt(b.enemies[1], 9999)
	a.hp = 2
	a.bleed = 1
	await b._bleed()
	_check(b.state == b.State.OVER and b.enemies.is_empty() and b._kills == 2, "viimeinen vihollinen kuolee vuotoon")
	await fresh.call({"parry": 1}, "machete")
	b = current_scene
	p = b.player
	a = b.enemies[0]
	b._hurt(b.enemies[1], 9999)
	a.hp = 1
	p.parry_on = true
	await b._strike(a, p, "knife")
	_check(a.hp == 0 and b.state == b.State.OVER, "parryn kostoisku tappaa viimeisen vihollisen")

	# Overwatch: viimeinen vihollinen kuolee liikkuessaan.
	await fresh.call({})
	b = current_scene
	p = b.player
	a = b.enemies[0]
	b._hurt(b.enemies[1], 9999)
	_place(b, a, Vector3i(8, 9, 0))
	a.hp = 1
	a.revealed = true
	p.watch = {"weapon": "revolver", "aim": Vector3i(8, 10, 0), "seen": {}}
	var steps: Array[Vector3i] = [Vector3i(8, 10, 0), Vector3i(8, 11, 0)]
	await b._move_unit(a, steps, 1)
	_check(a.hp == 0 and b.state == b.State.OVER, "overwatch tappaa kesken liikkeen")

	# Vammat: vatsa laskee nykyistä HP:ta, kämmen ei vie panoksia.
	await fresh.call({})
	b = current_scene
	p = b.player
	a = b.enemies[0]
	p.effects = {}
	p.refresh_stats()
	p.hp = p.max_hp
	var full: int = p.max_hp
	p.injuries.append("vatsa")
	p.refresh_stats()
	_check(p.max_hp == full - 30 and p.hp == p.max_hp, "vatsavamma laskee myös nykyisen HP:n")
	p.reload("revolver")
	p.injuries.append("kammen")
	p.refresh_stats()
	_check(p.ammo["revolver"] == 6 and p.capacity("revolver") == 6, "kämmenvamma ei poista panoksia kesken taistelun")

	# Vajaa rulla: Fanhammer ampuu vain sen, mitä on.
	await fresh.call({"fan": 1})
	b = current_scene
	p = b.player
	a = b.enemies[0]
	_place(b, a, Vector3i(7, 10, 0))
	p.ammo["revolver"] = 2
	await b._shoot(p, "revolver", "fan", a, 0)
	_check(p.ammo["revolver"] == 0 and a.hp < 1000, "Fanhammer kahdella luodilla")
	p.effects["dual"] = 1
	p.arm(["revolver", "pistol"], "", [], Battle.Voxels.guns())
	p.ammo["pistol"] = 0
	_check(b._partner("revolver", p) == "", "tyhjä toinen ase ei ole mukana yhteislaukauksessa")

	# Puukko lähitaisteluaseena: ilman heittopuukkoja ei voi heittää.
	p.arm(["revolver", "shotgun"], "knife~1", [], Battle.Voxels.guns())
	_check(not b._modes("knife~1").has("throw") and b._modes("knife~1").has("kick"), "tyhjin käsin ei voi heittää puukkoa")
	p.arm(["revolver", "shotgun"], "", [Campaign.new_knife()], Battle.Voxels.guns())
	_check(b._modes("knife").has("throw"), "viimeisen puukon voi heittää")

	# Heiton tähtäys: vihreä, kun heitto onnistuu, muuten punainen. Kaari samalla värillä.
	await fresh.call({})
	b = current_scene
	p = b.player
	a = b.enemies[0]
	_place(b, a, Vector3i(16, 4, 0))
	b.state = b.State.PLAYER
	p.items["smoke"] = 1
	for kind: String in ["tnt", "smoke"]:
		b.weapon = kind
		b._hover = Vector3i(8, 10, 0)
		b._refresh_hover()
		var good: Dictionary = b._aim_info(b._hover)
		_check(good["ok"] and good["tiles"].size() > 1 and good["tiles"].values().all(func(tint: Color) -> bool: return tint == b.THROW_OK) and b._arc.visible and b._arc._material.albedo_color == b.THROW_OK, kind + ": kantaman sisällä vihreä alue ja kaari")
		b._hover = Vector3i(4, 25, 0)
		b._refresh_hover()
		var far: Dictionary = b._aim_info(b._hover)
		_check(not far["ok"] and far["tiles"].values().all(func(tint: Color) -> bool: return tint == b.TARGET) and b._arc.visible and b._arc._material.albedo_color == b.TARGET, kind + ": liian kaukana punainen alue ja kaari")
	b.weapon = "tnt"
	var close: Dictionary = b._aim_info(near)
	_check(close["ok"] and close["tiles"][here] == b.TARGET and close["tiles"][near] == b.THROW_OK and "VAROITUS" in close["hint"], "oma ruutu näkyy punaisena vihreällä alueella")
	b.weapon = "revolver"
	b._refresh_hover()
	_check(not b._arc.visible, "kaari näkyy vain heitettävillä")

	# Maihin mennyt: työntö, lattian romahdus.
	await fresh.call({})
	b = current_scene
	p = b.player
	a = b.enemies[0]
	a.set_prone(true)
	b._push(a, here, 1)
	_check(a.cell == Vector3i(6, 10, 0), "maassa makaavaa voi työntää")
	await whole.call("työntö maassa")
	roof = b.grid.floors.keys().filter(func(f: Vector3i) -> bool: return f.z == 1 and b.grid.is_free(f))
	_place(b, a, roof[0])
	a.set_prone(true)
	for cell: Vector3i in b.grid.floors.keys():
		if cell.z == 1:
			b._damage_prop(b.grid.floors[cell], 99999, cell)
	b._settle()
	_check(a.cell.z == 0 and not a.prone and a.hp < 1000, "lattian romahdus pudottaa makaavan jaloilleen")
	await whole.call("romahdus makaavan alta")

	# Toverin tappo antaa XP:tä mutta ei tappopistettä.
	await fresh.call({})
	b = current_scene
	p = b.player
	a = b.enemies[0]
	b._add_friend("deputy", Vector3i(4, 12, 0))
	b._blame(b.friends[0], "revolver")
	b._hurt(b.enemies[1], 9999)
	_check(b._kills == 0 and b._team_kills == 1, "toverin tappo ei ole pelaajan tappo")


## Osa B: puoskari, jengit, vartiokierrokset, ruumiit ja hälytyskello.
func _test_guards() -> void:
	var medics := [0, 0, 0]
	var bells := [0, 0]
	for i in 40:
		for part in 3:
			var skulls: int = [2, 3, 5][part]
			var made := Maps.create(Maps.KINDS[i % 4], 4000 + i, {"difficulty": skulls})
			var here := Maps.fill(made, Grid.new()).filter(func(s: Array) -> bool: return Maps.ENEMIES.get(s[0], "") == "medic").size()
			medics[part] = maxi(medics[part], here)
			if i % 4 == 0 and part < 2:
				bells[part] += int(made.has("bell"))
	_check(medics[0] == 0 and medics[1] == 1 and medics[2] == 2, "puoskareita enintään 0 / 1 / 2: %s" % [medics])
	_check(bells[0] == 0 and bells[1] >= 9, "kello vain leireissä 3 pääkallosta alkaen: %s / 10" % [bells])
	for gang: String in Rules.section("bosses"):
		var total := 0
		var own := 0
		var bombs := 0
		for i in 16:
			var ids: Array = Maps.fill(Maps.create(Maps.KINDS[i % 4], 4100 + i, {"difficulty": 4, "gang": gang}), Grid.new()).map(func(s: Array) -> String: return Maps.ENEMIES.get(s[0], ""))
			ids.erase("")
			total += ids.size()
			own += ids.count("gang_" + gang)
			bombs = maxi(bombs, ids.count("dynamiter"))
		_check(float(own) / total > 0.33 and float(own) / total < 0.6 and bombs <= 2, "%s: jengiläisiä %d / %d" % [gang, own, total])

	Engine.time_scale = 6.0
	Battle.practice = {"weapons": ["revolver"], "melee": "", "perks": [], "difficulty": 3, "gang": "jack", "objective": "kill"}
	Battle.mission = {}
	Battle.map_kind = "bandit_camp"
	Battle.map_seed = 4000
	change_scene_to_file("res://battle.tscn")
	await _until(func() -> bool: return current_scene != null and current_scene.get("state") != null and current_scene.state == current_scene.State.PLAYER)
	var b: Node = current_scene
	var p: Unit = b.player
	p.max_hp = 100000
	p.hp = 100000
	var guards: Array = b.enemies.filter(func(e: Unit) -> bool: return not e.route.is_empty())
	_check(not guards.is_empty() and guards.all(func(e: Unit) -> bool: return e.route.size() >= 4 and e.route.size() <= 10 and e.route[0] == e.cell), "vartijoita %d / %d, reitit %s" % [guards.size(), b.enemies.size(), guards.map(func(e: Unit) -> int: return e.route.size())])
	var guard: Unit = guards[0]
	b._rig.focus(guard.position, true)
	guard.revealed = true   # seinä voi olla välissä
	EnemyAI.view = 60
	await _wait(0.2)
	_mouse = root.get_final_transform() * b._rig.camera.unproject_position(guard.position + Vector3(0, 1.0, 0))
	await _until(func() -> bool:
			var motion := InputEventMouseMotion.new()
			motion.position = _mouse
			Input.parse_input_event(motion)
			return b._hover_unit == guard)
	_check(b._hover_unit == guard and b._path_overlay.multimesh.instance_count >= guard.route.size() - 1, "vartijan reitti näkyy hiiren alla")
	await _shot("100_vartija")
	EnemyAI.view = 12
	var still: Array = b.enemies.filter(func(e: Unit) -> bool: return e.route.is_empty())
	for e: Unit in still:
		e.idle = 99
	var homes: Array = still.map(func(e: Unit) -> Vector3i: return e.cell)
	var seen := {}
	for i in 5:
		await b._patrol()
		seen[guard.cell] = true
		if not guard.cell in guard.route:
			_check(false, "vartija pysyy reitillään")
	_check(seen.size() >= 2, "vartija kiertää: %d eri paikkaa" % seen.size())
	_check(still.map(func(e: Unit) -> Vector3i: return e.cell) == homes, "muut pysyvät paikallaan")

	# Ruumis: löytäjä etsii kolme vuoroa eikä tiedä pelaajan paikkaa
	var foe: Unit = b.enemies[0]
	var other: Unit = b.enemies[1]
	for e: Unit in b.enemies.duplicate():
		if not e in [foe, other]:
			b.enemies.erase(e)
			b.grid.units.erase(e.cell)
			e.hide()
	_place(b, foe, b.grid.nearest_free(p.cell + Vector3i(1, 0, 0)))
	_place(b, other, _far_spot(b))
	b._attacker = p
	b._weapon_used = "knife"
	b._hurt(foe, 9999)
	b._update_fog()
	_check(b._corpses.size() == 1 and foe.visible and foe.prone, "ruumis jää kentälle")
	var body: Dictionary = b._corpses[0]
	b._refresh_player_view()
	await _shot("101_ruumis")
	_key(KEY_U)
	await _until(func() -> bool: return not b._dragged.is_empty() and b.state == b.State.PLAYER)
	_check(not b._dragged.is_empty() and p.actions == 1, "ote ruumiista maksaa toiminnon")
	var far: float = b._reach["cost"].values().max()
	_check(far <= p.move_range + 0.01, "raahatessa liike on puolet: %.1f" % far)
	var goal: Vector3i = b._reach["cost"].keys().filter(func(c: Vector3i) -> bool: return b._reach["cost"][c] >= 1.9 and c.z == 0)[0]
	await b.try_move(goal)
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	_check(p.cell == goal and Combat.distance(body["cell"], p.cell) == 1 and body["node"].position.distance_to(Unit.cell_to_world(body["cell"])) < 0.05, "ruumis seuraa perässä: pelaaja %s, kohde %s, ruumis %s, malli %s" % [p.cell, goal, body["cell"], body["node"].position])
	b._refresh_player_view()
	await _shot("102_raahaus")
	b.try_drag()
	_check(b._dragged.is_empty(), "otteesta voi päästää")
	# Työnnetty pelaaja menettää otteen, jos ruumis jää kauas
	var was := p.cell
	var lane := Vector3i(-1, -1, -1)
	for c: Vector3i in b.grid.flood(p.cell, 12.0)["cost"]:
		if c.z == 0 and range(4).all(func(i: int) -> bool: return b.grid.is_free(c + Vector3i(i, 0, 0))):
			lane = c
			break
	_place(b, p, lane + Vector3i(1, 0, 0))
	var lay: Vector3i = body["cell"]
	body["cell"] = lane
	b._dragged = body
	b._push(p, lane, 2)
	b._refresh_player_view()
	_check(p.cell == lane + Vector3i(3, 0, 0) and b._dragged.is_empty(), "työntö irrottaa otteen ruumiista")
	body["cell"] = lay
	await _wait(0.3)
	_place(b, p, was)
	b._refresh_player_view()
	other.route = []
	other.alert = false
	EnemyAI.view = 3   # näkee ruumiin mutta ei pelaajaa
	var near: Vector3i = body["cell"]
	for c: Vector3i in b.grid.flood(near, 9.0)["cost"]:
		if Combat.distance(c, body["cell"]) in [4, 5, 6] and Combat.distance(c, p.cell) > 3 and Combat.can_see(b.grid, c, body["cell"]) and b.grid.is_free(c):
			near = c
			break
	_place(b, other, near)
	other.face(body["cell"])
	b._spot()
	_check(other.search == 3 and not other.alert, "ruumiin nähnyt etsii, mutta ei tiedä pelaajasta")
	EnemyAI.view = 0
	for i in 3:
		await b._patrol()
	_check(other.search == 0 and not other.alert and Combat.distance(other.cell, body["cell"]) <= 6, "etsintä kestää 3 vuoroa ruumiin lähellä")
	b._spot()
	_check(other.search == 0, "samasta ruumiista ei hälytytä uudestaan")
	EnemyAI.view = 12
	await _backs(b, other)

	# Hälytyskello: juoksija ja katkaistu naru
	b = await _bell_battle()
	var runner: Unit = b.enemies[0]
	var beside: Vector3i = b.grid.nearest_free(b._rope + Vector3i(4, 0, 0))
	_place(b, runner, beside)
	b._rig.focus(Unit.cell_to_world(b._bell), true)
	await _wait(0.3)
	await _shot("103_kello")
	_place(b, b.enemies[-1], _far_spot(b))   # joku jää hälytyksen ulkopuolelle
	b._raise_alarm(runner)
	b._pick_runner()
	runner = b._runner
	_check(runner != null and runner.alert, "yksi lähtee soittamaan kelloa: hereillä %s" % [b.enemies.map(func(e: Unit) -> Array: return [e.cell, e.alert, e.unit_id])])
	for i in 3:
		if b._runner != null:
			runner.start_turn()
			await b._run_to_bell(runner)
	_check(b.enemies.all(func(e: Unit) -> bool: return e.alert), "kello hälyttää koko kentän")
	b = await _bell_battle()
	runner = b.enemies[0]
	b._blame(b.player, "revolver")
	b._damage_prop(b.grid.props[b._rope], 10, b.player.cell)
	b._settle()
	b._raise_alarm(runner)
	b._pick_runner()
	_check(not b._bell_works() and b._runner == null, "narun katkaisu estää soiton")

	# Puoskari ja viereisen toverin hoito
	b = await _bell_battle()
	var medic: Unit = b.enemies[0]
	var hurt: Unit = b.enemies[1]
	medic.data = Rules.unit("medic")
	medic.bandages = 2
	medic.set_prone(false)
	_place(b, medic, _far_spot(b))
	_place(b, hurt, b.grid.nearest_free(medic.cell + Vector3i(3, 0, 0)))
	hurt.hp = hurt.max_hp - 60
	medic.start_turn()
	var before := hurt.hp
	while medic.actions > 0 and await b._ai_medic(medic, {}):
		pass
	_check(hurt.hp >= before + 35 and medic.bandages == 1, "puoskari menee haavoittuneen luo ja hoitaa 35 HP")
	var pal: Unit = b._add_friend("deputy", b.grid.nearest_free(b.player.cell))
	pal.hp = 40
	b.player.bandages = 2
	b.player.actions = 2
	b._refresh_player_view()
	_check(await b.try_heal(pal) and pal.hp == 75, "viereisen toverin voi hoitaa siteellä")
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	b.player.hp = 50
	pal.hp = pal.max_hp
	b.player.actions = 2
	b._refresh_player_view()
	b._on_command("bandage")
	_check(b.weapon == "bandage" and b.player.bandages == 1 and b.player.hp == 50, "siteen valinta ei vielä käytä sitä")
	_check(b._aim_info(b.player.cell)["ok"] and b._aim_info(b.player.cell)["tiles"].has(b.player.cell) and "+35" in b._aim_info(b.player.cell)["hint"], "itsensä voi hoitaa, paraneminen näkyy: %s" % b._aim_info(b.player.cell)["hint"])
	_check(not b._aim_info(pal.cell)["ok"] and not await b.try_attack(pal.cell) and b.player.bandages == 1 and b.player.actions == 2, "terveen klikkaaminen ei tee mitään: %s" % b._aim_info(pal.cell)["hint"])
	b._on_command("cancel")
	_check(b.weapon == "", "siteen valinnan voi perua")
	b._on_command("bandage")
	_check(await b.try_attack(b.player.cell) and b.player.hp == 85 and b.player.bandages == 0, "klikkaus hoitaa valitun")
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	b._on_command("bandage")
	_check(b.weapon == "", "loppunutta sidettä ei voi valita")

	# Jengiläiset ja puoskari rinnakkain kuvassa
	for id: String in ["gang_jack", "gang_rautaleuka", "gang_tex", "gang_kalkkaro", "gang_hopea", "medic", "nemesis", "named"]:
		var one := Unit.new()
		one.setup(id, b.grid.nearest_free(b._bell + Vector3i(0, 3, 0)), Voxels.person(Battle.enemy_look(id)), Color.WHITE)
		b.add_child(one)
		b.grid.units[one.cell] = one
		if id.begins_with("gang"):
			var luck := RandomNumberGenerator.new()
			luck.seed = 3
			Foes.prepare(one, "hard", 5, luck, Voxels.guns())
			_check(one.max_hp >= 60 and (id != "gang_rautaleuka" or one.plate > 0) and (id != "gang_kalkkaro" or one.best_melee() == "machete"), "%s: %s" % [one.display_name, one.weapons])
		one.hold(one.weapons[0])
	b._rig.focus(Unit.cell_to_world(b._bell + Vector3i(0, 3, 0)), true)
	await _wait(0.6)
	await _shot("104_jengit")

	# Poistuminen vartijoiden kävellessä: vuoro ei jatku poistetussa taistelussa
	Battle.practice = {"weapons": ["revolver"], "melee": "", "perks": [], "difficulty": 3, "gang": "jack", "objective": "kill"}
	Battle.map_kind = "bandit_camp"
	Battle.map_seed = 4000
	change_scene_to_file("res://battle.tscn")
	await process_frame
	await process_frame
	await _until(func() -> bool: return current_scene != null and current_scene.get("state") != null and current_scene.state == current_scene.State.PLAYER)
	b = current_scene
	b.player.max_hp = 100000
	b.player.hp = 100000
	var sentry: Unit = b.enemies.filter(func(e: Unit) -> bool: return not e.route.is_empty())[0]
	var awake: Unit = b.enemies.filter(func(e: Unit) -> bool: return e != sentry)[0]
	_place(b, awake, b.grid.nearest_free(b.player.cell + Vector3i(2, 0, 0)))
	awake.alert = true
	var post: Vector3i = sentry.cell
	b.end_turn()
	await _until(func() -> bool: return sentry.cell != post or b.state == b.State.PLAYER)
	_check(b.state == b.State.ENEMY, "vartija on matkalla, kun taistelusta poistutaan")
	await physics_frame   # kuten näppäin: ennen kuin partio jatkuu samassa kuvassa
	b.to_menu()
	await _wait(0.5)
	_check(current_scene != null and current_scene.get("state") == null, "partion aikana pääsee valikkoon")



## Kohta 124: tietämätön näkee selkänsä taakse vain 4 ruutua ja kääntyilee paikallaan.
func _backs(b: Node, e: Unit) -> void:
	var g: Grid = b.grid
	var kept := [g.props, g.floors, g.units]
	g.props = {}
	g.floors = {}
	g.units = {}
	g.changed()
	var at := Vector3i(g.size.x / 2, g.size.y / 2, 0)
	_place(b, e, at)
	e.home = at
	e.search = 0
	e.alert = false
	e.face(at + Vector3i(0, -1, 0))
	var ahead: Callable = func(d: Vector3i) -> bool: return b._notices(e, at + d)
	_check(ahead.call(Vector3i(0, -11, 0)) and ahead.call(Vector3i(8, 0, 0)) and ahead.call(Vector3i(6, -6, 0)), "eteen ja sivulle näkee kauas")
	_check(ahead.call(Vector3i(0, 4, 0)) and not ahead.call(Vector3i(0, 5, 0)) and not ahead.call(Vector3i(6, 1, 0)), "taakse näkee 4 ruutua")
	e.search = 2
	_check(ahead.call(Vector3i(0, 8, 0)), "etsivä näkee joka suuntaan")
	e.search = 0
	e.alert = true
	_check(ahead.call(Vector3i(0, 8, 0)), "hälytetty näkee joka suuntaan")
	e.alert = false
	var body := {"cell": at + Vector3i(0, 5, 0), "side": 1, "seen": []}
	var bodies: Array = b._corpses.duplicate()
	b._corpses.assign([body])
	b._find_corpses()
	_check(e.search == 0, "ruumis 5 ruudun päässä selän takana jää huomaamatta")
	e.face(body["cell"])
	b._find_corpses()
	_check(e.search > 0, "sama ruumis edessä huomataan")
	b._corpses.assign(bodies)
	e.search = 0
	var turns := 0
	var angles_ok := true
	var before := e.looks
	for i in 6:
		b.turn_number += 1
		await b._patrol()
		await _wait(0.1)
		turns += int(e.looks != before)
		before = e.looks
		angles_ok = angles_ok and Vector2(-sin(e._model.rotation.y), -cos(e._model.rotation.y)).distance_to(Vector2(e.looks.x, e.looks.y).normalized()) < 0.05
	_check(turns == 3 and e.cell == at, "seisova vartija kääntyy joka toisella vuorolla: %d / 6" % turns)
	_check(angles_ok, "hahmo osoittaa katseen suuntaan")
	var way: Array[Vector3i] = [at + Vector3i(1, 0, 0), at + Vector3i(1, 1, 0)]
	e.warp(way)
	_check(e.looks == Vector3i(0, 1, 0) and e.cell == way[1], "kävelijä katsoo kulkusuuntaan")
	g.props = kept[0]
	g.floors = kept[1]
	g.units = kept[2]
	g.changed()


func _far_spot(b: Node) -> Vector3i:
	for c: Vector3i in b.grid.routes_to(b.player.cell):
		if c.z == 0 and Combat.distance(c, b.player.cell) > 20 and b.grid.is_free(c) and b.grid.flood(c, 4.0)["cost"].size() > 25:
			return c
	return b.grid.nearest_free(b.player.cell)


func _bell_battle() -> Node:
	Battle.practice = {"weapons": ["revolver"], "melee": "", "perks": [], "difficulty": 4, "objective": "kill"}
	Battle.map_kind = "bandit_camp"
	Battle.map_seed = 4004
	change_scene_to_file("res://battle.tscn")
	await process_frame
	await process_frame
	await _until(func() -> bool: return current_scene != null and current_scene.get("state") != null and current_scene.state == current_scene.State.PLAYER)
	return current_scene


## Kohta 42: tappaja saa nimen ja aseen, ilmestyy kartalle, voi karata ja palauttaa aseen.
func _test_nemesis() -> void:
	await _test_spoils()
	await _test_reburied()
	Campaign.forget_rival(Campaign.rivals()[0]["name"])
	Campaign.start(true, {"first": "Bob", "last": "Virtanen", "woman": false})
	_check(Campaign.rivals().is_empty() and Campaign.state["missions"].size() == 8, "ensimmäisellä hahmolla ei ole nemesistä")
	Campaign.state["arms"]["two"] = "rifle~2~damage=15~hit=1"
	Engine.time_scale = 6.0
	var b := await _mission("kill", 3)
	b._blame(b.enemies[0], "revolver")
	b.player.hp = 1
	b._hurt(b.player, 50)
	_check(b.state == b.State.OVER and FileAccess.file_exists(Campaign.nemesis_path()), "tappajasta tulee nemesis")
	Campaign.start(true, {"first": "Eeva", "last": "", "woman": true})
	var foe: Dictionary = Campaign.rivals()[0].duplicate(true)
	_check(foe["victim"] == "Bob Virtanen" and foe["gun"] == "rifle~2~damage=15~hit=1" and int(foe["skulls"]) == 3, "nemesis: %s" % [foe])
	var found: Array = Campaign.state["missions"].filter(func(m: Dictionary) -> bool: return m["objective"] == "nemesis")
	_check(found.size() == 1 and int(found[0]["difficulty"]) == 3 and found[0]["place"] == foe["name"], "nemesis on kartalla samoilla pääkalloilla")
	# Kohta 165: kosto on 3-5 pääkalloa, myös vanhassa tallennuksessa. Merkittävän haara pysyy 1-5.
	var dice := RandomNumberGenerator.new()
	var levels := range(1, 6).map(func(n: int) -> int: return Campaign._rival_mission(dice, Campaign.PLACES.duplicate(), foe.merged({"skulls": n}, true), [0.5, 0.5])["difficulty"])
	_check(levels == [3, 3, 3, 4, 5], "kostotehtävän pääkallot kuolemasta 1-5: %s" % [levels])
	_check(int(Campaign._rival_mission(dice, Campaign.PLACES.duplicate(), foe.merged({"major": true}, true), [0.5, 0.5])["difficulty"]) == 1, "merkittävän bossin haara alkaa yhdestä")
	found[0]["difficulty"] = 1.0
	found[0]["reward"] = Campaign.base_reward("nemesis", 1)
	Campaign.state["missions"][0]["difficulty"] = 1.0
	Campaign.save()
	_check(Campaign.resume(), "tallennus latautuu")
	found = Campaign.state["missions"].filter(func(m: Dictionary) -> bool: return m["objective"] == "nemesis")
	_check(int(found[0]["difficulty"]) == 3 and int(found[0]["reward"]) == Campaign.base_reward("nemesis", 3) and int(Campaign.state["missions"][0]["difficulty"]) == 1, "vanha 1 pääkallon kosto nousee kolmeen, muut eivät")
	change_scene_to_file("res://town.tscn")
	await _wait(1.5)
	current_scene.open("map")
	await _wait(0.3)
	current_scene._panel.select(Campaign.state["missions"].find(found[0]))
	await _wait(0.3)
	await _shot("105_nemesis_kartta")

	b = await _mission("nemesis", 3)
	var him: Unit = b._boss
	_check(him.unit_id == "nemesis" and him.display_name == foe["name"] and him.weapons[0].begins_with("rifle") and int(him.data["shots_per_turn"]) == 2 and him.perks.size() >= 2, "taistelussa: %s, %s, perkit %s" % [him.display_name, him.weapons, him.perks])
	b.player.max_hp = 100000
	b.player.hp = 100000
	b._wake_all()
	him.hp = 20
	b._rig.focus(him.position, true)
	await _wait(0.3)
	await _shot("106_nemesis")
	for e: Unit in b.enemies.duplicate():
		if e != him:
			e.last_breath_used = true
			b._hurt(e, 9999)
	for i in 30:
		if b.state == b.State.OVER:
			break
		him.start_turn()
		await b._slip_away(him)
	_check(b._slipped and b.state == b.State.OVER and int(Campaign.rivals()[0]["escapes"]) == 1 and Campaign.rivals()[0]["perks"].size() == foe["perks"].size() + 1, "karkaaminen antaa perkin")
	_check(Campaign.state["missions"].any(func(m: Dictionary) -> bool: return m["objective"] == "nemesis"), "karannut on yhä kartalla")

	b = await _mission("nemesis", 3)
	b._attacker = b.player
	b._boss.last_breath_used = true
	b._hurt(b._boss, 9999)
	b._check_over()
	await _go_home(b)
	_check(b.state == b.State.OVER and Campaign.rivals().is_empty() and Campaign.owned("rifle~2~damage=15~hit=1") == 1 and not FileAccess.file_exists(Campaign.nemesis_path()), "voitto palauttaa aseen ja nemesis on poissa")
	_check(not Campaign.state["missions"].any(func(m: Dictionary) -> bool: return m["objective"] == "nemesis"), "tehtävä on poissa kartalta")

	b = await _mission("kill", 2)
	b._blame(null, "fall")
	b._hurt(b.player, 9999)
	_check(not FileAccess.file_exists(Campaign.nemesis_path()), "putoamisesta ei tule nemesistä")
	Campaign.start(true, {"first": "Eeva", "last": "", "woman": true})
	Campaign.state["arms"]["one"] = "revolver~3~damage=20~hit=2~reload=2~last=1"
	_check(Campaign.best_gun() == "revolver~3~damage=20~hit=2~reload=2", "pomon aseesta jää erikoisominaisuus pois: %s" % Campaign.best_gun())
	Campaign.state["arms"]["one"] = "revolver~1~hit=1!100"
	_check(Campaign.best_gun() == "revolver~1~hit=1", "tappajan ase on ehjä")


## Vika 48: ladattu ja sitten haudattu hahmo tuo tappajalle kaikki aseensa. Vika 49: pitkät luettelot mahtuvat karttaan.
func _test_reburied() -> void:
	Campaign.start(false, {"first": "Aino", "last": "", "woman": true})
	Campaign.state["arms"] = {"one": "revolver", "one2": "", "two": "rifle~2~damage=15~hit=1", "melee": "axe"}
	var old := Campaign.rivals().map(func(f: Dictionary) -> String: return f["name"])
	var b := await _mission("kill", 3)
	b._blame(b.enemies[0], "revolver")
	b.player.hp = 1
	b._hurt(b.player, 50)
	var foe: Dictionary = Campaign.rivals().filter(func(f: Dictionary) -> bool: return not f["name"] in old)[0]
	_check(foe["guns"].is_empty() and Campaign.guns_of(foe) == ["rifle~2~damage=15~hit=1"], "ladattu kuolema antaa vain kopion: %s" % [Campaign.guns_of(foe)])
	_check(Campaign.resume(), "hahmo latautuu")
	b = await _mission("nemesis", 3, {"boss": foe["name"]})
	b._blame(b._boss, "revolver")
	b.player.hp = 1
	b._hurt(b.player, 50)
	_check(Campaign.guns_of(Campaign.rival(foe["name"])).size() == 1, "toinen ladattu kuolema ei lisää aseita")
	b._bury()
	await _wait(0.5)
	var now := Campaign.rival(foe["name"])
	var got: Array = Campaign.guns_of(now).duplicate()
	got.sort()
	_check(got == ["axe", "revolver", "rifle~2~damage=15~hit=1"] and now["gun"] == foe["gun"] and not now.has("took"), "haudattu tuo kaikki aseet kerran: %s" % [got])
	# Seuraavalta hahmolta tulee vain lempiase
	Campaign.start(true, {"first": "Eeva", "last": "", "woman": true})
	b = await _mission("nemesis", 3, {"boss": foe["name"]})
	_die(b, b._boss)
	_check(Campaign.guns_of(Campaign.rival(foe["name"])).size() == 4, "seuraava uhri tuo yhden aseen")
	now = Campaign.rival(foe["name"]).duplicate(true)
	now["victims"] = range(12).map(func(i: int) -> String: return "Maximiliana Vanderbilt%d" % i)
	now["guns"] = range(12).map(func(_i: int) -> String: return "elephant~3~damage=20~hit=2~crit=5")
	now["escapes"] = 3
	Campaign.remember_rival(now)
	var m := Campaign._find_mission(func(q: Dictionary) -> bool: return q["objective"] == "nemesis" and q["boss"] == foe["name"])
	if m < 0:
		Campaign.state["missions"][0].merge({"objective": "nemesis", "boss": foe["name"]}, true)
		m = 0
	Campaign.state["missions"][m].merge({"hour": 23, "elite": true, "weather": "rain", "challenge": Rules.section("challenges").keys()[0]}, true)
	for language: String in ["en", "fi"]:
		Lang.use(language, false)
		change_scene_to_file("res://town.tscn")
		await _wait(1.5)
		current_scene.open("map")
		await _wait(0.3)
		current_scene._panel.select(m)
		await _wait(0.4)
		var high: float = current_scene._panel._details.get_combined_minimum_size().y
		_check(high <= 900 - 44, "%s: kartan sivupaneeli mahtuu: %d" % [language, high])
		await _shot("49_kartta_" + language)
	Campaign.forget_rival(foe["name"])


## Kohta 141: tappaja pitää ensimmäisen uhrinsa aseet, kerää lempiaseita ja nostaa aseensa tasoa.
func _test_spoils() -> void:
	Campaign.start(true, {"first": "Bob", "last": "", "woman": false})
	var s := Campaign.state
	s["arms"] = {"one": "revolver", "one2": "", "two": "rifle~2~damage=15~hit=1", "melee": "axe"}
	_check(Campaign.spoils({})["gun"] == "rifle~2~damage=15~hit=1" and Campaign.spoils({"tnt": 9, "axe": 3})["favourite"] == "axe" and Campaign.spoils({"axe": 3})["gun"] == "rifle~2~damage=15~hit=1", "ilman ampuma-aselempparia pääase on paras")
	s["arms"]["two"] = "shotgun~1~hit=1!200"
	s["tally"]["by"] = {"revolver": 2, "shotgun": 1}
	var b := await _mission("kill", 3)
	b.tally["by"] = {"shotgun": 2}
	_die(b, b.enemies[0])
	var foe: Dictionary = Campaign.rivals()[0].duplicate(true)
	_check(foe["gun"] == "shotgun~1~hit=1" and foe["melee"] == "axe" and foe["guns"] == ["shotgun~1~hit=1", "revolver", "axe"] and not foe.has("took"), "ensimmäinen uhri: pääase, lyömäase ja muut: %s" % [foe["guns"]])
	_check(Campaign.stored_guns(foe) == ["revolver"], "varastossa on vain se, mitä hän ei kanna")
	# Toisella uhrilla on parempi ase: oma ase nousee samalle tasolle, lempiase varastoon
	s = Campaign.state
	s["arms"] = {"one": "revolver", "one2": "", "two": "rifle~3~damage=20~hit=2~crit=5~bell=1", "melee": ""}
	b = await _mission("nemesis", 3, {"boss": foe["name"]})
	_check(b._boss.weapons == ["shotgun~1~hit=1"] and b._boss.melee_weapon == "axe", "taistelussa: %s, %s" % [b._boss.weapons, b._boss.melee_weapon])
	b.tally["by"] = {"revolver": 1}
	_die(b, b._boss)
	var now: Dictionary = Campaign.rivals()[0].duplicate(true)
	_check(Rules.base(now["gun"]) == "shotgun" and Rules.tier(now["gun"]) == 3 and Rules.mods(now["gun"]).size() == 3 and int(Rules.mods(now["gun"])["hit"]) == 1 and now["melee"] == "axe", "ase nousee tasolle III: %s" % now["gun"])
	_check(now["guns"] == ["shotgun~1~hit=1", "revolver", "axe", "revolver"] and foe["perks"] == now["perks"].slice(0, foe["perks"].size()) and int(now["kills"]) == 1, "lempiase varastoon, vanhat perkit pysyvät: %s" % [now["guns"]])
	var show := Campaign.wanted().filter(func(p: Dictionary) -> bool: return p["name"] == foe["name"])[0] as Dictionary
	_check(show["crimes"].slice(-2) == ["Kantaa: Haulikko III, Kirves", "Varastossa: Revolveri, Revolveri"] and show["crimes"].size() <= 5, "etsintäkuulutus: %s" % [show["crimes"]])
	change_scene_to_file("res://town.tscn")
	await _wait(1.5)
	current_scene.open("map")
	await _wait(0.3)
	current_scene._panel.select(Campaign._find_mission(func(m: Dictionary) -> bool: return m["objective"] == "nemesis"))
	await _wait(0.3)
	await _shot("141_kartta")
	current_scene.open("posters")
	await _wait(0.6)
	await _shot("141_taulu")
	# Heikompi uhri ei laske tasoa. Ladattu kuolema tuo vain yhden kopion
	Campaign.start(false, {"first": "Eeva", "last": "", "woman": true})
	for i in 2:
		b = await _mission("nemesis", 3, {"boss": foe["name"]})
		b._blame(b._boss, "revolver")
		b.player.hp = 1
		b._hurt(b.player, 50)
		if i == 0:
			_check(Campaign.resume(), "tallennus on tallella")
	now = Campaign.rivals()[0]
	_check(int(now["kills"]) == 3 and now["guns"].size() == 4 and Campaign.guns_of(now).size() == 5 and Rules.tier(now["gun"]) == 3 and not now.has("took"), "ladatut kuolemat: yksi kopio, taso pysyy: %s" % [Campaign.guns_of(now)])
	b._bury()
	now = Campaign.rivals()[0]
	_check(now["guns"].size() == 5 and Campaign.guns_of(now).size() == 5, "haudatun oikea ase korvaa kopion: %s" % [Campaign.guns_of(now)])
	await _wait(0.5)
	# Kuollessaan hän palauttaa aseet alkuperäisinä
	Campaign.start(false, {"first": "Eeva", "last": "", "woman": true})
	b = await _mission("nemesis", 3, {"boss": foe["name"]})
	b._attacker = b.player
	b._boss.last_breath_used = true
	b._hurt(b._boss, 99999)
	b._check_over()
	await _go_home(b)
	_check(Campaign.rivals().is_empty() and Campaign.owned("shotgun~1~hit=1") == 1 and Campaign.owned("axe") == 1 and Campaign.owned("revolver") >= 3 and not (Campaign.state["stash"] + Campaign.state["arms"].values()).any(func(id: String) -> bool: return Rules.tier(id) == 3), "aseet takaisin alkuperäisinä: %s %s" % [Campaign.state["arms"], Campaign.state["stash"]])
	# Nimetty bossi vaihtaa ensimmäisen uhrinsa aseisiin
	b = await _mission("kill", 3, {"named": true})
	Campaign.state["arms"]["two"] = "elephant"
	_check(b._named != null and b.mission.get("named", false), "kentässä on nimetty: %s, %s, tila %s" % [b._named, b.enemies.size(), b.state])
	b._blame(b._named, "revolver")
	b.player.hp = 1
	b._hurt(b.player, 50)
	Campaign.start(true, {"first": "Eeva", "last": "", "woman": true})
	_check(Campaign.rivals()[0]["gun"] == "elephant" and Campaign.guns_of(Campaign.rivals()[0]) == ["elephant"], "nimetty: %s" % [Campaign.rivals()[0]["gun"]])


## Kuolee tehtävässä niin, että who tappaa. Sen jälkeen uusi hahmo.
func _die(b: Node, who: Unit) -> void:
	b._blame(who, "revolver")
	b.player.hp = 1
	b._hurt(b.player, 50)
	Campaign.start(true, {"first": "Eeva", "last": "", "woman": true})


## Kohta 80: etsintäkuulutukset ja palkkiot
func _test_board() -> void:
	Engine.time_scale = 6.0
	for pair: Array in [["Bob Virtanen", "Bob Virtasen"], ["Eeva Korpi", "Eeva Korven"], ["Herra Mäkelä", "Herra Mäkelän"], ["Bob", "Bobin"], ["Aino Harjumäki", "Aino Harjumäen"], ["Eino Kivi", "Eino Kiven"], ["Ida Kallas", "Ida Kallaksen"], ["Clint", "Clintin"], ["Amos Lehto", "Amos Lehdon"], ["Diego Cortés", "Diego Cortésin"], ["Finn McCoy", "Finn McCoyn"], ["Rémy Rousseau", "Rémy Rousseau'n"], ["Louis Dubois", "Louis Dubois'n"], ["Louis Girard", "Louis Girardin"]]:
		_check(Rules.genitive(pair[0]) == pair[1], "omanto %s" % Rules.genitive(pair[0]))
	Campaign.start(true, {"first": "Bob", "last": "Virtanen", "woman": false})
	var story := Campaign.wanted().filter(func(p: Dictionary) -> bool: return p["unit"].begins_with("boss_"))
	_check(Campaign.wanted().size() == 8 and story.size() == 5 and story.all(func(p: Dictionary) -> bool: return p["mission"] >= 0 and p["bounty"] == Campaign.reward_of(Campaign.state["missions"][p["mission"]])), "alussa taulussa ovat viisi tarinapomoa ja kolme bossia")
	var victims := 6
	for i in victims:
		var b := await _mission("kill" if i == 0 else "nemesis", 3, {} if i == 0 else {"boss": Campaign.rivals()[0]["name"]})
		_die(b, b.enemies[0] if i == 0 else b._boss)
		Campaign.state["person"].merge({"first": "Bob", "last": "Virtanen"}, true)
	var foe: Dictionary = Campaign.rivals()[0]
	var who: String = foe["name"]
	var sheet: Dictionary = Campaign.wanted().filter(func(p: Dictionary) -> bool: return p["name"] == who)[0]
	_check(sheet["bounty"] == 700 and Campaign.wanted()[0]["name"] == who, "kuusi uhria, palkkio %d" % sheet["bounty"])
	_check(sheet["crimes"].size() == 5 and sheet["crimes"][0].begins_with("Murhasi ") and sheet["crimes"].all(func(crime: String) -> bool: return not crime.contains(",")), "rikokset %s" % [sheet["crimes"]])
	_check(sheet["mission"] >= 0 and Campaign.state["missions"][sheet["mission"]].get("rival", "") == who, "merkittävä bossi näkyy kartalla")

	# Karannut nimetty ja piilossa oleva bossi
	Campaign.state["bosses"] = [Campaign.state["bosses"][0]]
	var other: Dictionary = foe.duplicate(true)
	other.merge({"name": "Piilo Pete", "stamp": 0, "major": false, "victims": ["Aa"], "deeds": []}, true)
	Campaign.remember_rival(other)
	var runner: String = Campaign.state["bosses"][0]["name"]
	var posters := Campaign.wanted()
	_check(posters.size() == 8, "taulussa kahdeksan lappua")
	for p: Dictionary in posters:
		if p["name"] in [runner, "Piilo Pete"]:
			_check(p["mission"] == -1 and p["bounty"] == (100 if p["name"] == runner else 200) and p["crimes"].size() == (1 if p["name"] == runner else 3), "%s: olinpaikka tuntematon" % p["name"])

	# Taulu kaupungissa: oikea klikkaus ja nappi kartalle
	Campaign.state["fallen"] = [posters[-1].merged({"dead": true, "name": "Vainaa Ville"}, true)]
	Campaign.save()
	change_scene_to_file("res://town.tscn")
	await _wait(1.0)
	var town: Node = current_scene
	await _shot("80_kaupunki")
	_stand_in_town(town, "saloon")
	await _wait(0.3)
	var at: Vector2 = town._camera.unproject_position((town._boxes["board"] as AABB).get_center())
	_check(town._place_at(at) == "board", "taulu on hiiren alla")
	_check(town._place_at(town._camera.unproject_position((town._boxes["saloon"] as AABB).get_center())) == "saloon", "saluuna toimii yhä")
	var clock := Time.get_ticks_msec()
	town.go_to("board")
	await _until(func() -> bool: return town._panel != null)
	await _wait(2.0)
	await _shot("80_taulu")
	_check(get_nodes_in_group("laput").is_empty(), "taulu aukeaa tehtävistä")
	town.open("posters")
	await _wait(0.5)
	var sheets: Array = get_nodes_in_group("laput")
	_check(sheets.size() == 9, "taulussa yhdeksän lappua: %d" % sheets.size())
	_check(town._root.get_global_rect().encloses(town._panel.get_child(0).get_global_rect()), "taulu mahtuu ruudulle")
	var click := func(at_spot: Vector2) -> void:
		for down: bool in [true, false]:
			var push := InputEventMouseButton.new()
			push.button_index = MOUSE_BUTTON_LEFT
			push.pressed = down
			push.position = root.get_final_transform() * at_spot
			push.global_position = push.position
			Input.parse_input_event(push)
		await _wait(0.6)
	await click.call(sheets[1].get_global_rect().get_center())
	_check(get_nodes_in_group("zoomaus").size() == 1, "klikkaus suurentaa lapun")
	var stop := InputEventAction.new()
	stop.action = "ui_cancel"
	stop.pressed = true
	Input.parse_input_event(stop)
	await _wait(0.6)
	_check(get_nodes_in_group("zoomaus").is_empty() and town._panel != null, "Esc sulkee vain suurennoksen")
	await click.call(sheets[0].get_global_rect().get_center())
	await _wait(1.5)
	await _shot("80_zoom")
	await click.call(Vector2(30, 400))
	_check(get_nodes_in_group("zoomaus").is_empty(), "klikkaus viereen sulkee suurennoksen")
	await click.call(sheets[0].get_global_rect().get_center())
	var buttons: Array = get_nodes_in_group("zoomaus")[0].find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return not x is Ui.Cross)
	_check(buttons.size() == 1 and buttons[0].text == "Näytä tehtävä", "suurennoksesta pääsee kartalle")
	Campaign.state["missions"][sheet["mission"]]["taken"] = true
	buttons[0].pressed.emit()
	await _wait(0.3)
	_check(town._panel.get("_selected") == sheet["mission"], "kartta aukeaa bossin tehtävästä")

	# Palkkio maksetaan, leima seuraavaan tehtävään asti
	var b := await _mission("nemesis", 3, {"boss": who})
	var money := Campaign.number("money")
	var pay := Campaign.reward_of(Campaign.state["mission"])
	b._attacker = b.player
	b._boss.last_breath_used = true
	b._hurt(b._boss, 9999)
	b._check_over()
	await _go_home(b)
	var dead: Array = Campaign.wanted().filter(func(p: Dictionary) -> bool: return p["dead"])
	_check(b.state == b.State.OVER and Campaign.number("money") >= money + 700 + pay and dead.size() == 1 and dead[0]["name"] == who, "palkkio 700 $ ja leima KUOLLUT")
	b = await _mission("kill", 3, {"named": true})
	_check(b._named.display_name == runner, "karannut tulee vastaan")
	money = Campaign.number("money")
	b._attacker = b.enemies.filter(func(e: Unit) -> bool: return e != b._named)[0]
	b._named.last_breath_used = true
	b._hurt(b._named, 9999)
	b._finish("flee")
	dead = Campaign.wanted().filter(func(p: Dictionary) -> bool: return p["dead"])
	_check(Campaign.number("money") == money and dead.size() == 1 and dead[0]["name"] == runner, "rosvon tappamasta bossista ei saa palkkiota, vanha leima on poissa")
	b = await _mission("boss", 5, {"series": "jack", "boss": "Musta Jack", "kind": "black_street"})
	b._finish("win")
	dead = Campaign.wanted().filter(func(p: Dictionary) -> bool: return p["dead"])
	_check(dead.size() == 1 and dead[0]["name"] == "Musta Jack", "kaatunut tarinapomo saa leiman")
	Campaign.save()
	_check(Campaign.resume() and Campaign.wanted().size() == 6, "taulu säilyy tallennuksessa: %d" % Campaign.wanted().size())

	# Kirja, kun kuulutuksia on yli kymmenen
	while Campaign.wanted().size() < 14:
		Campaign._add_boss()
	Campaign.save()
	change_scene_to_file("res://town.tscn")
	await _wait(1.0)
	town = current_scene
	_check("Sheriffiltä loppuivat naulat." in town._message.text, "kirjasta tulee ilmoitus")
	await _shot("80_kirja_kaupunki")
	clock = Time.get_ticks_msec()
	town.open("posters")
	print("MITTA kirja aukeaa %d ms" % (Time.get_ticks_msec() - clock))
	clock = Time.get_ticks_msec()
	town._panel.find_children("*", "VBoxContainer", true, false).filter(func(c: Node) -> bool: return c.get("page") != null)[0].turn(0)
	print("MITTA sivu kääntyy %d ms" % (Time.get_ticks_msec() - clock))
	_check(town._root.get_global_rect().encloses(town._panel.get_child(0).get_global_rect()), "kirja mahtuu ruudulle")
	await _wait(2.0)
	await _shot("80_kirja")
	var fallen: Array = Campaign.state["fallen"]
	Campaign.state["fallen"] = [Campaign.wanted()[0].merged({"dead": true, "name": "Wilhelmiina Kettunen", "listed": "Aa-Kettunen, Wilhelmiina", "bounty": 1100, "deeds": [["Kazimierz Zieliński", "varasti karjaa"], ["Rémy Rousseau", ""], ["Wilhelmiina Harjumäki", "varasti karjaa"]].map(func(d: Array) -> Dictionary: return {"name": d[0], "gun": "shotgun", "place": "Punakallio", "petty": d[1]})}, true)]
	_check(Campaign.crimes(Campaign.state["fallen"][0]).size() == 5, "viisi rikosta kirjassa")
	town.open("posters")
	await _wait(2.0)
	await _shot("80_kirja2")
	var dated: Dictionary = Campaign.state["fallen"][0].merged({"crimes": ["Murhasi Moggus Geggusin, revolveri, Punakallio"]}, true)
	dated.erase("deeds")
	Campaign.state["fallen"] = [dated]
	_check(Campaign.wanted().any(func(p: Dictionary) -> bool: return p["crimes"] == ["Murhasi Moggus Geggusin"]), "vanhasta lapusta jää vain uhrin nimi")
	Campaign.state["fallen"] = fallen
	town.open("posters")
	await _wait(0.5)
	var book: Control = town._panel.find_children("*", "VBoxContainer", true, false).filter(func(c: Node) -> bool: return c.get("page") != null)[0]
	_check(book.pages() == 4 and book.page == 0, "aukeamia %d" % book.pages())
	var order: Array = book._posters.map(func(p: Dictionary) -> String: return p["listed"].to_lower())
	var sorted := order.duplicate()
	sorted.sort()
	_check(order == sorted and "musta jack" in order and "pete, piilo" in order, "aakkosjärjestys: %s" % [order])
	await click.call(get_nodes_in_group("laput")[0].get_global_rect().get_center())
	await _wait(1.5)
	_check(get_nodes_in_group("zoomaus").size() == 1, "kirjan bossin voi suurentaa")
	await _shot("80_kirja_zoom")
	Input.parse_input_event(stop)
	await _wait(0.5)
	var press := InputEventAction.new()
	press.action = "ui_right"
	press.pressed = true
	Input.parse_input_event(press)
	await _wait(0.5)
	_check(book.page == 1, "nuolinäppäin kääntää sivua")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	Input.parse_input_event(wheel)
	await _wait(1.0)
	_check(book.page == 2, "rulla kääntää sivua")
	await _shot("80_kirja3")
	book.turn(5)
	await _wait(0.5)
	_check(book.page == 3 and book._next.disabled, "viimeinen aukeama")
	book.turn(-5)
	await _wait(0.3)
	var to_map: Array = []
	for i in book.pages():
		to_map = book.find_children("*", "Button", true, false).filter(func(button: Button) -> bool: return button.text == "Näytä tehtävä")
		if not to_map.is_empty():
			break
		book.turn(1)
	Campaign.state["missions"].map(func(m: Dictionary) -> void: m.erase("taken"))
	to_map[0].pressed.emit()
	await _wait(0.3)
	_check(town._panel.find_children("*", "HBoxContainer", true, false).any(func(n: Node) -> bool: return n.has_method("show_job")), "hyväksymätön tehtävä aukeaa tehtäväkirjaan")
	town.close()
	Campaign.state["bosses"] = []
	town.open("posters")
	await _wait(0.5)
	_check(town._panel.find_children("*", "VBoxContainer", true, false).all(func(c: Node) -> bool: return c.get("page") == null) and town._sheets == Campaign.wanted().size(), "laput palaavat")


## Kohta 79: vihollinen -> bossi -> +1 -> +2 -> merkittävä bossi, jolla on oma haara.
func _test_chain() -> void:
	Engine.time_scale = 6.0
	Campaign.start(true, {"first": "Bob", "last": "", "woman": false})
	var b := await _mission("kill", 2)
	_die(b, b.enemies[0])
	var foe: Dictionary = Campaign.rivals()[0]
	var who: String = foe["name"]
	_check(Campaign.rank(foe) == "pomo" and int(foe["kills"]) == 0 and foe["victims"] == ["Bob"] and foe["perks"].slice(0, 2) == ["sitkea", "hp1"], "tavallisesta tulee bossi: %s" % [foe])
	for i in 3:
		var before: Dictionary = Campaign.rival(who).duplicate(true)
		if i == 1:   # välillä tavallisen kentän nimettynä, kun joku muu on tappanut viimeksi
			var other: Dictionary = before.duplicate(true)
			other.merge({"name": "Joku Muu", "stamp": 99}, true)
			Campaign.remember_rival(other)
			_check(who in Campaign.hidden_bosses().map(func(f: Dictionary) -> String: return f["name"]), "muu kuin viimeisin tappaja tulee vastaan sattumalta")
			b = await _mission("kill", 3, {"named": true, "foe": who})
			_check(b._named.display_name == who and b._named.person["flair"] == before["person"]["flair"], "tuttu bossi on kentän nimetty samassa asussa")
			_die(b, b._named)
			_check(Campaign.shown_rivals().map(func(f: Dictionary) -> String: return f["name"]) == [who], "kartalla on viimeisin tappaja")
			Campaign.forget_rival("Joku Muu")
		else:
			b = await _mission("nemesis", 3, {"boss": who})
			_check(b._boss.display_name == who and b._boss.max_hp >= 190, "bossi: %d HP" % b._boss.max_hp)
			_die(b, b._boss)
		var now := Campaign.rival(who)
		_check(int(now["kills"]) == i + 1 and (now["perks"].size() == before["perks"].size() + 1 or int(now.get("hp", 0)) > 0) and now["guns"].size() == i + 2 and int(now["person"]["skulls"]) == i + 2 and now["person"]["look"] == before["person"]["look"] and now["person"]["flair"].slice(0, before["person"]["flair"].size()) == before["person"]["flair"] and int(now["person"]["stage"]) == i + 1 and now["deeds"].size() == i + 2 and now["deeds"][-1]["gun"] == "revolver" and now["deeds"][-1]["place"] != "" and now["deeds"][-1]["petty"] != "", "%s: %d perkkiä" % [Campaign.rank(now), now["perks"].size()])
	_check(Campaign.major().get("name", "") == who and Campaign.branch_done() == 0, "kolme tappoa bossina: merkittävä bossi")

	# Haara: 1, 2, 3, 4 (leiri) ja 5 (taistelu)
	for i in 5:
		var found: Array = Campaign.state["missions"].filter(func(m: Dictionary) -> bool: return m.get("rival", "") == who or m["boss"] == who)
		var m: Dictionary = found[0]
		_check(found.size() == 1 and int(m["difficulty"]) == i + 1 and (m["objective"] == "nemesis") == (i == 4) and (m["objective"] == "info" or i != 3), "haaran %d. tehtävä: %s" % [i + 1, m["objective"]])
		if i in [1, 4]:
			change_scene_to_file("res://town.tscn")
			await _wait(1.5)
			current_scene.open("map")
			await _wait(0.3)
			current_scene._panel.select(Campaign.state["missions"].find(m))
			await _wait(0.3)
			await _shot("130_haara_%d" % (i + 1))
		if i < 4:
			Campaign.travel(m)
			var gained := Campaign.finish({"outcome": "win", "kills": 0, "healed": 0, "hp": 100, "tnt": 0, "bandages": 0, "kits": 0, "injuries": []})
			_check(gained.get("branch", "") == who and Campaign.branch_done() == i + 1, "haara etenee")
			_check(Campaign.resume() and Campaign.branch_done() == i + 1 and Campaign.major()["name"] == who, "haara säilyy tallennuksessa")
	b = await _mission("nemesis", 5, {"boss": who})
	b._wake_all()
	b._rig.focus(b._boss.position, true)
	b._boss.show()
	await _wait(0.4)
	await _shot("131_merkittava")
	var stash: int = Campaign.state["stash"].size()
	b._attacker = b.player
	b._boss.last_breath_used = true
	b._hurt(b._boss, 9999)
	b._check_over()
	await _go_home(b)
	_check(b.state == b.State.OVER and Campaign.rivals().is_empty() and Campaign.state["stash"].size() >= stash + 4 and not FileAccess.file_exists(Campaign.nemesis_path()), "kaatunut on poissa, uhrien aseet takaisin: %s" % [Campaign.state["stash"]])

	# Muisti: ketään ei unohdeta, merkittäviä on yksi
	var one := func(name: String, kills: int) -> Dictionary:
		return {"name": name, "victim": "X", "gun": "revolver", "skulls": 2, "perks": ["sitkea", "hp1"], "escapes": 0, "kills": kills, "victims": ["X"], "guns": ["revolver"], "person": Looks.known(name)}
	for made: Array in [["A A", 1], ["B B", 3], ["C C", 0], ["D D", 0], ["E E", 4]]:
		Campaign.remember_rival(one.call(made[0], made[1]))
	_check(Campaign.rivals().map(func(f: Dictionary) -> String: return f["name"]) == ["A A", "B B", "C C", "D D", "E E"] and Campaign.major()["name"] == "B B", "muistissa kaikki: %s" % [Campaign.rivals().map(func(f: Dictionary) -> String: return f["name"])])
	Campaign.forget_rival("B B")
	_check(Campaign.major()["name"] == "E E", "merkittävän kuoltua seuraava nousee tilalle")
	Campaign.start(true)
	var suits := Campaign.flairs().filter(func(id: String) -> bool: return id != "")
	var unlike := {}
	for suit: String in suits:
		unlike[suit] = true
	_check(Campaign.rivals().size() == 4 and Campaign.state["bosses"].size() == 1 and suits.size() == 5 and unlike.size() == 5 and Campaign.state["missions"].size() == 8 + Campaign.shown_rivals().size(), "bossit siirtyvät uuteen seikkailuun eri asuissa: %s" % [suits])

	# Vanha tiedosto, jossa on yksi nemesis
	var file := FileAccess.open(Campaign.nemesis_path(), FileAccess.WRITE)
	file.store_string(JSON.stringify({"name": "Vanha Vihtori", "victim": "Bob", "gun": "shotgun", "skulls": 4, "perks": ["sitkea"], "escapes": 1}))
	file.close()
	Campaign.start(true, {"first": "Eeva", "last": "", "woman": true})
	_check(Campaign.rivals().size() == 1 and Campaign.rivals()[0]["guns"] == ["shotgun"] and Campaign.rivals()[0]["person"]["flair"].size() == 1, "vanha nemesis avautuu")
	b = await _mission("nemesis", 4, {"boss": "Vanha Vihtori"})
	_check(b._boss.display_name == "Vanha Vihtori", "vanhaa nemesistä vastaan voi taistella")

	# Tapa pomo: kohde pudottaa aseensa, karannut jää muistiin
	var fresh: String = Campaign.state["bosses"][0]["name"]
	b = await _mission("hunt", 3, {"boss": fresh})
	_check(b._boss.display_name == fresh and b._boss.max_hp >= 190 and not b._rival.has("victims"), "Tapa pomo: %s" % fresh)
	b._slipped = true
	b._finish("fail")
	_check(int(Campaign.known_boss(fresh)["escapes"]) == 1, "karannut kohde muistetaan")
	b = await _mission("hunt", 3, {"boss": fresh})
	_check(b._boss.display_name == fresh, "karannut on seuraava kohde")
	var guns_now := func() -> int: return Campaign.state["stash"].size() + Campaign.state["arms"].values().filter(func(id: String) -> bool: return id != "").size()
	var had: int = guns_now.call()
	for e: Unit in b.enemies.duplicate():   # vihollisten ollessa elossa ase pitäisi poimia itse
		b._attacker = b.player
		e.last_breath_used = true
		b._hurt(e, 9999)
	await _go_home(b)
	_check(b.state == b.State.OVER and Campaign.known_boss(fresh).is_empty() and guns_now.call() >= had + 1, "kaatunut kohde pudottaa aseen")
	var hunts := 0
	for i in 150:
		Campaign.roll_missions()
		for m: Dictionary in Campaign.state["missions"]:
			if m["objective"] == "hunt":
				hunts += 1
				if int(m["difficulty"]) < 3 or m["series"] != "":
					_check(false, "Tapa pomo on 3-5 pääkallon sivutehtävä")
	_check(hunts > 15 and hunts < 90, "Tapa pomo: %d / 150 päivää" % hunts)

	# Ladattu kuolema: tappo jää muistiin, tappaja lähtee kentästä, aseita ei voi monistaa
	Campaign.forget_rival("Vanha Vihtori")
	Campaign.start(false, {"first": "Eeva", "last": "", "woman": true})
	b = await _mission("kill", 3)
	var spot: int = b.enemies[1].get_meta("spot")
	var looks: Array = b.enemies.map(func(e: Unit) -> Dictionary: return e.person["look"].duplicate())
	b._blame(b.enemies[1], "revolver")
	b.player.hp = 1
	b._hurt(b.player, 50)
	var name: String = Campaign.rivals()[0]["name"]
	_check(Campaign.resume() and Campaign.rivals().size() == 1 and Campaign.rivals()[0]["guns"].is_empty() and Campaign.guns_of(Campaign.rivals()[0]).size() == 1 and Campaign.state["arms"]["one"] == "revolver", "ladattu kuolema jää muistiin, ase on kopio")
	b._retry()
	b = null
	await _wait(0.3)
	await _until(func() -> bool: return current_scene != null and current_scene.get("state") != null and current_scene.state == current_scene.State.PLAYER)
	b = current_scene
	var again: Array = b.enemies.map(func(e: Unit) -> Dictionary: return e.person["look"])
	_check(again.size() == looks.size() and again[spot] != looks[spot] and again.slice(0, spot) == looks.slice(0, spot), "tappajan tilalla on toinen vihollinen, muut samoja")
	b._finish("win")
	_check(Campaign.state["missions"].any(func(m: Dictionary) -> bool: return m["objective"] == "nemesis" and m["boss"] == name), "tappaja on kartalla")
	for i in 3:
		b = await _mission("nemesis", 2, {"boss": name})
		b._blame(b._boss, "revolver")
		b.player.hp = 1
		b._hurt(b.player, 50)
		_check(Campaign.resume() and int(Campaign.rival(name)["kills"]) == i + 1 and Campaign.guns_of(Campaign.rival(name)).size() == 1 and Campaign.state["mission"]["boss"] == name, "omassa tehtävässään hän pysyy ja vahvistuu, aseita yksi")
	_check(Campaign.major()["name"] == name, "ladatut kuolemat nostavat merkittäväksi")
	b._bury()
	_check(int(Campaign.rival(name)["kills"]) == 3 and Campaign.rival(name)["guns"].size() == 1 and Campaign.major()["name"] == name, "hautaaminen ei laske samaa kuolemaa kahdesti")
	await _wait(0.5)

	# Nimetty tappaja poistuu kentästä ladatessa
	Campaign.forget_rival(name)
	Campaign.start(false, {"first": "Eeva", "last": "", "woman": true})
	b = await _mission("kill", 3, {"named": true})
	b._blame(b._named, "revolver")
	b.player.hp = 1
	b._hurt(b.player, 50)
	_check(Campaign.resume() and not Campaign.named_of(Campaign.state["mission"]) and int(Campaign.rivals()[0]["kills"]) == 1, "nimetty tappaja ei ole enää samassa kentässä")

	# Kohta 81: uusi bossi joka kuudes vuorokausi, kunnes heitä on kolme
	while not Campaign.rivals().is_empty():
		Campaign.forget_rival(Campaign.rivals()[0]["name"])
	Campaign.start(false, {"first": "Eeva", "last": "", "woman": true})
	for i in 10:
		Campaign._next_day()
	_check(Campaign.state["bosses"].size() == 3 and not Campaign.state.has("notice"), "täysi määrä ei kasva")
	Campaign.forget_boss(Campaign.state["bosses"][0]["name"])
	Campaign.forget_boss(Campaign.state["bosses"][0]["name"])
	Campaign._next_day()   # tehtävä, jossa he kuolivat, vie vuorokauden
	var sizes: Array = []
	for i in 14:
		Campaign._next_day()
		sizes.append(Campaign.state["bosses"].size())
	_check(sizes == [1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 3, 3, 3], "uusi bossi kuuden vuorokauden välein: %s" % [sizes])
	_check(Campaign.state["notice"].count("Uusi etsintäkuulutus: ") == 2 and Campaign.state["notice"].ends_with(", 100 $"), "ilmoitus: %s" % Campaign.state["notice"])
	for foe5: Dictionary in Campaign.state["bosses"]:
		var many := [3, 4, 5].map(func(n: int) -> int: return Foes.perks_at(foe5, n).size())
		_check(many[0] >= 5 and many[1] >= many[0] and many[2] >= maxi(many[1], 7) and Foes.perks_at(foe5, 5).slice(0, many[0]) == foe5["perks"], "%s: perkkejä 3-5 pääkallossa %s" % [foe5["name"], many])
	var plain: Dictionary = Campaign.state.duplicate(true)
	plain.erase("bosses")
	plain["named"] = {"name": "Vanha Karkuri", "gun": "rifle", "skulls": 3, "perks": ["sitkea"], "escapes": 0}
	Campaign.state = plain
	Campaign.save()
	_check(Campaign.resume() and Campaign.state["bosses"].size() == 3 and not Campaign.known_boss("Vanha Karkuri").is_empty() and not Campaign.state.has("named"), "vanha tallennus saa kolme bossia")

	# Perkkien keskiarvot Normaalilla 5 pääkallossa
	var dice := RandomNumberGenerator.new()
	dice.seed = 9
	var sums := [0.0, 0.0]
	for i in 600:
		sums[0] += Foes.count_for(dice, "normal", 5) + Foes.count_for(dice, "normal", 5)
		sums[1] += Foes.new_named(dice, 5, "normal")["perks"].size()
	_check(absf(sums[0] / 600 - 6.0) < 0.3 and absf(sums[1] / 600 - 8.5) < 0.3, "perkkejä keskimäärin %.1f ja nimetyllä %.1f" % [sums[0] / 600, sums[1] / 600])
	# Yläraja ei tule vastaan: kun perkit loppuvat, HP kasvaa
	var big: Dictionary = one.call("F F", 9)
	for i in 120:
		Foes.grow(big, dice)
	_check(int(big["hp"]) > 0 and big["perks"].size() > 20, "loputon kasvu: %d perkkiä, +%d HP" % [big["perks"].size(), big["hp"]])


func _mission(objective: String, skulls: int, more := {}) -> Node:
	var mission: Dictionary = Campaign.state["missions"][-1].duplicate(true)
	mission.merge({"objective": objective, "kind": "ranch", "difficulty": skulls, "seed": 321, "elite": false, "named": false}, true)
	mission.merge(more, true)
	if not more.has("way"):
		mission.erase("way")   # yksi kenttä, ellei testi pyydä osia
	if objective != "nemesis" and not more.has("boss"):
		mission["boss"] = ""
	Campaign.travel(mission)
	Battle.mission = mission
	change_scene_to_file("res://battle.tscn")
	await process_frame
	await process_frame
	await _until(func() -> bool: return current_scene != null and current_scene.get("state") != null and current_scene.state == current_scene.State.PLAYER)
	return current_scene


## Kohdat 75 ja 76: eliittikentät ja nimetyt viholliset.
func _test_elite() -> void:
	Engine.time_scale = 6.0
	Campaign.start(true)   # nimetyt ovat aina maailman bosseja
	# Kuinka usein, ja missä ei koskaan
	var seen := {"elite": 0, 2: 0, 3: 0, 4: 0, 5: 0}
	for i in 1000:
		seen["elite"] += int(Campaign.elite_of({"seed": i * 71 + 3, "objective": "kill", "difficulty": 3}))
		for skulls: int in [2, 3, 4, 5]:
			seen[skulls] += int(Campaign.named_of({"seed": i * 71 + 3, "objective": "kill", "difficulty": float(skulls)}))
		for id: String in ["boss", "nemesis"]:
			if Campaign.elite_of({"seed": i, "objective": id, "difficulty": 5}) or Campaign.named_of({"seed": i, "objective": id, "difficulty": 5}):
				_check(false, "pomotaistelu ei ole eliitti eikä siinä ole nimettyä")
	_check(absi(seen["elite"] - 200) < 45 and seen[2] == 0 and absi(seen[3] - 150) < 45 and absi(seen[4] - 250) < 50 and absi(seen[5] - 350) < 55, "todennäköisyydet: %s" % [seen])
	_check(Campaign.enemy_text({"objective": "kill", "difficulty": 1.0, "elite": true}) == "Vihollisia 1" and Campaign.enemy_text({"objective": "kill", "difficulty": 5, "elite": true}) == "Vihollisia 4-6"
			and Campaign.enemy_text({"objective": "kill", "difficulty": 5, "elite": false}) == "Vihollisia 7-12", "vihollisten määrä tehtävän tiedoissa")

	Campaign.state["setting"] = "hard"
	var texts: Array = [1, 2, 3, 4, 5].map(func(skulls: int) -> String: return Campaign.enemy_text({"objective": "kill", "difficulty": skulls, "elite": false}))
	_check(texts == ["Vihollisia 2-3", "Vihollisia 4-6", "Vihollisia 8-11", "Vihollisia 10-14", "Vihollisia 12-17"], "Vaikean määrät: %s" % [texts])
	_check(Campaign.enemy_text({"objective": "kill", "difficulty": 5, "elite": true}) == "Vihollisia 6-9" and Campaign.extra_foes({"objective": "prologue", "difficulty": 1}) == 0, "eliitti puolitetaan lisäyksen jälkeen, prologi ei muutu")
	Campaign.state["setting"] = "normal"

	# Kentät: määrä puolittuu, nimettyjä on tasan yksi
	var count := func(kind: String, objective: String, skulls: int, number: int, elite: bool, named: bool) -> Array:
		var g := Grid.new()
		var map := Maps.create(kind, number, {"difficulty": skulls, "objective": objective, "biome": "aavikko", "elite": elite, "named": named, "gang": ["", "tex"][number % 2]})
		var foes: Array = Maps.fill(map, g).filter(func(s: Array) -> bool: return s[0] != "P").map(func(s: Array) -> String: return Maps.ENEMIES[s[0]])
		return [foes.size(), foes.count("named")]
	var right := true
	for i in 12:
		var skulls: int = [1, 3, 4, 5][i % 4]
		var kind: String = ["ranch", "bandit_camp", "train"][i % 3]
		var limits: Array = Rules.section("difficulty")[str(skulls)]["enemies"]
		var got: Array = count.call(kind, "train" if kind == "train" else "kill", skulls, 40 + i, true, skulls >= 3)
		if got[0] < Rules.elite_count(int(limits[0])) or got[0] > Rules.elite_count(int(limits[1])) or got[1] != int(skulls >= 3):
			right = false
			print("väärin: ", kind, " ", skulls, " ", got)
	_check(right, "eliittikentässä puolet vihollisista ja tasan yksi nimetty")
	_check([1, 2, 3, 9, 10].map(Rules.elite_count) == [1, 1, 2, 5, 5], "määrä pyöristyy ylöspäin")
	var pay := {"reward": 100, "objective": "kill", "elite": true}
	Campaign.start(false)
	_check(Campaign.reward_of(pay) == 150 and Campaign.reward_of(pay.merged({"elite": false}, true)) == 100, "eliitin palkkio +50 %")

	# Perkit tuplana, ei valmista vammaa
	var luck := RandomNumberGenerator.new()
	var all := Rules.section("perks")
	var kills := func(perks: Array) -> int: return perks.filter(func(id: String) -> bool: return all[id]["tree"] == "kill").size()
	var fine := true
	for i in 40:
		luck.seed = i
		var one := Unit.new()
		one.setup("bandit", Vector3i.ZERO, {}, Color.WHITE)
		var setting: String = ["easy", "normal"][i % 2]
		Foes.prepare(one, setting, 1, luck, {}, true)
		var each := 1 if setting == "easy" else 2
		fine = fine and kills.call(one.perks) == each and one.perks.size() == each * 2 and one.injuries.is_empty() and int(one.data["shots_per_turn"]) == 2 and int(Rules.unit("bandit")["shots_per_turn"]) == 1
		one.free()
	_check(fine, "yhden pääkallon eliitti: Helppo 1 + 1, Normaali 2 + 2 perkkiä, ei vammaa")

	# Kartta: veriset pääkallot
	Campaign.start(true, {"first": "Bob", "last": "Virtanen", "woman": false})
	_check(Campaign.state["bosses"].size() == 3, "uudessa seikkailussa on kolme tason 0 bossia")
	Campaign.state["missions"][5]["elite"] = true
	Campaign.state["missions"][6]["elite"] = false
	Campaign.state["missions"][7].merge({"elite": true, "difficulty": 5}, true)
	change_scene_to_file("res://town.tscn")
	await _wait(1.0)
	current_scene.open("map")
	await _wait(0.3)
	current_scene._panel.select(7)
	await _wait(0.3)
	await _shot("120_eliitti_kartta")

	# Nimetty eliittikentässä: tuplaperkit, kaksi laukausta, karkaa ja muistetaan omilla perkeillään
	var b := await _mission("kill", 4, {"elite": true, "named": true})
	await _shot("120b_eliitti_alku")
	var him: Unit = b._named
	var foe: Dictionary = b._named_foe
	_check(him != null and him.display_name == foe["name"] and int(him.data["shots_per_turn"]) == 2 and him.data["boss"] and kills.call(Foes.perks_at(foe, 4)) in [4, 5] and him.max_hp >= 190
			and him.perks.size() > Foes.perks_at(foe, 4).size(), "nimetty: %s, %s, perkit %d -> %d" % [foe["name"], foe["gun"], foe["perks"].size(), him.perks.size()])
	b.player.max_hp = 100000
	b.player.hp = 100000
	b._wake_all()
	b._rig.focus(him.position, true)
	him.show()
	await _wait(0.4)
	await _shot("121_nimetty")
	him.hp = 20
	for i in 30:
		if b._named_left:
			break
		him.start_turn()
		await b._slip_away(him)
	_check(b._named_left and not him in b.enemies and b.state != b.State.OVER, "karkaaminen ei lopeta tehtävää")
	for e: Unit in b.enemies.duplicate():
		b._attacker = b.player
		e.last_breath_used = true
		b._hurt(e, 9999)
	b._check_over()
	await _go_home(b)
	_check(b.state == b.State.OVER and Campaign.known_boss(foe["name"])["perks"].size() == foe["perks"].size() + 1 and Campaign.state["bosses"].size() == 3 and Campaign.state["wins"] == 1, "karannut muistetaan, ja tehtävän voi silti voittaa")
	_check(Campaign.resume() and int(Campaign.known_boss(foe["name"])["escapes"]) == 1 and Campaign.rivals().is_empty(), "karannut säilyy tallennuksessa erillään nemesiksestä")

	# Hän tulee vastaan uudestaan. Kuollessa ase jää aina saaliiksi.
	b = await _mission("kill", 3, {"named": true})   # karannut on aina seuraava
	_check(b._named.display_name == foe["name"] and b._named.perks.size() == foe["perks"].size() + 1 and b._named.person["look"] == foe["person"]["look"] and b._named.person["flair"] == foe["person"]["flair"], "sama nimetty tulee vastaan saman näköisenä")
	_check(foe["person"]["woman"] == (foe["name"].get_slice(" ", 0) in Rules.all_names("women")), "nimi sopii sukupuoleen: %s" % foe["name"])
	for e: Unit in b.enemies.duplicate():
		b._attacker = b.player
		e.last_breath_used = true
		b._hurt(e, 9999)
	b._check_over()
	await _go_home(b)
	_check(Campaign.known_boss(foe["name"]).is_empty() and Campaign.state["bosses"].size() == 2 and Campaign.owned(Rules.with_mark(foe["gun"], "0")) > 0, "kaatunut unohdetaan ja ase on saaliina: %s, varasto %s, kädessä %s" % [foe["gun"], Campaign.state["stash"], Campaign.state["arms"]])

	# Etsintäkuulutettu ei ole koskaan nimetty. Koodin haltija antaa koodin karatessaan.
	b = await _mission("capture", 3, {"named": true})
	_check(b._wanted != b._named, "etsintäkuulutettu ei ole nimetty")
	b = await _mission("loot", 3, {"named": true})
	if b._named != null:
		b._code_holder = b._named
		b._named_away()
		_check(b._has_code, "kassakaapin koodi ei katoa nimetyn mukana")

	# Nimetty tappajana: nimi ja perkit siirtyvät nemesikselle
	b = await _mission("kill", 3, {"named": true})
	var killer: String = b._named.display_name
	var face: Dictionary = b._named.person
	b._blame(b._named, "revolver")
	b.player.hp = 1
	b._hurt(b.player, 50)
	Campaign.start(true, {"first": "Eeva", "last": "", "woman": true})
	_check(Campaign.rivals()[0]["name"] == killer and Campaign.rivals()[0]["person"]["look"] == face["look"] and Campaign.rivals()[0]["person"]["flair"][0] == face["flair"][0] and int(Campaign.rivals()[0]["kills"]) == 1 and Campaign.state["bosses"].size() == 3, "nimetystä tappajasta tulee nemesis: %s" % killer)

	# Eliitti hyökkää kahdesti, tavallinen kerran
	for elite: bool in [true, false]:
		b = await _open_battle("ranch", "kill", 12, {"elite": elite, "difficulty": 1, "setting": "easy"})
		var one: Unit = b.enemies[0]
		one.arm(["revolver"], "", [], Voxels.guns())
		one.equip({}, [])
		one.alert = true
		b.player.max_hp = 100000
		b.player.hp = 100000
		b.state = b.State.ENEMY
		for c: Vector3i in b.grid.routes_to(b.player.cell):
			if c.z == b.player.cell.z and b.grid.is_free(c) and Combat.distance(c, b.player.cell) == 3 and Combat.can_see(b.grid, c, b.player.cell) and Combat.cover_for(b.grid, b.player.cell, c) == null:
				_place(b, one, c)
				break
		var most := 0   # liikkuminen vie toisen toiminnon, joten kaksi laukausta tulee vasta paikaltaan
		for i in (20 if elite else 6):
			await b._run_unit(one)
			most = maxi(most, int(one.fired.get("revolver", 0)))
			if most == 2:
				break
		_check(most == (2 if elite else 1), "%s ampuu enintään %d kertaa vuorossa" % ["eliitti" if elite else "tavallinen", most])
	# Vaikean eliitin pitkä perkkilista mahtuu ruudulle
	b = await _open_battle("ranch", "kill", 12, {"elite": true, "difficulty": 5, "setting": "hard"})
	var full: Unit = b.enemies[0]
	for e: Unit in b.enemies:
		if e.perks.size() > full.perks.size():
			full = e
	b.show_info(full)
	await _wait(0.6)
	var boxes: Array = b._hud._choice.find_children("*", "PanelContainer", true, false)
	var screen: Rect2 = b._hud._choice.get_viewport_rect()
	_check(full.perks.size() >= 16 and not boxes.is_empty() and boxes.all(func(box: Control) -> bool: return screen.encloses(box.get_global_rect())), "%d perkkiä mahtuu tietoihin: %s / %s" % [full.perks.size(), boxes.map(func(box: Control) -> Rect2: return box.get_global_rect()), screen.size])
	await _shot("99_vaikea_eliitti")
	b._hud.close_choice()


## Osa C: yö, sää, lyhdyt, vesitorni, karja ja kaivosvaunut.
func _test_nature() -> void:
	Engine.time_scale = 6.0
	var seen := {"storm": 0, "rain": 0, "": 0}
	var dares := {}
	for i in 400:
		var m := {"seed": i * 37 + 5, "biome": ["aavikko", "vuoristo"][i % 2], "objective": ["kill", "supplies", "person", "boss"][i / 2 % 4]}
		var sky := Campaign.weather_of(m)
		seen[sky] += 1
		if (sky == "storm" and i % 2 == 1) or (sky == "rain" and i % 2 == 0) or (sky != "" and m["objective"] == "boss"):
			_check(false, "sää sopii maastoon ja tehtävään")
		var dare := Campaign.challenge_of(m)
		dares[dare] = dares.get(dare, 0) + 1
		if dare != "" and (m["objective"] == "boss" or Rules.section("objectives")[m["objective"]]["group"] in Rules.section("challenges")[dare]["not"]):
			_check(false, "haaste sopii tehtävään: %s %s" % [dare, m["objective"]])
	_check(seen["storm"] > 20 and seen["rain"] > 20 and seen[""] > 200, "säätiloja sopivasti: %s" % [seen])
	_check(dares.size() == 5 and dares[""] > 200, "kaikkia haasteita tulee: %s" % [dares])

	# Yö: 8 ruutua, valossa 12
	var b := await _open_battle("ghost_town", "kill", 31, {"hour": 22})
	_check(b._night and EnemyAI.view == 8 and EnemyAI.lit_view == 12 and EnemyAI.lit.size() > 50, "yöllä näkee 8 ruutua, valaistuja ruutuja %d" % EnemyAI.lit.size())
	var lamp: Dictionary = {}
	for l: Dictionary in b._scenery.lamps:
		if l["cell"].z == 0 and b.grid.is_free(l["cell"]) and EnemyAI.lit.has(l["cell"]):
			for c: Vector3i in b.grid.flood(l["cell"], 14.0)["cost"]:
				if Combat.distance(c, l["cell"]) in [10, 11] and Combat.can_see(b.grid, c, l["cell"]) and b.grid.is_free(c) and not EnemyAI.lit.has(c):
					lamp = l
					_place(b, b.player, c)
					break
		if not lamp.is_empty():
			break
	_check(not lamp.is_empty(), "löytyi lyhty ja pimeä ampumapaikka")
	b.enemies[0].alert = false
	for e: Unit in b.enemies.duplicate().slice(1):
		b.enemies.erase(e)
		b.grid.units.erase(e.cell)
		e.hide()
	var foe: Unit = b.enemies[0]
	_place(b, foe, lamp["cell"])
	foe.route = []
	_check(b._in_sight(foe.cell) and not b._notices(foe, b.player.cell), "valossa seisova näkyy kauas, pimeässä oleva ei")
	b._rig.focus(b.player.position.lerp(foe.position, 0.6), true)
	b._update_fog()
	await _wait(0.5)
	await _shot("110_yo")
	b.weapon = "revolver"
	b._on_lamp = true
	var aim: Dictionary = b._aim_info(foe.cell)
	_check(aim["ok"] and aim.has("lamp"), "lyhtyyn voi tähdätä: %s" % aim["hint"])
	foe.max_hp = 300
	foe.hp = 300
	var lamps: int = b._scenery.lamps.size()
	await b.try_attack(foe.cell)
	b._on_lamp = false
	_check(b._scenery.lamps.size() == lamps - 1 and foe.hp <= 285 and foe.hp >= 275 and b.fires.size() == 1, "lyhty putoaa ja polttaa alla olevaa: HP %d" % foe.hp)
	_check(not EnemyAI.lit.has(lamp["cell"]) or b._scenery.lamps.any(func(l: Dictionary) -> bool: return Combat.distance(l["cell"], lamp["cell"]) <= 6), "rikottu lyhty pimentää alueen")
	b._set_hour(29.5)
	_check(not b._night and EnemyAI.view == 12 and EnemyAI.lit.is_empty(), "aamulla näkee taas 12 ruutua")
	_check(is_equal_approx(b._hud.dial.hour, 29.5) and not "klo" in b._hud._turn.text and not "yö" in b._hud._turn.text, "kompassi korvaa kellonajan tekstin")
	_check(is_equal_approx(Sundial.angle_of(13.0), 0.0) and is_equal_approx(Sundial.angle_of(25.0), PI), "päivä on ylhäällä ja yö alhaalla")

	# Sää
	b = await _open_battle("ranch", "kill", 32, {"weather": "storm", "hour": 23})
	_check(EnemyAI.view == 6 and EnemyAI.lit_view == 6 and EnemyAI.loud == 7 and b._night, "myrskyssä näkee yölläkin 6 ruutua")
	await _wait(0.5)
	await _shot("111_myrsky_yo")
	b = await _open_battle("ranch", "kill", 32, {"weather": "storm"})
	foe = b.enemies[0]
	for e: Unit in b.enemies:
		e.alert = false
	_place(b, b.player, b.grid.nearest_free(foe.cell + Vector3i(9, 0, 0)))
	b.player.alert = true
	b._spend_shot(b.player, "revolver", 1, foe.cell)
	_check(Combat.distance(b.player.cell, foe.cell) <= 7 or not foe.alert, "myrskyssä laukaus kuuluu vain 7 ruutua")
	await _wait(0.5)
	await _shot("112_myrsky")
	b = await _open_battle("ranch", "kill", 32, {"weather": "rain", "items": {"fire": 1}})
	_check(EnemyAI.view == 12 and EnemyAI.notice == 9, "sateessa sinut huomataan vasta 9 ruudusta")
	b._ignite(b.grid.nearest_free(b.player.cell + Vector3i(4, 0, 0)), b.player)
	_check(not b.fires.is_empty(), "sade ei sammuta tulta heti")
	await _wait(0.5)
	await _shot("113_sade")

	# Vesitorni
	var tower := _find_prop(b, "x")
	_check(tower != b.NO_CELL, "karjatilalla on vesitorni")
	foe = b.enemies[0]
	_place(b, foe, b.grid.nearest_free(tower + Vector3i(1, 1, 0)))
	_place(b, b.player, b.grid.nearest_free(tower + Vector3i(6, 0, 0)))
	b._rig.focus(Unit.cell_to_world(tower), true)
	await _wait(0.4)
	await _shot("114_torni")
	b._blame(b.player, "revolver")
	b._damage_prop(b.grid.props[tower], 120, b.player.cell)
	b._settle()
	_check(foe.prone and foe.stunned == 1 and not b.player.knocked, "vesitornin vesi kaataa vieressä olevan")
	await _wait(0.4)
	await _shot("115_vesi")
	foe.start_turn()
	_check(not foe.prone and foe.actions == 1, "kaatunut nousee ja menettää toiminnon")

	# Karja
	_check(b._herds.size() >= 1, "aitauksissa on karjaa: %d laumaa" % b._herds.size())
	var herd: Dictionary = b._herds[0]
	var pen: Rect2i = herd["pen"]
	b._rig.focus(Vector3(pen.get_center().x, 0, pen.get_center().y), true)
	await _wait(0.4)
	await _shot("116_karja")
	var gap: Vector3i = b.NO_CELL
	for x in range(pen.position.x + 2, pen.end.x - 2):
		var c := Vector3i(x, pen.end.y - 1, 0)
		if b.grid.props.has(c) and b.grid.props[c].kind == "f" and b.grid.is_free(c + Vector3i(0, 2, 0)):
			gap = c
	if gap != b.NO_CELL:
		_place(b, foe, gap + Vector3i(0, 2, 0))
		foe.max_hp = 200
		foe.hp = 200
		b._blame(b.player, "revolver")
		b._damage_prop(b.grid.props[gap], 60, b.player.cell)
		b._settle()
		_check(b._herds.find(herd) < 0 and foe.hp <= 175 and foe.cell.x != gap.x, "lauma juoksee suoraan ulos: HP %d, ruutu %s, aukko %s" % [foe.hp, foe.cell, gap])
		await _wait(0.5)
		await _shot("117_lauma")
	_check(herd["cows"].all(func(c: Vector3i) -> bool: return not b.grid.blocked.has(c)) or gap == b.NO_CELL, "aitaus tyhjeni")

	# Kaivosvaunut
	var found := {}
	for kind: String in ["mine", "iron_mine"]:
		var made := Maps.create(kind, 41, {"objective": "boss" if kind == "iron_mine" else "kill"})
		found[kind] = range(60).filter(func(x: int) -> bool: return made["rails"].has(Vector2i(x, 0)) or range(54).any(func(y: int) -> bool: return made["rails"].has(Vector2i(x, y)) and made["layers"][0][y][x] == "M")).size()
	_check(found["mine"] >= 1 and found["iron_mine"] >= 1, "vaunuja kiskoilla: %s" % [found])
	b = await _open_battle("mine", "kill", 41)
	var cart: Vector3i = b.NO_CELL
	for c: Vector3i in b.grid.props.keys():
		if b._is_cart(c) and range(-1, 6).all(func(i: int) -> bool: return i == 0 or (b._on_rails(c + Vector3i(i, 0, 0)) and b.grid.is_free(c + Vector3i(i, 0, 0)))):
			cart = c
	_check(cart != b.NO_CELL, "työnnettävä vaunu löytyi")
	var low: Array = b.grid.props[cart].voxels.keys().filter(func(v: Vector3i) -> bool: return v.y == 0)
	_check(not low.is_empty() and low.all(func(v: Vector3i) -> bool: return v.z in [3, 8]) and b.grid.props[cart].on_rails and absf(b.grid.props[cart].node.position.y - 2.0 / 12.0) < 0.001, "vaunun pyörät ovat kiskojen päällä (kohta 163)")
	foe = b.enemies[0]
	foe.max_hp = 200
	foe.hp = 200
	_place(b, b.player, cart + Vector3i(-1, 0, 0))
	_place(b, foe, cart + Vector3i(3, 0, 0))
	b.player.actions = 2
	b.weapon = "tnt"
	_check(b._aim_info(cart)["ok"], "TNT:n voi heittää vaunuun")
	await b.try_attack(cart)
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	b._refresh_player_view()
	await _shot("118_vaunu")
	_key(KEY_U)
	await _until(func() -> bool: return not b._is_cart(cart) and b.state != b.State.BUSY)
	_check(b._is_cart(cart + Vector3i(4, 0, 0)) and foe.hp <= 180 and foe.cell.y != cart.y, "vaunu kulkee 4 ruutua ja työntää vihollisen sivuun: HP %d" % foe.hp)
	_check(b.tnt_list.is_empty() or b.tnt_list[0]["cell"] == cart + Vector3i(4, 0, 0), "TNT kulkee kyydissä")
	await _shot("119_vaunu_perilla")


func _find_prop(b: Node, kind: String) -> Vector3i:
	for c: Vector3i in b.grid.props:
		if b.grid.props[c].kind == kind:
			return c
	return b.NO_CELL


## Kohta 120: kohteella on vartija, joka ei lähde sieltä omin päin. Vika 45: jokainen laatikko on kentällä.
func _posted() -> void:
	for plan: Array in [["bandit_camp", 8100, "supplies", 1], ["mine", 8132, "supplies", 3], ["ranch", 60, "supplies", 5], ["mine", 61, "demolition", 1], ["bandit_camp", 62, "demolition", 4],
			["ranch", 63, "horse", 1], ["mine", 64, "info", 2], ["ghost_town", 65, "bank", 3], ["train", 66, "train", 3], ["ghost_town", 67, "rescue", 5], ["bandit_camp", 68, "kill", 3]]:
		var map := Maps.create(plan[0], plan[1], {"difficulty": plan[3], "objective": plan[2]})
		var g := Grid.new()
		var foes: Array = Maps.fill(map, g).filter(func(s: Array) -> bool: return s[0] != "P").map(func(s: Array) -> Vector3i: return s[1])
		var goals := Maps.guarded(map, plan[3])
		var posts: Dictionary = map["guards"]
		_check(posts.size() == mini(goals.size(), ceili(foes.size() / 2.0)) and posts.keys().all(func(c: Vector3i) -> bool: return c in foes and Combat.distance(c, posts[c]) <= 6) and _groups_ok(foes),
				"%s %d, %d pääkalloa: vartijoita %d, kohteita %d, vihollisia %d" % [plan[2], plan[1], plan[3], posts.size(), goals.size(), foes.size()])
		_check(map.get("supplies", []).all(func(c: Vector3i) -> bool: return g.props.has(c)), "tarvikkeet ovat kentällä")
	for what: Array in [["ranch", "supplies", 70], ["ghost_town", "bank", 71], ["mine", "supplies", 8307]]:
		var b := await _open_battle(what[0], what[1], what[2])
		var guards: Array = b.enemies.filter(func(e: Unit) -> bool: return e.post.x >= 0)
		var from: Array = guards.map(func(e: Unit) -> Vector3i: return e.cell)
		var far := 0
		var moved := false
		for i in 14:
			if i == 7:   # ruumis löytyy kaukaa: vartija ei lähde kohteelta
				for e: Unit in guards:
					e.search = 3
					e.search_at = e.post + Vector3i(9, 0, 0)
			await b._patrol()
			for k in guards.size():
				far = maxi(far, Combat.distance(guards[k].cell, guards[k].post))
				moved = moved or guards[k].cell != from[k]
		_check(not guards.is_empty() and moved and far <= 6, "%s: %d vartijaa pysyy kohteella 14 vuoroa, kauimmillaan %d ruutua" % [what[1], guards.size(), far])


## Osa C: hirttäjäiset, räjäytys, väijytys ja haasteet.
func _test_plots() -> void:
	Engine.time_scale = 6.0
	# Hirttäjäiset: aika loppuu
	var b := await _open_battle("bandit_camp", "hanging", 51)
	b._rig.focus(Unit.cell_to_world(b._target), true)
	b._fog.hide()
	await _wait(0.4)
	await _shot("120_hirsipuu")
	b.turn_number = 11
	b._start_player_turn()
	_check(b.state == b.State.PLAYER, "vuorolla 12 ehtii vielä")
	b._start_player_turn()
	_check(b.state == b.State.OVER, "vuorolla 13 tuomittu on hirtetty")

	await _posted()

	# Räjäytys: lainattu TNT ja kaksi panosta riittää
	for i in 12:
		var made := Maps.create(["mine", "bandit_camp"][i % 2], 500 + i, {"difficulty": 2, "objective": "demolition"})
		if made.get("supplies", []).size() != 4:
			_check(false, "silta mahtuu kenttään %d" % i)
	b = await _open_battle("mine", "demolition", 52, {"tnt": 0})
	_check(b.player.tnt == 3 and b._marks.size() == 4, "räjäytyksessä saa lainaksi 3 TNT:tä")
	b._rig.focus(Unit.cell_to_world(b._marks[0]) + Vector3(3, 0, 1), true)
	b._fog.hide()
	await _wait(0.4)
	await _shot("121_silta")
	var floors: int = b.grid.floors.size()
	b.player.max_hp = 9999
	b.player.hp = 9999
	for end: Vector3i in [b._marks[0], b._marks[-1]]:
		var pair: Array = b._marks.filter(func(c: Vector3i) -> bool: return c.x == end.x)
		b.explode(Vector3i(end.x, (pair[0].y + pair[1].y) / 2, 0), "tnt", b.player)
	b._check_over()
	_check(b._looted and b.grid.floors.size() <= floors - 21, "kaksi TNT:tä romahduttaa sillan")
	await _wait(0.4)
	await _shot("122_romahti")

	# Riippusillan lankkuihin voi lyödä samoin kuin ampua
	b = await _open_battle("treetops", "kill", 55)
	var planks: Array = b.grid.floors.keys().filter(func(c: Vector3i) -> bool:
		var next := c + Vector3i(1, 0, 0)
		return b.grid.floors.has(next) and b.grid.floors[c].kind == "-" and b.grid.floors[next].kind == "-" and b.grid.is_free(c) and b.grid.is_free(next))
	_check(not planks.is_empty(), "kentällä on riippusilta")
	_place(b, b.player, planks[0])
	b._start_player_turn()
	var plank: Vector3i = planks[0] + Vector3i(1, 0, 0)
	b.weapon = "knife"
	_check(b._aim_info(plank)["ok"], "lankkuun voi tähdätä puukolla")
	var whole: float = b.grid.floors[plank].hp
	await b.try_attack(plank)
	_check(not b.grid.floors.has(plank) or b.grid.floors[plank].hp < whole, "puukko vaurioittaa lankkua")
	# Väijytys
	b = await _open_battle("ranch", "ambush", 53, {"tnt": 0})
	var goal: Vector3i = b._map["ambush"]
	_check(b._waiting.all(func(u: Unit) -> bool: return Combat.distance(u.home, goal) <= 8) and b.grid.routes_to(goal)[b.player.cell] <= 12.0 and Combat.distance(b._entry, b.player.cell) >= 18, "rosvot tulevat kaukaa kentän keskelle")
	_check(b.enemies.is_empty() and b.player.tnt == 0 and b.player.count("trap") == 2 and b.state == b.State.PLAYER and b._arsenal()[-1] == ["8", "trap"], "väijytys alkaa tyhjältä kentältä, ansalankoja 2")
	b._rig.focus(Unit.cell_to_world(b._entry), true)
	b._fog.hide()
	await _wait(0.4)
	await _shot("123_vaijytys")
	b._rig.focus(Unit.cell_to_world(b._map["ambush"]), true)
	b._rig._distance = 26.0
	await _wait(0.8)
	await _shot("105_kohde")
	b._on_command("trap")
	_check(b.weapon == "trap" and "Viritä ansalanka" in b._aim_info(b.grid.nearest_free(b.player.cell + Vector3i(3, 0, 0)))["hint"], "ansalangan voi valita")
	await _wait(0.3)
	await _shot("106_ansalanka")
	await b.try_attack(b.grid.nearest_free(b.player.cell + Vector3i(3, 0, 0)))
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	_check(b.tnt_list.size() == 1 and b.tnt_list[0]["wire"] and b.tnt_list[0]["kind"] == "tnt" and b.player.count("trap") == 1, "lainalanka viritetään ilman perkkiä")
	b.player.tnt = 1
	b.player.actions = 2   # heitot eivät saa päättää vuoroa
	b._refresh_player_view()
	b._on_command("tnt")
	_check(b.weapon == "tnt" and not "ansalanka" in b._aim_info(b.grid.nearest_free(b.player.cell + Vector3i(3, 0, 0)))["hint"], "oma TNT ei ole ansa ilman perkkiä")
	await b.try_attack(b.grid.nearest_free(b.player.cell + Vector3i(-3, 0, 0)))
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	_check(b.tnt_list.size() == 2 and not b.tnt_list[1]["wire"], "oma TNT lentää viiveellä")
	b.tnt_list[1]["node"].queue_free()
	b.tnt_list.remove_at(1)
	for i in 4:
		b.end_turn()
		await _until(func() -> bool: return b.state == b.State.PLAYER and b.turn_number >= i + 2)
	_check(b.turn_number == 5 and b.enemies.size() > 0 and b._waiting.is_empty(), "viholliset saapuvat vuorolla 5")
	var walker: Unit = b.enemies[0]
	var before := Combat.distance(walker.cell, walker.home)
	if not walker.alert:
		await b._patrol()
		_check(Combat.distance(walker.cell, walker.home) < before, "saapuneet kävelevät paikoilleen: %d -> %d" % [before, Combat.distance(walker.cell, walker.home)])

	# Haasteet
	b = await _open_battle("ranch", "kill", 54, {"challenge": "bombs"})
	b._update_goal()
	await _wait(0.2)
	await _shot("124_haaste")
	b.weapon = "tnt"
	await b.try_attack(b.grid.nearest_free(b.player.cell + Vector3i(4, 0, 0)))
	_check(b._challenge_lost, "TNT rikkoo haasteen Ei räjähteitä")
	b = await _open_battle("ranch", "kill", 54, {"challenge": "melee"})
	b._spend_shot(b.player, "revolver", 1, b.enemies[0].cell)
	_check(b._challenge_lost, "laukaus rikkoo lähitaisteluhaasteen")
	b = await _open_battle("ranch", "kill", 54, {"challenge": "quiet"})
	_check(not b._challenge_lost, "haaste on alussa voimassa")
	b._raise_alarm(b.enemies[0])
	_check(b._challenge_lost, "hälytys rikkoo haasteen")
	b = await _open_battle("ranch", "kill", 54, {"challenge": "turns"})
	b.turn_number = 9
	b._start_player_turn()
	_check(not b._challenge_lost, "vuoro 10 käy vielä")
	b._start_player_turn()
	_check(b._challenge_lost, "vuoro 11 rikkoo haasteen")

	# Kohta 106: lainalangat palautetaan, omat TNT:t eivät vähene
	_check([1, 2, 3, 4, 5].map(func(n: int) -> int: return Campaign.traps(n)) == [2, 3, 3, 4, 4], "lankoja pääkallojen mukaan")
	Campaign.start(true, {"first": "Bob", "last": "", "woman": false})
	Campaign.state["tnt"] = 2
	var ambush: Dictionary = Campaign.state["missions"][-1].duplicate(true)
	ambush.merge({"objective": "ambush", "kind": "ranch", "difficulty": 4, "seed": 78, "challenge": "", "weather": "", "hour": 12, "reward": 100}, true)
	_check(not "%" in Campaign.goal_text(ambush) and not "laina" in Campaign.goal_text(ambush), "tehtävän teksti: %s" % Campaign.goal_text(ambush))
	Campaign.travel(ambush)
	Battle.mission = ambush
	change_scene_to_file("res://battle.tscn")
	await process_frame
	await process_frame
	await _until(func() -> bool: return current_scene != null and current_scene.get("state") != null and current_scene.state == current_scene.State.PLAYER)
	b = current_scene
	_check(b.player.count("trap") == 0 and b.player.tnt == 2, "väijytyksessä ei lainata mitään")
	b._finish("win")
	_check(Campaign.number("tnt") == 2 and not Campaign.state.has("trap"), "langat palautetaan")

	# Palkkio ja lainattu TNT seikkailussa
	Campaign.start(true, {"first": "Bob", "last": "", "woman": false})
	Campaign.state["tnt"] = 1
	var mission: Dictionary = Campaign.state["missions"][-1].duplicate(true)
	mission.merge({"objective": "demolition", "kind": "mine", "difficulty": 1, "seed": 77, "challenge": "quiet", "weather": "", "hour": 12, "reward": 100}, true)
	Campaign.travel(mission)
	Battle.mission = mission
	change_scene_to_file("res://battle.tscn")
	await process_frame
	await process_frame
	await _until(func() -> bool: return current_scene != null and current_scene.get("state") != null and current_scene.state == current_scene.State.PLAYER)
	b = current_scene
	_check(b.player.tnt == 1, "räjäytyksessä ei lainata dynamiittia")
	var money := Campaign.number("money")
	var base := Campaign.reward_of(mission)
	b._finish("win")
	_check(Campaign.number("money") - money == base + roundi(base * 0.5) and Campaign.number("tnt") == 1, "haasteesta +50 %%: %d, oma TNT säilyy" % (Campaign.number("money") - money))
	await _wait(0.3)
	await _shot("125_palkkio")


func _test_paths() -> void:
	Campaign.save_path = "user://testi_%d.json" % OS.get_process_id()
	Campaign.grave_path = "user://testihaudat_%d.json" % OS.get_process_id()


## Kohta 82: F8 tallentaa vikaraportin eikä muuta peliä.
func _test_report() -> void:
	_test_paths()
	var tool: Node = root.get_node("BugReport")
	var place := "user://testiviat_%d" % OS.get_process_id()
	tool.folder = place
	var press := func(key: Key, letter := 0) -> void:
		for down: bool in [true, false]:
			var event := InputEventKey.new()
			event.keycode = key
			event.physical_keycode = key
			event.unicode = letter
			event.pressed = down
			Input.parse_input_event(event)
		await process_frame
		await process_frame
	var newest := func() -> Dictionary:
		var list := Array(DirAccess.get_directories_at(place))
		list.sort_custom(func(a: String, b: String) -> bool:   # saman sekunnin raporteilla on pidempi nimi
				var first := a.left(19)
				return first < b.left(19) if first != b.left(19) else a.length() < b.length())
		return {"määrä": list.size(), "nimi": list[-1], "tila": str_to_var(FileAccess.get_file_as_string(place.path_join(list[-1]).path_join("tila.txt")))}

	# Valikko
	change_scene_to_file("res://main.tscn")
	await _wait(0.6)
	await press.call(KEY_F8)
	_check(tool.is_open() and paused, "F8 avaa raportin valikossa ja pysäyttää pelin")
	await _shot("160_valikko")
	await press.call(KEY_ESCAPE)
	_check(not tool.is_open() and not paused and Engine.time_scale == 1.0 and not DirAccess.dir_exists_absolute(place), "Esc peruu, eikä mitään tallennu")

	# Kaupunki ja kartta
	Campaign.start(false, {"first": "Aino", "last": "Salo", "woman": true})
	Campaign.save()
	change_scene_to_file("res://town.tscn")
	await _wait(0.8)
	var before := var_to_str(Campaign.state)
	await press.call(KEY_F8)
	for letter in "wmc äöå":
		await press.call(KEY_W, letter.unicode_at(0))
	_check(tool._words.text == "wmc äöå", "kirjaimet menevät kuvaukseen: %s" % tool._words.text)
	await press.call(KEY_F8)
	_check(tool._words.text == "wmc äöå", "toinen F8 ei tyhjennä kuvausta")
	await _shot("161_kaupunki")
	await press.call(KEY_ENTER)
	var found: Dictionary = newest.call()
	var kept: Dictionary = found["tila"]["seikkailu"]
	var real: Dictionary = tool.plain(Campaign.state)
	for m: Dictionary in kept["missions"] + real["missions"]:   # paikka kartalla pyöristyy tekstissä viimeisestä desimaalista
		m.erase("x")
		m.erase("y")
	_check(found["tila"]["kuvaus"] == "wmc äöå" and found["tila"]["nakyma"].ends_with("town.tscn") and kept == real and var_to_str(Campaign.state) == before, "kaupungin raportissa on seikkailun tila, joka ei muuttunut")
	_check(FileAccess.file_exists(place.path_join(found["nimi"]).path_join(Campaign.save_path.get_file())), "tallennus kopioituu raporttiin")
	await _shot("162_tallennettu")

	# Taistelu: sama jatko raportin kanssa ja ilman
	Engine.time_scale = 8.0
	var ends: Array = []
	for with: bool in [false, true]:
		var b := await _mission("kill", 3, {"seed": 4242})
		b.rng.seed = 77
		b.player.max_hp = 100000
		b.player.hp = 100000
		b._wake_all()
		if with:
			var state_before: int = b.rng.state
			await press.call(KEY_F8)
			await press.call(KEY_ESCAPE)
			_check(b.rng.state == state_before and Engine.time_scale == 8.0, "peruminen ei muuta arvontoja eikä nopeutta")
		for turn in 2:
			b.end_turn()
			if with:
				for i in 3:   # ruutuina, koska vuoron kesto riippuu koneesta
					await process_frame
				_check(b.state == b.State.ENEMY, "vihollisen vuoro on kesken")
				await press.call(KEY_F8)
				var where: Array = b.enemies.map(func(e: Unit) -> Vector3: return e.position)
				for i in 20:
					await process_frame
				_check(where == b.enemies.map(func(e: Unit) -> Vector3: return e.position), "viholliset odottavat kirjoittamisen ajan")
				if turn == 0:
					await _shot("163_vihollisen_vuoro")
				await press.call(KEY_ENTER)
			for i in 6:
				if b.state != b.State.PLAYER:
					await _until(func() -> bool: return b.state == b.State.PLAYER)
		ends.append([b.rng.state, b.player.hp, b.enemies.map(func(e: Unit) -> Array: return [e.cell, e.hp])])
		if with:
			_check(newest.call()["määrä"] == 3, "jokainen raportti saa oman kansion: %d" % newest.call()["määrä"])
			var target: Vector3i = b._reach["cost"].keys().filter(func(c: Vector3i) -> bool: return b.grid.is_free(c))[-1]
			await b.try_move(target)
			var now := Time.get_ticks_usec()
			await press.call(KEY_F8)
			print("MITTA raportti avautui %d ms" % ((Time.get_ticks_usec() - now) / 1000))
			tool._words.text = "x".repeat(1000)
			var frozen := {"seed": b.rng.seed, "state": b.rng.state}   # siirto voi päättää vuoron, joten peli jatkuu heti sulkemisen jälkeen
			await press.call(KEY_ENTER)
			found = newest.call()
			var facts: Dictionary = found["tila"]
			_check(facts["kuvaus"].length() == 1000, "pitkä kuvaus tallentuu")
			_check(facts["taistelu"]["rng"] == frozen and facts["alku"]["rng"].has("state") and facts["alku"]["mission"]["seed"] == 4242 and facts["map_seed"] == 4242, "arvontojen tila ja tehtävä ovat raportissa")
			_check(facts["teot"].map(func(d: Array) -> String: return d[4]) == ["vuoro", "vuoro", "liike"] and facts["teot"][-1][5] == target, "kaikki teot ovat raportissa: %s" % [facts["teot"]])
			_check(facts["hahmot"].size() == 1 + b.enemies.size() + b.friends.size() + b._waiting.size() and facts["hahmot"][0]["cell"] == b.player.cell and facts["hahmot"][1]["perks"] == b.enemies[0].perks, "hahmot ovat raportissa")
			_check(facts["kentta"]["props"].size() == b.grid.props.size() and facts["kentta"]["ladders"] == b.grid.ladders and not facts["loki"].is_empty(), "kenttä ja loki ovat raportissa")
			# Tallennus ei onnistu
			var amount: int = found["määrä"]
			tool.folder = "user://" + Campaign.save_path.get_file() + "/ei"
			await press.call(KEY_F8)
			Engine.print_error_messages = false   # virhe kuuluu asiaan
			await press.call(KEY_ENTER)
			Engine.print_error_messages = true
			_check(not paused and tool._toast.text.contains("epäonnistui") and newest.call()["määrä"] == amount, "epäonnistunut tallennus kerrotaan, ja peli jatkuu")
			tool.folder = place
	_check(ends[0] == ends[1], "taistelu jatkuu samalla tavalla raportin kanssa ja ilman: %s" % [ends])
	print("raportti: ", ProjectSettings.globalize_path(place.path_join(found["nimi"])))
	if not OS.get_cmdline_user_args().has("jata"):
		for name: String in DirAccess.get_directories_at(place):
			for file: String in DirAccess.get_files_at(place.path_join(name)):
				DirAccess.remove_absolute(place.path_join(name).path_join(file))
			DirAccess.remove_absolute(place.path_join(name))
		DirAccess.remove_absolute(place)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Campaign.save_path))


## Kohta 97 oikeassa kentässä: hotellin katolta kyltin takaa voi ampua kadulle ja sieltä takaisin.
func _test_over_the_sign() -> void:
	for number in range(100, 112):
		var b := await _open_battle("ghost_town", "kill", number)
		for sign_at: Vector3i in b.grid.props:
			if b.grid.props[sign_at].kind != "g" or sign_at.z != 2:
				continue
			for d: Vector3i in Combat.ORTHOGONAL:
				var here := sign_at - d
				var street := Vector3i(sign_at.x, sign_at.y, 0) + d * 4
				if not b.grid.floors.has(here) or b.grid.floors.has(sign_at + d) or not b.grid.is_free(here) or not b.grid.in_bounds(street) or not b.grid.is_free(street) or b.grid.floors.has(street - Grid.BELOW):
					continue
				var foe: Unit = b.enemies[0]
				_place(b, b.player, here)
				_place(b, foe, street)
				foe.alert = true
				b._rig.focus(b.player.position, true)
				b._enter_player_state()
				b.weapon = "revolver"
				await _wait(0.5)
				var aim: Dictionary = b._aim_info(street)
				_check(aim["ok"] and foe in aim["targets"], "kyltin yli voi ampua kadulle: %s" % aim["hint"].replace("\n", " | "))
				_check(Combat.can_see(b.grid, street, here) and Combat.cover_for(b.grid, here, street) == b.grid.props[sign_at], "kadulta voi ampua takaisin, kyltti suojaa")
				var under := Vector3i(here.x, here.y, 0)
				_check(b._why_unseen(under) == "Katto on tiellä", "viesti kertoo katon olevan tiellä")
				await _shot("172_kyltin_yli")
				return
	_check(false, "sopivaa kylttiä ei löytynyt")


## Kohta 87: piilotetun kerroksen ruutuja ei piirretä.
func _test_hidden_floors() -> void:
	var b := await _open_battle("ranch", "kill", 52613)
	var roof: Array = b.grid.floors.keys().filter(func(c: Vector3i) -> bool: return c.z == 1 and b.grid.is_free(c) and Maps._roof(b.grid, c).size() > 20)
	for enemy: Unit in b.enemies:
		enemy.alert = false
	_place(b, b.player, roof[roof.size() / 2])
	b._rig.focus(b.player.position, true)
	b._rig._distance = 16.0
	b._roofs = 1
	b._update_roofs()
	b._enter_player_state()
	await _wait(0.5)
	var all: int = b._range_overlay.multimesh.instance_count
	var reach: int = b._reach["cost"].size()
	var low: int = b._reach["cost"].keys().filter(func(c: Vector3i) -> bool: return c.z == 0).size()
	await _shot("170_katto_nakyy")
	b._roofs = 2
	b._update_roofs()
	_check(all == reach - 1 and b._range_overlay.multimesh.instance_count == low and all > low + 5 and b._reach["cost"].size() == reach, "piilotetun katon kävelyaluetta ei näytetä: %d ruutua, piilotettuna %d" % [all, low])
	await _wait(0.3)
	await _shot("171_katto_piilossa")
	b._roofs = 1
	b._update_roofs()
	_check(b._range_overlay.multimesh.instance_count == all, "alue palaa, kun katto näytetään")


## Osa D: prologi alusta loppuun oikeilla toiminnoilla.
func _test_prologue() -> void:
	_test_paths()
	Engine.time_scale = 4.0
	change_scene_to_file("res://main.tscn")
	await _wait(1.0)
	_check(not Campaign.prologue_seen(), "ensimmäinen hahmo ei ole nähnyt prologia")
	var hero := {"first": "Aino", "last": "Salo", "woman": true, "look": Looks.standard(true).merged({"hat": "knalli", "build": "large"}, true)}
	current_scene.name_hero(true)
	await _wait(0.2)
	_check(current_scene.find_children("last", "LineEdit", true, false).size() == 1, "nimi kysytään ennen prologia")
	current_scene.choose_prologue(hero, true)
	await process_frame
	await _until(func() -> bool: return current_scene != null and current_scene.get("state") != null and current_scene.state == current_scene.State.PLAYER)
	var b := current_scene
	_check(b.map_kind == "farm" and b._night and b.enemies.is_empty() and b.player.weapons == ["revolver"] and b.player.tnt == 0, "prologi alkaa yöllä farmilta ilman vihollisia")
	_check(b.player.display_name == "Aino Salo" and b.player._girth.x > 0.0, "prologi pelataan omalla hahmolla")
	_check(not Campaign.has_save(), "seikkailu ei ala ennen prologin loppua")
	await _wait(1.0)
	await _shot("130_prologi")
	var walk := func(to: Vector3i) -> void:
		for i in 12:
			await _until(func() -> bool: return b.state != b.State.BUSY and b.state != b.State.ENEMY)
			if b.state == b.State.OVER or b.player.cell == to:
				return
			var best: Vector3i = b.player.cell
			var routes: Dictionary = b.grid.routes_to(to)
			for c: Vector3i in b._reach["cost"]:
				if routes.has(c) and b.grid.is_free(c) and routes[c] < routes.get(best, INF):
					best = c
			if best == b.player.cell or not await b.try_move(best):
				b.end_turn()
	await walk.call(b._target)
	_check(b._step == 1, "liike opittu: vaihe %d" % b._step)
	await walk.call(b._target)
	_check(b._step == 2 and b.enemies.size() == 1, "suoja opittu, rosvo saapui: vaihe %d" % b._step)
	await _wait(0.6)
	await _shot("131_prologi_rosvo")
	b._hurt(b.player, 500)
	_check(b.player.hp == 1 and b.state != b.State.OVER, "prologissa ei voi kuolla")
	for i in 80:
		await _until(func() -> bool: return b.state == b.State.PLAYER)
		if b._step != 2:
			break
		if i >= 4 and b.player.actions == 2 and Combat.distance(b.player.cell, b.enemies[0].cell) > 2:   # suojassa olevaan osuu kaukaa vain 5 %, joten mennään lähemmäs
			b.weapon = ""
			b._refresh_player_view()
			var closer: Vector3i = b.player.cell
			var ways: Dictionary = b.grid.routes_to(b.enemies[0].cell)
			for c: Vector3i in b._reach["cost"]:
				if ways.has(c) and b.grid.is_free(c) and ways[c] < ways.get(closer, INF):
					closer = c
			if closer != b.player.cell:
				await b.try_move(closer)
				await _until(func() -> bool: return b.state == b.State.PLAYER)
				if b._step != 2:
					break
		b.weapon = "revolver"
		var foe: Unit = b.enemies[0]
		if b.player.actions <= 0 or not b._aim_info(foe.cell)["ok"]:
			if b.player.actions > 0:   # tyhjä ase ladataan, vaikka rosvo näkyisi
				await b._on_command("reload")
				await _until(func() -> bool: return b.state == b.State.PLAYER)
			var hidden: bool = not b._aim_info(foe.cell)["ok"]
			b.weapon = ""
			b._refresh_player_view()
			var near: Vector3i = b.player.cell   # näkymättömiin jäänyttä rosvoa mennään vastaan
			var routes: Dictionary = b.grid.routes_to(foe.cell)
			for c: Vector3i in b._reach["cost"]:
				if routes.has(c) and b.grid.is_free(c) and routes[c] < routes.get(near, INF):
					near = c
			if b.player.actions > 0 and near != b.player.cell and hidden:
				await b.try_move(near)
				await _until(func() -> bool: return b.state == b.State.PLAYER)
			b.end_turn()
		else:
			await b.try_attack(foe.cell)
	_check(b._step == 3 and b.player.tnt == 3, "ampuminen opittu, TNT:t lainassa: vaihe %d, HP %d" % [b._step, b.player.hp])
	await walk.call(Vector3i(28, 11, 0))
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	await _shot("132_prologi_vaja")
	b.weapon = "tnt"
	if b.player.actions <= 0:
		b.end_turn()
		await _until(func() -> bool: return b.state == b.State.PLAYER)
		b.weapon = "tnt"
	_check(b._aim_info(Vector3i(28, 9, 0))["ok"], "TNT ylettyy vajan seinälle: %s" % b._aim_info(Vector3i(28, 9, 0))["hint"])
	var thrown: bool = await b.try_attack(Vector3i(28, 9, 0))
	_check(thrown and (b.tnt_list.size() == 1 or b._step == 4), "TNT lähti: %s, tila %d, ase %s, toimintoja %d, lista %s, pelaaja %s" % [thrown, b.state, b.weapon, b.player.actions, b.tnt_list.map(func(t: Dictionary) -> Array: return [t["cell"], t["turns"]]), b.player.cell])
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	b.end_turn()
	await _until(func() -> bool: return b.state == b.State.PLAYER and b.tnt_list.is_empty())
	_check(b._step == 4, "TNT avasi seinän: vaihe %d, vuoro %d, seinät %s, reitti %s" % [b._step, b.turn_number, range(26, 31).map(func(x: int) -> bool: return b.grid.props.has(Vector3i(x, 8, 0))), b.grid.routes_to(b._target).has(b.player.cell)])
	await walk.call(Vector3i(28, 7, 0))
	_check(b.state == b.State.OVER, "kultakala löytyi")
	await _until(func() -> bool: return not b._fog.visible)
	Engine.time_scale = 1.0
	await _wait(1.8)
	await _shot("133_siluetit")
	Engine.time_scale = 4.0
	await _wait(4.0)
	await _shot("134_prologin_loppu")
	_check(Campaign.prologue_seen(), "prologi on nähty")
	var last_button: Button = b.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.text == "Lähde kostamaan")[0]
	last_button.pressed.emit()
	await _wait(1.0)
	_check(current_scene.scene_file_path.ends_with("town.tscn") and current_scene._player.display_name == "Aino Salo" and Campaign.state["ironman"], "loppunappi vie omalla hahmolla kaupunkiin")
	# Vika 28: prologin asetukset eivät jää päälle seikkailun tehtäviin
	_check(Battle.practice.get("plain", false), "prologin asetukset ovat yhä muistissa")
	b = await _mission("kill", 4, {"seed": 4242, "named": true})
	_check(b._named != null and not b._named_foe.is_empty() and b.enemies.any(func(e: Unit) -> bool: return not e.perks.is_empty()) and not b.enemies.all(func(e: Unit) -> bool: return e.alert), "prologin jälkeen vihollisilla on perkit eivätkä ne ole valmiiksi hälytettyjä")
	Battle.mission = {}
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Campaign.save_path))
	Campaign.draft = hero
	# Kesken jäänyt prologi: hahmo on valmiina, kun aloittaa uudelleen
	change_scene_to_file("res://main.tscn")
	await _wait(1.0)
	current_scene.name_hero(true)
	await _wait(0.2)
	_check(current_scene.find_children("first", "LineEdit", true, false)[-1].text == "Aino" and Campaign.draft["look"]["hat"] == "knalli", "keskeytetty prologi ei hukkaa hahmoa")
	current_scene.choose_prologue(hero, true)
	await _wait(0.2)
	await _shot("135_ohitus")
	_check(current_scene.scene_file_path.ends_with("main.tscn"), "seuraava hahmo voi ohittaa prologin")
	current_scene.begin(hero, true)
	await _wait(1.0)
	_check(current_scene.scene_file_path.ends_with("town.tscn") and Campaign.state["person"]["look"]["build"] == "large" and Campaign.draft.is_empty(), "ohitus vie suoraan kaupunkiin")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Campaign.prologue_path()))


## Osa D: oma farmi, kaupungin muisti, jengin väijytys ja viimeinen laukaus.
## Vihollinen junan päälle haluttuun ruutuun, muut kauas sivuun.
func _one_foe(b: Node, c: Vector3i) -> Unit:
	var foe: Unit = b.enemies[0]
	_place(b, foe, c)
	return foe


func _test_train() -> void:
	_test_paths()
	var made := 0
	var most := 0
	for seed_value in range(1, 51):
		var map := Maps.create("train", seed_value, {"objective": "train", "difficulty": 1 + seed_value % 5})
		made += int(map.has("train"))
		most = maxi(most, map.get("attempts", 99))
	var lost := 0
	for i in 300:
		var map := Maps.create("train", 1000 + i, {"objective": "train", "difficulty": 1 + i % 5})
		var g := Grid.new()
		var spawns := Maps.fill(map, g)
		var cost := g.routes_to(map["train"]["start"])
		lost += int(spawns.any(func(s: Array) -> bool: return not g.standable(s[1]) or s[1].z < 0 or not cost.has(s[1])))
	_check(lost == 0, "kaikki junan viholliset seisovat junassa, ja heidän luokseen pääsee: %d vikaa" % lost)
	_check(made == 50, "juna syntyy joka siemenluvulla: %d / 50, enintään %d yritystä" % [made, most])
	Engine.time_scale = 4.0
	Rules.section("injury")["chance"] = 0.0
	Rules.section("injury")["limb_chance"] = 0.0
	var b: Node = await _open_battle("train", "train", 7, {"difficulty": 3, "tnt": 3})
	b.rng.seed = 5
	var info: Dictionary = b._map["train"]
	var mid: int = info["mid"]
	_check(b._safe != b.NO_CELL and b._safe.x > info["gaps"][-1], "kassakaappi on viimeisessä vaunussa")
	_check(not b.grid.standable(Vector3i(8, mid - 5, 0)) and b.grid.standable(Vector3i(8, mid, 0)) and not b.grid.is_free(Vector3i(8, mid - 5, -1)), "junan vieressä ei ole lattiaa")
	_check(b.grid.flood(b.player.cell, 999.0, true, true)["cost"].keys().all(func(c: Vector3i) -> bool: return c.z >= 0 and (c.z > 0 or b.grid.deck.has(Vector2i(c.x, c.y)))), "reitit pysyvät junassa")
	await _shot("150_juna")
	b._rig._distance = 24.0
	b._rig.focus(Vector3(30, 0, mid))
	await _wait(1.5)
	await _shot("151_juna_kaukaa")
	b._rig.focus(Vector3(b.grid.size.x - 2, 0, mid))
	await _wait(1.5)
	await _shot("152_veturi")

	# Työntö katolta: vihollinen karkaa, ei tappoa
	var before: int = b.enemies.size()
	_place(b, b.player, Vector3i(8, mid - 2, 1))
	var foe := _one_foe(b, Vector3i(8, mid - 3, 1))
	_check(b._shoves_off(foe, 1) and b._shove_note(foe, 1) != "", "putoamisesta varoitetaan ennen iskua")
	b._push(foe, b.player.cell, 2)
	_check(b.enemies.size() == before - 1 and b._kills == 0 and foe.hp == 0 and b._bags.is_empty() and b.state != b.State.OVER, "pudonnut vihollinen karkaa ilman tappoa ja saalista")
	_check(b._can_lie(), "katolla pääsee maihin ilman perkkiä")

	# Katon läpi putoaminen ei ole junasta putoaminen
	foe = _one_foe(b, Vector3i(10, mid, 1))
	b._shed(b.grid.floors[foe.cell])
	b.grid.floors.erase(foe.cell)
	b._settle()
	_check(foe.cell.z == 0 and foe in b.enemies, "katon läpi pudotaan vaunuun")

	# Tunneli
	Rules.section("train")["duck"] = 0.0
	_place(b, foe, Vector3i(12, mid, 1))
	b.player.set_prone(true)
	b.turn_number = 5
	_check(b._tunnel_due(), "ensimmäinen varoitus vuorolla 5")
	var plan := [b._tunnel_at(5)]
	var gaps_ok: bool = plan[0] in [2, 3]
	b._tunnel_at(200)
	for i in b._tunnels.size() - 1:
		gaps_ok = gaps_ok and b._tunnels[i + 1][1] in [2, 3] and b._tunnels[i + 1][0] - (b._tunnels[i][0] + b._tunnels[i][1] + 1) >= 4
	_check(gaps_ok and b._tunnels.size() > 15, "tunneli kestää 2-3 vuoroa, väliä vähintään 4: %s" % [b._tunnels.slice(0, 4)])
	var day_view: int = EnemyAI.view
	await b._enter_tunnel()
	await _wait(1.5)
	_check(b._tunnel == plan[0] and not b._night and EnemyAI.view == 8 and day_view == 12 and EnemyAI.lit.size() > 20, "tunnelissa näkee 8 ruutua, valaistuja ruutuja %d" % EnemyAI.lit.size())
	_check(b._hud.dial.dark, "kompassi on musta tunnelissa")
	b._enter_player_state()
	await _shot("153_tunneli")
	b.player.actions = 2
	_check(not await b.try_prone() and b.player.prone, "tunnelissa katolla ei pääse ylös")
	b._find_reach()
	_check(b._reach["cost"].keys().all(func(c: Vector3i) -> bool: return c == b.player.cell or c.z == 0), "katolla ei liikuta")
	var foot: Vector3i = b.grid.ladders.keys().filter(func(c: Vector3i) -> bool: return b.grid.is_free(c) and b.grid.is_free(b.grid.ladders[c]))[0]
	var roof: Vector3i = b.player.cell
	_check(not b.grid.flood(foot, 99.0)["cost"].keys().any(func(c: Vector3i) -> bool: return c.z > 0), "katolle ei kiivetä tunnelissa")
	_place(b, b.player, b.grid.ladders[foot])
	b._enter_player_state()
	_check(b._reach["cost"].has(foot), "viereisiä tikkaita pääsee alas")
	b.try_move(foot)
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	_check(b.player.cell == foot and not b.player.prone, "alhaalla noustaan seisomaan")
	b._rig.focus(Vector3(foot.x + 6, 0, mid), true)
	b._rig._distance = 24.0
	await _wait(1.5)
	await _shot("153b_tunneli_kaukaa")
	await b._leave_tunnel()
	_check(not b._hud.dial.dark, "kompassi palaa tunnelin jälkeen")
	_check(EnemyAI.view == 12 and EnemyAI.lit.is_empty() and not b.grid.capped, "näkö palautuu heti tunnelin jälkeen")
	await _wait(1.5)
	await _shot("153c_ulkona")
	_place(b, b.player, roof)
	_check(foe.hp == 0 and b.state != b.State.OVER and b.player.cell.z == 1, "tunneli pudottaa seisovan, ei makaavaa")
	Rules.section("train")["duck"] = 0.75
	b.player.set_prone(false)
	b.turn_number = 6

	# Vaunun irrotus
	var gap: int = info["gaps"][0]
	_place(b, b.player, Vector3i(gap + 1, mid, 0))
	var pal: Unit = b._add_friend("companion", Vector3i(gap - 3, mid, 0), Looks.marked("deputy", Looks.known("Amos Lehto")))
	b.player.actions = 2
	b._enter_player_state()
	_check(b._action_here() == "uncouple", "kytkimen voi irrottaa vierestä")
	b.act()
	await _wait(0.1)
	_check(b._start == Vector3i(gap + 1, mid, 0) and not b.grid.standable(Vector3i(gap, mid, 0)) and not pal in b.friends and b.state != b.State.OVER, "takavaunut irtoavat, peräpaikka siirtyy")
	_check(not b._is_exit(b.player.cell), "hevonen ehtii uuteen perään vasta myöhemmin")
	await _wait(0.6)
	await _shot("154_irrotus")
	b.turn_number = 9
	_check(b._is_exit(b.player.cell), "sitten perältä pääsee pois")
	b.turn_number = 6
	gap = info["gaps"][1]
	_place(b, b.player, Vector3i(gap + 5, mid, 0))
	b.explode(Vector3i(gap, mid, 0))
	_check(not b.grid.deck.has(Vector2i(gap, mid)) and b.grid.deck.has(Vector2i(gap + 1, mid)) and b.state != b.State.OVER, "TNT katkaisee kytkimen")
	_check(b.grid.props.has(b._safe), "kassakaapin vaunu pysyy junassa")

	var rear: Vector3i = b._start
	b._detach(info["gaps"][0])
	_check(b._start == rear, "jo irronnut kytkin ei siirrä peräpaikkaa")

	# Pelaaja putoaa: epäonnistuminen mutta hengissä
	_place(b, b.player, Vector3i(gap + 1, mid, 1) if b.grid.floors.has(Vector3i(gap + 1, mid, 1)) else Vector3i(gap + 1, mid, 0))
	b._off_train(b.player, "putosi junasta")
	_check(b.state == b.State.OVER and b.player.hp > 0 and b._fail_title == "Putosit junasta", "putoaminen epäonnistaa tehtävän, hahmo jää henkiin")
	await _wait(0.6)
	await _shot("155_putosit")

	# Vika 29: katolta pääsee lähtöpaikalle, vaikka tikkaiden viereinen kytkin irtoaa
	b = await _open_battle("train", "train", 54797, {"difficulty": 1})
	_place(b, b.player, Vector3i(44, 9, 1))
	b._detach(42)
	_check(b.grid.flood(Vector3i(45, 8, 1), INF, true)["cost"].has(b._start), "katolta pääsee alas etummaisen kytkimen irrottua")
	for enemy: Unit in b.enemies:
		_place(b, enemy, b.grid.nearest_free(Vector3i(54, 7, 0)))
	b.player.actions = 2
	b._enter_player_state()
	b._rig._yaw = deg_to_rad(-60.0)
	b._rig.focus(Vector3(43, 0, 9), true)
	b._rig._distance = 11.0
	Engine.time_scale = 1.0
	b.try_move(b._start)
	await _until(func() -> bool: return b.player.position.x < 43.0 and b.player.position.y < 1.6)
	_check(absf(b.player.position.z - 9.5) < 0.1 and b.player.position.x < 43.0, "tikkaita kiivetään vaunun päädyssä, ei katon läpi: %s" % b.player.position)
	await _shot("156_tikkaat")
	Engine.time_scale = 4.0
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	_check(b.player.cell == b._start, "pelaaja kiipeää alas päädyn tikkaita: %s" % b.player.cell)
	await _wait(0.5)
	await _shot("157_alhaalla")

	# Koko ryöstö: kaappi auki, saalis ja paluu perään
	b = await _open_battle("train", "train", 12, {"difficulty": 3, "setting": "normal", "named": true})
	b.player.max_hp = 100000
	b.player.hp = 100000
	b._named.hp = 20
	for i in 20:
		if b._named_left:
			break
		b._named.start_turn()
		await b._slip_away(b._named)
	_check(b._named_left and not b._named in b.enemies and b.state != b.State.OVER, "nimetty hyppää junasta ja karkaa")
	b = await _open_battle("train", "train", 12, {"difficulty": 1, "setting": "normal"})
	for enemy: Unit in b.enemies.duplicate():
		b._off_train(enemy, "putosi junasta")
	_check(b._has_code, "koodin kantajan putoaminen ei jumita tehtävää")
	_place(b, b.player, b._safe + Vector3i(-1, 0, 0))
	b._enter_player_state()
	b.act()
	await _wait(0.6)
	_place(b, b.player, b._start)
	b._check_over()
	await _go_home(b)
	_check(b._looted and b.state == b.State.OVER, "saalis junan perään voittaa")


## Kohta 70: ironmanissa kesken jätetty taistelu on pako.
## Kerää virheet, jotka peli muuten vain kirjoittaisi lokiin.
class Faults extends Logger:
	var found: Array[String] = []
	var lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor: bool, _type: int, _traces: Array[ScriptBacktrace]) -> void:
		lock.lock()
		found.append("%s:%d %s %s %s" % [file.get_file(), line, function, code, rationale])
		lock.unlock()


## Kohta 158: Esc avaa asetukset taistelussa, kaupungissa ja hautausmaalla, ja peli pysähtyy.
func _test_esc() -> void:
	_test_paths()
	Engine.time_scale = 2.0
	var faults := Faults.new()
	OS.add_logger(faults)
	var press := func(key: Key) -> void:
		_key(key)
		for i in 3:
			await process_frame
	var menu := func() -> Node:
		for child in current_scene.get_children():
			if child is PauseMenu and not child.is_queued_for_deletion():
				return child
		return null
	var knob := func(words: String) -> Button:
		for one: Button in menu.call()._panel.find_children("*", "Button", true, false):
			if one.text == words:
				return one
		return null
	Campaign.start(false, {"first": "Bob", "last": "", "woman": false})
	var b := await _mission("kill", 2)
	b.player.max_hp = 9999
	b.player.hp = 9999

	# Oma vuoro: valinta säilyy, näppäimet eivät mene läpi
	b._on_command("revolver")
	var chosen: String = b.weapon
	await press.call(KEY_ESCAPE)
	_check(menu.call() != null and paused and Engine.time_scale == 0.0 and b.weapon == chosen and chosen != "", "Esc avaa valikon eikä peru valintaa")
	_check(["Jatka", "Näppäimet", "Päävalikko"].all(func(words: String) -> bool: return knob.call(words) != null), "valikon napit")
	await _shot("158_taistelu")
	await press.call(KEY_SPACE)
	await press.call(KEY_R)
	_check(b.state == b.State.PLAYER and paused, "näppäimet eivät mene valikon läpi")
	knob.call("Näppäimet").pressed.emit()
	await press.call(KEY_ESCAPE)
	_check(menu.call() != null and paused and knob.call("Jatka") != null, "näppäinohjeesta palataan valikkoon")

	# Kieli vaihtuu myös takana
	Lang.switch()
	menu.call()._translated.call()
	menu.call().show_main()
	await process_frame
	_check(b._hud._turn.text == "Turn 1: you" and knob.call("Continue") != null, "kieli vaihtuu heti: %s" % b._hud._turn.text)
	await _shot("158_englanti")
	Lang.use("fi", false)
	menu.call()._translated.call()
	menu.call().show_main()

	# Vikaraportti valikon päällä ei jatka peliä
	await press.call(KEY_F8)
	var tool: Node = root.get_node("BugReport")
	_check(tool.is_open(), "F8 toimii valikossa")
	await press.call(KEY_ESCAPE)
	_check(not tool.is_open() and menu.call() != null and paused and Engine.time_scale == 0.0, "raportin Esc jättää valikon auki")
	await press.call(KEY_ESCAPE)
	_check(menu.call() == null and not paused and Engine.time_scale == 2.0 and b.weapon == chosen, "toinen Esc jatkaa peliä")

	# Avoin ikkuna suljetaan ensin
	b.show_info(b.enemies[0])
	await press.call(KEY_ESCAPE)
	_check(b._hud._choice == null and menu.call() == null, "Esc sulkee ensin ikkunan")
	b._hud.toggle_help()
	await press.call(KEY_ESCAPE)
	_check(not b._hud.help_open() and menu.call() == null, "Esc sulkee ensin ohjeen")
	b._on_command("cancel")
	_check(b.weapon == "", "oikea hiiri peruu valinnan")

	# Vihollisen vuoro: mikään ei liiku valikon aikana, ja vuoro loppuu sen jälkeen
	b._wake_all()
	for round in 3:
		b.end_turn()
		for i in 4 + round * 25:
			await process_frame
		if b.state != b.State.ENEMY:
			continue
		await press.call(KEY_ESCAPE)
		var now := func() -> Array: return [b.state, b.turn_number, b.player.hp, b.rng.state] + b.enemies.map(func(e: Unit) -> Array: return [e.cell, e.position, e.hp, e.actions])
		var before: Array = now.call()
		await create_timer(0.7, true, false, true).timeout
		_check(menu.call() != null and now.call() == before, "vihollisen vuoro pysähtyy (%d)" % round)
		await press.call(KEY_ESCAPE)
		await _until(func() -> bool: return b.state != b.State.ENEMY)
		_check(b.state == b.State.PLAYER and not paused, "vuoro jatkuu loppuun (%d)" % round)

	# Poistuminen kesken vihollisen vuoron
	b.end_turn()
	await process_frame
	await press.call(KEY_ESCAPE)
	knob.call("Päävalikko").pressed.emit()
	await _wait(0.8)
	_check(current_scene.scene_file_path == "res://main.tscn" and not paused and Engine.time_scale == 2.0, "poistuminen kesken vuoron")

	# Vika 57: kieli vaihtuu kaikissa teksteissä vihollisen vuorolla ja loppuruudussa
	var turn_to := func(id: String) -> void:
		Lang.use(id, false)
		menu.call()._translated.call()
		menu.call().show_main()
		await process_frame
		await process_frame
	Campaign.start(false, {"first": "Bob", "last": "", "woman": false})
	b = await _mission("kill", 2, {"place": "Susilaakso"})
	var texts := func() -> Array: return b._hud._root.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.is_visible_in_tree() and not l.is_queued_for_deletion()).map(func(l: Label) -> String: return l.text) + b._hud._root.find_children("*", "Button", true, false).filter(func(k: Button) -> bool: return k.is_visible_in_tree()).map(func(k: Button) -> String: return k.text)
	b.player.max_hp = 9999
	b.player.hp = 9999
	b._wake_all()
	b.end_turn()
	await process_frame
	await press.call(KEY_ESCAPE)
	await turn_to.call("en")
	var seen: String = "\n".join(texts.call())
	_check(b.state == b.State.ENEMY and "Turn 1: bandits" in seen and "Bandits left" in seen and Lang.t("Susilaakso") in seen and not "Susilaakso" in seen and not "Lataa" in seen, "vihollisen vuorolla kaikki on englanniksi: %s" % seen)
	await turn_to.call("fi")
	seen = "\n".join(texts.call())
	_check("Vuoro 1: rosvot" in seen and "Rosvoja jäljellä" in seen and "Susilaakso" in seen and "Lataa" in seen, "ja takaisin suomeksi: %s" % seen)
	await press.call(KEY_ESCAPE)
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	b.player.last_breath_used = true
	b._hurt(b.player, 99999)
	b._check_over()
	await _until(func() -> bool: return b._hud._end != null)
	await press.call(KEY_ESCAPE)
	await turn_to.call("en")
	seen = "\n".join(texts.call())
	_check(Lang.t("Kuolit") in seen and Lang.t("Lataa tallennus") in seen and Lang.t("Hautaa hahmo") in seen and not "Kuolit" in seen and not "Lataa" in seen and not "Hautaa" in seen, "loppuruutu on englanniksi: %s" % seen)
	menu.call().close()
	await _wait(0.2)
	await _shot("158_loppu_en")
	await press.call(KEY_ESCAPE)
	await turn_to.call("fi")
	await press.call(KEY_ESCAPE)
	_check("Lataa tallennus" in "\n".join(texts.call()), "loppuruutu palaa suomeksi")

	# Vika 58: yhdistetyt rivit, napit ja kyltit vaihtuvat kumpaankin suuntaan
	Campaign.start(false, {"first": "Bob", "last": "", "woman": false})
	b = await _mission("supplies", 1, {"place": "Susilaakso", "kind": "bandit_camp"})
	var all_texts := func() -> Array: return b._hud._root.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text) + b._hud._buttons.values().map(func(k: Button) -> String: return k.text) + b.find_children("*", "Label3D", true, false).map(func(l: Label3D) -> String: return l.text)
	b.player.effects["parry"] = 1.0
	b.player.effects["sneak"] = 1.0
	b.player.parry_on = true
	var foe: Unit = b.enemies[0]
	foe.max_hp = 99999
	foe.hp = 99999
	var shot := {"dice": 1, "total": 3, "crit": 1.0}
	b._hud._lines.clear()
	b._land(b.player, foe, "revolver", shot, b._stats(b.player, "revolver", foe, "", 0), Lang.f("%s: d20 %s %+d = %d, ", [b.player.display_name, "12", 3, 15]), true)
	b._hud.add_log(Lang.join("", [Lang.f("%s: d20 %s %+d = %d, ", [foe.display_name, "2", 3, 5]), "huti"]))
	b._hud.add_log(Lang.f("%s %s", [foe.display_name, Lang.t("jäi irronneeseen vaunuun")]))
	b._refresh_player_view()
	await press.call(KEY_ESCAPE)
	await turn_to.call("fi")
	var finnish: String = "\n".join(all_texts.call())
	for word: String in ["Tarvikkeet", "vauriota", "KRIITTINEN", "huti", "irronneeseen", "Torjunta päällä", "Hiivi: pois"]:
		_check(word in finnish, "suomeksi näkyy %s" % word)
	var first := ""
	for lap in 3:
		await turn_to.call("en")
		var english: String = "\n".join(all_texts.call())
		if lap == 0:
			first = english
			for word: String in ["Supplies", "damage", "CRIT", "miss", "detached carriage"]:
				_check(word in english, "englanniksi näkyy %s" % word)
			for word: String in ["Tarvikkeet", "vauriota", "KRIITTINEN", "huti", "vaunuun", "Torjunta", "Hiivi", "päällä", "Rosvo"]:
				_check(not word in english, "englannissa ei ole sanaa %s: %s" % [word, english])
		_check(english == first, "englanti on sama joka kerta: %s" % english)
		await turn_to.call("fi")
		var back: String = "\n".join(all_texts.call())
		_check(back == finnish, "suomi palaa samaksi: %s / %s" % [back, finnish])
	await press.call(KEY_ESCAPE)
	# Kaupungin monirivinen ilmoitus
	Campaign.state["mission"] = {}
	Campaign.tell("Sheriffiltä loppuivat naulat.")
	Campaign.tell("Sheriffiltä loppuivat naulat.")
	change_scene_to_file("res://town.tscn")
	await _until(func() -> bool: return current_scene != null and current_scene.has_method("go_to"))
	await _until(func() -> bool: return "naulat" in current_scene._message.text)
	var told: String = current_scene._message.text
	Lang.use("en", false)
	current_scene._translate()
	_check("\n" in told and not "naulat" in current_scene._message.text and current_scene._message.text.count("\n") == told.count("\n"), "ilmoitus on englanniksi: %s" % current_scene._message.text)
	Lang.use("fi", false)
	current_scene._translate()
	_check(current_scene._message.text == told, "ilmoitus palaa suomeksi")

	# Yksi elämä: kysytään ensin
	Campaign.start(true, {"first": "Bob", "last": "", "woman": false})
	b = await _mission("kill", 1)
	await press.call(KEY_ESCAPE)
	knob.call("Päävalikko").pressed.emit()
	await process_frame
	_check(current_scene == b and paused and knob.call("Jätä taistelu") != null and not Campaign.state["mission"].is_empty(), "yhden elämän pelissä kysytään ensin")
	await _shot("158_kysymys")
	await press.call(KEY_ESCAPE)
	_check(knob.call("Jatka") != null and not Campaign.state["mission"].is_empty(), "kysymyksen voi perua")
	knob.call("Päävalikko").pressed.emit()
	await process_frame
	knob.call("Jätä taistelu").pressed.emit()
	await _wait(0.8)
	_check(current_scene.scene_file_path == "res://main.tscn" and Campaign.state["hp"] == 1 and Campaign.state["mission"].is_empty(), "jätetty taistelu on pako")

	# Kaupunki: ikkuna sulkeutuu ensin
	Campaign.start(false, {"first": "Bob", "last": "", "woman": false})
	Campaign.state["town_seen"] = true
	Campaign.save()
	change_scene_to_file("res://town.tscn")
	await _wait(1.0)
	var town: Node = current_scene
	for id: String in ["saloon", "store", "doctor", "guns", "smith", "map", "board", "book"]:
		town.open(id)
		await process_frame
		await press.call(KEY_ESCAPE)
		_check(town._panel == null and menu.call() == null and not paused, "Esc sulkee ensin: %s" % id)
	await press.call(KEY_ESCAPE)
	_check(menu.call() != null and paused and knob.call("Tallenna ja lopeta") != null, "Esc avaa valikon kaupungissa")
	await _shot("158_kaupunki")
	knob.call("Tallenna ja lopeta").pressed.emit()
	await _wait(0.8)
	_check(current_scene.scene_file_path == "res://main.tscn" and not paused and Campaign.has_save(), "kaupungista valikkoon")

	# Hautausmaa
	change_scene_to_file("res://graveyard.tscn")
	await _wait(0.8)
	await press.call(KEY_ESCAPE)
	_check(menu.call() != null and paused, "Esc avaa valikon hautausmaalla")
	await _shot("158_hautausmaa")
	await press.call(KEY_ESCAPE)
	_check(menu.call() == null and not paused, "hautausmaa jatkuu")
	OS.remove_logger(faults)
	_check(faults.found.is_empty(), "ei virheitä: %s" % [faults.found])


## Vika 55: F10 vihollisen vuorolla tai kesken teon ei jätä virheitä eikä jatka taistelua taustalla.
func _test_quit() -> void:
	Engine.time_scale = 2.0
	var faults := Faults.new()
	OS.add_logger(faults)
	var luck := RandomNumberGenerator.new()
	luck.seed = 55
	var bad := {}
	var went_on := 0
	var caught := {}
	for i in 60:
		var b: Node = await _open_battle(["ranch", "ghost_town"][i / 2 % 2], "kill", 200 + i)
		var what: String = ["vuoro", "laukaus", "liike", "vuoro", "tnt", "puukko"][i % 6]
		b._wake_all()
		if what in ["laukaus", "puukko", "tnt"]:
			var foe: Unit = b.enemies[0]
			for way: Vector3i in Grid.DIRS:
				var at: Vector3i = b.player.cell + way * 2
				if b.grid.in_bounds(at) and b.grid.is_free(at) and Combat.can_see(b.grid, b.player.cell, at):
					_place(b, foe, at)
					break
			b._spot()
			match what:
				"laukaus": b._fire_gun(b.player, foe, "revolver")
				"puukko": b._throw_knife(b.player, foe)
				"tnt": b._throw_item(b.player, foe.cell, "tnt", 1)
		elif what == "liike":
			var reach: Dictionary = b.grid.flood(b.player.cell, b.player.move_range)
			var far: Vector3i = reach["cost"].keys().reduce(func(x: Vector3i, y: Vector3i) -> Vector3i: return x if reach["cost"][x] >= reach["cost"][y] else y)
			b._move_unit(b.player, Grid.path_to(reach, far), 1)
		else:
			b.end_turn()
		for n in luck.randi_range(0, 40 if what != "vuoro" else 150):
			await process_frame
		if b.state == b.State.OVER:
			continue
		caught[what] = caught.get(what, 0) + 1
		faults.found.clear()
		if i % 2 == 0:
			var key := InputEventKey.new()
			key.keycode = KEY_F10
			key.physical_keycode = KEY_F10
			key.pressed = true
			Input.parse_input_event(key)
		else:
			b._leave()
		var log_size := -1
		while is_instance_valid(b):
			if not b.is_inside_tree():
				var now: int = b.deeds.size() + b.turn_number * 1000 + b.player.hp + b.enemies.reduce(func(sum: int, x: Unit) -> int: return sum + x.hp + x.actions * 100 + x.cell.x * 7 + x.cell.y * 13, 0)
				if log_size >= 0 and now != log_size:
					went_on += 1
				log_size = now
			await process_frame
		await _wait(0.6)
		for text in faults.found:
			bad[text] = bad.get(text, 0) + 1
	# Heti poistumisen jälkeen: kesken ollut odotus ei palaa eikä piilossa kulkeva jatka
	var left: Node = await _open_battle("ranch", "kill", 7)
	var back := [0]
	faults.found.clear()
	left._leave()
	_check(not left.is_inside_tree(), "taistelu poistuu heti")
	var path: Array[Vector3i] = [left.enemies[0].cell]
	var probe := func(call: Callable) -> void:
		await call.call()
		back[0] += 1
	probe.call(left._walk.bind(left.enemies[0], path))
	probe.call(left._pause.bind(0.0))
	probe.call(left.player.draw.bind("revolver"))
	await _wait(0.5)
	for text in faults.found:
		bad["suora: " + text] = 1
	_check(back[0] == 0, "poistuttu taistelu ei jatku (%d)" % back[0])
	OS.remove_logger(faults)
	for text: String in bad:
		print("F10: %d x %s" % [bad[text], text])
	print("F10 kesken: ", caught)
	_check(bad.is_empty() and went_on == 0, "F10 kesken teon ei jätä virheitä (%d erilaista, jatkui %d)" % [bad.size(), went_on])
	_check(caught.size() == 5, "kaikki teot keskeytettiin")


func _test_leave() -> void:
	_test_paths()
	Engine.time_scale = 4.0
	var go := func(ironman: bool) -> Node:
		Campaign.start(ironman, {"first": "Bob", "last": "", "woman": false})
		Campaign.state["hp"] = 80
		Battle.mission = Campaign.travel(Campaign.state["missions"][-1])
		change_scene_to_file("res://battle.tscn")
		await process_frame
		await _until(func() -> bool: return current_scene != null and current_scene.get("state") != null and current_scene.state == current_scene.State.PLAYER)
		return current_scene
	var is_town := func() -> bool: return current_scene != null and current_scene.scene_file_path == "res://town.tscn"
	var labels := func() -> Array: return current_scene.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)

	# F10 kysyy ensin, ja kysymyksen voi perua
	var b: Node = await go.call(true)
	b._kills = 5
	b.loot = {"iron": 3}
	b._leave()
	_check(current_scene == b and b._hud._choice != null and not Campaign.state["mission"].is_empty(), "F10 kysyy ironmanissa ensin")
	await _wait(0.4)
	await _shot("171_jata")
	b._hud.close_choice()
	_check(b.state == b.State.PLAYER and not Campaign.state["mission"].is_empty(), "kysymyksen voi perua")
	b._leave()
	b._hud._choice.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.text == "Jätä taistelu")[0].pressed.emit()
	await _wait(0.6)
	var s := Campaign.state
	_check(current_scene.scene_file_path == "res://main.tscn" and s["mission"].is_empty() and s["hp"] == 1 and s["injuries"].size() == 1 and s["kills"] == 0 and s["xp"] == 0 and s["iron"] == 0 and s["money"] == 60, "pako: 1 HP, yksi vamma, ei palkkiota")
	current_scene.resume()
	await _until(is_town)
	await _wait(0.4)
	_check(labels.call().any(func(t: String) -> bool: return t.begins_with("Jätit taistelun kesken")) and not Campaign.state.has("notice") and Campaign.state["injuries"].size() == 1, "kaupunki kertoo paosta, rangaistus tulee vain kerran")
	await _shot("172_pako_kaupunki")

	# Peli suljettiin kesken: rangaistus tulee, kun seikkailua jatketaan
	await go.call(true)
	change_scene_to_file("res://main.tscn")
	await _wait(0.5)
	current_scene.resume()
	await _until(is_town)
	_check(Campaign.resume() and Campaign.state["hp"] == 1 and Campaign.state["injuries"].size() == 1 and Campaign.state["mission"].is_empty(), "suljettu peli on pako, ja tulos on tallessa")

	# Vanha kesken jäänyt tehtävä alkaa kerran alusta
	await go.call(true)
	Campaign.state.erase("counted")
	Campaign.save()
	change_scene_to_file("res://main.tscn")
	await _wait(0.5)
	current_scene.resume()
	await _until(func() -> bool: return current_scene != null and current_scene.scene_file_path == "res://battle.tscn")
	_check(Campaign.state["hp"] == 80 and Campaign.resume() and Campaign.leaving_counts(), "ennen päivitystä jäänyt tehtävä alkaa kerran alusta")

	# Tavallinen tila ei muutu
	b = await go.call(false)
	b._leave()
	await _wait(0.5)
	_check(current_scene.scene_file_path == "res://main.tscn" and not Campaign.state["mission"].is_empty(), "tavallisessa tilassa F10 vie suoraan valikkoon")
	current_scene.resume()
	await _until(func() -> bool: return current_scene != null and current_scene.scene_file_path == "res://battle.tscn")
	_check(Campaign.state["hp"] == 80 and Campaign.state["injuries"].is_empty(), "tavallisessa tilassa tehtävä alkaa alusta")

	# Täydet vammat ja matala enimmäis-HP eivät tapa
	Campaign.start(true, {"first": "Bob", "last": "", "woman": false})
	for id: String in Rules.section("injuries"):
		for i in int(Rules.section("injuries")[id]["max"]):
			Campaign.state["injuries"].append(id)
	Campaign.travel(Campaign.state["missions"][0])
	Campaign.abandon()
	_check(Campaign.state["hp"] == 1 and Campaign.max_hp() >= 10 and Campaign.state["mission"].is_empty(), "täysin vammautunutkin selviää")


## Mestariase-perkki antaa viholliselle tier II -aseen, ja juuri se jää saaliiksi.
func _test_master() -> void:
	var b: Node = await _open_battle("ranch", "kill", 61, {"difficulty": 5})
	var luck := RandomNumberGenerator.new()
	for perks: Array in [["muutos", "mestari"], ["muutos", "mestari", "kaksi"]]:
		var foe: Unit = b.enemies[0]
		foe.data = foe.data.duplicate()
		foe.data["perks"] = perks.duplicate()
		foe.data.erase("guns")
		var good := 0
		var both := 0
		for i in 30:
			luck.seed = i
			foe.arm(["revolver"], "", [], Voxels.guns())
			Foes.prepare(foe, "easy", 4, luck, Voxels.guns())   # taso II vasta 4 pääkallosta
			b._bags.clear()
			b._drop_loot(foe)
			var bag: Array = b._bags[0]["loot"].get("guns", []) if not b._bags.is_empty() else []
			good += int(Rules.tier(foe.weapons[0]) == 2 and bag == [foe.weapons[0].get_slice(":", 0) + "!0"])
			both += int(foe.weapons.size() == 2 and Rules.tier(foe.weapons[1]) == 2)
		_check(good == 30, "Mestariase: tier II kädessä ja saaliina %d / 30, perkit %s, toinenkin tier II %d" % [good, perks, both])


## Kohta 67: itse tapettu farmari tai apulaissheriffi pienentää palkkiota.
func _test_betray() -> void:
	_test_paths()
	Engine.time_scale = 4.0
	Rules.section("injury")["chance"] = 0.0
	Rules.section("injury")["limb_chance"] = 0.0
	await _test_master()
	for plan: Array in [[0, false], [1, false], [2, true], [3, false], [5, true]]:
		Campaign.start(false, {"first": "Bob", "last": "", "woman": false})
		var goal: Dictionary = Campaign.state["missions"][-1].duplicate(true)
		goal.merge({"objective": "farmers", "kind": "ranch", "difficulty": 1, "series": "", "challenge": "", "reward": 200}, true)
		Campaign.travel(goal)
		var out := Campaign.finish({"outcome": "win", "kills": 0, "hp": 50, "tnt": 0, "bandages": 0, "kits": 0, "healed": 0, "injuries": [], "betrayed": plan[0], "challenge": plan[1]})
		var base := maxi(0, 200 - 50 * int(plan[0]))
		_check(out["money"] - int(out.get("interest", 0)) == base + (base / 2 if plan[1] else 0) and out["xp"] == 40, "%d tapettua, haaste %s: palkkio %d" % [plan[0], plan[1], out["money"]])

	Campaign.start(false, {"first": "Bob", "last": "", "woman": false})
	var job: Dictionary = Campaign.state["missions"][-1].duplicate(true)
	job.merge({"objective": "farmers", "kind": "ranch", "difficulty": 1, "series": "", "challenge": "", "reward": 200}, true)
	Battle.mission = Campaign.travel(job)
	change_scene_to_file("res://battle.tscn")
	await process_frame
	await _until(func() -> bool: return current_scene != null and current_scene.get("state") != null and current_scene.state == current_scene.State.PLAYER)
	var b: Node = current_scene
	while b.friends.size() < 9:
		b._add_friend("farmer", b.grid.nearest_free(b.player.cell))
	var pals: Array = b.friends.duplicate()
	var xp: int = b._kills
	# Vihollinen tappaa: ei vähennystä, vaikka pelaaja toimi juuri ennen
	b._blame(b.player, "revolver")
	b._settle()
	b._blame(b.enemies[0], "revolver")
	b._hurt(pals[0], 999)
	b._settle()
	_check(b._betrayed == 0 and pals[0].hp == 0, "vihollisen tappama farmari ei vähennä palkkiota")
	b._blame(null, "debris")
	b._hurt(pals[1], 999)
	_check(b._betrayed == 0, "tapaturma ei ole pelaajan syytä")
	b._blame(b.player, "shotgun")
	b._hurt(pals[2], 999)
	b._settle()
	_check(b._betrayed == 1 and b._kills == xp and b.tally["hardest"] == 0, "pelaajan tappo lasketaan, tappopisteitä ei tule")
	# Pelaajan laukauksesta seurannut putoaminen
	b._blame(b.player, "shotgun")
	pals[3].hp = 1
	b._fall_damage(pals[3], 2, "putosi")
	b._settle()
	_check(b._betrayed == 2, "putoaminen pelaajan osumasta lasketaan")
	# Verenvuoto
	var last: Unit = b._add_friend("deputy", b.grid.nearest_free(b.player.cell))
	last.hp = 1
	last.bleed = 2
	b._cut_by[last] = b.enemies[0]
	var earlier: int = b._betrayed
	await b._bleed()
	_check(last.hp <= 0 and b._betrayed == earlier, "vihollisen aiheuttama verenvuoto ei ole pelaajan syytä: hp %d, vuoto %d, tila %s, %d -> %d" % [last.hp, last.bleed, b.state, earlier, b._betrayed])
	# TNT: pelaajan ja vihollisen
	pals[4].hp = 1
	b.explode(pals[4].cell, "tnt", b.enemies[0])
	_check(pals[4].hp <= 0 and b._betrayed == 2, "vihollisen TNT ei vähennä palkkiota")
	var left: Array = pals.filter(func(u: Unit) -> bool: return u.hp > 0)
	_check(left.size() >= 1, "farmareita jäljellä %d" % left.size())
	for u: Unit in left:
		u.hp = 1
	_place(b, b.player, b._entry if b._entry != b.NO_CELL else b.grid.nearest_free(Vector3i(2, 2, 0)))
	var before: int = b._betrayed
	b._ignite(left[0].cell, b.player)   # polttaa heti, vaikka sataisi
	_check(left[0].hp <= 0 and b._betrayed > before, "pelaajan tuli lasketaan")
	b._betrayed = 1
	b._finish("win")
	await _wait(0.6)
	_check(b._hud.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.contains("Tapoit liittolaisen: -50 $")), "loppuyhteenveto kertoo vähennyksen")
	await _shot("170_vahennys")
	await _test_fame()


## Reputaatio, valkoinen liina ja luotettavuus.
func _test_fame() -> void:
	Campaign.start(false, {"first": "Bob", "last": "", "woman": false})
	var s: Dictionary = Campaign.state
	var end := {"outcome": "win", "kills": 0, "hp": 50, "tnt": 0, "bandages": 0, "kits": 0, "healed": 0, "injuries": []}
	# Rajat ja hinnat
	for plan: Array in [[-100, "Pahamaineinen", 300, 150], [-60, "Pahamaineinen", 300, 150], [-59, "Pelätty", 250, 150], [-20, "Pelätty", 250, 150], [-19, "Tuntematon", 200, 150], [19, "Tuntematon", 200, 150], [20, "Kunnioitettu", 180, 135], [59, "Kunnioitettu", 180, 135], [60, "Sankari", 160, 120]]:
		s["reputation"] = plan[0]
		_check(Campaign.reputation()["name"] == plan[1] and Pals.price({"perks": []}) == plan[2] and Campaign.doctor_price() == plan[3], "reputaatio %d: %s, toveri %d $, lääkäri %d $" % [plan[0], Campaign.reputation()["name"], Pals.price({"perks": []}), Campaign.doctor_price()])
	s["reputation"] = 98
	# Luotettavuus vaikuttaa vasta viidennen tehtävän jälkeen
	var job := {"reward": 200, "objective": "kill", "elite": false}
	for plan: Array in [[4, 4, 200], [5, 5, 230], [10, 9, 230], [10, 8, 210], [4, 3, 200], [20, 15, 210], [10, 5, 200], [10, 3, 180], [10, 2, 170]]:
		s["tries"] = plan[0]
		s["successes"] = plan[1]
		_check(Campaign.reward_of(job) == plan[2], "luotettavuus %d / %d: palkkio %d" % [plan[1], plan[0], Campaign.reward_of(job)])
	s["tries"] = 0
	s["successes"] = 0
	for outcome: String in ["win", "flee"]:
		s["missions"][-1].erase("way")   # moniosainen tehtävä lasketaan vasta lopussa
		Campaign.travel(s["missions"][-1])
		Campaign.finish(end.merged({"outcome": outcome, "reputation": 5}, true))
	_check(s["tries"] == 2 and s["successes"] == 1 and s["reputation"] == 100, "voitto ja pako lasketaan, reputaatio pysyy rajoissa: %d / %d, %d" % [s["successes"], s["tries"], s["reputation"]])
	s["missions"][-1].erase("way")
	Campaign.travel(s["missions"][-1].merged({"road": {}}, true))
	Campaign.finish(end.duplicate())
	_check(s["tries"] == 2, "väijytys tiellä ei vaikuta luotettavuuteen")
	for key: String in ["reputation", "tries", "successes", "known"]:
		s.erase(key)
	Campaign.save()
	Campaign.resume()
	s = Campaign.state
	_check(Campaign.reputation()["name"] == "Tuntematon" and Campaign.trust() < 0.0, "vanha tallennus alkaa nollasta")

	# Taistelu: liina, karkaaminen, antautuminen ja tappaminen
	var fight: Dictionary = s["missions"][-1].duplicate(true)
	fight.merge({"objective": "kill", "kind": "ranch", "difficulty": 4, "seed": 31, "series": "", "challenge": "", "weather": "", "boss": ""}, true)
	Battle.mission = Campaign.travel(fight)
	change_scene_to_file("res://battle.tscn")
	await process_frame
	await _until(func() -> bool: return current_scene != null and current_scene.get("state") != null and current_scene.state == current_scene.State.PLAYER)
	var b: Node = current_scene
	b._begin_busy(b.State.ENEMY)
	while b.enemies.size() < 6:
		var more: Unit = b._add_enemy("bandit", b.grid.nearest_free(b.enemies[0].cell)) if b.has_method("_add_enemy") else null
		if more == null:
			break
	var foes: Array = b.enemies.filter(func(e: Unit) -> bool: return b._named != e and not e.data.get("boss", false))
	_check(foes.size() >= 3, "vihollisia riittää: %d" % foes.size())
	var levels: Array = Rules.section("reputation")["levels"]
	var was := float(levels[2]["flee"])
	levels[2]["flee"] = 0.0
	for foe: Unit in foes:
		foe.retreat_at = float(Rules.section("ai")["retreat_below_hp"])   # arvotut perkit eivät saa muuttaa pakorajaa
		foe.bandages = 0
	foes[0].hp = int(foes[0].max_hp * 0.4)
	foes[0].alert = true
	_check(not b._may_bolt(foes[0]), "todennäköisyys 0: ei pakene")
	levels[2]["flee"] = 1.0
	b.player.data["boss"] = false
	_check(not b._may_bolt(b.player), "vain vihollinen pakenee")
	# Karkaa reunalta
	var gone: Unit = foes[0]
	_place(b, gone, b.grid.nearest_free(Vector3i(b.grid.size.x - 6, 6, 0)))
	_place(b, b.player, b.grid.nearest_free(Vector3i(4, b.grid.size.y - 6, 0)))
	await b._run_unit(gone)
	_check(gone.bolting and "liina" in s["known"], "haavoittunut ottaa valkoisen liinan")
	_check(not await b._watch_fire(gone), "overwatch ei ammu pakenevaa")
	for i in 8:
		if gone in b.enemies:
			await b._run_unit(gone)
	_check(not gone in b.enemies and b._reputation == 5 and b._kills == 0, "karannut poistuu kentältä: reputaatio %d, tappoja %d" % [b._reputation, b._kills])
	# Lähellä heikkona: antautuu
	var weak: Unit = foes[1]
	weak.hp = maxi(1, int(weak.max_hp * 0.2))
	weak.alert = true
	_place(b, weak, b.grid.nearest_free(b.player.cell + Vector3i(3, 0, 0)))
	await b._run_unit(weak)
	_check(not weak in b.enemies and b._reputation == 10 and b._ransom == 15 and b._kills == 1, "heikko antautuu lähellä: reputaatio %d, %d $" % [b._reputation, b._ransom])
	# Pakenevan tappaminen
	var shot: Unit = foes[2]
	shot.wave_cloth()
	_place(b, shot, b.grid.nearest_free(b.player.cell + Vector3i(2, -1, 0)))
	b._update_fog()
	b._rig.focus(shot.position, true)
	await _wait(0.6)
	await _shot("171_liina")
	b._blame(b.player, "revolver")
	b._hurt(shot, 999)
	b._settle()
	_check(b._reputation == 5, "pakenevan tappaminen vähentää reputaatiota: %d" % b._reputation)
	levels[2]["flee"] = was
	# Oman väen tappaminen ja selvinneet
	var friend: Unit = b._add_friend("farmer", b.grid.nearest_free(b.player.cell))
	b._add_friend("farmer", b.grid.nearest_free(b.player.cell))
	var saved: int = b._saved_allies()
	_check(saved == 4, "kaksi selvinnyttä antaa +4: %d" % saved)
	b._add_friend("deputy", b.grid.nearest_free(b.player.cell))
	_check(b._saved_allies() == 5, "enintään +5 tehtävää kohti")
	b._blame(b.player, "revolver")
	b._hurt(friend, 999)
	b._settle()
	_check(b._reputation == -15, "liittolaisen tappaminen -20: %d" % b._reputation)
	if b.state != b.State.OVER:
		b._finish("win")
	await _wait(0.6)
	_check(s["reputation"] == -11 and s["tries"] == 1, "teot siirtyvät seikkailuun: %d" % s["reputation"])
	s["reputation"] = -45
	s["tries"] = 8
	s["successes"] = 6
	Campaign.meet("maine")
	change_scene_to_file("res://town.tscn")
	await _wait(1.0)
	current_scene.open("person")
	await _wait(0.3)
	await _shot("172_mittarit")
	current_scene._panel.turn_to("info")
	await _wait(0.3)
	await _shot("173_tiedot")


## Testaajan löytämät viat osista A-C.
func _test_fixes() -> void:
	_test_paths()
	await _test_hidden_floors()
	await _test_over_the_sign()
	Engine.time_scale = 4.0
	Rules.section("injury")["chance"] = 0.0
	Rules.section("injury")["limb_chance"] = 0.0
	# Yksi räjähdys tappaa pelaajan ja suojeltavan: tulos on kuolema.
	var b: Node = await _open_battle("ranch", "person", 3)
	# Vika 42: alareunan terveyspalkki seuraa pelaajaa myös vihollisen vuorolla.
	var turn_was: int = b.state
	b.state = b.State.ENEMY
	b.player.hp = b.player.max_hp
	b._hurt(b.player, 20)
	for i in 8:
		await process_frame
	_check(b._hud._status.hp == b.player.hp and b.player.hp < b.player.max_hp, "terveyspalkki päivittyy vihollisen vuorolla: %d, oikea %d" % [b._hud._status.hp, b.player.hp])
	b.state = turn_was
	for foe: Unit in b.enemies.duplicate():
		if foe != b.enemies[0]:
			b.enemies.erase(foe)
			b.grid.units.erase(foe.cell)
	b._ward.hp = 1
	b.player.hp = 1
	b._begin_batch()
	b._blame(b.enemies[0], "shotgun")
	b._hurt(b._ward, 50)
	_check(b.state != b.State.OVER, "loppu ei ratkea kesken osumien")
	b._hurt(b.player, 50)
	b._attacker = null
	b._end_batch()
	_check(b.state == b.State.OVER and b._death["killer"].contains(b.enemies[0].display_name), "kuolema voittaa epäonnistumisen, tappaja muistetaan: %s" % b._death["killer"])

	# Haulikko tappaa pomon ja toisen: molemmat tapot lasketaan.
	Campaign.start(true, {"first": "Bob", "last": "", "woman": false})
	b = await _open_battle("test", "kill", 4, {"weapons": ["revolver", "shotgun"], "plain": true})
	while b.enemies.size() > 2:
		var extra: Unit = b.enemies.pop_back()
		b.grid.units.erase(extra.cell)
	var spot := Vector3i.ZERO
	for x in range(3, b.grid.size.x - 5):
		for y in range(2, b.grid.size.y - 2):
			if spot == Vector3i.ZERO and range(4).all(func(i: int) -> bool: return b.grid.is_free(Vector3i(x + i, y, 0))) and b.grid.is_free(Vector3i(x + 2, y + 1, 0)):
				spot = Vector3i(x, y, 0)
	_place(b, b.player, spot)
	_place(b, b.enemies[0], spot + Vector3i(2, 0, 0))
	_place(b, b.enemies[1], spot + Vector3i(2, 1, 0))
	for foe: Unit in b.enemies:
		foe.hp = 1
	var own := Prop.new("B", spot + Vector3i(1, 0, 0))
	b.grid.props[own.cell] = own
	b.enemies[0].hp = 500
	await b._fire_shotgun(b.player, "shotgun", spot + Vector3i(2, 0, 0), 1, [b.enemies[0]])
	_check(own.hp == own.max_hp() and b.enemies[0].hp < 500, "haulikko ei vaurioita omaa suojaa: %s / %s, vihollinen %d" % [own.hp, own.max_hp(), b.enemies[0].hp])
	b.grid.props.erase(own.cell)
	b.enemies[0].hp = 1
	b.player.ammo["shotgun"] = 2
	await b._fire_shotgun(b.player, "shotgun", spot + Vector3i(2, 0, 0), 2, b.enemies.duplicate())
	_check(b._kills == 2 and b.state == b.State.OVER, "haulikon molemmat tapot lasketaan: %d" % b._kills)

	# Nemesiksen perkit vaihtuvat aseen mukana.
	var dice := RandomNumberGenerator.new()
	var fits := true
	for i in 40:
		dice.seed = i
		var perks := Foes.roll(dice, "revolver", true, 6, Foes.roll(dice, "revolver", false, 5))
		var fresh := Foes.refit(perks, "shotgun")
		fits = fits and fresh.size() == perks.size() and fresh.all(func(id: String) -> bool: return Foes.usable(id, "shotgun"))
	_check(fits, "nemesiksen perkit sopivat uuteen aseeseen")

	# Ansalanka partion reitillä ja saapumisruudussa.
	b = await _open_battle("ranch", "ambush", 5, {"tnt": 0})
	var boxes: Array = b._waiting.duplicate()
	b._throw_item(b.player, b._entry, "tnt", -1)
	await _until(func() -> bool: return not b.tnt_list.is_empty())
	print("lanka paikallaan: ", b.tnt_list.size(), " väijyjiä ", b._waiting.size(), " vuoro ", b.turn_number, " tila ", b.state)
	b._loan_used = 0
	b.turn_number = 9
	b._arrive()
	await _wait(1.0)
	_check(b.tnt_list.is_empty() and boxes.any(func(u: Unit) -> bool: return u.hp < u.max_hp), "lanka saapumisruudussa räjähtää: lankoja %s, tulijat %s, sisään %s" % [b.tnt_list.map(func(t: Dictionary) -> Array: return [t["cell"], t["wire"]]), boxes.map(func(u: Unit) -> Array: return [u.cell, u.hp, u.max_hp]), b._entry])
	b = await _open_battle("ranch", "kill", 6)
	var walker: Unit = b.enemies[0]
	var road: Array[Vector3i] = b._path_towards(walker, b.grid.nearest_free(walker.cell + Vector3i(4, 0, 0)), 8.0)
	var middle: Vector3i = road[road.size() / 2]
	b.tnt_list.append({"cell": middle, "turns": 0, "node": Node3D.new(), "owner": b.player, "kind": "tnt", "wire": true})
	_check(b._stop_at_wire(walker, road).size() < road.size(), "partio pysähtyy lankaan kesken matkan")
	b.tnt_list[0]["node"].free()
	b.tnt_list.clear()

	# Kohta 169: karkaava pomo liikkuu puolella toiminnoista ja ampuu, lataa tai hoitaa itseään lopuilla.
	var boss: Unit = b.enemies[1]
	b.player.max_hp = 100000
	b.player.hp = 100000
	boss.max_hp = 100
	boss.hp = 20
	boss.bandages = 0
	boss.kits = 0
	boss.alert = true
	for empty: bool in [true, false]:
		_place(b, boss, b.grid.nearest_free(Vector3i(b.grid.size.x / 2, b.grid.size.y / 2, 0)))
		_place(b, b.player, b.grid.nearest_free(boss.cell + Vector3i(0, 4, 0)))
		b._update_fog()
		boss.start_turn()
		boss.actions = 2
		var gun: String = boss.weapons[0]
		boss.ammo[gun] = 0 if empty else boss.capacity(gun)
		var from: Vector3i = boss.cell
		var away: float = b.grid.flood(from, INF, true)["cost"].get(boss.cell, 0.0)
		var slipped: bool = await b._slip_away(boss)
		away = b.grid.flood(from, INF, true)["cost"].get(boss.cell, 0.0)
		_check(slipped and away > 0.0 and away <= boss.move_range + 0.01, "karkaava liikkui %s ruutua kahdesta toiminnosta" % away)
		if empty:
			_check(boss.ammo[gun] > 0 and boss.actions == 0, "sitten hän lataa: %s" % boss.ammo)
		else:
			var clear: bool = EnemyAI.shot_value(b.grid, boss, boss.cell, b.player.cell) > 0.0
			_check((boss.ammo[gun] < boss.capacity(gun)) == clear, "sitten hän ampuu, jos näkee: %s, %s" % [clear, boss.ammo])

	# Saarrettu nemesis taistelee.
	var held: Unit = b.enemies[0]
	for d: Vector3i in Grid.DIRS:
		if not b.grid.units.has(held.cell + d):
			b.grid.blocked[held.cell + d] = "Este"
	b.grid.changed()
	_check(not await b._slip_away(held), "saarrettu nemesis ei jää seisomaan")


	# Kaupungin nimet esitellään vain kerran, vaikka peli suljettaisiin heti.
	Campaign.state["town_seen"] = false
	Campaign.save()
	change_scene_to_file("res://town.tscn")
	await _wait(0.6)
	_check(Campaign.resume() and Campaign.state["town_seen"], "kaupungin esittely tallentuu")


## Lyömäase vie puukkojen paikan, mutta puukot säilyvät varastossa tehtävän yli. Myös vanhat tallennukset ja haudat.
func _test_slots() -> void:
	Engine.time_scale = 4.0
	Campaign.start(false, {"first": "Bob", "last": "", "woman": false})
	var s := Campaign.state
	s["arms"] = {"one": "revolver", "one2": "", "two": "shotgun", "melee": "machete"}
	s["knives"] = [{"tier": 1, "mods": {"hook": 2}}, Campaign.new_knife()]
	s["kits"] = 1
	Battle.mission = Campaign.travel(s["missions"][0])
	change_scene_to_file("res://battle.tscn")
	await process_frame
	await _until(func() -> bool: return current_scene != null and current_scene.get("state") != null and current_scene.state == current_scene.State.PLAYER)
	var b: Node = current_scene
	_check(b.player.knives.is_empty() and b._spare.size() == 2 and b.player.melee_weapon == "machete", "machete mukana, puukot varastossa")
	for press: Array in [[KEY_1, "revolver"], [KEY_3, "shotgun"], [KEY_4, "machete"], [KEY_5, "tnt"]]:
		b.weapon = ""
		_key(press[0])
		await process_frame
		_check(b.weapon == press[1] or (press[1] == "tnt" and b.player.tnt == 0), "näppäin %d: %s" % [press[0] - KEY_0, b.weapon])
	b.weapon = ""
	for old: int in [KEY_2, KEY_Z, KEY_B, KEY_V]:
		_key(old)
		await process_frame
		_check(b.weapon == "", "näppäin %s ei valitse asetta" % OS.get_keycode_string(old))
	var bandages: int = b.player.bandages
	b.player.hp = 40
	b._refresh_player_view()
	_key(KEY_6)
	await process_frame
	_check(b.weapon == "bandage" and b.player.bandages == bandages, "6 valitsee siteen")
	await _shot("146_side")
	await b.try_attack(b.player.cell)
	await _wait(0.5)
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	_check(b.player.bandages == bandages - 1 and b.player.hp > 40, "6 sitoo haavan")
	await _shot("71_taistelu")
	b.player.tnt = 2
	b.player.actions = 2
	b.weapon = "tnt"
	b._fuse = 3
	var spot: Vector3i = b.grid.nearest_free(b.player.cell)
	_check(await b.try_attack(spot) and b.player.tnt == 1 and b.weapon == "", "TNT ei jää valituksi heiton jälkeen")
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	b._finish("win")
	var kept: Array = Campaign.state["knives"]   # palkintona voi tulla kolmas
	_check(kept.size() >= 2 and int(kept[0]["tier"]) == 1 and int(kept[0]["mods"].get("hook", 0)) == 2 and int(kept[1]["tier"]) == 0, "puukot säilyvät parannuksineen: %s" % [kept])
	var old := Campaign.memory_of({"arms": {"one": "revolver", "two": "", "melee": "axe"}, "knives": [Campaign.new_knife()]})
	Battle.mission = {}
	Battle.map_kind = ""   # edellinen tehtävä voi olla juna, joka vaatii oman tehtävänsä
	Battle.practice = old
	change_scene_to_file("res://battle.tscn")
	await process_frame
	await _until(func() -> bool: return current_scene != null and current_scene.get("state") != null and current_scene.state == current_scene.State.PLAYER)
	_check(current_scene.player.knives.is_empty() and current_scene.player.melee_weapon == "axe", "muistelu: vanhan haudan kirves syrjäyttää puukot")


func _test_daily() -> void:
	_test_paths()
	Engine.time_scale = 4.0
	var one := Daily.setup("2026-12-26")
	_check(JSON.stringify(one) == JSON.stringify(Daily.setup("2026-12-26")), "sama päivä, sama haaste")
	_check(JSON.stringify(one) != JSON.stringify(Daily.setup("2026-12-27")), "eri päivä, eri haaste")
	var goals := {}
	for i in range(1, 29):
		var plan := Daily.setup("2027-02-%02d" % i)
		goals[plan["objective"]] = true
		var kit: Array = plan["weapons"] + [plan["melee"]]
		if plan["perks"].size() != 14 or not plan["perks"].all(func(id: String) -> bool: return Daily.suits(id, kit)):
			_check(false, "päivän %d perkit: %s, aseet %s" % [i, plan["perks"], kit])
		var map := Maps.create(plan["kind"], plan["seed"], {"objective": plan["objective"], "biome": plan["biome"], "difficulty": plan["difficulty"]})
		if not map.has("attempts"):
			_check(false, "päivän %d kenttä puuttuu" % i)
	_check(not Daily.suits("ruuti", ["revolver", "rifle", "machete"]) and Daily.suits("ruuti", ["revolver", "shotgun", "machete"]) and not Daily.suits("kallo5", ["revolver", "rifle", "axe"]), "päivän haasteen perkit sopivat aseisiin")
	var settings := Sounds.Settings
	_check(not settings.flag({"sounds": false}, "sounds", true) and settings.flag({"sounds": 0.0}, "sounds", true) and settings.flag({}, "sounds", true), "outo ääniasetus tarkoittaa oletusta")
	settings.path = "user://testiasetukset_%d.json" % OS.get_process_id()
	settings.write({"sounds": false, "music": true})
	settings.write({"fullscreen": true})
	_check(not settings.flag(settings.read(), "sounds", true) and settings.flag(settings.read(), "fullscreen", false), "koko näytön valinta ei nollaa ääniä")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(settings.path))
	_check(not settings.flag(settings.read(), "fullscreen", false), "ensimmäisellä kerralla ikkuna")
	_check(goals.size() >= 8, "haasteet vaihtelevat: %d tehtävätyyppiä" % goals.size())
	_check(Daily.line("2026-12-26", "win", 14, 6, 72, 110, 12, 20) == "One Last Bounty, päivän haaste 26.12.2026: voitto, 14 vuoroa, 6 tappoa, HP 72/110, osumat 12/20", "tulosrivi")
	for id: String in ["revolver", "pistol", "shotgun", "rifle", "elephant", "quiet", "bow", "hit", "miss", "swing", "explosion", "collapse", "step", "reload", "turn", "bell", "rumble", "cash", "wind", "train", "music", "battle1", "battle2", "battle3", "battle_boss"]:
		if not Sounds.file(id) is AudioStreamWAV or Sounds.file(id).get_length() < 0.05:
			_check(false, "ääni puuttuu: " + id)
	_check(["revolver", "pistol", "sawnoff", "shotgun", "rifle", "elephant", "bow"].map(func(id: String) -> String: return Sounds.of_weapon(id)) == ["revolver", "pistol", "shotgun", "shotgun", "rifle", "elephant", "bow"], "jokaisella aseella on oma äänensä")
	change_scene_to_file("res://main.tscn")
	await _wait(0.8)
	await _shot("160_valikko")
	current_scene.choose_daily()
	await _wait(0.2)
	await _shot("161_haaste")
	current_scene.play_daily("2026-12-26")
	await _until(func() -> bool: return current_scene != null and current_scene.get("state") != null and current_scene.state == current_scene.State.PLAYER)
	var b: Node = current_scene
	var cells := JSON.stringify(b.enemies.map(func(e: Unit) -> Array: return [str(e.cell), e.unit_id, e.max_hp, e.weapons, e.perks]))
	b._finish("win")
	await _wait(0.5)
	await _shot("162_tulos")
	b.restart(true)
	await _wait(0.6)
	await _until(func() -> bool: return current_scene != null and current_scene.get("state") != null and current_scene.state == current_scene.State.PLAYER)
	_check(cells == JSON.stringify(current_scene.enemies.map(func(e: Unit) -> Array: return [str(e.cell), e.unit_id, e.max_hp, e.weapons, e.perks])), "uudelleen yrittäessä viholliset ovat samat")


## Kohta 89: farmi ja hautausmaa ovat paikkoja, joihin kävellään.
func _test_farm() -> void:
	var s := Campaign.state
	var ready := func(farm: bool) -> bool: return current_scene != null and current_scene.get("_at_farm") == farm and current_scene.is_node_ready()
	var town: Node = current_scene
	for id: String in town._map["doors"]:
		_check(town._grid.is_free(town._map["doors"][id]) and not Grid.path_to(town._grid.flood(Vector3i(18, 15, 0), INF, true), town._map["doors"][id]).is_empty(), "kaupungissa pääsee ovelle: %s" % id)
	town._player.cell = Vector3i(29, 14, 0)
	town._player.position = Unit.cell_to_world(town._player.cell)
	town._stroll.distance = 16.0
	await _wait(0.5)
	await _shot("141a_tienviitta")
	town._player.cell = Vector3i(13, 9, 0)
	town._player.position = Unit.cell_to_world(town._player.cell)
	await _wait(0.8)
	await _shot("141b_portti")
	# Hautausmaalle ja takaisin portille
	town.go_to("graveyard")
	await _until(func() -> bool: return current_scene != null and current_scene.has_method("open_grave"))
	_check(current_scene.has_method("open_grave"), "portista pääsee hautausmaalle")
	await _wait(0.3)
	current_scene._leave()
	await _until(ready.bind(false))
	town = current_scene
	await _wait(0.4)
	_check(town._player.cell == town._map["doors"]["graveyard"] and town._panel == null, "hautausmaalta palataan portille")
	# Portille ruudun päästä: tien pää ei ole vielä viritetty, joten perille vie kävely
	town._player.cell = town._map["doors"]["graveyard"] + Vector3i(0, 1, 0)
	town._player.position = Unit.cell_to_world(town._player.cell)
	town.go_to("graveyard")
	await _until(func() -> bool: return current_scene != null and current_scene.has_method("open_grave"))
	_check(current_scene.has_method("open_grave"), "portille pääsee myös ruudun päästä")
	await _wait(0.3)
	current_scene._leave()
	await _until(ready.bind(false))
	town = current_scene
	await _wait(0.4)
	# Farmille kävelemällä
	town.go_to("farm")
	await _until(ready.bind(true))
	town = current_scene
	await _wait(0.6)
	_check(town._at_farm and town._player.cell == town._map["doors"]["town"] and "farmi" in s["known"], "tienviitalta pääsee farmille")
	for id: String in town._map["doors"]:
		_check(town._grid.is_free(town._map["doors"][id]) and (id == "town" or not Grid.path_to(town._grid.flood(town._player.cell, INF, true), town._map["doors"][id]).is_empty()), "farmilla pääsee ovelle: %s" % id)
	town._player.cell = Vector3i(20, 15, 0)
	town._player.position = Unit.cell_to_world(town._player.cell)
	town._stroll.distance = 26.0
	await _wait(0.5)
	await _shot("141c_rauniot")
	# Rakentaminen huoneen kohdalla
	var day: int = Campaign.number("day")
	s["money"] = 11000
	s["materials"] = {"planks": 95, "nails": 70, "stones": 55, "metal": 30}
	for id: String in Rules.section("farm"):
		current_scene.go_to(id)
		await _until(func() -> bool: return current_scene._panel != null)
		if id == "bed":
			await _wait(0.2)
			await _shot("141d_sanky")
		_check(current_scene._panel != null, "huoneen ikkuna aukeaa: %s" % id)
		var old := current_scene.get_instance_id()
		current_scene._build_room(id)
		await _until(func() -> bool: return current_scene != null and current_scene.get_instance_id() != old and current_scene.is_node_ready())
		await _wait(0.3)
		_check(Campaign.has_room(id) and current_scene._at_farm and current_scene._player.cell == current_scene._map["doors"][id] and not current_scene._map["buildings"][id] in current_scene._map["ruins"], "huone nousee paikalleen: %s" % id)
	_check(s["money"] == 0 and Campaign.number("day") == day, "käynti farmilla ei vie päivää, rahaa %d" % s["money"])
	town = current_scene
	town._player.cell = Vector3i(20, 15, 0)
	town._player.position = Unit.cell_to_world(town._player.cell)
	town._stroll.distance = 26.0
	await _wait(0.8)
	await _shot("141e_rakennettu")
	s["hp"] = 20
	s.erase("slept")
	town.open("bed")
	town._do("bed", town._rest.bind(true), "Nukuit hyvin")
	_check(s["hp"] == Campaign.max_hp() and s["money"] == 0 and Campaign.number("day") == day + 1 and not Campaign.rest(true), "omassa sängyssä nukkuu ilmaiseksi kerran")
	town.close()
	s["money"] = 5000
	town.go_to("town")
	await _until(ready.bind(false))
	await _wait(0.4)
	_check(not current_scene._at_farm and current_scene._player.cell == current_scene._map["doors"]["farm"], "farmilta palataan tienviitalle")


func _test_home() -> void:
	_test_paths()
	Engine.time_scale = 4.0
	Campaign.start(true, {"first": "Bob", "last": "", "woman": false})
	var s := Campaign.state
	_check(Campaign.rest_price() == 40 and Campaign.reroll_price() == 75 and Campaign.doctor_price() == 150 and Campaign.horse_turns() == 2, "hinnat ilman farmia")
	s["money"] = 11000
	s["materials"] = {"planks": 95, "nails": 70, "stones": 55, "metal": 30}
	for id: String in Rules.section("farm"):
		_check(Campaign.build(id) and not Campaign.build(id), "rakennus kerran: %s" % id)
	_check(Campaign.number("money") == 0 and Campaign.rest_price() == 40 and Campaign.reroll_price() == 50 and Campaign.doctor_price() == 100 and Campaign.horse_turns() == 1, "farmin edut, hinta yhteensä 11000 $")

	# Teot
	s["farm"] = []
	s["money"] = 600
	var mission: Dictionary = s["missions"][-1].duplicate(true)
	var win := func(objective: String) -> Dictionary:
		mission["objective"] = objective
		mission["challenge"] = ""
		Campaign.travel(mission)
		return Campaign.finish({"outcome": "win", "kills": 0, "hp": 100, "tnt": 0, "bandages": 0, "kits": 0, "injuries": [], "healed": 0})
	win.call("rescue")
	_check(s["deeds"].has("barman") and Campaign.rest_price() == 0, "vangista tulee baarimikko, yksi yö on ilmainen")
	Campaign.rest()
	_check(Campaign.rest_price() == 40, "ilmainen yö vain kerran")
	win.call("hanging")
	_check(Campaign.rest_price() == 40, "toinen pelastus ei anna uutta ilmaista yötä")
	s["money"] = 600
	mission["reward"] = 100
	var got: Dictionary = win.call("guard")
	_check(got["interest"] == 70 and Campaign.number("money") == 770, "pankin korko 10 %%: %s" % got)
	s["money"] = 5000
	_check(not win.call("guard").has("interest"), "korko vain kerran")
	win.call("person")
	_check(s["deeds"]["helped"] == 5 and s["deeds"].has("friend"), "autettuja 5")
	change_scene_to_file("res://town.tscn")
	await _wait(1.0)
	await _shot("140_ystava")
	await _freed_folk()
	await _test_farm()
	s = Campaign.state
	s["farm"] = ["bed", "house"]
	current_scene.open("saloon")
	await _wait(0.2)
	await _shot("142_baarimikko")

	# Jengin väijytys matkalla
	mission["objective"] = "kill"
	mission["series"] = ""
	s["story"]["jack"]["done"] = 5
	var own: Dictionary = mission.duplicate(true)
	own["series"] = "jack"
	_check(not Campaign.travel(own).has("road"), "jengin omalle tehtävälle ei tule väijytystä")
	var day := Campaign.number("day")
	var trap := Campaign.travel(mission)
	_check(trap.has("road") and trap["gang"] == "jack" and int(trap["difficulty"]) == 3, "jengi väijyttää matkalla muualle")
	Battle.mission = trap
	change_scene_to_file("res://battle.tscn")
	await process_frame
	await _until(func() -> bool: return current_scene != null and current_scene.get("state") != null and current_scene.state == current_scene.State.PLAYER)
	var b := current_scene
	_check(b.enemies.all(func(e: Unit) -> bool: return e.alert) and b.enemies.any(func(e: Unit) -> bool: return e.unit_id == "gang_jack"), "väijyttäjät ovat hereillä ja Jackin miehiä on mukana")
	await _shot("143_vaijytys")
	for e: Unit in b.enemies.duplicate().slice(1):
		e.last_breath_used = true
		b._hurt(e, 9999)
	var last: Unit = b.enemies[0]
	b._rig.focus(b.player.position, true)
	b._blame(b.player, "revolver")
	b._hurt(last, 9999)
	_check(b._done and b._filming and Engine.time_scale < 2.0, "viimeinen tappo näytetään hidastettuna")
	# Vikaraportti kesken hidastuksen: kirjoittaminen kestää kauemmin kuin kuva
	var slow := Engine.time_scale
	var tool: Node = root.get_node("BugReport")
	tool.open()
	var began := Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < int(float(Rules.section("last_shot")["seconds"]) * 1000.0) + 500:
		await process_frame
	_check(b._filming and Engine.time_scale == 0.0, "raportti pysäyttää myös viimeisen laukauksen kuvan")
	tool.close()
	_check(b._filming and is_equal_approx(Engine.time_scale, slow), "hidastus jatkuu raportin jälkeen")
	await create_timer(0.7, true, false, true).timeout
	await _shot("144_viimeinen")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	b._unhandled_input(click)
	await process_frame
	await process_frame
	_check(not b._filming and is_equal_approx(Engine.time_scale, 4.0), "klikkaus ohittaa kuvan ja nopeus palautuu")
	await _go_home(b)
	await _wait(0.4)
	await _shot("145_matka_jatkuu")
	_check(Campaign.number("day") == day and s["missions"].size() > 0 and s["mission"].is_empty(), "väijytyksen jälkeen päivä ei vaihdu")
	_check(not Campaign.travel(mission).has("road"), "väijytys tulee vain kerran")

	# Hautausmaa: kukat ja hienompi kuisti
	Campaign.bury("Rosvo tappoi", {})
	Campaign.start(true, {"first": "Aino", "last": "", "woman": true})
	Campaign.state["farm"] = ["house"]
	Campaign.bury("", {}, "", true)
	change_scene_to_file("res://graveyard.tscn")
	await _wait(1.0)
	await _shot("146_hautausmaa")
	_check(Campaign.graves()[0]["helped"] == 5 and "house" in Campaign.graves()[1]["farm"], "hauta muistaa autetut ja farmin")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Campaign.grave_path))


## Kohta 126: seitsemän uutta vammaa.
func _test_wounds() -> void:
	Engine.time_scale = 8.0
	var b := await _open_battle("ranch", "kill", 71)
	var p: Unit = b.player
	var hurt := func(ids: Array) -> void:
		p.wound = 0
		p.dazed = false
		p.moved = false
		p.injuries = ids
		p.open_wounds(ids)
		p.refresh_stats()
		p.hp = p.max_hp
	var reach: int = b._throw_range(p, "tnt")
	var knife: int = b._throw_range(p, "knife")
	hurt.call(["olka"])
	_check(b._throw_range(p, "tnt") == reach - 1 and b._throw_range(p, "knife") == knife - 1, "olkavamma: heitto -1")
	hurt.call(["olka", "olka"])
	_check(b._throw_range(p, "tnt") == reach - 2 and Rules.injury_text("olka", p.injuries).begins_with("-2"), "kaksi olkavammaa: heitto -2")
	# Avohaava
	hurt.call(["haava"])
	p.hp = 50
	for i in 5:
		await b._bleed()
	_check(p.hp == 35 and p.wound == 0, "avohaava vuotaa 5 HP kolme vuoroa: %d" % p.hp)
	p.open_wounds(["haava"])
	p.hp = 3
	await b._bleed()
	await b._bleed()
	_check(p.hp == 1 and b.state == b.State.PLAYER, "avohaava ei tapa")
	p.open_wounds(["haava"])
	p.hp = 40
	p.actions = 2
	p.bandages = 2
	await b.try_heal(p)
	_check(p.hp == 75 and p.wound == 0, "side lopettaa vuodon ja parantaa 35")
	# Kylkivamma
	hurt.call(["kylki"])
	p.hp = 40
	p.actions = 2
	await b.try_heal(p)
	_check(p.hp == 58, "kylkivamma: side parantaa 18, ei 35: %d" % p.hp)
	_check(Campaign.kit_heal(100, {}, ["kylki"]) * 2 == Campaign.kit_heal(100, {}), "kylkivamma puolittaa leikkaussarjan")
	# Keuhkovamma
	hurt.call(["keuhko"])
	var still: int = p.stats("revolver")["hit"]
	var still_gun: int = p.stats("shotgun")["hit"]
	p.moved = true
	_check(p.stats("revolver")["hit"] == still - 2 and p.stats("shotgun")["hit"] == still_gun, "keuhkovamma: -2 liikkeen jälkeen, ei haulikolla")
	# Aivotärähdys
	hurt.call(["aivo"])
	p.start_turn()
	var first: int = p.actions
	p.start_turn()
	_check(first == 1 and p.actions == 2, "aivotärähdys: ensimmäisellä vuorolla 1 toiminto")
	# Korvavamma
	for e: Unit in b.enemies:
		e.injuries = []
		e.alert = true
	hurt.call(["korva"])
	var half: int = p.hears(14)
	hurt.call(["korva", "korva"])
	_check(half == 7 and p.hears(14) < 0 and b.enemies[0].hears(14) == 14, "korvavamma puolittaa kuulon, kaksi vie sen: %s" % [[half, p.hears(14), b.enemies[0].hears(14), b.enemies[0].injuries, p.injuries]])
	for deaf: bool in [false, true]:
		var foe: Unit = b.enemies[0]
		foe.alert = false
		foe.injuries = ["korva"] if deaf else []
		_place(b, foe, b.grid.nearest_free(p.cell + Vector3i(9 if p.cell.x < b.grid.size.x / 2 else -9, 0, 0)))
		b._noise(p.cell, 14, p)
		_check(foe.alert != deaf, "9 ruudun päästä kuulee laukauksen vain terveillä korvilla: %s" % [[deaf, foe.alert, foe.hears(14), Combat.distance(foe.cell, p.cell)]])
	# Leukavamma vain pelaajalle
	Campaign.start(false, {"first": "Bob", "last": "", "woman": false})
	Campaign.state["injuries"] = ["leuka"]
	_check(Campaign.cost(100) == 110, "leukavamma: hinnat +10 %")
	b.rng.seed = 5
	for i in 40:
		var foe: Unit = b.enemies[0]
		foe.injuries = []
		b._injure(foe, "head")
		if "leuka" in foe.injuries:
			_check(false, "vihollinen sai leukavamman")
	# Kesken taistelun saatu vamma vaikuttaa heti
	hurt.call([])
	while not "aivo" in p.injuries:
		b._injure(p, "head")
		if p.injuries.size() > 3 and not "aivo" in p.injuries:
			hurt.call([])
	_check(p.dazed, "kesken taistelun saatu aivotärähdys vie seuraavan vuoron toiminnon")
	_check(_no_errors_in_texts(), "vammoilla on englanninkieliset tekstit")


func _no_errors_in_texts() -> bool:
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Lang.PATH))
	return Rules.section("injuries").values().all(func(i: Dictionary) -> bool: return words.has(i["name"]) and words.has(i["text"]) and words.has(i.get("text_two", i["text"])))


## Kohta 127: tehtävä jää voimaan ja pelaaja palaa kaupunkiin napista.
func _test_return() -> void:
	Engine.time_scale = 8.0
	Campaign.start(false, {"first": "Bob", "last": "", "woman": false})
	Campaign.state["perks"] = ["toipuja"]
	var b := await _mission("rescue", 2)
	var hidden: bool = not b._hud._buttons["return"].visible
	_check(b._hud._goal.get_global_rect().position.y >= b._hud.dial.get_global_rect().end.y - 4.0, "tavoiteteksti ei kosketa kelloa")
	b._on_command("return")
	_check(hidden and b.state == b.State.PLAYER, "ennen suoritusta nappia ei ole")
	b.player.max_hp = 9999
	b.player.hp = 9999
	# Kohta 194: vapautettu ottaa aseensa ja ampuu pelaajan vierestä
	_check(b._hung_gun != null, "vangin ase on paalussa")
	var spots: Array = Grid.DIRS.map(func(d: Vector3i) -> Vector3i: return b._target + d).filter(func(c: Vector3i) -> bool: return b.grid.is_free(c))
	_place(b, b.player, spots[0])
	b._rig.focus(Unit.cell_to_world(b._target), true)
	await _wait(0.4)
	await _shot("194_vangin_ase")
	b.player.actions = 2
	await b.act()
	_check(b._prisoner.weapons == ["revolver"] and b._hung_gun == null and not b._prisoner.captive, "vapautettu ottaa aseensa")
	await _wait(0.4)
	await _shot("194_aseistettu")
	var foe: Unit = b.enemies[0]
	for e: Unit in b.enemies:
		e.max_hp = 99999
		e.hp = 99999
		e.alert = true
	var near_him: Array = []
	for x in range(-4, 5):
		for y in range(-4, 5):
			var c: Vector3i = b._prisoner.cell + Vector3i(x, y, 0)
			if b.grid.is_free(c) and Combat.distance(c, b._prisoner.cell) >= 2 and EnemyAI.shot_value(b.grid, b._prisoner, b._prisoner.cell, c) > 0.0:
				near_him.append(c)
	_check(not near_him.is_empty(), "viholliselle löytyy paikka")
	_place(b, foe, near_him[0])
	var full: int = b._prisoner.ammo["revolver"]
	for i in 4:
		if b._prisoner.ammo["revolver"] == full:
			await b._run_friend(b._prisoner)
	_check(b._prisoner.ammo["revolver"] < full, "vapautettu ampuu: %d / %d" % [b._prisoner.ammo["revolver"], full])
	_check(Combat.distance(b._prisoner.cell, b.player.cell) <= 4, "vapautettu pysyy lähellä: %d" % Combat.distance(b._prisoner.cell, b.player.cell))
	b._looted = true
	b._prisoner.captive = false
	_place(b, b.player, b.grid.nearest_free(b._start))
	_place(b, b._prisoner, b.grid.nearest_free(b._start))
	b._check_over()
	_check(b._done and b.state == b.State.PLAYER and b._hud._buttons["return"].visible, "tehtävä on suoritettu, taistelu jatkuu")
	_check(b._action_here() == "" and b._exit_tiles().is_empty(), "suoritetusta tehtävästä ei enää paeta")
	b._refresh_player_view()
	# Kohta 156: nappi on keskellä kellon ja tavoitteen välissä, eikä klikkaus mene siitä läpi
	for id: String in ["en", "fi"]:
		Lang.use(id, false)
		b._hud.relabel()
		b._refresh_player_view()
		await _wait(0.3)
		var spot: Rect2 = b._hud._buttons["return"].get_global_rect()
		var view: Vector2 = b._hud._root.size
		_check(absf(spot.get_center().x - view.x / 2.0) < 2.0 and spot.position.y >= maxf(b._hud._turn.get_global_rect().end.y, b._hud.dial.get_global_rect().end.y) and (b._hud._goal.text == "" or b._hud._goal.get_global_rect().position.y >= spot.end.y) and (not b._hud._arrow.visible or b._hud._arrow.position.y - 16.0 > b._hud._goal.get_global_rect().end.y - 6.0),
				"nappi mahtuu kellon alle (%s): %s, tavoite %s, nuoli %s" % [id, spot, b._hud._goal.get_global_rect(), b._hud._arrow.position])
	if DisplayServer.get_name() != "headless":
		var home: Button = b._hud._buttons["return"]
		home.disabled = true
		var before: Vector3i = b.player.cell
		for down: bool in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = down
			click.position = home.get_global_transform_with_canvas() * (home.size / 2.0)
			click.global_position = click.position
			root.push_input(click)
		await _wait(0.5)
		_check(b.state == b.State.PLAYER and b.player.cell == before, "himmeän napin klikkaus ei tee mitään")
		home.disabled = false
	await _shot("127_palaa")
	b._hurt(b._prisoner, 99999)
	b._check_over()
	_check(b.state == b.State.PLAYER, "vangin kuolema ei enää kaada tehtävää")
	_place(b, b.player, b.grid.nearest_free(b._start + Vector3i(6, 0, 0)))
	b.end_turn()
	await _until(func() -> bool: return b.state in [b.State.PLAYER, b.State.OVER])
	_check(b.state == b.State.PLAYER and b._done, "vuorot jatkuvat")
	var money := Campaign.number("money")
	var pay := Campaign.reward_of(Campaign.state["mission"])
	b._bags.append({"cell": b.player.cell + Vector3i(2, 0, 0), "loot": {"iron": 1}, "node": Node3D.new()})
	b.player.actions = 0
	b._on_command("return")
	_check(b.state == b.State.OVER and Campaign.number("money") >= money + pay and not b.loot.has("iron") and Campaign.state["wins"] == 1, "nappi antaa palkkion, elossa olevien aikana maan saalis jää")
	# Kaikki kuolleet: saalis tulee itsestään, Toipuja ei paranna
	b = await _mission("kill", 1)
	for e: Unit in b.enemies.duplicate():
		e.last_breath_used = true
		b._hurt(e, 9999)
	_check(b._done and b.state == b.State.PLAYER, "Tapa kaikki: taistelu ei lopu itsestään")
	b._filming = false
	await _wait(0.2)
	b.player.hp = 20
	b.end_turn()
	await _until(func() -> bool: return b.state == b.State.PLAYER and b.turn_number == 2)
	_check(b.player.stat("regen") > 0.0 and b.player.hp == 20 and b.turn_number == 2, "Toipuja ei paranna, kun vihollisia ei ole")
	await _shot("127_kaikki")
	money = Campaign.number("money")
	pay = Campaign.reward_of(Campaign.state["mission"])
	b._bags.append({"cell": b.player.cell + Vector3i(2, 0, 0), "loot": {"iron": 1}, "node": Node3D.new()})
	b._on_command("return")
	_check(b.state == b.State.OVER and Campaign.number("money") >= money + pay and b.loot.get("iron", 0) >= 1, "kaikki poissa: maan saalis tulee mukaan")
	# Kuolema on kuolema suorituksen jälkeenkin
	b = await _mission("hunt", 2, {"boss": Campaign.state["bosses"][0]["name"]})
	b._boss.last_breath_used = true
	b._hurt(b._boss, 9999)
	_check(b._done, "pomon kuolema suorittaa tehtävän")
	b.player.last_breath_used = true
	b._hurt(b.player, 99999)
	_check(b.state == b.State.OVER and b._death["killer"] != "", "kuolema on yhä kuolema")
	# Harjoitus loppuu heti kuten ennen
	b = await _open_battle("ranch", "kill", 72)
	for e: Unit in b.enemies.duplicate():
		e.last_breath_used = true
		b._hurt(e, 9999)
	_check(b.state == b.State.OVER, "harjoitus loppuu heti")


## Kohta 128: +5 osumiin, kun kukaan ei ole huomannut pelaajaa.
func _test_surprise() -> void:
	Engine.time_scale = 8.0
	var b := await _open_battle("ranch", "kill", 73, {"difficulty": 2, "knives": 2})
	var p: Unit = b.player
	var foe: Unit = b.enemies[0]
	var other: Unit = b.enemies[1]
	for e: Unit in b.enemies:
		e.alert = false
	var total := func(shooter: Unit, target: Unit, id: String, head: bool, how: String) -> int:
		return b._hit_info(shooter, target, id, head, how, 0)["total"]
	for shot: Array in [["revolver", false, ""], ["revolver", true, ""], ["knife", false, ""], ["knife", false, "throw"]]:
		foe.alert = false
		var with: int = total.call(p, foe, shot[0], shot[1], shot[2])
		foe.alert = true
		_check(with == total.call(p, foe, shot[0], shot[1], shot[2]) + 5, "yllätys +5: %s" % [shot])
	foe.alert = false
	var info: Dictionary = b._hit_info(p, foe, "revolver", false, "", 0)
	_check(info["mods"].any(func(m: Array) -> bool: return m[0] == "yllätys" and m[1] == 5), "erittelyssä on oma rivi")
	var calm: int = info["total"]
	other.alert = true
	_check(total.call(p, foe, "revolver", false, "") == calm - 5, "yhdenkin vihollisen hälytys poistaa bonuksen")
	other.alert = false
	_check(not b._stats(foe, foe.weapons[0], p).has("surprise"), "vihollinen ei saa bonusta")
	# Laukaus hälyttää, joten seuraava on tavallinen
	_place(b, p, b.grid.nearest_free(foe.cell + Vector3i(3, 0, 0)))
	foe.max_hp = 9999
	foe.hp = 9999
	p.actions = 2
	await b._fire_gun(p, foe, "revolver")
	_check(foe.alert and not b._stats(p, "revolver", foe).has("surprise"), "laukauksen jälkeen bonusta ei ole")
	# Lyönnin ääni hälyttää kohteen, mutta isku on silti yllätys
	for e: Unit in b.enemies:
		e.alert = false
	_place(b, p, b.grid.nearest_free(foe.cell + Vector3i(1, 0, 0)))
	await b._wind_up(p, "knife", foe.cell)
	_check(foe.alert and b._stats(p, "knife", foe).has("surprise") and b._off_guard(foe), "lyönti on yllätys, vaikka ääni hälyttää: %s" % [foe.alert])
	b._forget_unaware()
	for e: Unit in b.enemies:
		e.alert = false
	await b._strike(p, foe, "knife")
	_check(foe.alert and b._unaware.is_empty() and not b._stats(p, "knife", foe).has("surprise"), "seuraava lyönti on tavallinen")
	for e: Unit in b.enemies:
		e.alert = false
	await b._throw_knife(p, foe)
	_check(b._unaware.is_empty() and not b._sneak, "heiton jälkeen yllätys on ohi")


## Kohdat 129 ja 130: hiipiminen, Yllättäjä, Varjotappaja ja viereen päätetty vuoro.
func _test_sneak() -> void:
	Engine.time_scale = 8.0
	var b := await _open_battle("ranch", "kill", 74, {"difficulty": 2, "weapons": ["revolver", "bow"], "melee": "axe", "perks": ["taito", "taito", "taito", "hiipija", "hiipija", "yllattaja", "varjo"]})
	var p: Unit = b.player
	b._errands = false
	for e: Unit in b.enemies:
		e.alert = false
		e.last_breath_used = true
	EnemyAI.view = 12
	EnemyAI.lit = {}
	EnemyAI.notice = 99
	var foe: Unit = b.enemies[0]
	# Etäisyydet avoimella rivillä
	var far := func(behind: bool) -> int:
		var best := 0
		for x in b.grid.size.x:
			for y in b.grid.size.y:
				var c := Vector3i(x, y, 0)
				if c == foe.cell or not Combat.can_see(b.grid, foe.cell, c):
					continue
				foe.looks = Vector3i(signi(foe.cell.x - x), signi(foe.cell.y - y), 0) * (1 if behind else -1)
				if foe.is_behind(c) == behind and b._notices(foe, c, p):
					best = maxi(best, Combat.distance(foe.cell, c))
		return best
	_place(b, foe, b.grid.nearest_free(Vector3i(b.grid.size.x / 2, b.grid.size.y / 2, 0)))
	p.hold("revolver")
	var open: int = far.call(false)
	var back: int = far.call(true)
	b._on_command("sneak")
	_check(p.sneaking and p.move_range == 2.0, "hiipiessä liike 3 -> 2")
	_check(p.stealth() == 2 and far.call(false) <= 10 and far.call(true) == back - 2, "revolverilla 2 ruutua lähempää: %s" % [[open, back, far.call(false), far.call(true)]])
	b._refresh_player_view()
	await _shot("129_hiipii")
	p.hold("axe")
	_check(p.stealth() == 4 and far.call(true) == 0 and far.call(false) <= 8, "kirveellä 4 ruutua lähempää, selän takaa ei lainkaan")
	p.hold("bow")
	_check(p.stealth() == 4, "jousi lasketaan samoin kuin lyömäase")
	b._raise_alarm(foe)
	_check(not p.sneaking and p.move_range == 3.0, "hälytys lopettaa hiipimisen")
	b._on_command("sneak")
	_check(not p.sneaking, "taistelussa ei voi hiipiä")
	# Yllättäjä
	for shot: Array in [["revolver", 0.1], ["bow", 0.2], ["axe", 0.2]]:
		foe.alert = true
		var plain: float = b._stats(p, shot[0], foe)["crit"]
		foe.alert = false
		_check(is_equal_approx(b._stats(p, shot[0], foe)["crit"] - plain, shot[1]), "Yllättäjä: %s" % [shot])
	# Varjotappaja: hiljainen tappo antaa toiminnon ja jousi saa ampua uudelleen
	for e: Unit in b.enemies:
		e.alert = false
	_place(b, p, b.grid.nearest_free(foe.cell + Vector3i(1, 0, 0)))
	b.state = b.State.BUSY
	p.actions = 1
	p.shots_left = 0
	p.fired = {"bow": 1}
	b._mark_unaware(p)
	b._blame(p, "bow")
	b._hurt(foe, 9999)
	_check(p.actions == 2 and p.shots_left == 1 and p.fired["bow"] == 0, "Varjotappaja antaa toiminnon ja hyökkäyksen")
	b._hurt(b.enemies[0], 9999)
	_check(p.actions == 2, "vain kerran vuorossa")
	b._forget_unaware()
	# Vuoro vihollisen vieressä
	b = await _open_battle("ranch", "kill", 74, {"difficulty": 2})
	p = b.player
	b._errands = false
	foe = b.enemies[0]
	for e: Unit in b.enemies:
		e.alert = false
	EnemyAI.view = 0
	_place(b, p, b.grid.nearest_free(foe.cell + Vector3i(1, 0, 0)))
	foe.looks = foe.cell - p.cell
	var near: bool = Combat.can_strike(b.grid, foe.cell, p.cell)
	b._catch_beside()
	_check(near and foe.alert, "viereen päätetty vuoro paljastaa myös selän takaa")
	foe.alert = false
	_place(b, p, b.grid.nearest_free(foe.cell + Vector3i(3, 0, 0)))
	b._catch_beside()
	_check(not foe.alert, "kauempana ei paljastu")
	Campaign.start(false, {"first": "Bob", "last": "", "woman": false})
	Campaign.state["perks"] = ["taito", "taito", "taito", "vartio", "hiipija", "hiipija", "yllattaja"]
	Campaign.state["kill_points"] = 2
	change_scene_to_file("res://town.tscn")
	await _wait(1.0)
	current_scene.open("perks")
	current_scene._panel.show_tree("kill")
	await _wait(0.8)
	await _shot("129_tappopuu")


## Kohta 149: seinä katkaisee näkölinjan myös pelaajalta.
func _test_eyes() -> void:
	Engine.time_scale = 8.0
	var b := await _open_battle("ranch", "kill", 74, {"difficulty": 2, "weapons": ["revolver", "shotgun"]})
	var p: Unit = b.player
	var foe: Unit = b.enemies[0]
	b._errands = false
	EnemyAI.view = 12
	EnemyAI.lit = {}
	for c: Vector3i in b.grid.props.keys():
		if is_instance_valid(b.grid.props[c].node):
			b.grid.props[c].node.queue_free()
	b.grid.props.clear()
	b.grid.blocked.clear()
	for y in range(4, 17):
		var post := Vector3i(10, y, 0)
		b.grid.props[post] = Prop.new("W", post)
		b.add_child(b.grid.props[post].build_node())
	b.grid.changed()
	for e: Unit in b.enemies:
		e.alert = false
		e.last_breath_used = true
		e.errand = {}
		if e != foe:
			_place(b, e, b.grid.nearest_free(Vector3i(b.grid.size.x - 2, b.grid.size.y - 2, 0)))
	var ready := func(at: Vector3i, there: Vector3i) -> void:
		_place(b, p, at)
		_place(b, foe, there)
		p.actions = 2
		b.state = b.State.PLAYER
		b._rig.focus(Unit.cell_to_world(Vector3i(10, 10, 0)), true)
		b._refresh_player_view()
		b._update_fog()
	ready.call(Vector3i(8, 10, 0), Vector3i(12, 10, 0))
	_check(b._in_range(foe.cell) and not b._in_sight(foe.cell) and not b._seen(foe) and not foe.visible, "seinän takana oleva ei näy, vaikka hän on 4 ruudun päässä")
	_check(not b._notices(foe, p.cell, p), "eikä hän näe pelaajaa")
	_check(b.grid.routes_to(p.cell).keys().all(func(c: Vector3i) -> bool: return b._glimpsed(c) == b._in_sight(c)), "piirtäminen näkee samat ruudut kuin säännöt")
	var said: Array = b._hud.history.duplicate()
	b._say(foe, "testaa", "Hei")
	_check(said == b._hud.history, "loki vaikenee piilossa olevasta")
	# Vika 52: kelluvat tekstit ja loki eivät paljasta piilossa olevaa
	var floats: int = b._effects.get_child_count()
	said = b._hud.history.duplicate()
	b._raise_alarm(foe)
	b._give_injury(foe, "kasi")
	b._float(foe, Vector3.ZERO, "-10", Color.RED)
	_check(b._effects.get_child_count() == floats and said == b._hud.history, "huutomerkki, vaurio ja vamma eivät näy seinän läpi")
	foe.injuries.clear()
	foe.refresh_stats()
	foe.alert = false
	b.weapon = "revolver"
	_check(not b._aim_info(foe.cell)["ok"], "seinän läpi ei voi tähdätä")
	b.weapon = ""
	await _wait(0.5)
	await _shot("149_seinan_takana")
	# Hiiren vihje on sama kuin tyhjässä ruudussa
	var cow: Prop = b.Cow.new(Vector3i(12, 8, 0), {"pen": Rect2i(), "cows": []})
	cow.node = MeshInstance3D.new()
	b.add_child(cow.node)
	b._cows.append(cow)
	b.grid.blocked[cow.cell] = cow.display_name
	b.grid.changed()
	for at: Vector3i in [Vector3i(9, 5, 0), Vector3i(3, 10, 0)]:
		_place(b, p, at)
		b._refresh_player_view()
		for c: Vector3i in [foe.cell, cow.cell]:
			b._hover = c
			b._refresh_hover()
			var told: String = b._hud._hint.text
			var near: bool = b._reach["cost"].has(c + Vector3i(1, 0, 0)) and b._reach["cost"].has(c - Vector3i(1, 0, 0))
			_check(not b._in_sight(c) and told.begins_with("Matka") == near and (near or told == "Liian kaukana"), "piilossa olevan ruutu näyttää tyhjältä: %s" % told)
	b._hover = b.NO_CELL
	b._cows.erase(cow)
	cow.node.queue_free()
	b.grid.blocked.erase(cow.cell)
	b.grid.changed()
	_place(b, p, Vector3i(8, 10, 0))
	foe.revealed = true
	b._update_fog()
	_check(b._seen(foe) and foe.visible, "laukaus paljastaa ampujan seinän takaa")
	foe.revealed = false
	b.grid.props[Vector3i(10, 10, 0)].node.queue_free()
	b.grid.props.erase(Vector3i(10, 10, 0))
	b.grid.changed()
	b._update_fog()
	_check(b._seen(foe) and foe.visible, "aukosta näkee")
	await _wait(0.5)
	await _shot("149_aukosta")
	# Kulman takaa kurkistaminen toimii kumpaankin suuntaan
	ready.call(Vector3i(9, 4, 0), Vector3i(12, 3, 0))
	_check(b._seen(foe) and Combat.can_see(b.grid, foe.cell, p.cell), "kulman takaa voi kurkistaa")
	# Liike pysähtyy, kun uusi vihollinen tulee näkyviin
	var step := func(alert: bool, met: bool) -> int:
		ready.call(Vector3i(6, 8, 0), Vector3i(14, 10, 0))
		foe.looks = Vector3i(1, 0, 0)
		foe.alert = alert
		if not met:
			b._met.erase(foe)
		b._refresh_player_view()
		var hidden: bool = not b._seen(foe)
		var goal := Vector3i(6, 11, 0)
		var went: bool = b._reach["cost"].has(goal) and await b.try_move(goal)
		_check(hidden and went, "lähtö seinän takaa onnistuu")
		await _until(func() -> bool: return b.state == b.State.PLAYER)
		return p.cell.y
	var calm: int = await step.call(false, true)
	var fresh: int = await step.call(true, false)
	var known: int = await step.call(true, true)
	_check(calm < 11 and fresh < 11 and known == 11, "uusi vihollinen pysäyttää liikkeen, taistelussa jo nähty ei: %s" % [[calm, fresh, known]])
	# Kohta 167: keskeytyneen liikkeen saa kävellä loppuun samalla hinnalla
	var halt := func(goal: Vector3i, actions: int) -> Array:
		ready.call(Vector3i(6, 8, 0), Vector3i(14, 10, 0))
		b._rest = {}
		foe.looks = Vector3i(1, 0, 0)
		foe.alert = true
		b._met.erase(foe)
		p.actions = actions
		b._refresh_player_view()
		var price: int = b._move_price(goal)
		var whole: float = b._move_cost[goal]
		await b.try_move(goal)
		await _until(func() -> bool: return b.state == b.State.PLAYER)
		return [price, whole, actions - p.actions]
	var turn: int = b.turn_number
	var walked: Array = await halt.call(Vector3i(6, 11, 0), 1)
	_check(walked[0] == 1 and p.actions == 0 and b.turn_number == turn and b.state == b.State.PLAYER, "vuoro ei lopu, kun loppumatkaa on: %s, %s" % [walked, b._rest])
	var gone: float = p.cell.y - 8
	_check(is_equal_approx(b._rest.get("left", 0.0), walked[1] - gone) and b._rest["price"] == 0, "jäljellä suunniteltu miinus kuljettu: %s" % b._rest)
	_check(b._reach["cost"].keys().all(func(c: Vector3i) -> bool: return b._move_cost[c] <= b._rest["left"] + 0.01) and b._range_overlay._tiles.size() > 0, "vain loppumatkan ruudut näkyvät")
	b._on_command("parry")
	_check(not b._rest.is_empty(), "ilmainen nappi ei vie loppumatkaa")
	var aside: Vector3i = p.cell + Vector3i(-1, 0, 0)
	_check(b._move_price(aside) == 0 and await b.try_move(aside) and p.cell == aside and p.actions == 0, "suunnan saa vaihtaa ilmaiseksi")
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	# Kahden toiminnon liike: loput maksaa enintään toisen toiminnon
	var far := Vector3i(6, 13, 0)
	walked = await halt.call(far, 2)
	_check(walked[0] == 2 and walked[2] == 1 and b._rest["price"] == 1 and is_equal_approx(b._rest["left"], walked[1] - (p.cell.y - 8)), "kahden toiminnon liike keskeytyi: %s, %s" % [walked, b._rest])
	_check(b._move_price(far) == 1 and await b.try_move(far) and p.cell == far and p.actions == 0, "loput maksaa toisen toiminnon")
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	# Muu teko vie loppumatkan
	walked = await halt.call(Vector3i(6, 11, 0), 2)
	p.ammo["revolver"] = 1
	_check(not b._rest.is_empty() and await b.try_reload("revolver") and b._rest.is_empty(), "lataus vie loppumatkan")
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	walked = await halt.call(Vector3i(6, 11, 0), 2)
	b.end_turn()
	_check(b._rest.is_empty(), "vuoron lopetus vie loppumatkan")
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	# Kohta 168: yhteinen HP, sama kestävyys kuin kahdella peräkkäisellä palkilla
	var wrong := []
	for kind: String in Rules.section("props"):
		if Rules.section("props")[kind]["material"] == "liha" or Rules.section("props")[kind].get("brittle", false):
			continue
		for hit: float in [7.0, 40.0, 95.0, 100.0, 333.0, 5000.0]:
			var prop := Prop.new(kind, Vector3i.ZERO)
			var level: int = prop.level
			var first: float = prop._own_hp
			var bar: float = first
			while level > 0:
				var spill := hit
				while level > 0 and spill >= bar:
					spill -= bar
					level -= 1
					bar = first * 0.5
				bar -= spill
				prop.damage(hit)
				if prop.level != level or (level > 0 and not is_equal_approx(prop.level_hp(), bar)):
					wrong.append([kind, hit, prop.level, level, prop.level_hp(), bar])
					break
	# Kohta 195: pystyyn jää sama runko ilman lehviä
	var oak := Prop.new("T", Vector3i.ZERO)
	oak.voxels = load("res://scripts/voxels.gd").prop("T", Vector3i.ZERO)
	oak.node = MeshInstance3D.new()
	oak._level_voxels = oak.voxels.size()
	for round in 6:
		oak.damage(40)
		oak.carve(Vector3(0.5, 0.5, 0.5))
		if oak.level == 2:
			_check(oak.voxels.keys().any(func(v: Vector3i) -> bool: return v.y > 20), "pystyssä oleva puu pysyy puuna: %d palaa" % oak.voxels.size())
	_check(oak.level == 1 and not oak.voxels.is_empty() and oak.voxels.keys().all(func(v: Vector3i) -> bool: return v.y < 12), "katkenneesta puusta jää kanto: taso %d, %d palaa" % [oak.level, oak.voxels.size()])
	oak.node.free()
	_check(wrong.is_empty(), "suojat putoavat ja tuhoutuvat samassa kohdassa kuin ennen: %s" % [wrong.slice(0, 4)])
	var tree := Prop.new("T", Vector3i.ZERO)
	var seen := [tree.max_hp()]
	for i in 3:
		tree.damage(95)
		seen.append([tree.hp, tree.level])
	_check(seen == [300.0, [205.0, 2], [110.0, 2], [15.0, 1]], "puu 300 HP: %s" % [seen])
	_check(b._prop_hint(Prop.new("W", Vector3i.ZERO), [40, 60]).contains("360 / 360 HP") and b._prop_hint(Prop.new("W", Vector3i.ZERO), [40, 60]).contains("120"), "vihje näyttää yhteisen HP:n ja rajan")


## Kohta 148: lehmillä on HP ja oma tekoäly.
func _test_cows() -> void:
	Engine.time_scale = 8.0
	var fresh := func() -> Node:
		var made := await _open_battle("ranch", "kill", 74, {"difficulty": 1, "weapons": ["revolver", "shotgun"], "melee": "axe"})
		made._errands = false
		for e: Unit in made.enemies:
			e.alert = false
			e.last_breath_used = true
			e.max_hp = 100000
			e.hp = 100000
		made.player.max_hp = 100000
		made.player.hp = 100000
		return made
	var b: Node = await fresh.call()
	var p: Unit = b.player
	_check(b._cows.size() >= 2 and b._cows.all(func(c: Object) -> bool: return c.hp == 120.0 and b.grid.blocked.has(c.cell) and not b.grid.props.has(c.cell)), "lehmiä %d, 120 HP" % b._cows.size())
	var herd: Dictionary = b._herds[0]
	var pen: Rect2i = herd["pen"]
	var inside := func(c: Vector3i) -> bool: return pen.grow(-1).has_point(Vector2i(c.x, c.y))
	# Rauhassa: ruutu kerrallaan, aitauksessa pysyen
	var moves := 0
	var ok := true
	for i in 40:
		var old: Array = b._heads(herd).map(func(c: Object) -> Vector3i: return c.cell)
		b._drive(b._heads(herd))
		var now: Array = b._heads(herd).map(func(c: Object) -> Vector3i: return c.cell)
		for k in old.size():
			moves += int(old[k] != now[k])
			ok = ok and Combat.plan(old[k] - now[k]).length() <= 1.0 and inside.call(now[k]) and b.grid.blocked.has(now[k])
	_check(ok and moves > 5 and moves < 60, "rauhalliset lehmät siirtyvät %d kertaa 40 kierroksessa" % moves)
	_check(b.grid.blocked.values().count("Lehmä") == b._cows.size(), "varatut ruudut täsmäävät")
	# Säikähdys: kauemmas äänestä, aita kestää
	var fences := func() -> int: return b.grid.props.values().filter(func(q: Object) -> bool: return q.kind == "f").size()
	var posts: int = fences.call()
	var noise := Vector3i(pen.position.x - 3, pen.position.y + pen.size.y / 2, 0)
	var far := func() -> float: return b._heads(herd).map(func(c: Object) -> float: return Combat.plan(c.cell - noise).length()).reduce(func(a: float, c: float) -> float: return a + c)
	var near_by: float = far.call()
	b._startle(noise, 12)
	await b._herd_turn()
	await b._herd_turn()
	_check(far.call() >= near_by and b._heads(herd).all(func(c: Object) -> bool: return c.scared == 0 and inside.call(c.cell)) and fences.call() == posts, "säikähtäneet siirtyvät kauimmaiseen laitaan: %.1f -> %.1f" % [near_by, far.call()])
	# Tähtäys ja osuma
	var cow: Object = b._heads(herd)[0]
	var spot: Vector3i = b.NO_CELL
	for c: Vector3i in b.grid.flood(cow.cell, 5.0)["cost"]:
		if inside.call(c) and b.grid.is_free(c) and Combat.can_see(b.grid, c, cow.cell) and Combat.distance(c, cow.cell) >= 2:
			spot = c
	if spot == b.NO_CELL:
		spot = b.grid.nearest_free(cow.cell)
	_place(b, p, spot)
	p.actions = 2
	p.shots_left = 2
	b._refresh_player_view()
	b._rig.focus(Unit.cell_to_world(cow.cell), true)
	await _wait(0.5)
	b.weapon = "revolver"
	b.mode = ""
	var aim: Dictionary = b._aim_info(cow.cell)
	_check(aim["ok"] and aim["targets"].is_empty() and "120 / 120" in aim["hint"], "lehmää voi tähdätä: %s" % aim["hint"])
	await _shot("148_tahtays")
	var foes: int = b.enemies.size()
	var xp: Variant = Campaign.state.get("xp", 0)
	_check(await b.try_attack(cow.cell) and cow.hp < 120.0 and cow.hp >= 80.0, "revolveri osuu lehmään: %d HP" % cow.hp)
	_check(not herd in b._herds and fences.call() < posts and b._heads(herd).all(func(c: Object) -> bool: return not inside.call(c.cell) and b.grid.blocked.has(c.cell) and is_instance_valid(c.node)), "lauma murtaa aidan ja jää kentälle: %s" % [b._heads(herd).map(func(c: Object) -> Vector3i: return c.cell)])
	await _wait(2.5)
	_check(b._heads(herd).all(func(c: Object) -> bool: return c.node.position.distance_to(Unit.cell_to_world(c.cell)) < 0.1), "mallit ovat omissa ruuduissaan")
	b._rig.focus(Unit.cell_to_world(cow.cell), true)
	EnemyAI.view = 60
	await _wait(0.5)
	await _shot("148_karanneet")
	# Karannut juoksee osumasta heti
	var was: Vector3i = cow.cell
	b._attacker = p
	b._hurt_cow(cow, 10, was + Vector3i(0, 3, 0))
	b._settle()
	_check(cow.cell != was and Combat.plan(cow.cell - was).length() <= 6.0, "karannut juoksee osumasta: %s -> %s" % [was, cow.cell])
	await _wait(1.5)
	# Kuolema
	was = cow.cell
	b._attacker = p
	b._hurt_cow(cow, 500, was + Vector3i(1, 0, 0))
	b._settle()
	await _wait(0.5)
	_check(not cow in b._cows and b.grid.is_free(was) and is_instance_valid(cow.node) and b.enemies.size() == foes and Campaign.state.get("xp", 0) == xp and b.state != b.State.OVER, "kuollut lehmä jää maahan, ei estä kulkua eikä anna palkkiota")
	await _shot("148_kuollut")
	# Räjähdys, haulikko ja tuli
	b = await fresh.call()
	p = b.player
	herd = b._herds[0]
	cow = b._heads(herd)[0]
	b.explode(cow.cell, "tnt", p)
	await _wait(1.0)
	_check(cow.hp < 120.0 and not herd in b._herds, "räjähdys osuu lehmään: %d" % cow.hp)
	b = await fresh.call()
	p = b.player
	cow = b._cows[0]
	var side: Vector3i = b.grid.nearest_free(cow.cell)
	_place(b, p, side)
	p.actions = 2
	p.shots_left = 2
	b._refresh_player_view()
	b.weapon = "shotgun"
	aim = b._aim_info(cow.cell)
	_check(aim["ok"] and Lang.t("Lehmä") in aim["hint"] and await b.try_attack(cow.cell) and cow.hp < 120.0, "haulikko osuu lehmään: %s" % aim["hint"])
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	# Puukon heitto
	b = await fresh.call()
	p = b.player
	cow = b._cows[0]
	_place(b, p, b.grid.nearest_free(cow.cell))
	p.actions = 2
	p.shots_left = 2
	p.knives = [{"id": "knife"}] if p.knives.is_empty() else p.knives
	var blades: int = p.knives.size()
	b._refresh_player_view()
	b.weapon = "knife"
	b.mode = "throw"
	herd = cow.herd
	was = cow.cell
	aim = b._aim_info(cow.cell)
	_check(aim["ok"] and await b.try_attack(cow.cell) and cow.hp < 120.0 and p.knives.size() == blades - 1 and b._dropped.size() >= 1, "puukon voi heittää lehmään: %s, %d HP" % [aim["hint"], cow.hp])
	_check(not herd in b._herds and cow.cell != was, "puukon osuma ajaa lauman liikkeelle heti (vika 54)")
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	b = await fresh.call()
	cow = b._cows[0]
	was = cow.cell
	b._kindle(was + Vector3i(1, 0, 0), null, 3, true)
	b._drive(b._cows)
	_check(Combat.plan(cow.cell - was - Vector3i(1, 0, 0)).length() > 1.0 and not b.fires.has(cow.cell), "lehmä pakenee tulta")
	# Koko kierros
	b.end_turn()
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	_check(b.state == b.State.PLAYER and b.grid.blocked.values().count("Lehmä") == b._cows.size(), "kierros kulkee loppuun")


## Kohdat 150 ja 151: pellot ja hiipijälle näkyvät havaintoalueet.
func _test_fields() -> void:
	Engine.time_scale = 8.0
	var g := _grid({})
	for x in range(6, 12):
		for y in range(5, 15):
			g.crop[Vector3i(x, y, 0)] = true
	var out := Vector3i(4, 10, 0)
	var seen: Array = range(6, 12).map(func(x: int) -> bool: return Combat.can_see(g, out, Vector3i(x, 10, 0)))
	_check(seen == [true, true, false, false, false, false], "viljaan näkee kaksi ruutua: %s" % [seen])
	_check(not Combat.can_see(g, out, Vector3i(14, 10, 0)) and Combat.can_see(g, Vector3i(8, 10, 0), Vector3i(9, 11, 0)), "pellon läpi ei näe, viereen näkee aina")
	var same := true
	for a: Vector3i in [out, Vector3i(5, 6, 0), Vector3i(8, 9, 0), Vector3i(13, 12, 0)]:
		for x in 18:
			for y in 18:
				same = same and Combat.can_see(g, a, Vector3i(x, y, 0)) == Combat.can_see(g, Vector3i(x, y, 0), a)
	_check(same, "vilja: näkyvyys on sama molempiin suuntiin")
	g.floors[Vector3i(4, 10, 1)] = Prop.new("=", Vector3i(4, 10, 1))
	g.sight.clear()
	_check(Combat.can_see(g, Vector3i(4, 10, 1), Vector3i(10, 10, 0)), "katolta näkee viljan yli")
	# Kentät
	var tall := 0
	var none := 0
	var most := 0
	var sheaves := 0
	var few := 0
	var fair := true
	for i in range(1, 41):
		var map := Maps.create("ranch", i, {"difficulty": 1 + i % 5})
		var grid := Grid.new()
		var spawns := Maps.fill(map, grid)
		var high: int = map["crops"].values().count("tall")
		tall += int(high > 0)
		none += int(map["crops"].is_empty())
		most = maxi(most, high)
		var here: int = grid.props.values().filter(func(q: Object) -> bool: return q.kind == "y").size()
		sheaves += here
		few += int("cut" in map["crops"].values() and here < 3)
		var cost := grid.routes_to(map["start"])
		fair = fair and spawns.all(func(s: Array) -> bool: return cost.has(s[1])) and map["crops"].keys().all(func(c: Vector2i) -> bool: return Combat.distance(Vector3i(c.x, c.y, 0), map["start"]) >= 4 and not map["roads"].has(c))
	var town := range(1, 61).filter(func(i: int) -> bool: return not Maps.create("ghost_town", i)["crops"].is_empty()).size()
	_check(fair and tall >= 38 and none == 0 and most <= 90 and few == 0, "karjatilat: korkeaa viljaa %d / 40, ilman peltoa %d, enintään %d ruutua, lyhteitä %d, alle kolmen lyhteen peltoja %d" % [tall, none, most, sheaves, few])
	_check(town >= 12 and town <= 36, "aavekaupungeissa pelto %d / 60" % town)
	_check(Maps.create("mine", 3)["crops"].is_empty(), "kaivoksella ei ole peltoa")
	# Leikattu pelto kuvaan
	for i in range(1, 41):
		var made := Maps.create("ranch", i)
		if "cut" in made["crops"].values():
			var cut := await _open_battle("ranch", "kill", i)
			var all: Array = cut._map["crops"].keys().filter(func(c: Vector2i) -> bool: return cut._map["crops"][c] == "cut")
			var mid: Vector2i = all[all.size() / 2] if not all.is_empty() else Vector2i.ZERO
			EnemyAI.view = 60
			cut._rig.focus(Unit.cell_to_world(Vector3i(mid.x, mid.y, 0)), true)
			await _wait(0.8)
			await _shot("150_sanki")
			break
	# Taistelussa
	var b := await _open_battle("ranch", "kill", 74, {"difficulty": 2, "weapons": ["revolver", "bow"], "melee": "axe", "perks": ["taito", "taito", "taito", "hiipija", "hiipija"]})
	var p: Unit = b.player
	b._errands = false
	EnemyAI.view = 12
	EnemyAI.lit = {}
	for e: Unit in b.enemies:
		e.alert = false
		e.last_breath_used = true
	var field: Array = b.grid.crop.keys()
	var middle: Vector3i = field[field.size() / 2]
	b._rig.focus(Unit.cell_to_world(middle), true)
	await _wait(0.8)
	await _shot("150_pelto")
	var foe: Unit = b.enemies[0]
	_place(b, p, b.grid.nearest_free(middle))
	b._refresh_player_view()
	await _wait(0.6)
	await _shot("150_viljassa")
	_check(not b._crops._tint.is_empty() and b._crops._tint.keys().all(func(c: Vector2i) -> bool: return b.grid.crop.has(Vector3i(c.x, c.y, 0))), "liikealue värjää viljan: %d ruutua" % b._crops._tint.size())
	# Kahina
	_place(b, foe, b.grid.nearest_free(p.cell + Vector3i(3, 0, 0)))
	foe.looks = Vector3i(1, 0, 0)
	p.set_sneaking(true)
	var steps: Array[Vector3i] = [middle]
	b._rustle(steps)
	var quiet: bool = not foe.alert
	p.set_sneaking(false)
	b._rustle(steps)
	_check(quiet and foe.alert, "viljassa kävely kuuluu, hiipiminen ei")
	# Räjähdys ja tuli
	foe.alert = false
	_place(b, foe, b.grid.nearest_free(Vector3i(3, 3, 0)))
	_place(b, p, b.grid.nearest_free(Vector3i(5, 3, 0)))
	b.explode(field[0], "tnt", p)
	_check(not b.grid.crop.has(field[0]) and b._crops._cells[Vector2i(field[0].x, field[0].y)] == "cut", "räjähdys kaataa viljan")
	var before: int = b.grid.crop.size()
	b._kindle(middle, p, 3, false)
	_check(not b.grid.crop.has(middle) and b.fires.has(middle), "palava ruutu ei enää peitä")
	# Yksittäinen palo voi jäädä pieneksi sattumalta, joten mitataan kymmenen palon keskiarvo.
	var whole: Dictionary = b.grid.crop.duplicate()
	var burnt := 0
	for k in 10:
		b.grid.crop = whole.duplicate()
		b.fires.clear()
		b.rng.seed = k
		b._kindle(middle, p, 3, false)
		for i in 5:
			await b._tick_fires()
		burnt += before - b.grid.crop.size()
	_check(burnt >= 50, "tuli leviää viljassa: %d palanutta ruutua kymmenessä palossa, kentällä %d" % [burnt, before])
	b._rig.focus(Unit.cell_to_world(middle), true)
	await _wait(0.8)
	await _shot("150_palo")
	# Havaintoalueet
	b = await _open_battle("ranch", "kill", 74, {"difficulty": 2, "weapons": ["revolver", "bow"], "melee": "axe", "perks": ["taito", "taito", "taito", "hiipija", "hiipija"]})
	p = b.player
	b._errands = false
	EnemyAI.view = 12
	EnemyAI.lit = {}
	for e: Unit in b.enemies:
		e.alert = false
	foe = b.enemies[0]
	_place(b, foe, b.grid.nearest_free(Vector3i(b.grid.size.x / 2, b.grid.size.y / 2, 0)))
	var spot: Vector3i = b.NO_CELL
	for c: Vector3i in b.grid.routes_to(foe.cell):
		if c.z == 0 and b.grid.is_free(c) and Combat.distance(c, foe.cell) == 8 and Combat.can_see(b.grid, foe.cell, c):
			spot = c
	_place(b, p, spot)
	foe.looks = Vector3i(signi(foe.cell.x - spot.x), signi(foe.cell.y - spot.y), 0)
	b._refresh_player_view()
	_check(b._senses.is_empty() and b._sense_overlay.multimesh.instance_count == 0, "ilman hiipimistä aluetta ei näy")
	b._on_command("sneak")
	var right: bool = b._senses.has(foe) and b._senses.keys().all(func(e: Unit) -> bool: return b._seen(e))
	var wrong := 0
	for x in b.grid.size.x:
		for y in b.grid.size.y:
			var c := Vector3i(x, y, 0)
			if b.grid.standable(c) and not b.grid.props.has(c):
				wrong += int(b._senses[foe].has(c) != (b._notices(foe, c, p) or Combat.can_strike(b.grid, foe.cell, c)))
	_check(right and wrong == 0, "alue on sama kuin havaitsemissääntö, eroja %d" % wrong)
	var wide: int = b._senses[foe].size()
	b._rig.focus(foe.position, true)
	await _wait(0.8)
	await _shot("151_alueet")
	b.weapon = "axe"
	p.hold("axe")
	b._refresh_player_view()
	_check(b._senses[foe].size() < wide, "kirves pienentää aluetta: %d -> %d" % [wide, b._senses[foe].size()])
	b.weapon = ""
	foe.looks = -foe.looks
	EnemyAI.view = 1
	b._refresh_player_view()
	_check(not b._senses.has(foe), "piilossa olevan alue ei näy")
	EnemyAI.view = 12
	b._on_command("sneak")
	_check(b._sense_overlay.multimesh.instance_count == 0, "alue katoaa, kun hiipiminen loppuu")
	# Nuoli ei kerro matkaa piilossa olevaan
	EnemyAI.view = 1
	b._update_goal()
	var goal: String = b._hud._goal.text if "_goal" in b._hud else ""
	EnemyAI.view = 60
	b._update_goal()
	_check(not Lang.t("ruutua") in goal, "nuoli ei kerro matkaa piilossa olevaan: %s" % goal)


## Kohta 131: tietämättömät viholliset kulkevat asioillaan.
func _test_errands() -> void:
	Engine.time_scale = 40.0
	var seen := {}
	var told := 0
	var most := 0
	var slowest := 0
	for number in 8:
		var kind: String = ["ranch", "bandit_camp", "street", "ranch", "bandit_camp", "canyon", "mine", "street"][number]
		if not kind in Maps.KINDS:
			kind = Maps.KINDS[number % Maps.KINDS.size()]
		var b := await _open_battle(kind, "kill", 900 + number, {"difficulty": 4})
		EnemyAI.view = 0
		var still: Array = b.enemies.filter(func(e: Unit) -> bool: return not b._is_chief(e) and Rules.has_tag(e.weapons[0], "rifle"))
		var homes: Array = still.map(func(e: Unit) -> Vector3i: return e.cell)
		for turn in 16:
			var before := {}
			for e: Unit in b.enemies:
				before[e] = e.cell
			var began := Time.get_ticks_usec()
			b._patrol()
			slowest = maxi(slowest, Time.get_ticks_usec() - began)
			await _until(func() -> bool: return b._walkers[0] == 0 and b.enemies.all(func(e: Unit) -> bool: return e.position.distance_to(Unit.cell_to_world(e.cell)) < 0.05))
			var moved := 0
			for e: Unit in b.enemies:
				moved += int(before[e] != e.cell)
				if maxi(absi(before[e].x - e.cell.x), absi(before[e].y - e.cell.y)) > 2:
					_check(false, "liikkuu enintään 2 ruutua: %s -> %s" % [before[e], e.cell])
				if not b._keeps_post(e, e.cell):
					_check(false, "vartija lähti kohteelta")
				if not e.errand.is_empty() and e.errand["kind"] != "lap" and e.errand.has("there"):
					seen[e.errand["kind"]] = seen.get(e.errand["kind"], 0) + 1
			if moved > maxi(1, b.enemies.size() / 2):
				_check(false, "enintään puolet liikkuu: %d / %d" % [moved, b.enemies.size()])
			most = maxi(most, moved)
			if b.grid.units.size() != b.enemies.size() + b.friends.size() + 1:
				_check(false, "ruudukon varaukset eivät täsmää")
		_check(still.map(func(e: Unit) -> Vector3i: return e.cell) == homes, "%s: tarkka-ampujat pysyvät" % kind)
		if number == 1:
			for e: Unit in b.enemies:
				told += int(not e.errand.is_empty())
			b._raise_alarm(b.enemies[0])
			_check(b.enemies[0].errand.is_empty(), "hälytys keskeyttää arjen")
	# Pomotkin liikkuvat, Tex vain tasanteillaan
	for goal: Array in [["tex", ""], ["jack", ""], ["hopea", ""], ["", "nemesis"]]:
		var kinds: Array = Maps.BOSS_KINDS.keys().filter(func(k: String) -> bool: return Maps.BOSS_KINDS[k] == goal[0])
		var b := await _open_battle("ranch" if kinds.is_empty() else kinds[0], "boss" if goal[1] == "" else goal[1], 950, {"difficulty": 4})
		EnemyAI.view = 0
		for e: Unit in b.enemies:
			e.alert = false
		var boss: Unit = b._boss
		var high: bool = boss.cell.z > 0
		var steps := 0
		for turn in 20:
			var at := boss.cell
			b._patrol()
			await _until(func() -> bool: return b.enemies.all(func(e: Unit) -> bool: return e.position.distance_to(Unit.cell_to_world(e.cell)) < 0.05))
			steps += int(boss.cell != at)
			if (boss.cell.z > 0) != high:
				_check(false, "pomo vaihtoi tasoa: %s" % boss.cell)
		_check(steps >= 3, "%s liikkuu: %d / 20 vuoroa, ylhäällä %s" % [boss.display_name, steps, high])
		print("ok    pomo ", boss.display_name, " ", steps, " ylhäällä ", high)
	# Väijytys: saapuneilla ei ole vanhaa kierrosta kesken
	for number in 3:
		var b := await _open_battle("ranch", "ambush", 970 + number, {"difficulty": 4})
		EnemyAI.view = 0
		_check(b._waiting.all(func(e: Unit) -> bool: return e.errand.is_empty()), "odottavilla väijyttäjillä ei ole asioita")
		await b._arrive()
		var walked := {}
		for turn in 25:
			var at := {}
			for e: Unit in b.enemies:
				e.alert = false
				at[e] = e.cell
			b._patrol()
			await _until(func() -> bool: return b.enemies.all(func(e: Unit) -> bool: return e.position.distance_to(Unit.cell_to_world(e.cell)) < 0.05))
			for e: Unit in b.enemies:
				if at[e] != e.cell and not e.march:
					walked[e] = true
		_check(walked.size() >= 2, "väijyttäjät elävät perille päästyään: %d / %d" % [walked.size(), b.enemies.size()])
	_check(seen.size() >= 4 and most >= 2, "arki: %s, liikkeellä enintään %d, hitain vuoro %.1f ms" % [seen, most, slowest / 1000.0])
	print("ok    arki ", seen, " hitain ", slowest / 1000.0, " ms")


## Kohta 132: aarteesta tarvikkeita, harvoin ase.
func _test_treasure() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 132
	var tiers := [0, 0, 0]
	for i in 20000:
		var skulls := 1 + i % 5
		var found := Campaign.roll_treasure(dice, skulls)
		var amount := 0
		for id: String in found:
			if id != "guns":
				amount += int(found[id])
		if amount != 3 + skulls or found.get("guns", []).size() > 1:
			_check(false, "väärä määrä: %s" % [found])
			break
		for gun: String in found.get("guns", []):
			tiers[Rules.tier(gun)] += 1
	_check(absf(tiers[0] / 200.0 - 20.0) < 1.5 and absf(tiers[1] / 200.0 - 4.6) < 0.8 and absf(tiers[2] / 80.0 - 1.0) < 0.5, "aseita: %s / 20000" % [tiers])
	_test_tiers(dice)
	await _test_broken()
	Campaign.start(false, {"first": "Bob", "last": "", "woman": false})
	for id: String in Rules.section("loot")["kinds"]:
		Campaign.state[id] = 0
	var b := await _mission("treasure", 2)
	b._done = true
	b._finish("win")
	var got := 0
	for id: String in Rules.section("loot")["kinds"]:
		got += Campaign.number(id)
	_check(b._bags.is_empty() and got == 5, "2 pääkallon aarteesta 5 tarviketta: %d" % got)
	var most := {}
	for skulls: int in [1, 3, 5]:
		most[skulls] = 0
		for i in 400:
			b.enemies[0].arm(["revolver"], "", [], Voxels.guns())
			Foes.prepare(b.enemies[0], "hard", skulls, dice, Voxels.guns(), true)
			most[skulls] = maxi(most[skulls], Rules.tier(b.enemies[0].weapons[0]))
	_check(most == {1: 1, 3: 1, 5: 2}, "vihollisten korkein taso: %s" % [most])
	await _wait(0.4)
	await _shot("132_aarre")
	Lang.use("en", false)
	_check(Lang.t(Rules.section("objectives")["treasure"]["text"]) == "Dig up the treasure and return", "teksti myös englanniksi")


## Kohdat 139 ja 140: palkkiot, kokemus ja vihollisten rikkinäiset aseet.
func _test_broken() -> void:
	Campaign.start(false, {"first": "Bob", "last": "", "woman": false})
	var s := Campaign.state
	_check([1, 2, 3, 4, 5].map(func(n: int) -> int: return Campaign.base_reward("kill", n)) == [80, 140, 230, 360, 550].map(func(n: int) -> int: return roundi(n * float(Rules.section("objectives")["kill"]["bonus"]) / 5.0) * 5)
			and [1, 2, 3, 4, 5].map(Campaign.mission_xp) == [40, 80, 140, 220, 340], "palkkiot ja kokemus pääkalloittain")
	s.erase("new_pay")
	s["missions"][0]["reward"] = 11
	Campaign._update_old_save()
	_check(s["missions"][0]["reward"] == Campaign.base_reward(s["missions"][0]["objective"], int(s["missions"][0]["difficulty"])) and s["new_pay"], "vanhan tallennuksen tehtävä saa uuden palkkion")
	var id := "rifle~1~damage=20!0"
	_check(Rules.broken(id) and Rules.tier(id) == 1 and Rules.mods(id) == {"damage": 20} and Rules.base(id) == "rifle" and Rules.title(id) == "Kivääri I  2k (rikki)" and Rules.weapon(id)["name"] == "Kivääri I (rikki)", "rikkinäinen ase: %s" % Rules.title(id))
	Campaign._keep_loot({"guns": [id, "shotgun!0"]})
	s["perks"] = ["paja", "muutos", "mestari"]
	_check(s["arms"]["two"] == "" and s["stash"] == [id, "shotgun!0"] and not Campaign.carry(id, "two") and not Campaign.can_upgrade(id) and not Campaign.saw(1) and not Campaign.reroll(["stash", 0], "damage") and Pals.guns_for() == [""], "rikkinäistä ei voi käyttää, parantaa eikä antaa toverille")
	_check(Campaign.sell_price(id) == 90 and Campaign.repair_price(id) == 450 and Campaign.sell_price("rifle~1~damage=20") == 450, "rikkinäinen 90 $, korjaus 450 $")
	s["money"] = 449
	_check(not Campaign.repair(["stash", 0]), "korjaukseen pitää olla varaa")
	s["perks"] = ["maine", "tinkija"]
	var cart := Cart.new()
	s["money"] = 360
	_check(cart.add_job("fix", ["stash", 0]) and cart.left() == 0 and cart.pay() and s["money"] == 0 and s["stash"][0] == "rifle~1~damage=20!360", "korjaus kärryn kautta alennuksella: %s" % [s["stash"]])
	s["perks"] = ["paja", "muutos", "mestari"]
	id = s["stash"][0]
	_check(Campaign.sell_price(id) == 450 and Rules.title(id) == "Kivääri I  2k" and Campaign.carry(id, "two") and Campaign.weapons() == ["revolver", id], "korjatusta saa 10 %% ja korjauksen hinnan, ja sen voi ottaa mukaan: %d" % Campaign.sell_price(id))
	Campaign.save()
	_check(Campaign.resume() and Campaign.state["arms"]["two"] == id and Campaign.state["stash"] == ["shotgun!0"], "tieto säilyy tallennuksessa")
	s = Campaign.state
	s["money"] = 1000
	_check(Campaign.upgrade(["arms", "two"]) and Rules.tier(s["arms"]["two"]) == 2 and Rules.mark(s["arms"]["two"]) == "360", "parannus säilyttää korjauksen hinnan: %s" % s["arms"]["two"])
	_check(Campaign.sell_weapon("shotgun!0") and s["money"] == 1000 - 675 + 25 and s["guns"]["guns"][-1] == "shotgun", "myyty ase on hyllyssä ehjä")
	Lang.use("en", false)
	_check(Lang.t("Kivääri I  2k (rikki)") == "Rifle I  2h (broken)", Lang.t("Kivääri I  2k (rikki)"))
	Lang.use("fi", false)
	# Taistelussa korjattu ase toimii kuten ehjä, ja tarinapomon ase jää ehjäksi
	var b := await _mission("kill", 4)
	_check(b.player.weapons.has(s["arms"]["two"]) and b.player.ammo[s["arms"]["two"]] == int(Rules.weapon(s["arms"]["two"])["capacity"]), "korjattu ase taistelussa")
	var foe: Unit = b.enemies[0]
	foe.arm(["revolver~1~hit=1"], "", [], Voxels.guns())
	for boss: bool in [false, true]:
		b._bags.clear()
		b._boss = foe if boss else null
		b._drop_loot(foe)
		_check(b._bags[0]["loot"]["guns"] == ["revolver~1~hit=1" + ("" if boss else "!0")], "pudotettu ase: %s" % [b._bags[0]["loot"]])
	b._boss = null
	change_scene_to_file("res://town.tscn")
	await _until(func() -> bool: return current_scene != null and current_scene.has_method("_checkout"))
	s["stash"] = ["rifle~1~damage=20!0", "shotgun!0", "elephant!300"]
	s["money"] = 900
	for page: String in ["smith", "arms"]:
		current_scene.open(page)
		await _wait(0.4)
		await _shot("140_" + page)


## Kohta 137: taso II vasta 4-5 pääkallosta, taso III vain harvoin nimetyllä bossilla.
func _test_tiers(dice: RandomNumberGenerator) -> void:
	var early := 0
	for i in 6000:
		early = maxi(early, Rules.tier(Campaign.roll_treasure(dice, 1 + i % 3).get("guns", ["revolver"])[0]))
	_check(early == 1, "helpon aarteen korkein taso %d" % early)
	Campaign.start(false, {"first": "Bob", "last": "", "woman": false})
	var s := Campaign.state
	s["perks"] = ["maine", "tinkija", "kanta", "pimea"]
	var shelf := func() -> Array:
		var most := [0, 0, 9]
		for i in 200:
			Campaign.restock()
			for id: String in s["guns"]["guns"] + s["guns"]["blades"]:
				most[0] = maxi(most[0], Rules.tier(id))
				most[1] += int(Rules.tier(id) == 2)
			most[2] = mini(most[2], Rules.tier(s["guns"]["black"][0]))
		return most
	var before: Array = shelf.call()
	_check(before[0] == 1 and before[2] == 1, "kaupassa aluksi enintään taso I: %s" % [before])
	for skulls: int in [2, 3]:
		s["mission"] = s["missions"][-1].duplicate(true)
		s["mission"].merge({"difficulty": skulls, "objective": "kill", "series": ""}, true)
		var result := {"outcome": "win", "kills": 0, "hp": 50, "tnt": 0, "bandages": 0, "kits": 0, "injuries": [], "healed": 0}
		Campaign.finish(result)
		_check(s["late"] == (skulls == 3), "%d pääkallon voitto: %s" % [skulls, s["late"]])
	var after: Array = shelf.call()
	_check(after[0] == 2 and after[2] == 2 and absf(after[1] / 12.0 - 2.0) < 1.4, "3 pääkallon voiton jälkeen taso II: %s / 1200" % [after])
	for case: Array in [[5, false], [6, true]]:   # vanha tallennus
		s.erase("late")
		s["story"]["jack"]["done"] = case[0]
		Campaign._update_old_save()
		_check(s["late"] == case[1], "vanha tallennus, %d tarinatehtävää: %s" % [case[0], s["late"]])
	_check([3, 4, 5].map(func(n: int) -> int: return Rules.tier(Foes.gun_for({"gun": "rifle~2~damage=20~hit=2"}, n))) == [1, 2, 2], "nimetyllä ei ole tason III asetta")
	_check(Foes.gun_for({"gun": "rifle~2~damage=20~hit=2", "victims": ["Bob"]}, 1) == "rifle~2~damage=20~hit=2", "tappaja kantaa uhrin asetta")


## Kohta 133: tuli leviää puurakenteita pitkin.
func _test_fire() -> void:
	var yard: Array = await _fire_yard()
	var b: Node = yard[0]
	var at: Vector3i = yard[1]
	# Talo 9 x 6: hirsiseinät ja lankkukatto
	var parts := 0
	for x in 9:
		for y in 6:
			var c := at + Vector3i(x, y, 0)
			if x in [0, 8] or y in [0, 5]:
				_put(b, "W", c)
				parts += 1
			_put(b, "=", c + Vector3i(0, 0, 1))
			parts += 1
	_place(b, b.player, at + Vector3i(4, 9, 0))
	b.grid.changed()
	b._settle()
	var count := func() -> int: return b.grid.props.keys().filter(func(c: Vector3i) -> bool: return Rect2i(at.x, at.y, 9, 6).has_point(Vector2i(c.x, c.y))).size() + b.grid.floors.keys().filter(func(c: Vector3i) -> bool: return Rect2i(at.x, at.y, 9, 6).has_point(Vector2i(c.x, c.y))).size()
	_check(count.call() == parts, "talo pysyy pystyssä: %d / %d" % [count.call(), parts])
	b._rig.focus(Unit.cell_to_world(at + Vector3i(4, 5, 0)), true)
	b._ignite(at + Vector3i(4, 6, 0), b.player)
	_check(b.fires.has(at + Vector3i(4, 5, 0)) and b.fires.has(at + Vector3i(4, 7, 0)), "seinä ja maa palavat")
	await _wait(1.5)
	await _shot("133_alku")
	var most := 0
	var slowest := 0
	var gap := [Time.get_ticks_msec(), 0]
	var watch := func() -> void:
		if Time.get_ticks_msec() - gap[0] > 60:
			print("ok    hidas kuva ", Time.get_ticks_msec() - gap[0], " ms, palaa ", b.fires.size())
		gap[1] = maxi(gap[1], Time.get_ticks_msec() - gap[0])
		gap[0] = Time.get_ticks_msec()
	for turn in 20:
		var before := Time.get_ticks_msec()
		gap[0] = before
		process_frame.connect(watch)
		await b._tick_fires()
		watch.call()
		process_frame.disconnect(watch)
		slowest = maxi(slowest, Time.get_ticks_msec() - before)
		most = maxi(most, b.fires.size())
		if turn in [5, 9]:
			await _wait(0.7)
			await _shot("133_vuoro_%d" % (turn + 1))
			print("ok    vuoro ", turn + 1, ": jäljellä ", count.call(), " / ", parts, ", palaa ", b.fires.size())
	print("ok    20 vuoron jälkeen ", count.call(), " / ", parts, ", eniten ", most, ", hitain ", slowest, " ms, pisin kuva ", gap[1], " ms")
	_check(most > 3 and most <= 120 and count.call() < parts, "tuli levisi: enintään %d ruutua" % most)
	# Kivi ei pala eikä tuli hyppää tyhjän yli
	b._put_out(func(_c: Vector3i) -> bool: return true)
	for d: Vector3i in [Vector3i(-3, -3, 0), Vector3i(1, -3, 0)]:
		_put(b, "B", at + d)
	_put(b, "R", at + Vector3i(-3, -2, 0))
	for cell: Vector3i in [at + Vector3i(-3, -3, 0)]:
		b._kindle(cell, b.player, 0, false)
	for turn in 16:
		await b._tick_fires()
	_check(not b.grid.props.has(at + Vector3i(-3, -3, 0)) and b.grid.props.has(at + Vector3i(1, -3, 0)) and b.grid.props[at + Vector3i(-3, -2, 0)].hp == b.grid.props[at + Vector3i(-3, -2, 0)].max_hp() and b.fires.is_empty(), "laatikko palaa loppuun, kivi ja erillinen laatikko säilyvät")
	# Ruutitynnyri räjähtää syttyessään
	var keg := at + Vector3i(-1, -2, 0)
	_put(b, "D", keg)
	for turn in 60:
		if not b.grid.props.has(keg):
			break
		if not b.grid.props.has(at + Vector3i(-1, -3, 0)):
			_put(b, "B", at + Vector3i(-1, -3, 0))
		if b.fires.is_empty():
			b._kindle(at + Vector3i(-1, -3, 0), b.player, 0, false)
		await b._tick_fires()
	_check(not b.grid.props.has(keg), "ruutitynnyri syttyy ja räjähtää")
	# Kohta 134: halkaisija 5, ja noin joka viides ruutu syttyy
	_check(Combat.blast_cells(b.grid, at + Vector3i(4, 7, 0), "keg").size() == 21 and Combat.blast_cells(b.grid, at + Vector3i(4, 7, 0), "tnt").size() == 9, "tynnyrin alue 21 ruutua, TNT:n 9")
	var lit := 0
	for i in 200:
		b._put_out(func(_c: Vector3i) -> bool: return true)
		b._scatter_fire(at + Vector3i(4, 7, 0), "keg", 0.2, b.player)
		lit += b.fires.size()
	_check(absf(lit / 200.0 - 4.2) < 0.5, "ruutuja syttyy keskimäärin %.1f" % (lit / 200.0))
	b._put_out(func(_c: Vector3i) -> bool: return true)
	var near: Unit = b.enemies[1]
	near.max_hp = 1000
	near.hp = 1000
	_place(b, near, at + Vector3i(6, 8, 0))
	_put(b, "D", at + Vector3i(4, 8, 0))
	b._rig.focus(Unit.cell_to_world(at + Vector3i(4, 7, 0)), true)
	b._blame(b.player, "revolver")
	b._damage_prop(b.grid.props[at + Vector3i(4, 8, 0)], 1000, b.player.cell)
	b._settle()
	_check(near.hp < 1000, "tynnyri satuttaa 2 ruudun päässä: %d" % near.hp)
	_check(b.fires.values().all(func(f: Dictionary) -> bool: return f["owner"] == b.player), "tuli lasketaan tynnyrin räjäyttäneelle")
	await _wait(0.06)
	await _shot("134_rajahdys")
	await _wait(1.2)
	await _shot("134_tynnyri")
	b._put_out(func(_c: Vector3i) -> bool: return true)
	for number in 12:
		var goal: String = ["kill", "rescue", "guard"][number % 3]
		var map: Dictionary = Maps.create(["ranch", "bandit_camp", "ghost_town", "mine"][number % 4], 1340 + number, {"difficulty": 3, "objective": goal})
		var spots: Array = [map["start"]] + ([map["target"]] if goal == "rescue" else [])
		for rows: Array in map["layers"]:
			for y in rows.size():
				for x in rows[y].size():
					if rows[y][x] == "D" and spots.any(func(s: Vector3i) -> bool: return Vector2(x - s.x, y - s.y).length() <= 3.0):
						_check(false, "tynnyri liian lähellä: %d" % (1340 + number))
	b._put_out(func(_c: Vector3i) -> bool: return true)
	# Tekoäly kiertää tulen, ja tietämätön alkaa etsiä
	var foe: Unit = b.enemies[0]
	_place(b, foe, at + Vector3i(4, 8, 0))
	for x in range(-3, 14):
		b._kindle(Vector3i(at.x + x, at.y + 7, 0), b.player, 9, false)
	b._mind_fire(foe)
	_check(not b.grid.is_free(at + Vector3i(4, 7, 0)) and not b.grid.flood(foe.cell, 3.0)["cost"].has(at + Vector3i(4, 7, 0)), "tekoäly ei kävele tuleen")
	b._mind_fire(null)
	_check(b.grid.is_free(at + Vector3i(4, 7, 0)), "pelaaja saa kävellä tuleen")
	foe.search = 0
	b._see_fire()
	_check(foe.search > 0 and not foe.alert, "vieressä palava tuli saa etsimään")
	# 40 palavaa ruutua: kuva yöllä ja nopeus
	for x in range(0, 9):
		for y in range(6, 10):
			b._kindle(at + Vector3i(x, y, 0), b.player, 9, false)
	b._flames.refresh(b._fire_shown)
	b._set_hour(24.0)
	b._rig.focus(Unit.cell_to_world(at + Vector3i(4, 6, 0)), true)
	await _wait(3.0)
	await _shot("133_yo")
	var started := Time.get_ticks_usec()
	for i in 60:
		await process_frame
	print("ok    ", b.fires.size(), " palavaa ruutua: ", snappedf(60000000.0 / (Time.get_ticks_usec() - started), 0.1), " fps")


## Tyhjä piha tulikokeille: [taistelu, kulma].
func _fire_yard() -> Array:
	var b := await _open_battle("ranch", "kill", 1330, {"difficulty": 2})
	for e: Unit in b.enemies:
		_place(b, e, b.grid.nearest_free(Vector3i(b.grid.size.x - 3, b.grid.size.y - 3, 0)))
		e.alert = false
	b.player.max_hp = 100000
	b.player.hp = 100000
	var at := Vector3i(-1, -1, 0)
	for c: Vector3i in b.grid.routes_to(b.player.cell):
		var area := range(-3, 14)
		if c.z == 0 and c.x > 3 and c.y > 3 and area.all(func(x: int) -> bool: return range(-3, 10).all(func(y: int) -> bool: return b.grid.in_bounds(c + Vector3i(x, y, 0)))):
			at = c
			break
	_check(at.x > 0, "tilaa talolle")
	for x in range(-3, 14):
		for y in range(-3, 10):
			for z in 3:
				var c := at + Vector3i(x, y, z)
				for list: Dictionary in [b.grid.props, b.grid.floors]:
					if list.has(c):
						list[c].node.queue_free()
						list.erase(c)
	return [b, at]


## Kohta 145: hahmo syttyy palamaan.
func _test_aflame() -> void:
	var yard: Array = await _fire_yard()
	var b: Node = yard[0]
	var at: Vector3i = yard[1]
	var p: Unit = b.player
	var out := func(_c: Vector3i) -> bool: return true
	var rules: Dictionary = Rules.section("burning")
	var foe: Unit = b.enemies[0]
	for u: Unit in [p, foe]:
		u.data = u.data.duplicate()
		u.data["hp"] = 1000
		u.max_hp = 1000
		u.hp = 1000
	b._weather = {}
	_place(b, foe, at + Vector3i(8, 12, 0))
	_place(b, p, at + Vector3i(2, 5, 0))
	# Tulen läpi: oma vaurio kerran, sitten kaksi kierrosta 10-15
	b._kindle(at + Vector3i(3, 5, 0), foe, 1, false)
	var caught := 0
	for i in 60:
		_place(b, p, at + Vector3i(2, 5, 0))
		p.hp = 1000
		b._put_off(p)
		p.warp([p.cell] as Array[Vector3i])
		await b._move_unit(p, [at + Vector3i(3, 5, 0)] as Array[Vector3i], 0)
		caught += int(p.burning == 2)
	_check(p.hp <= 985 and p.hp >= 975 and caught >= 6 and caught <= 25, "tulen läpi kulkeva saa 15-25 ja syttyy joskus: %d / 60" % caught)
	caught = 0
	_place(b, p, at + Vector3i(4, 5, 0))
	for i in 200:
		b._put_off(p)
		b._singe(p)
		caught += int(p.burning == 2)
	_check(caught > 30 and caught < 70, "tulen vieressä syttyy noin 25 %%: %d / 200" % caught)
	_place(b, p, at + Vector3i(6, 5, 0))
	_check(not b._singe(p), "kaukana tulesta ei syty")
	_place(b, p, at + Vector3i(4, 5, 0))
	b._put_off(p)
	b._set_alight(p, foe)
	b._refresh_player_view()
	b._set_alight(foe, p)
	_place(b, foe, at + Vector3i(6, 6, 0))
	b._rig.focus(p.position, true)
	await _wait(1.0)
	await _shot("145_palaa")
	b._put_off(foe)
	_place(b, foe, at + Vector3i(8, 12, 0))
	b._put_out(out)
	var losses: Array = []
	for i in 3:
		var hp := p.hp
		await b._tick_tnt()
		losses.append(hp - p.hp)
		b._put_out(out)
	_check(losses[0] >= 10 and losses[0] <= 15 and losses[1] >= 10 and losses[1] <= 15 and losses[2] == 0 and p.burning == 0, "palaa kaksi kierrosta: %s" % [losses])
	_check(p.injuries == ["palo"] and p.max_hp < 1000, "kaksi kierrosta putkeen jättää palovamman")
	p.hp = 500
	b._blame(null, "")
	b._hurt(p, 20)
	_check(p.hp == 477, "palovamma: 15 %% enemmän vauriota: %d" % (500 - p.hp))
	p.injuries.clear()
	p.refresh_stats()
	p.max_hp = 1000
	p.hp = 1000
	b._set_alight(p, foe)
	await b._tick_tnt()
	b._put_out(out)
	p.actions = 2
	await b.try_douse()
	b._set_alight(p, foe)
	await b._tick_tnt()
	b._put_out(out)
	_check(p.injuries.is_empty(), "sammuttaminen välissä estää palovamman")
	b._put_off(p)
	await b._tick_tnt()
	# Tulessa seisova saa vain tulen vaurion
	b._kindle(p.cell, foe, 3, false)
	var before := p.hp
	await b._tick_tnt()
	_check(before - p.hp >= 15 and before - p.hp <= 25 and p.burning == 2, "tulessa seisova saa vain tulen vaurion: %d" % (before - p.hp))
	p.actions = 2
	b._refresh_player_view()
	_check(b.fires.has(p.cell) and not await b.try_douse(), "tulessa ei voi sammuttaa itseään")
	b._put_out(out)
	b._refresh_player_view()
	_check(b._hud._buttons["douse"].visible and not b._hud._buttons["douse"].disabled, "Sammuta-nappi näkyy")
	_check(await b.try_douse() and p.burning == 0 and p.actions == 1 and not p.prone, "kieriminen sammuttaa, 1 toiminto")
	_check(not b._hud._buttons["douse"].visible, "nappi katoaa, kun liekit sammuvat")
	# Kierroksen lopussa tulen vieressä syttyy joskus, tulessa seisova aina
	_place(b, foe, at + Vector3i(8, 5, 0))
	var near := 0
	for i in 60:
		b._put_off(foe)
		foe.hp = 1000
		b._kindle(at + Vector3i(9, 5, 0), p, 3, false)
		await b._tick_burning([])
		near += int(foe.burning == 2)
		b._put_out(out)
	_check(near >= 6 and near <= 25 and foe.hp == 1000, "kierroksen lopussa tulen vieressä syttyy joskus: %d / 60" % near)
	b._put_off(foe)
	_place(b, foe, at + Vector3i(8, 12, 0))
	# Uusi osuma aloittaa alusta
	b._set_alight(p, foe)
	p.burning = 1
	b._set_alight(p, foe)
	_check(p.burning == 2, "uusi osuma aloittaa kierrokset alusta")
	# Sade sammuttaa taivasalla
	b._weather = {"wet": true}
	await b._tick_tnt()
	_check(p.burning == 0, "sade sammuttaa hahmon")
	b._set_alight(p, foe)
	_check(p.burning == 0, "sateessa taivasalla ei syty")
	_put(b, "=", p.cell + Vector3i(0, 0, 1))
	b._set_alight(p, foe)
	_check(p.burning == 2, "katon alla syttyy sateellakin")
	await b._move_unit(p, [p.cell + Vector3i(0, -1, 0)] as Array[Vector3i], 0)
	b._refresh_player_view()
	_check(p.burning == 0 and not b._hud._buttons["douse"].visible, "sade sammuttaa heti, kun katon alta tulee ulos")
	# Loki kertoo saman vaurion, jonka hahmo ottaa: panssari, rintalevy ja palovamma
	p.injuries = ["palo"]
	p.refresh_stats()
	p.max_hp = 1000
	for armor: float in [0.0, 0.3]:
		for plate in 2:
			for place: String in ["torso", "head"]:
				p.effects["armor"] = armor
				p.plate = plate
				p.hp = 900
				b._blame(null, "")
				var told: int = b._lost(p, 40, b._culprit, place)
				b._hurt(p, 40, false, place)
				_check(900 - p.hp == told and told > 0, "loki täsmää: panssari %.1f, levy %d, %s: %d" % [armor, plate, place, told])
	p.effects.erase("armor")
	p.plate = 0
	p.injuries = ["palo"]
	p.hp = 500
	p.wound = 1
	await b._bleed()
	_check(p.hp == 494, "palovamma lisää avohaavan vuotoa: %d" % (500 - p.hp))
	p.injuries.clear()
	p.refresh_stats()
	p.max_hp = 1000
	p.hp = 1000
	b._weather = {}
	b._put_off(p)
	# Ympäristö syttyy 10 % ruutua kohti
	var lit := 0
	for i in 150:
		b._scorched.clear()
		b._shed_sparks(at + Vector3i(4, 2, 0), p)
		lit += b.fires.size()
		b._put_out(out)
	_check(lit > 85 and lit < 155, "palava hahmo sytyttää noin 10 %% ympäröivistä ruuduista: %d / 1200" % lit)
	# Tietämätön ei saa tietää sytyttäjän paikkaa, ja kunnia menee sytyttäjälle
	foe.alert = false
	foe.informed = false
	foe.known = {}
	b._set_alight(foe, p)
	await b._tick_burning([])
	_check(foe.alert and foe.known.get(p, {"cell": p.cell})["cell"] == foe.cell, "palovaurio ei paljasta sytyttäjää")
	_check(b._culprit == p and foe.injuries.is_empty(), "palovauriosta vastaa sytyttäjä, ei vammaa")
	# Tekoäly sammuttaa itsensä vain, kun palo on vaarallinen
	b._put_out(out)
	for part: Array in [[900, true], [400, false], [28, false]]:
		foe.hp = part[0]
		b._set_alight(foe, p)
		foe.actions = 2
		await b._ai_douse(foe)
		_check((foe.burning > 0) == part[1], "HP %d / 1000: %s" % [part[0], "palaa yhä" if foe.burning > 0 else "sammutti"])
	foe.hp = 300
	b._kindle(foe.cell, p, 3, false)
	b._set_alight(foe, p)
	foe.actions = 2
	b._mind_fire(foe)
	await b._ai_douse(foe)
	b._mind_fire(null)
	_check(not b.fires.has(foe.cell) and foe.burning == 0, "menee ensin pois tulesta ja sammuttaa sitten")
	b._put_out(out)
	# Palava ei jää omiensa viereen
	var other: Unit = b.enemies[1]
	b._set_alight(foe, p)
	_check(b._danger_for(foe).has(other.cell + Vector3i(1, 0, 0)), "palava välttää omiensa viereisiä ruutuja")
	b._mind_fire(null)
	# Kuolema palamiseen
	foe.hp = 5
	await b._tick_burning([])
	_check(foe.hp <= 0 and foe.burning == 0, "palava voi kuolla liekkeihin")


func _test_fire2() -> void:
	var yard: Array = await _fire_yard()
	await _test_fire_sense(yard[0], yard[1])
	await _test_plank_fire(yard[0], yard[1])


## Kohdat 143 ja 144: tuli hyppää maata pitkin, katto suojaa sateelta, ja tekoäly lähtee ennen kuin jää loukkuun.
func _test_fire_sense(b: Node, at: Vector3i) -> void:
	var out := func(_c: Vector3i) -> bool: return true
	b._put_out(out)
	b._scorched.clear()
	b._kindle(at + Vector3i(4, 4, 0), b.player, 3, false)
	for turn in 2:
		await b._tick_fires()
	_check(b.fires.size() == 1, "maa palaa kolmannella kierroksella eikä sytytä maata")
	await b._tick_fires()
	_check(b.fires.is_empty(), "maa sammuu 3 kierroksessa")
	# Seinä sytyttää maata vain viereltään, ja yhden ruudun rako ylittyy
	var jumped := false
	var wide := false
	for round in 12:
		b._scorched.clear()
		for x: int in [2, 4]:
			_put(b, "W", at + Vector3i(x, 4, 0))
		b._kindle(at + Vector3i(2, 4, 0), b.player, 0, false)
		for turn in 14:
			await b._tick_fires()
			jumped = jumped or b.fires.has(at + Vector3i(4, 4, 0))
			wide = wide or b.fires.keys().any(func(c: Vector3i) -> bool: return mini(absi(c.x - at.x - 2), absi(c.x - at.x - 4)) + absi(c.y - at.y - 4) > 1)
		b._put_out(out)
		for x: int in [2, 4]:
			var wall := at + Vector3i(x, 4, 0)
			if b.grid.props.has(wall):
				b.grid.props[wall].node.queue_free()
				b.grid.props.erase(wall)
	_check(jumped and not wide, "tuli ylittää yhden ruudun raon mutta ei leviä maata pitkin kauemmas")
	# Katto suojaa sateelta
	var dry: Dictionary = b._weather
	b._weather = Rules.section("weather")["rain"]
	_put(b, "=", at + Vector3i(1, 1, 1))
	b._kindle(at + Vector3i(1, 1, 0), b.player, 9, false, 50)
	b._kindle(at + Vector3i(7, 7, 0), b.player, 9, false, 50)
	_check(not b._soaked(at + Vector3i(1, 1, 0)) and b._soaked(at + Vector3i(7, 7, 0)), "katto suojaa tulta sateelta")
	b._weather = dry
	b._put_out(out)
	b.grid.floors[at + Vector3i(1, 1, 1)].node.queue_free()
	b.grid.floors.erase(at + Vector3i(1, 1, 1))
	# Huone 5 x 5, ovi oikealla. Kivi ei pala, joten vain oven edusta ratkaisee
	var foe: Unit = b.enemies[0]
	for x in 6:
		for y in 6:
			if (x in [0, 5] or y in [0, 5]) and Vector2i(x, y) != Vector2i(5, 3):
				_put(b, "R", at + Vector3i(x, y, 0))
	b._scorched.clear()
	_place(b, foe, at + Vector3i(2, 3, 0))
	b.grid.changed()
	b._kindle(at + Vector3i(8, 1, 0), b.player, 9, false)
	_check(b._fire_exit(foe, 10.0).is_empty(), "kaukainen tuli ei hätistä")
	_put(b, "W", at + Vector3i(6, 4, 0))
	b._kindle(at + Vector3i(6, 4, 0), b.player, 9, false)
	b.grid.changed()
	_check(b._fire_map()["front"].has(at + Vector3i(6, 3, 0)), "oven edusta voi syttyä seuraavaksi")
	foe.max_hp = 1000
	foe.hp = 1000
	foe.alert = true
	foe.known[b.player] = {"cell": b.player.cell, "news": 1}
	await b._run_unit(foe)
	_check(foe.cell.x > at.x + 5 and foe.hp == 1000 and not b._fire_map()["front"].has(foe.cell), "lähtee ovesta ennen kuin tuli katkaisee tien: %s" % (foe.cell - at))
	# Jo saarroksissa: tulen läpi
	_place(b, foe, at + Vector3i(4, 3, 0))
	b._kindle(at + Vector3i(6, 3, 0), b.player, 9, false)
	b._kindle(at + Vector3i(5, 3, 0), b.player, 9, false)
	b._kindle(at + Vector3i(6, 2, 0), b.player, 9, false)
	b.grid.changed()
	await b._run_unit(foe)
	_check(foe.cell.x > at.x + 6 and foe.hp < 1000 and foe.hp >= 975 and not b.fires.has(foe.cell), "saarrettu juoksee tulen läpi: %s, HP %d" % [foe.cell - at, foe.hp])
	# Tietämätön lähtee ja etsii, mutta ei saa tietää pelaajan paikkaa
	b._put_out(out)
	b._scorched.clear()
	foe.alert = false
	foe.known.clear()
	foe.search = 0
	foe.errand = {}
	_place(b, foe, at + Vector3i(2, 3, 0))
	b._kindle(at + Vector3i(6, 4, 0), b.player, 9, false)
	if not b.grid.props.has(at + Vector3i(6, 4, 0)):
		_put(b, "W", at + Vector3i(6, 4, 0))
	b._fire_near.clear()
	b.grid.changed()
	await b._patrol()
	_check(foe.cell != at + Vector3i(2, 3, 0) and foe.search > 0 and not foe.alert and foe.known.is_empty(), "tietämätön lähtee tulta pakoon ja etsii: %s" % (foe.cell - at))
	b._put_out(out)
	for x in 7:
		for y in 6:
			var c := at + Vector3i(x, y, 0)
			if b.grid.props.has(c):
				b.grid.props[c].node.queue_free()
				b.grid.props.erase(c)
	b.grid.changed()
	# Pakenija ei juokse pelaajan ohi lähimmälle reunalle
	var on_edge := func(c: Vector3i) -> bool: return c.z == 0 and (c.x == 0 or c.y == 0 or c.x == b.grid.size.x - 1 or c.y == b.grid.size.y - 1)
	foe.alert = true
	var tried := 0
	for spot: Vector3i in [at + Vector3i(2, 2, 0), at + Vector3i(10, 2, 0), at + Vector3i(2, 8, 0), at + Vector3i(6, 5, 0)]:
		_place(b, foe, spot)
		b.grid.changed()
		var edge: Vector3i = b._nearest_edge(spot)
		var way: Array = Grid.path_to(b.grid.flood(spot, INF), edge)
		if way.size() < 5:
			continue
		_place(b, b.player, way[2])
		foe.known = {b.player: {"cell": b.player.cell, "news": 1}}
		foe.actions = 2
		b.grid.changed()
		var path: Array = b._escape(foe, on_edge)
		var now := Combat.plan(spot - b.player.cell).length()
		tried += 1
		_check(not path.is_empty() and path.all(func(c: Vector3i) -> bool: return Combat.plan(c - b.player.cell).length() >= now - 0.02), "karkaa poispäin pelaajasta: %s -> %s, pelaaja %s" % [spot, path[-1] if not path.is_empty() else spot, b.player.cell])
	_check(tried >= 2, "pakoreittejä kokeiltu %d" % tried)
	# Puhdas reitti löytyy aina, kun sellainen on, vaikka halvin reitti kävisi lähempänä jotakuta (vika 50)
	var pal: Unit = b.enemies.filter(func(e: Unit) -> bool: return e != foe)[0]
	pal.side = 0
	b.friends.append(pal)
	var spots: Array = b.grid.flood(b.player.cell, 30.0, true)["cost"].keys().filter(func(c: Vector3i) -> bool: return c.z == 0 and b.grid.is_free(c) and not on_edge.call(c))
	var dice := RandomNumberGenerator.new()
	dice.seed = 50
	var clear := 0
	var bad_way: Array = []
	for i in 1500:
		_place(b, foe, spots[dice.randi_range(0, spots.size() - 1)])
		var eyes: Array = [spots[dice.randi_range(0, spots.size() - 1)], spots[dice.randi_range(0, spots.size() - 1)]]
		if eyes.any(func(e: Vector3i) -> bool: return Combat.distance(e, foe.cell) < 3 or Combat.distance(e, foe.cell) > 12):
			continue
		var closer: Dictionary = EnemyAI.nearer(b.grid.flood(foe.cell, INF)["cost"].keys(), foe.cell, eyes)
		b.grid.hot = closer
		var free: Dictionary = b.grid.flood(foe.cell, INF)["cost"]
		b.grid.hot = {}
		if clear >= 15:
			break
		if not free.keys().any(on_edge):
			continue
		clear += 1
		foe.known = {b.player: {"cell": eyes[0], "news": 1}, pal: {"cell": eyes[1], "news": 1}}
		var path: Array = b._escape(foe, on_edge)
		var walk: Array = EnemyAI.flee_path(b.grid, foe, eyes, {}, 2, func(_c: Vector3i) -> float: return 0.0)
		if path.is_empty() or path.any(func(c: Vector3i) -> bool: return closer.has(c)):
			bad_way.append(["pako", foe.cell, eyes, path])
		if not walk.is_empty() and free.get(walk[-1], INF) <= foe.move_range * 2 and walk.any(func(c: Vector3i) -> bool: return closer.has(c)):
			bad_way.append(["perääntyminen", foe.cell, eyes, walk])
	_check(clear >= 15 and bad_way.is_empty(), "puhdas pakoreitti löytyy, kun sellainen on: %d tapausta, virheet %s" % [clear, bad_way.slice(0, 2)])
	b.friends.erase(pal)
	pal.side = 1
	# Palava maa polttaa mutta ei kerro, missä sytyttäjä on
	foe.max_hp = 1000
	foe.hp = 1000
	foe.alert = false
	foe.informed = false
	foe.known = {}
	_place(b, foe, at + Vector3i(4, 2, 0))
	_place(b, b.player, at + Vector3i(4, 12, 0))
	await b._burn([foe.cell], b.player, true)
	_check(foe.hp < 1000 and foe.alert and foe.known.get(b.player, {"cell": b.player.cell})["cell"] == foe.cell, "tulesta saatu vaurio ei paljasta pelaajan paikkaa")
	foe.hp = 1000
	# Tulen väistäminen ei hukkaa muistissa olevia näkyvyyksiä
	b._kindle(at, b.player, 3, false)
	Combat.can_see(b.grid, foe.cell, b.player.cell)
	b._mind_fire(foe)
	b._mind_fire(null)
	_check(not b.grid.sight.is_empty() and b.grid.hot.is_empty(), "näkyvyydet pysyvät muistissa palon aikana")
	b._put_out(out)
	# Iso palo ja koko vihollisvuoron päätökset
	_place(b, b.player, at + Vector3i(4, 9, 0))
	for i in 97:
		b._kindle(at + Vector3i(i % 14 - 2, i / 14 - 2, 0), b.player, 9, false)
	b._flames.refresh(b._fire_shown)
	b._rig.focus(Unit.cell_to_world(at + Vector3i(4, 2, 0)), true)
	await _wait(1.0)
	var before := Time.get_ticks_usec()
	for i in 40:
		await process_frame
	print("ok    ", b.fires.size(), " palavaa ruutua ilman romua: ", snappedf(40000000.0 / (Time.get_ticks_usec() - before), 0.1), " fps")
	b._put_out(out)
	for x in range(-3, 14):
		for y in range(-3, 6):
			if b.fires.size() < 120:
				_put(b, "=", at + Vector3i(x, y, 1))
				b._kindle(at + Vector3i(x, y, 0), b.player, 9, false)
	b.grid.changed()
	var started := Time.get_ticks_msec()
	await b._tick_fires()
	var tick := Time.get_ticks_msec() - started
	started = Time.get_ticks_msec()
	for i in 10:
		_place(b, foe, b.grid.nearest_free(at + Vector3i(i, 7, 0)))
		b._mind_fire(foe)
		b._fire_exit(foe, 10.0)
	b._mind_fire(null)
	print("ok    ", b.fires.size(), " palavaa ruutua: kierros ", tick, " ms, 10 hahmon päätökset ", Time.get_ticks_msec() - started, " ms")
	b._rig.focus(Unit.cell_to_world(at + Vector3i(4, 2, 0)), true)
	await _wait(1.0)
	var clock := Time.get_ticks_usec()
	for i in 40:
		await process_frame
	print("ok    ", b.fires.size(), " palavaa ruutua: ", snappedf(40000000.0 / (Time.get_ticks_usec() - clock), 0.1), " fps")
	await _shot("143_iso")
	b._put_out(out)
	b._scorched.clear()
	for x in range(-3, 14):
		for y in range(-3, 6):
			if b.grid.floors.has(at + Vector3i(x, y, 1)):
				b.grid.floors[at + Vector3i(x, y, 1)].node.queue_free()
				b.grid.floors.erase(at + Vector3i(x, y, 1))
	b.grid.changed()
	foe.known.clear()
	foe.alert = false
	foe.search = 0
	for e: Unit in b.enemies:
		_place(b, e, b.grid.nearest_free(Vector3i(b.grid.size.x - 3, b.grid.size.y - 3, 0)))


## Kohta 142: lautalattia palaa kerran, ja sade sammuttaa palon vasta 10 kierroksen jälkeen.
func _test_plank_fire(b: Node, at: Vector3i) -> void:
	var out := func(_c: Vector3i) -> bool: return true
	var clean := func(floors: bool) -> void:
		b._put_out(out)
		for x in range(-3, 14):
			for y in range(-3, 10):
				b._planks.erase(Vector2i(at.x + x, at.y + y))
				for z in 3:
					for list: Dictionary in [b.grid.props, b.grid.floors]:
						if list.has(at + Vector3i(x, y, z)):
							list[at + Vector3i(x, y, z)].node.queue_free()
							list.erase(at + Vector3i(x, y, z))
		if floors:
			for x in 9:
				for y in 6:
					b._planks[Vector2i(at.x + x, at.y + y)] = true
		b.grid.changed()
	clean.call(true)
	_place(b, b.player, at + Vector3i(4, 9, 0))
	b._kindle(at + Vector3i(4, 3, 0), b.player, 2, true)
	_check(b.fires[at + Vector3i(4, 3, 0)]["turns"] == 4 and not b._is_plank(at + Vector3i(4, 3, 0)), "lattia palaa 4 kierrosta ja hiiltyy")
	var burnt := {}
	for turn in 200:   # tuli voi sammua alkuunsa, joten sytytetään tarvittaessa uudestaan
		for c: Vector3i in b.fires:
			burnt[c] = true
		if b.fires.is_empty():
			if burnt.size() > 10:
				break
			var fresh: Vector2i = b._planks.keys().filter(func(p: Vector2i) -> bool: return Rect2i(at.x, at.y, 9, 6).has_point(p))[0]
			b._kindle(Vector3i(fresh.x, fresh.y, 0), b.player, 2, true)
		await b._tick_fires()
	_check(burnt.size() > 10 and b.fires.is_empty() and burnt.keys().all(func(c: Vector3i) -> bool: return Rect2i(at.x - 1, at.y - 1, 11, 8).has_point(Vector2i(c.x, c.y)) and b.grid.standable(c)), "tuli leviää lattiaa pitkin, sammuu, ja lattialla voi seistä: %d / 54" % burnt.size())
	var dry: Dictionary = b._weather
	b._weather = Rules.section("weather")["rain"]
	var lost: Array[int] = []
	var ends: Array[int] = []
	for round in 3:
		clean.call(true)
		var parts := 0
		for x in 9:
			for y in 6:
				if x in [0, 8] or y in [0, 5]:
					_put(b, "W", at + Vector3i(x, y, 0))
					parts += 1
				_put(b, "=", at + Vector3i(x, y, 1))
				parts += 1
		b.grid.changed()
		b._ignite(at + Vector3i(4, 6, 0), b.player)
		var turn := 0
		while not b.fires.is_empty() and turn < 120:
			await b._tick_fires()
			turn += 1
		var left := 0
		for list: Dictionary in [b.grid.props, b.grid.floors]:
			left += list.keys().filter(func(c: Vector3i) -> bool: return Rect2i(at.x, at.y, 9, 6).has_point(Vector2i(c.x, c.y))).size()
		lost.append(roundi(100.0 * (parts - left) / parts))
		ends.append(turn)
	b._weather = dry
	var mean: float = lost.reduce(func(sum: int, v: int) -> int: return sum + v, 0) / 3.0
	print("ok    sateessa paloi % ", lost, ", keskimäärin ", mean, ", kierroksia ", ends)
	_check(ends.max() < 120, "sade sammuttaa palon lopulta")
	# Täysi 40 ruudun palo: vuoron laskenta
	clean.call(true)
	for x in 9:
		for y in 6:
			_put(b, "=", at + Vector3i(x, y, 1))
	b.grid.changed()
	for i in 40:
		b._kindle(at + Vector3i(i % 9, i / 9, 0), b.player, 9, false)
	var started := Time.get_ticks_msec()
	for i in 3:
		await b._tick_fires()
	print("ok    ", b.fires.size(), " palavaa ruutua, vuoro ", (Time.get_ticks_msec() - started) / 3, " ms")
	clean.call(false)


func _put(b: Node, kind: String, c: Vector3i) -> void:
	var prop: Object = load("res://scripts/prop.gd").new(kind, c)
	b.add_child(prop.build_node())
	(b.grid.floors if kind == "=" else b.grid.props)[c] = prop


## Kohta 135: Helpolla vihollisten vaurio -25 % ja osuma -2.
func _test_easy() -> void:
	var chance: float = Rules.section("injury")["chance"]
	Rules.section("injury")["chance"] = 0.0   # vamma muuttaisi HP:n rajaa kesken mittauksen
	Rules.section("injury")["limb_chance"] = 0.0
	var chances := {}
	for setting: String in ["easy", "normal", "hard"]:
		var b := await _open_battle("ranch", "kill", 1350, {"difficulty": 1, "setting": setting})
		var foe: Unit = b.enemies[0]
		foe.arm(["revolver"], "", [], Voxels.guns())
		foe.equip({}, [])
		b.player.equip({}, [])
		b.player.max_hp = 100000
		b.player.hp = 100000
		_place(b, b.player, b.grid.nearest_free(b.player.cell))
		chances[setting] = [b._stats(foe, "revolver", b.player)["hit"], b._stats(b.player, "revolver", foe)["hit"]]
		var easy := setting == "easy"
		b._begin_batch()
		for case: Array in [[foe, 40, 30], [foe, 1, 1], [b.player, 40, 40], [null, 40, 40]]:
			b._culprit = null
			b._blame(case[0], "revolver")
			var hp: int = b.player.hp
			b._hurt(b.player, case[1])
			_check(hp - b.player.hp == (case[2] if easy else case[1]), "%s: vaurio %d -> %d" % [setting, case[1], hp - b.player.hp])
		# Vihollisen TNT ja sen lokirivi kertovat saman luvun
		b.player.injuries = []
		var hp: int = b.player.hp
		b.explode(b.player.cell, "tnt", foe)
		var lost: int = hp - b.player.hp
		_check(lost >= (60 if easy else 80) and lost <= (105 if easy else 140), "%s: vihollisen TNT %d" % [setting, lost])
		hp = b.player.hp
		b._blame(null, "")
		b._ignite(b.player.cell, foe)
		lost = hp - b.player.hp
		_check(lost >= (11 if easy else 15) and lost <= (19 if easy else 25), "%s: vihollisen tuli %d" % [setting, lost])
		b._end_batch()
	_check(chances["easy"][0] == chances["normal"][0] - 2 and chances["hard"][0] == chances["normal"][0] and chances["easy"][1] == chances["normal"][1], "osuma -2 vain Helpon vihollisilla: %s" % [chances])
	Rules.section("injury")["chance"] = chance
	for setting: String in Rules.section("settings"):
		Lang.use("en", false)
		var text: String = Rules.section("settings")[setting]["text"]
		_check(Lang.t(text) != text and not "perk" in text, "kuvaus käännetty: %s" % Lang.t(text))
	Lang.use("fi", false)


## Kohta 136: jokainen aihe mahtuu sivuille molemmilla kielillä, eikä luku tai käännös puutu.
func _check_guide(book: Notebook) -> void:
	for language: String in ["fi", "en"]:
		Lang.use(language, false)
		var tight: Array = []
		var odd: Array = []
		var sheets := 0
		for fact: Array in Facts.all():
			book.show_topic(fact[0])
			for line: String in fact[2]:
				if "%d" in line or "%s" in line or "{" in line or line.length() < 4:
					odd.append(line)
			var all: Array = book._sheets(fact[2])
			sheets += all.size()
			for i in all.size():
				await _wait(0.05)
				for scroll: ScrollContainer in book._content.get_children().filter(func(n: Node) -> bool: return n is ScrollContainer):
					if scroll.get_child(0).size.y > scroll.size.y + 0.5 or scroll.get_child(0).size.x > scroll.size.x + 0.5:
						tight.append([fact[0], i, scroll.get_child(0).size, scroll.size])
				if i == 0 and fact[0] in ["alku", "aseet", "tehtavat", "maine", "nappaimet"]:
					await _shot("136_%s_%s" % [language, fact[0]])
				if i < all.size() - 1:
					book._turn_leaf(1)
		_check(tight.is_empty(), "%s: opas mahtuu %d sivulle: %s" % [language, sheets, tight])
		_check(odd.is_empty(), "%s: oppaan tekstit ovat ehjiä: %s" % [language, odd])
	Lang.use("fi", false)
	book.show_topic("alku")


## Kohta 160: taistelumusiikki. Kappaleet tarkistetaan laskemalla, koska testeissä ollaan hiljaa.
func _test_music() -> void:
	_test_paths()
	for id: String in Sounds.SONGS + ["battle_boss"]:
		var wav: AudioStreamWAV = Sounds.file(id)
		_check(wav.get_length() >= 60.0 and wav.loop_mode == AudioStreamWAV.LOOP_FORWARD and wav.loop_begin == 0 and absf(float(wav.loop_end) / wav.mix_rate - wav.get_length()) < 0.01, "%s: kierto %.1f s koko kappaleesta" % [id, wav.get_length()])
		var play := wav.instantiate_playback()
		play.start(0.0)
		var frames := play.mix_audio(1.0, int(AudioServer.get_mix_rate() * (wav.get_length() + 6.0)))
		var rate := AudioServer.get_mix_rate()
		var peak := 0.0
		var jump := 0.0      # suurin hyppy kahden näytteen välillä muualla kuin saumassa
		var seam := 0.0      # ja saumassa
		var cut := int(wav.get_length() * rate)
		var loud := []       # voimakkuus kahden sekunnin paloissa
		var sum := 0.0
		for i in range(1, frames.size()):
			var step := absf(frames[i].x - frames[i - 1].x)
			peak = maxf(peak, absf(frames[i].x))
			if absi(i - cut) < 400:
				seam = maxf(seam, step)
			else:
				jump = maxf(jump, step)
			sum += frames[i].x * frames[i].x
			if i % int(rate * 2.0) == 0:
				loud.append(sqrt(sum / (rate * 2.0)))
				sum = 0.0
		print("%s: huippu %.2f, hyppy %.3f, saumassa %.3f, voimakkuus %.3f-%.3f, ennen ja jälkeen sauman %.3f %.3f" % [id, peak, jump, seam, loud.min(), loud.max(), loud[int(wav.get_length() / 2.0) - 1], loud[-1]])
		_check(peak < 0.99 and peak > 0.2, "%s ei säröydy: huippu %.2f" % [id, peak])
		_check(seam <= jump, "%s: saumassa ei naksahda (%.3f, muualla %.3f)" % [id, seam, jump])
		_check(loud.min() > 0.02 and loud.max() < 0.3, "%s: ei hiljaista kohtaa eikä äkillistä pauhua" % id)
	# Arvonta: ei samaa peräkkäin, kaikki käytössä, pelin satunnaisluvut ennallaan
	seed(5)
	var expected := randi()
	seed(5)
	var row := []
	for i in 60:
		row.append(Sounds.pick_song(false))
	_check(randi() == expected, "kappaleen arvonta ei käytä pelin satunnaislukuja")
	_check(range(1, 60).all(func(i: int) -> bool: return row[i] != row[i - 1]) and Sounds.SONGS.all(func(id: String) -> bool: return id in row), "sama kappale ei soi kahdesti peräkkäin")
	_check(Sounds.pick_song(true) == "battle_boss", "pomolla on oma kappale")

	Sounds.heard = true
	var kept := [Sounds.music, Sounds.sounds]
	Sounds.music = true
	Sounds.sounds = true
	Campaign.start(false, {"first": "Bob", "last": "", "woman": false})
	var b := await _mission("kill", 2)
	var tick := func(seconds: float) -> void:
		await create_timer(seconds, true, false, true).timeout
	b.player.max_hp = 9999
	b.player.hp = 9999
	await tick.call(0.3)
	var s: Sounds = b._sounds
	_check(not b.enemies.any(func(e: Unit) -> bool: return e.alert) and s._song == null and s._loop != null and s._loop.playing, "ennen havaitsemista soi vain tuuli")
	b.enemies[0].search = 3
	await tick.call(0.3)
	_check(s._song == null, "pelkkä etsintä ei aloita musiikkia")
	b.enemies[0].search = 0
	b._raise_alarm(b.enemies[0])
	await tick.call(0.5)
	var song: AudioStreamPlayer = s._song
	var full := db_to_linear(-22.0)
	_check(song != null and song.playing and s._song_id in Sounds.SONGS and song.volume_linear < full * 0.6, "hälytys aloittaa musiikin hiljaa")
	_check(s._loop != null and s._loop.playing, "tuuli soi musiikin alla")
	Engine.time_scale = 0.05
	await tick.call(2.2)
	Engine.time_scale = 1.0
	_check(absf(song.volume_linear - full) < 0.001, "musiikki on täydessä voimassa kahdessa sekunnissa hidastuksessakin")
	Sounds.music = false
	s.refresh()
	await process_frame
	await process_frame
	_check(not is_instance_valid(song) and s._song == null and s._loop.playing, "Musiikki-nappi sammuttaa heti, tuuli jää")
	Sounds.music = true
	s.refresh()
	_check(s._song != null and s._song.playing and absf(s._song.volume_linear - full) < 0.001, "ja käynnistää heti")
	var played: String = s._song_id
	for enemy in b.enemies:
		enemy.alert = false
		enemy.search = 2
	await tick.call(0.3)
	_check(s._song_id == played, "etsintä jatkaa musiikkia")
	song = s._song
	for enemy in b.enemies:
		enemy.search = 0
	await tick.call(1.0)
	_check(s._song == null and is_instance_valid(song) and song.volume_linear < full * 0.8, "kukaan ei jahtaa: musiikki vaimenee")
	await tick.call(1.6)
	_check(not is_instance_valid(song), "ja loppuu")
	b._raise_alarm(b.enemies[0])
	await tick.call(0.3)
	_check(s._song_id == played, "samassa taistelussa jatkuu sama kappale")
	b._finish("win")
	await tick.call(0.4)
	_check(s._song_id == "" and s._song == null, "loppuruudussa musiikki vaimenee")

	b = await _mission("boss", 3, {"boss": "boss_kalkkaro"} if Rules.section("bosses").has("boss_kalkkaro") else {"boss": Rules.section("bosses").keys()[0]})
	b.player.max_hp = 9999
	b.player.hp = 9999
	_check(b._boss != null, "pomotehtävässä on pomo")
	b._wake_all()
	await _until(func() -> bool: return b._sounds._song_id != "")
	_check(b._sounds._song_id == "battle_boss", "pomotaistelussa soi pomon kappale: %s" % b._sounds._song_id)
	Sounds.heard = false
	Sounds.music = kept[0]
	Sounds.sounds = kept[1]


## Kohta 166: haulikkovihollinen ampuu korkean suojan rikki, kun häneen ei muuten osu.
## Kohdat 171-176: yllätetyt, lamautus, näköperkit, ovet ja harhaluodit.
func _test_doors() -> void:
	Engine.time_scale = 8.0
	# Kentät: ovet ovat seinien välissä, ja sama siemen antaa samat ovet
	var total := 0
	var shut := 0
	var good := true
	for kind: String in ["ghost_town", "ranch", "bandit_camp", "mine"]:
		for map_seed in range(1, 4):
			var map := Maps.create(kind, map_seed, {"difficulty": 2})
			var g0 := Grid.new()
			Maps.fill(map, g0)
			for one: Array in map["hinges"]:
				total += 1
				shut += int(one[2])
				var c: Vector3i = one[0]
				var along := Vector3i(one[1][0].x, one[1][0].y, 0)
				good = good and g0.standable(c) and not g0.props.has(c) and g0.props.has(c + along) and g0.props.has(c - along)
	_check(good and total > 20 and shut > total / 2 and shut < total, "ovia on %d, kiinni %d" % [total, shut])
	_check(Maps.create("ghost_town", 1, {"difficulty": 2})["hinges"] == Maps.create("ghost_town", 1, {"difficulty": 2})["hinges"], "sama siemen, samat ovet")
	var b := await _open_battle("ranch", "kill", 74, {"difficulty": 2, "weapons": ["revolver", "shotgun"]})
	var p: Unit = b.player
	var g: Grid = b.grid
	var foe: Unit = b.enemies[0]
	b._errands = false
	EnemyAI.view = 12
	EnemyAI.lit = {}
	for c: Vector3i in g.props.keys():
		if is_instance_valid(g.props[c].node):
			g.props[c].node.queue_free()
	for c: Vector3i in g.doors:
		if is_instance_valid(g.doors[c].node):
			g.doors[c].node.queue_free()
	g.props.clear()
	g.doors.clear()
	g.blocked.clear()
	g.floors.clear()
	g.crop.clear()
	for cow: Prop in b._cows:
		cow.node.hide()
	b._cows.clear()
	var gate := Vector3i(10, 10, 0)
	var hang := func(closed: bool) -> void:
		for y in range(0, g.size.y):
			var post := Vector3i(10, y, 0)
			if post != gate and not g.props.has(post):
				g.props[post] = Prop.new("W", post, "", [Vector2i.UP, Vector2i.DOWN])
				b.add_child(g.props[post].build_node())
		if g.doors.has(gate):
			g.doors[gate].node.queue_free()
		var door := Prop.new("o", gate, "", [Vector2i(0, 1), Vector2i(1, 0)])
		b.add_child(door.build_node())
		g.doors[gate] = door
		g.props.erase(gate)
		if closed:
			g.props[gate] = door
		door.swing(0.0 if closed else 1.0)
		g.changed()
	var far := Vector3i(g.size.x - 2, g.size.y - 2, 0)
	for e: Unit in b.enemies:
		e.last_breath_used = true
		e.perks = []
		if e != foe:
			_place(b, e, g.nearest_free(far))
	var ready := func(at: Vector3i, there: Vector3i) -> void:
		for e: Unit in b.enemies:
			e.alert = false
			e.known = {}
			e.errand = {}
			e.search = 0
			e.ambushed = false
			e.looks = Vector3i(-1, 0, 0)
		_place(b, p, at)
		_place(b, foe, there)
		p.start_turn()
		p.max_hp = 100000
		p.hp = 100000
		foe.max_hp = 5000
		foe.hp = 5000
		b._rest = {}
		b._met = {}
		b.weapon = ""
		b.state = b.State.PLAYER
		b._rig.focus(Unit.cell_to_world(gate), true)
		b._refresh_player_view()
		b._update_fog()
	hang.call(true)
	ready.call(Vector3i(9, 10, 0), Vector3i(18, 10, 0))
	foe.looks = Vector3i(1, 0, 0)
	_check(g.is_shut(gate) and not Combat.can_see(g, p.cell, foe.cell) and not b._seen(foe), "suljettu ovi katkaisee näkölinjan")
	_check(Combat.cover_for(g, p.cell, Vector3i(14, 10, 0)).level == Prop.Level.FULL and g.props[gate].max_hp() == 60.0, "se on korkea suoja, 60 HP")
	_check(not g.is_free(gate) and b._reach["cost"].has(gate) and b._reach["cost"].has(Vector3i(11, 10, 0)), "reitti kulkee oven läpi")
	await _wait(0.4)
	await _shot("175_ovi_kiinni")
	_check(await b.try_door(gate) and p.actions == 2 and not g.is_shut(gate) and b._seen(foe), "viereisen oven avaaminen on ilmaista ja paljastaa takana olevan")
	_check(not foe.alert, "9 ruudun päähän avaaminen ei kuulu")
	await _wait(0.5)
	await _shot("175_ovi_auki")
	_check(await b.try_door(gate) and g.is_shut(gate) and not b._seen(foe), "saman oven voi sulkea")
	ready.call(Vector3i(7, 10, 0), Vector3i(18, 10, 0))
	_check(not await b.try_door(gate) and g.is_shut(gate), "kaukaa ovea ei voi avata")
	# Hiiri: levyn klikkaus
	ready.call(Vector3i(9, 10, 0), Vector3i(18, 10, 0))
	b._mouse = b._rig.camera.unproject_position(Unit.cell_to_world(gate) + Vector3(0, 1.1, 0))
	_check(b._door_under_mouse() == gate and b._cell_under_mouse() == gate, "hiiri löytää oven")
	# Kävely oven läpi pysähtyy ovelle, kun vihollinen paljastuu
	ready.call(Vector3i(6, 10, 0), Vector3i(17, 10, 0))
	await b.try_move(Vector3i(13, 10, 0))
	_check(p.cell == Vector3i(9, 10, 0) and not g.is_shut(gate) and b._rest.get("left", 0.0) > 2.0, "liike pysähtyy avatulle ovelle: %s %s" % [p.cell, b._rest])
	hang.call(true)
	ready.call(Vector3i(6, 10, 0), far + Vector3i(-3, 0, 0))
	await b.try_move(Vector3i(12, 10, 0))
	_check(p.cell == Vector3i(12, 10, 0) and not g.is_shut(gate), "tyhjään huoneeseen kävellään suoraan: %s" % p.cell)
	_check(not p.cell == gate and b._can_shut(gate), "ovi jää auki")
	# Ääni: 4 ruutua, hiipiessä 2
	for sneaky: bool in [false, true]:
		hang.call(true)
		ready.call(Vector3i(9, 10, 0), Vector3i(13, 11, 0))
		foe.looks = Vector3i(1, 0, 0)
		p.sneaking = sneaky
		b._swing_door(gate, true, p)
		_check(foe.alert == not sneaky, "ovi kuuluu 3 ruudun päähän, hiipiessä ei: %s" % sneaky)
		p.sneaking = false
	# Vihollinen avaa oven
	hang.call(true)
	ready.call(Vector3i(6, 10, 0), Vector3i(12, 10, 0))
	await b._move_unit(foe, [Vector3i(11, 10, 0), gate, Vector3i(9, 10, 0)] as Array[Vector3i], 0)
	_check(foe.cell == Vector3i(9, 10, 0) and not g.is_shut(gate), "vihollinen kulkee ovesta: %s" % foe.cell)
	hang.call(true)
	ready.call(Vector3i(4, 2, 0), Vector3i(13, 10, 0))
	await b._walk(foe, [Vector3i(12, 10, 0), Vector3i(11, 10, 0), gate, Vector3i(9, 10, 0)] as Array[Vector3i])
	_check(not g.is_shut(gate) and foe.cell == Vector3i(9, 10, 0), "myös tietämätön vihollinen")
	_place(b, foe, gate)
	_check(not b._can_shut(gate), "ovea ei voi sulkea, kun joku seisoo aukossa")
	# Hajoaminen
	hang.call(true)
	ready.call(Vector3i(9, 10, 0), Vector3i(18, 10, 0))
	b._damage_prop(g.props[gate], 40, p.cell)
	_check(g.is_shut(gate) and g.props[gate].level == Prop.Level.FULL, "20 HP:n ovi on yhä korkea suoja")
	b._damage_prop(g.props[gate], 30, p.cell)
	b._settle()
	_check(not g.doors.has(gate) and not g.props.has(gate), "ovi hajoaa suoraan")
	hang.call(false)
	b.explode(Vector3i(9, 10, 0), "tnt", null)
	_check(not g.doors.has(gate), "räjähdys hajottaa avoimen oven")

	# 171: yllätetty ei hyökkää ensimmäisellä vuorollaan
	g.props.erase(Vector3i(10, 9, 0))
	g.props.erase(Vector3i(10, 11, 0))
	for y in range(4, 17):
		if g.props.has(Vector3i(10, y, 0)):
			g.props[Vector3i(10, y, 0)].node.queue_free()
			g.props.erase(Vector3i(10, y, 0))
	g.props[Vector3i(15, 12, 0)] = Prop.new("B", Vector3i(15, 12, 0))
	b.add_child(g.props[Vector3i(15, 12, 0)].build_node())
	g.changed()
	ready.call(Vector3i(8, 10, 0), Vector3i(15, 10, 0))
	foe.looks = Vector3i(1, 0, 0)
	foe.fill(foe.weapons[0])
	p.fill("revolver")
	b.weapon = "revolver"
	await b.try_attack(foe.cell)
	_check(foe.alert and foe.ambushed, "laukaus huomaamatta yllättää")
	var mate: Unit = b.enemies[1]
	_check(not mate.ambushed or mate.alert, "kuulematta jäänyt ei ole yllätetty")
	var hp := p.hp
	var loaded: int = foe.ammo[foe.weapons[0]]
	await b._run_unit(foe)
	_check(p.hp == hp and foe.ammo[foe.weapons[0]] == loaded and foe.cell != Vector3i(15, 10, 0), "yllätetty siirtyy eikä ammu: %s" % foe.cell)
	_check(Combat.cover_for(g, foe.cell, p.cell) != null or not Combat.can_see(g, p.cell, foe.cell), "hän menee suojaan: %s" % foe.cell)
	foe.ambushed = false
	b.state = b.State.PLAYER
	p.start_turn()
	b.weapon = "revolver"
	p.fill("revolver")
	_place(b, foe, Vector3i(15, 10, 0))
	await b.try_attack(foe.cell)
	_check(not foe.ambushed, "hälytettyä ei voi yllättää uudestaan")
	# Yhden hälytys ei pelasta muita yllätykseltä
	p.start_turn()
	b.state = b.State.PLAYER
	p.fill("revolver")
	_place(b, mate, Vector3i(15, 9, 0))
	mate.alert = false
	mate.ambushed = false
	mate.hp = mate.max_hp
	await b.try_attack(mate.cell)
	_check(foe.alert and not foe.ambushed and mate.hp > 0 and mate.ambushed, "tietämätön yllättyy, vaikka toinen on jo hälytetty")
	mate.alert = false
	mate.ambushed = false
	b.explode(Vector3i(17, 7, 0), "tnt", p)
	_check(mate.ambushed and not foe.ambushed, "räjähdyskin yllättää vain tietämättömän")
	mate.ambushed = false
	mate.alert = false
	await _wait(0.5)

	# 172: lamauttava tuli, myös korkean suojan takana
	ready.call(Vector3i(8, 10, 0), Vector3i(11, 10, 0))
	foe.alert = true
	g.props[Vector3i(10, 10, 0)] = Prop.new("X", Vector3i(10, 10, 0))
	b.add_child(g.props[Vector3i(10, 10, 0)].build_node())
	g.changed()
	var before := b._hit_info(foe, p, "revolver", false, "", 0)["total"] as int
	p.effects = {"suppress": 1.0}
	p.fill("shotgun")
	hp = foe.hp
	await b._fire_shotgun(p, "shotgun", foe.cell, 1, [foe])
	_check(foe.hp == hp and foe.cowed == 1, "suoja pysäytti haulit, mutta vihollinen on lamautettu")
	_check(b._hit_info(foe, p, "revolver", false, "", 0)["total"] == before - 3, "-3 osumiin")
	await b._fire_shotgun(p, "shotgun", foe.cell, 1, [foe])
	_check(b._hit_info(foe, p, "revolver", false, "", 0)["total"] == before - 3, "ei kasaudu")
	b.show_info(foe)
	await _wait(0.3)
	await _shot("172_lamautettu")
	b._hud.close_choice()
	b.state = b.State.PLAYER
	p.hp = 100000
	b.end_turn()
	await _until(func() -> bool: return b.state == b.State.PLAYER or b.state == b.State.OVER)
	_check(foe.cowed == 0, "lamautus loppuu vihollisen vuoroon")
	p.effects = {}

	# 173 ja 174
	_check(EnemyAI.sight(p, p.cell) == 12, "näkö 12")
	p.effects = {"sight": 3.0}
	_check(EnemyAI.sight(p, p.cell) == 15, "Tarkat silmät: 15")
	p.effects = {}
	var open := _grid({})
	var plain: int = Combat.hit_info(open, Vector3i(0, 5, 0), Vector3i(12, 5, 0), false, {"weapon": "revolver"})["total"]
	var keen: int = Combat.hit_info(open, Vector3i(0, 5, 0), Vector3i(12, 5, 0), false, {"weapon": "revolver", "far": 0.5})["total"]
	_check(plain == -3 and keen == 0, "Kotkan silmät: -6 -> -3 (%d, %d)" % [plain, keen])

	# 176: harhaluoti
	var list := {Vector3i(9, 5, 0): 1, Vector3i(7, 5, 0): 1, Vector3i(3, 5, 0): 1, Vector3i(8, 8, 0): 1}
	_check(Combat.beyond(list, open.size, Vector3i(0, 5, 0), Vector3i(5, 5, 0)) == [Vector3i(7, 5, 0), Vector3i(9, 5, 0)], "linjalla takana olevat lähin ensin")
	ready.call(Vector3i(3, 6, 0), Vector3i(6, 6, 0))
	_place(b, mate, Vector3i(9, 6, 0))
	mate.max_hp = 5000
	mate.hp = 5000
	Rules.section("combat")["stray_chance"] = 1.0
	b._stray(p, "revolver", foe.cell, p.stats("revolver"))
	_check(mate.hp <= 4975 and mate.hp >= 4960 and foe.hp == 5000, "harhaluoti osuu takana olevaan: %d" % mate.hp)
	mate.captive = true
	hp = mate.hp
	b._stray(p, "revolver", foe.cell, p.stats("revolver"))
	_check(mate.hp == hp, "vankiin se ei osu")
	mate.captive = false
	Rules.section("combat")["stray_chance"] = 0.0
	b._stray(p, "revolver", foe.cell, p.stats("revolver"))
	_check(mate.hp == hp, "todennäköisyys 0: ei osu")
	Rules.section("combat")["stray_chance"] = 0.25


## Kohdat 177-179: panokset, heitettävien slotti ja erikoisnuolet.
func _test_ammo() -> void:
	_test_paths()
	Engine.time_scale = 8.0
	Campaign.plenty = false
	Campaign.start(false, {"last": "Lehto"})
	var s := Campaign.state
	_check(Campaign.rounds("revolver") == 30 and Campaign.round_kinds() == ["revolver"], "uusi hahmo saa 5 lipasta: %s" % [s["rounds"]])
	s["money"] = 1000
	_check(Campaign.buy_rounds("revolver", 30) and s["money"] == 1000 - 30 * Campaign.cost(2) and not Campaign.buy_rounds("revolver", 1), "enintään 60")
	_check(Campaign.buy_weapon("shotgun") and Campaign.rounds("shell") == 2, "ostettu ase tulee ladattuna")
	var cart: RefCounted = load("res://scripts/cart.gd").new()
	s["money"] = 100
	_check(cart.add_rounds("rounds", "shell", 2) and cart.total() == 2 * Campaign.cost(3) and cart.add_rounds("rounds", "shell", 99) and cart.count("rounds", "shell") == 18, "kärryyn vain sen verran kuin mahtuu")
	cart.remove(0)
	_check(cart.count("rounds", "shell") == 16 and cart.pay() and Campaign.rounds("shell") == 18, "kärrystä pois lipas kerrallaan, maksu kerralla")
	_check(cart.add_rounds("sell_rounds", "shell", 2) and cart.pay() and Campaign.rounds("shell") == 16, "panoksia voi myydä")
	# Heitettävät
	s["money"] = 1000
	s["stock"]["tnt"] = 9
	s["stock"]["smoke"] = 2
	_check(cart.add("item", "tnt") and cart.add("item", "tnt") and cart.add("item", "smoke") and not cart.add("item", "fire") and cart.why_not("item", "tnt") == Lang.t("Täynnä"), "kolme heitettävää, lajeja saa sekoittaa")
	_check(cart.pay() and Campaign.throw_room() == 0 and s["tnt"] == 2 and not Campaign.buy_item("fire"), "slotti on täynnä")
	_check(Campaign.stow("tnt") and Campaign.throw_room() == 1 and Campaign.unstow("tnt") and not Campaign.unstow("tnt") and s["tnt"] == 2, "varastoon ja takaisin")
	s["perks"] = ["paja", "kototnt", "poltto", "naula", "nuolet"]
	s["iron"] = 3
	s["alcohol"] = 2
	s["cloth"] = 2
	_check(Campaign.craft("nail") and s["tnt"] == 1 and s["nail"] == 1 and Campaign.throw_room() == 0, "naulapommi vie dynamiitin paikan")
	_check(Campaign.craft("fire_arrow") and s["fire_arrow"] == 3 and Campaign.craft("poison_arrow") and s["poison_arrow"] == 3, "erikoisnuolia syntyy kolme")
	# Vanha tallennus
	for key: String in ["rounds", "chest", "fire_arrow", "poison_arrow"]:
		s.erase(key)
	s["tnt"] = 4
	s["smoke"] = 2
	s["nail"] = 0
	s["stock"].erase("fire_arrow")
	Campaign.save()
	_check(Campaign.resume(), "vanha tallennus aukeaa")
	s = Campaign.state
	_check(Campaign.rounds("revolver") == 60 and Campaign.rounds("shell") == 20 and Campaign.in_stock("fire_arrow") == 3, "vanha tallennus saa täydet panokset")
	_check(Campaign.throw_room() == 0 and s["tnt"] == 3 and int(s["chest"]["smoke"]) == 2 and int(s["chest"]["tnt"]) == 1, "ylimääräiset menevät varastoon: %s" % [s["chest"]])
	# Taistelu: oikea tehtävä
	s["rounds"] = {"revolver": 8, "shell": 1}
	s["arms"]["two"] = "shotgun"
	s["mission"] = s["missions"][0].merged({"objective": "kill", "kind": "ranch", "seed": 74, "difficulty": 2}, true)
	Battle.mission = s["mission"]
	Battle.practice = {}
	change_scene_to_file("res://battle.tscn")
	await _wait(0.6)
	var b: Node = current_scene
	var p: Unit = b.player
	_check(p.ammo["revolver"] == 6 and p.spare("revolver") == 2 and p.ammo["shotgun"] == 1 and p.spare("shotgun") == 0, "lippaat täyttyvät ensin: %s %s" % [p.ammo, p.rounds])
	b.state = b.State.PLAYER
	_check(not b._needs_reload("shotgun"), "ilman panoksia ei voi ladata")
	p.ammo["revolver"] = 0
	_check(await b.try_reload("revolver") and p.ammo["revolver"] == 2 and p.spare("revolver") == 0, "lataus ottaa loput")
	p.ammo["revolver"] = 0
	b.weapon = "revolver"
	_check(b._why_not() == Lang.t("Panokset loppuivat"), "vihje kertoo, että panokset loppuivat")
	await _wait(0.3)
	await _shot("177_lippaat")
	# Saalis: vain lipas
	var foe: Unit = b.enemies[0]
	for e: Unit in b.enemies:
		e.last_breath_used = true
		e.perks = []
	foe.arm(["revolver"], "", [], Voxels.guns())
	foe.ammo["revolver"] = 4
	b._ration(foe)
	_check(foe.spare("revolver") + 6 >= 24 and foe.spare("revolver") + 6 <= 60, "vihollisella on 40-100 %%: %d" % (foe.spare("revolver") + 6))
	var bags: int = b._bags.size()
	b._drop_loot(foe)
	_check(b._bags.size() == bags + 1 and b._bags[-1]["loot"].get("rounds:revolver", 0) == 4, "lippaassa olevat jäävät saaliiksi")
	b._gain(b._bags[-1]["loot"])
	_check(p.spare("revolver") == 4 and not b.loot.has("rounds:revolver"), "ne saa heti käyttöön")
	_check(b._loot_words({"rounds:revolver": 4}).contains("4"), "loki nimeää panokset: %s" % b._loot_words({"rounds:revolver": 4}))
	_check(p.all_rounds()["revolver"] == 4 and p.all_rounds()["shell"] == 1, "taistelun jälkeen jää %s" % [p.all_rounds()])
	# Vihollisen panokset loppuvat: lähitaisteluun
	for c: Vector3i in b.grid.props.keys():
		b.grid.props[c].node.queue_free()
	b.grid.props.clear()
	b.grid.doors.clear()
	b.grid.blocked.clear()
	b.grid.changed()
	for e: Unit in b.enemies:
		if e != foe:
			_place(b, e, b.grid.nearest_free(Vector3i(b.grid.size.x - 2, b.grid.size.y - 2, 0)))
	_place(b, p, b.grid.nearest_free(Vector3i(8, 10, 0)))
	_place(b, foe, b.grid.nearest_free(Vector3i(13, 10, 0)))
	p.max_hp = 100000
	p.hp = 100000
	foe.max_hp = 5000
	foe.hp = 5000
	foe.tnt = 0
	foe.items = {}
	foe.ammo["revolver"] = 0
	foe.rounds = {"revolver": 0}
	foe.alert = true
	EnemyAI.view = 12
	b._look(foe)
	var away := Combat.distance(foe.cell, p.cell)
	for i in 3:
		await b._run_unit(foe)
	_check(Combat.distance(foe.cell, p.cell) < away and foe.ammo["revolver"] == 0, "tyhjä vihollinen tulee lähelle: %d -> %d" % [away, Combat.distance(foe.cell, p.cell)])
	_check(p.hp < 100000, "ja lyö")
	# Nuolet
	p.arm(["bow"], "", [], Voxels.guns())
	p.items = {"fire_arrow": 2, "poison_arrow": 2}
	_check(b._modes("bow") == ["", "head", "fire_arrow", "poison_arrow"], "jousen tavat: %s" % [b._modes("bow")])
	p.effects = {"hit": 30.0}
	_place(b, foe, b.grid.nearest_free(Vector3i(12, 10, 0)))
	var spare := p.spare("bow")
	b.state = b.State.BUSY
	await b._shoot(p, "bow", "poison_arrow", foe, 0)
	_check(foe.poison == 3 and p.count("poison_arrow") == 1, "myrkkynuoli myrkyttää 3 vuoroksi")
	_check(p.ammo["bow"] == 5 and p.spare("bow") == spare + 1, "tavallinen nuoli säästyy")
	await b._shoot(p, "bow", "fire_arrow", foe, 0)
	_check(b.fires.has(foe.cell) and b.fires.size() == 1 and p.count("fire_arrow") == 1, "tulinuoli sytyttää yhden ruudun")
	b.state = b.State.PLAYER
	# Kaupan, muistikirjan ja valmistuksen kuvat
	s["arms"]["two"] = "bow"
	s["rounds"] = {"revolver": 31, "shell": 4, "arrow": 12}
	s["mission"] = {}
	s["money"] = 300
	change_scene_to_file("res://town.tscn")
	await _wait(1.0)
	current_scene.open("guns")
	await _wait(0.5)
	await _shot("177_kauppa")
	for page: String in ["arms", "craft"]:
		current_scene.close()
		current_scene._book(page)
		await _wait(0.5)
		await _shot("177_" + page)
	Campaign.plenty = true


func _test_breach() -> void:
	_test_paths()
	Engine.time_scale = 8.0
	Battle.mission = {}
	change_scene_to_file("res://battle.tscn")
	await _wait(0.5)
	var b: Node = current_scene
	b.rng.seed = 9
	b.practice = {"setting": "normal"}
	EnemyAI.view = 12
	var p: Unit = b.player
	var a: Unit = b.enemies[0]
	var g: Grid = b.grid
	while b.enemies.size() > 1:
		var extra: Unit = b.enemies.pop_back()
		g.units.erase(extra.cell)
		extra.queue_free()
	g.floors.clear()
	g.ladders.clear()
	Rules.section("injury")["chance"] = 0.0   # vamma muuttaisi pelaajan HP:ta
	Rules.section("injury")["limb_chance"] = 0.0
	var cover := Vector3i(8, 7, 0)
	var setup := func(kind: String, at: Vector3i, move: int, id := "shotgun_bandit") -> void:
		g.props.clear()
		g.props[cover] = Prop.new(kind, cover)
		b.add_child(g.props[cover].build_node())
		if move == 0:   # kuja: sivuille ei pääse
			for c: Vector3i in [Vector3i(7, 8, 0), Vector3i(9, 8, 0), Vector3i(7, 9, 0), Vector3i(9, 9, 0), Vector3i(7, 10, 0), Vector3i(9, 10, 0), Vector3i(7, 11, 0), Vector3i(8, 11, 0), Vector3i(9, 11, 0)]:
				g.props[c] = Prop.new("R", c)
				b.add_child(g.props[c].build_node())
		g.sight.clear()
		g._routes.clear()
		b.state = b.State.PLAYER
		p.max_hp = 100000
		p.hp = 100000
		a.data = Rules.unit(id).merged({"move": move}, true)
		a.arm(a.data["weapons"].duplicate(), "", [], Voxels.guns())
		a.equip({}, [])
		a.max_hp = 100
		a.hp = 100
		a.tnt = 0
		a.bandages = 0
		a.idle_turns = 0
		a.watch = {}
		a.injuries = []
		a.alert = true
		a.known = {}
		a.move_range = move
		_place(b, p, Vector3i(8, 6, 0))
		_place(b, a, at)
		b._look(a)
	var level := func() -> int: return g.props[cover].level if g.props.has(cover) else 0
	# Ei pääse kiertämään: molemmat piiput suojaan, pelaaja ei saa vauriota
	setup.call("W", Vector3i(8, 10, 0), 0)
	_check(EnemyAI.shot_value(g, a, a.cell, p.cell) == 0.0 and EnemyAI.breach(g, a, a.cell, p.cell, a.stats("shotgun")) == g.props[cover], "suoraa laukausta ei ole, mutta seinän voi ampua")
	await b._run_unit(a)
	_check(p.hp == 100000 and a.ammo["shotgun"] == 0 and g.props[cover].hp <= 280 and g.props[cover].hp >= 250, "molemmat piiput seinään: %s HP" % g.props[cover].hp)
	_check(b._hud._log.get_parsed_text().contains(Lang.t("ampuu suojaa")) if b._hud.get("_log") is RichTextLabel else true, "loki kertoo")
	var turns := 1
	while level.call() == Prop.Level.FULL and turns < 6:
		turns += 1
		await b._run_unit(a)
	_check(level.call() == Prop.Level.HALF and turns <= 3, "hirsiseinä putoaa kolmella laukauksella: %d" % turns)
	await b._run_unit(a)
	_check(p.hp < 100000, "matalan suojan läpi menee osa vauriosta: %d" % (100000 - p.hp))
	# Aivan suojan vieressäkin voi ampua sen
	setup.call("W", Vector3i(8, 8, 0), 3)
	_check(EnemyAI.breach(g, a, a.cell, p.cell, a.stats("shotgun")) == g.props[cover], "suojan vierestä voi ampua sen")
	# Liian kestävää suojaa (kuten kassakaappia) ei ammuta
	setup.call("W", Vector3i(8, 10, 0), 0)
	g.props[cover].hp = 820
	await b._run_unit(a)
	_check(a.ammo["shotgun"] == 2 and EnemyAI.breach(g, a, a.cell, p.cell, a.stats("shotgun")) == null, "liian kestävää suojaa ei ammuta")
	# Kiertämään pääsevä ampuu pelaajaa
	setup.call("W", Vector3i(8, 10, 0), 6)
	await b._run_unit(a)
	_check(p.hp < 100000 and a.cell != Vector3i(8, 10, 0), "kiertää ja ampuu suoraan: %s, %d" % [a.cell, 100000 - p.hp])
	# Kaukaa tullaan kantaman päähän ja ammutaan jotain
	setup.call("W", Vector3i(8, 15, 0), 3)
	turns = 0
	while a.ammo["shotgun"] == 2 and turns < 5:
		turns += 1
		await b._run_unit(a)
	_check(a.ammo["shotgun"] < 2 and (p.hp < 100000 or g.props[cover].hp < 360 or level.call() < Prop.Level.FULL), "kaukaa tuleva ampuu %d vuorossa" % turns)
	# Perääntyvä ja revolverimies eivät ammu suojaa
	setup.call("W", Vector3i(8, 10, 0), 0)
	var smart: Dictionary = Rules.section("ai")["smart"]
	var was: Variant = smart["retreat"]
	smart["retreat"] = 9   # yksinäinen vihollinen ei muuten peräänny
	a.hp = 20
	await b._run_unit(a)
	smart["retreat"] = was
	_check(g.props[cover].hp == g.props[cover].max_hp(), "perääntyvä ei ammu suojaa")
	setup.call("W", Vector3i(8, 10, 0), 0, "bandit")
	_check(EnemyAI.breach(g, a, a.cell, p.cell, a.stats("revolver")) == null, "revolverilla ei ammuta suojaa")
	# Toveri ei ammu, jos pelaaja on kartiossa
	setup.call("W", Vector3i(8, 10, 0), 0)
	a.side = 0
	_place(b, p, Vector3i(8, 8, 0))
	_check(not await b._ai_breach(a, "shotgun", p) and a.ammo["shotgun"] == 2, "toveri ei ammu pelaajan yli")
	a.side = 1


## Kohta 182: metsäleiri, joki, sillat ja kahlaaminen.
func _test_forest() -> void:
	Engine.time_scale = 4.0
	var bad := []
	var slow := 0
	var tries := 0
	var trees := 0
	var lakes := 0
	var goals: Array = Rules.section("objectives").keys().filter(func(id: String) -> bool: return not id in ["prologue", "boss"] and "forest_camp" in Rules.section("objectives")[id].get("kinds", Maps.KINDS))
	for i in 40:
		var goal: String = goals[i % goals.size()]
		var clock := Time.get_ticks_msec()
		var map := Maps.create("forest_camp", 1820 + i, {"difficulty": 1 + i % 5, "objective": goal})
		slow = maxi(slow, Time.get_ticks_msec() - clock)
		tries += map.get("attempts", 1000)
		var g := Grid.new()
		var spawns := Maps.fill(map, g)
		var start: Array = spawns.filter(func(s: Array) -> bool: return s[0] == "P")
		lakes += int(not map.get("deep", {}).is_empty())
		trees += g.props.values().filter(func(p: Prop) -> bool: return p.kind in ["T", "J"]).size()
		if start.size() != 1 or g.water.size() < 60 or map["bridges"].size() != 2 or map["biome"] != "metsa" or spawns.any(func(s: Array) -> bool: return g.water.has(s[1])):
			bad.append([i, goal, "rakenne"])
			continue
		var cost := g.routes_to(start[0][1])
		if not spawns.all(func(s: Array) -> bool: return cost.has(s[1])):
			bad.append([i, goal, "reitti"])
		# Molemmilta silloilta pääsee yli kastumatta
		for bridge: Array in map["bridges"]:
			var r: Rect2i = bridge[0]
			for x in r.size.x:
				for y in r.size.y:
					if not g.is_free(Vector3i(r.position.x + x, r.position.y + y, 0)) or g.water.has(Vector3i(r.position.x + x, r.position.y + y, 0)):
						bad.append([i, goal, "silta"])
	_check(bad.is_empty(), "40 metsäleiriä on pelattavia: %s" % [bad])
	_check(lakes > 5 and trees / 40 > 150 and slow < 15000, "puita keskimäärin %d, järviä %d, yrityksiä %.1f, hitain %d ms" % [trees / 40, lakes, tries / 40.0, slow])
	_check(str(Maps.create("forest_camp", 7)["layers"]) == str(Maps.create("forest_camp", 7)["layers"]), "sama siemen antaa saman metsän")
	# Kahlaaminen: yksi ruutu toimintoa kohti
	var flat := Grid.new()
	flat.size = Vector2i(20, 9)
	for y in 9:
		for x in range(6, 9):
			flat.water[Vector3i(x, y, 0)] = true
	var wader := Unit.new()
	wader.move_range = 3.0
	wader.side = 1
	flat.units[Vector3i(5, 4, 0)] = wader
	var one: Dictionary = flat.flood(Vector3i(5, 4, 0), 3.0)["cost"]
	var two: Dictionary = flat.flood(Vector3i(5, 4, 0), 6.0)["cost"]
	_check(one.has(Vector3i(6, 4, 0)) and not one.has(Vector3i(7, 4, 0)) and two.has(Vector3i(7, 4, 0)) and not two.has(Vector3i(8, 4, 0)), "vedessä pääsee ruudun toiminnolla")
	flat.units.clear()
	flat.units[Vector3i(6, 4, 0)] = wader
	_check(flat.flood(Vector3i(6, 4, 0), 1.5)["cost"].has(Vector3i(7, 4, 0)), "loukkaantunutkaan ei jää jumiin veteen")
	flat.units.clear()
	flat.units[Vector3i(4, 4, 0)] = wader
	_check(not flat.flood(Vector3i(4, 4, 0), 3.0)["cost"].has(Vector3i(6, 4, 0)), "vajaalla toiminnolla ei pääse veteen")
	wader.free()
	# Taistelussa
	var b: Node = await _open_battle("forest_camp", "kill", 1822)
	var p: Unit = b.player
	var shore := b.NO_CELL as Vector3i
	for c: Vector3i in b.grid.water:
		var beside := c + Vector3i(1, 0, 0)
		if b.grid.is_free(c) and b.grid.is_free(beside) and not b.grid.water.has(beside) and b.grid.water.has(c - Vector3i(1, 0, 0)):
			shore = beside
			break
	for e: Unit in b.enemies.duplicate():
		e.alert = false
	_place(b, p, shore)
	p.start_turn()
	b._rest = {}
	b._refresh_player_view()
	_check(b._move_price(shore - Vector3i(1, 0, 0)) == 1 and b._move_price(shore - Vector3i(2, 0, 0)) == 2, "pelaajan hinta vedessä: %s, %s" % [b._move_price(shore - Vector3i(1, 0, 0)), b._move_price(shore - Vector3i(2, 0, 0))])
	_check(is_equal_approx(Unit.cell_to_world(shore - Vector3i(1, 0, 0)).y, -Unit.WADE_DEPTH) and Unit.cell_to_world(shore).y == 0.0, "vedessä seistään syvemmällä")
	b._set_alight(p, null)
	var lit: bool = p.burning > 0
	await b._move_unit(p, [shore - Vector3i(1, 0, 0)] as Array[Vector3i], 1)
	_check(lit and p.burning == 0, "vesi sammuttaa palavan hahmon")
	b._kindle(shore - Vector3i(1, 0, 0), null, 3, true)
	_check(not b.fires.has(shore - Vector3i(1, 0, 0)), "vesi ei syty")
	b._rig.focus(p.position, true)
	await _wait(0.8)
	await _shot("182_kahlaus")
	b._rig._distance = 30.0
	for i in 2:
		var r: Rect2i = Maps.create("forest_camp", 1822, {"difficulty": 1, "objective": "kill"})["bridges"][i][0]
		b._rig._distance = 11.0
		b._rig.focus(Vector3(r.position.x + 1.5, 0, r.position.y + 1.5), true)
		await _wait(0.6)
		await _shot("182_silta%d" % i)
	b._rig.focus(Vector3(30, 0, 27), true)
	b._rig._distance = 30.0
	await _wait(1.0)
	await _shot("182_metsa")
	Engine.time_scale = 1.0
	var begun := Time.get_ticks_usec()
	for i in 60:
		await process_frame
	print("ok    metsä kaukaa: ", snappedf(60000000.0 / (Time.get_ticks_usec() - begun), 0.1), " fps, esteitä ", b.grid.props.size())
	b._rig.focus(Vector3(b.enemies[0].position), true)
	b._rig._distance = 12.0
	await _wait(0.6)
	await _shot("182_leiri")
	begun = Time.get_ticks_usec()
	for i in 60:
		await process_frame
	print("ok    metsä läheltä: ", snappedf(60000000.0 / (Time.get_ticks_usec() - begun), 0.1), " fps")
	Engine.time_scale = 8.0
	p.max_hp = 9999
	p.hp = 9999
	for i in 6:
		var turn: int = b.turn_number
		b.end_turn()
		await _until(func() -> bool: return b.state == b.State.PLAYER and b.turn_number > turn or b.state == b.State.OVER)
	_check(b.turn_number > 6 or b.state == b.State.OVER, "vihollisten vuorot kulkevat metsässä")
	if b.state == b.State.OVER:
		b = await _open_battle("forest_camp", "message", 1822)
	# Sillat: räjähdys rikkoo kummankin, palo puisen. Kahlaamalla pääsee yhä yli.
	for bridge: Array in b._map["bridges"]:
		var mid := Vector3i(bridge[0].get_center().x, bridge[0].get_center().y, 0)
		if bridge[2]:
			b._kindle(mid, null, 4, false)
			b.fires[mid]["turns"] = 0
			b._prune_fires()
		else:
			b.explode(mid, "tnt", null)
		_check(bridge in b._broken and b.grid.water.has(mid) and not b.grid.blocked.has(mid), "%s romahtaa jokeen" % ("puusilta" if bridge[2] else "kivisilta"))
	_check(b._fail_title == "", "joen yli pääsee kahlaamalla, joten tehtävä jatkuu")


## Kohta 183: moniosaiset tehtävät.
func _test_parts() -> void:
	Engine.time_scale = 6.0
	Campaign.save_path = "user://testi_%d.json" % OS.get_process_id()
	Campaign.grave_path = "user://testihaudat_%d.json" % OS.get_process_id()
	var bad := []
	var tries := 0
	var slow := 0
	for i in 45:
		var goal: String = ["canyon", "cavemouth", "tunnel"][i % 3]
		var kinds: Array = Rules.section("objectives")[goal]["kinds"]
		var clock := Time.get_ticks_msec()
		var map := Maps.create(kinds[i / 3 % kinds.size()], 1830 + i, {"difficulty": 1 + i / 3 % 5, "objective": goal})
		slow = maxi(slow, Time.get_ticks_msec() - clock)
		tries += map.get("attempts", 1000)
		var g := Grid.new()
		var spawns := Maps.fill(map, g)
		var start: Array = spawns.filter(func(s: Array) -> bool: return s[0] == "P")
		if start.size() != 1 or not map.has("target") or Combat.distance(start[0][1], map["target"]) < 30:
			bad.append([i, goal, map.get("attempts", 1000)])
			continue
		var cost := g.routes_to(start[0][1])
		if not cost.has(map["target"]) or not spawns.all(func(s: Array) -> bool: return cost.has(s[1])):
			bad.append([i, goal, "reitti"])
		if goal == "cavemouth" and not g.props.has(map["mouth"]):
			bad.append([i, goal, "suu auki"])
		if goal == "canyon":
			# Ilman siltaa yli ei pääse
			var r: Rect2i = map["bridges"][0][0]
			for x in r.size.x:
				for y in r.size.y:
					g.blocked[Vector3i(r.position.x + x, r.position.y + y, 0)] = "x"
			g.changed()
			if g.routes_to(start[0][1]).has(map["target"]):
				bad.append([i, goal, "yli ilman siltaa"])
	_check(bad.is_empty(), "45 välikenttää on pelattavia, yrityksiä %.1f, hitain %d ms: %s" % [tries / 45.0, slow, bad])
	# Tehtävien arvonta
	Campaign.start(false, {"first": "Osa", "last": "Mies"})
	var s := Campaign.state
	var ways := {}
	for i in 60:
		Campaign.roll_missions()
		for m: Dictionary in s["missions"]:
			if m.has("way"):
				ways[m["way"]] = ways.get(m["way"], 0) + 1
				_check(m["series"] == "" and m["objective"] != "hunt", "vain sivutehtävä on moniosainen") if m["series"] != "" else null
	_check(ways.size() == 2 and ways["canyon"] + ways["cave"] > 30 and ways["canyon"] + ways["cave"] < 100, "moniosaisia 180 sivutehtävästä: %s" % [ways])
	# Kolmiosainen tehtävä alusta loppuun
	var big := Campaign._new_mission(Campaign._dice(), "kill", 3, Campaign.PLACES.duplicate(), [0.5, 0.5])
	big.merge({"way": "cave", "kind": "bandit_camp", "seed": 77, "weather": "", "challenge": "", "elite": false, "named": false}, true)
	s["road"] = s["story"].keys()
	_check(Campaign.parts_of_mission(big) == 3, "kolme osaa")
	s["hp"] = 73
	s["tnt"] = 1
	var day: int = Campaign.number("day")
	Battle.practice = {}
	Battle.mission = Campaign.travel(big)
	_check(s["mission"]["objective"] == "cavemouth" and int(s["mission"]["difficulty"]) == 2 and int(s["mission"]["part"]) == 1 and s["mission"]["next"]["objective"] == "tunnel" and s["mission"]["next"]["next"]["objective"] == "kill", "osat: suuaukko, luola ja tehtävä")
	var b: Node = await _next_part()
	_check(b.player.hp == 73 and b.player.tnt == 1 and not b._way_open(), "1. osa: omat HP:t ja oma dynamiitti")
	await _shot("183_suu_alku")
	for e: Unit in b.enemies.duplicate():
		b.grid.units.erase(e.cell)
		b.enemies.erase(e)
		e.queue_free()
		if b.enemies.size() == 1:
			break
	_place(b, b.player, b._target)
	b._check_over()
	_check(not b._done, "tukossa olevasta suuaukosta ei pääse")
	b._rig.focus(b.player.position, true)
	await _wait(1.0)
	await _shot("183_suu")
	_place(b, b.player, b.grid.nearest_free(b._target + (b._target - b._map["mouth"]) * 3))
	b.explode(b._target, "tnt", b.player)
	await _wait(1.5)
	_check(b._way_open(), "dynamiitti avaa suuaukon")
	_place(b, b.player, b._target)
	b._check_over()
	await _wait(0.5)
	_check(b._done, "avoin suuaukko vie eteenpäin")
	await _shot("183_auki")
	var cash := Campaign.number("money")
	var skill := [Campaign.number("xp"), Campaign.number("level")]
	b.player.hp = 51
	b._finish("win")
	await _wait(1.0)
	await _shot("183_valinta")
	_check(Campaign.number("money") == cash and skill == [Campaign.number("xp"), Campaign.number("level")] and Campaign.number("hp") == 51 and s["mission"]["objective"] == "tunnel" and Campaign.number("day") == day and Campaign.number("wins") == 0, "välikentästä ei palkkiota eikä kokemusta, HP ja päivä säilyvät")
	_check(Campaign.resume() and Campaign.state["mission"]["objective"] == "tunnel" and not Campaign.leaving_counts(), "tallennus jatkuu seuraavasta osasta")
	s = Campaign.state
	Battle.mission = Campaign.go_on()
	b = await _next_part()
	_check(b._cave and b.player.hp == 51 and b.player.tnt == 1, "2. osa: luola, oma dynamiitti tallella (%d)" % b.player.tnt)
	await _wait(1.5)
	b._rig.focus(b.player.position, true)
	await _wait(0.8)
	await _shot("183_luola")
	b._rig.focus(Vector3(32, 0, 13), true)
	b._rig._distance = 26.0
	await _wait(0.8)
	await _shot("183_luola_kaukaa")
	_place(b, b.player, b._target)
	b._check_over()
	await _wait(0.5)
	b._finish("win")
	await _wait(0.5)
	_check(s["mission"]["objective"] == "kill" and int(s["mission"]["part"]) == 3, "3. osa on varsinainen tehtävä")
	# Takaisin kääntyminen
	Campaign.turn_back()
	_check(s["mission"].is_empty() and Campaign.number("tries") == 1, "kaupunkiin paluu päättää tehtävän")
	# Kanjoni
	var small := big.duplicate(true)
	small["way"] = "canyon"
	Battle.mission = Campaign.travel(small)
	b = await _next_part()
	_check(Campaign.parts_of_mission(small) == 2 and b._goal() == "canyon", "kanjoni: kaksi osaa")
	var r: Rect2i = b._map["bridges"][0][0]
	b._rig._distance = 15.0
	b._rig.focus(Vector3(r.get_center().x, 0, r.get_center().y), true)
	await _wait(1.0)
	await _shot("183_kanjoni")
	var foe: Unit = b.enemies[0]
	_place(b, foe, Vector3i(r.get_center().x, r.get_center().y, 0))
	foe.hp = 200
	foe.max_hp = 200
	b.explode(Vector3i(r.position.x, r.position.y, 0), "tnt", b.player)
	await _wait(1.0)
	await _shot("183_kanjoni_rikki")
	_check(b._broken.size() == 1 and b.state == b.State.OVER and b._fail_title == "Reitti katkesi" and b.player.hp > 0, "sillan räjäytys katkaisee reitin: tehtävä epäonnistuu")
	_check(foe.hp < 200 and not r.has_point(Vector2i(foe.cell.x, foe.cell.y)), "sillalta pudonnut loukkaantuu ja kiipeää ylös")
	_check(s["mission"].is_empty(), "epäonnistuminen päättää koko tehtävän")
	Battle.mission = {}


func _next_part() -> Node:
	change_scene_to_file("res://battle.tscn")
	await process_frame
	await _until(func() -> bool: return current_scene != null and current_scene.get("state") != null and current_scene.state == current_scene.State.PLAYER)
	return current_scene


## Kohta 182: kukkulat.
func _test_hills() -> void:
	Engine.time_scale = 6.0
	var bad := []
	var tries := 0
	var slow := 0
	var tops := 0
	var goals: Array = Rules.section("objectives").keys().filter(func(id: String) -> bool: return not id in ["prologue", "boss"] and "hill_camp" in Rules.section("objectives")[id].get("kinds", Maps.KINDS))
	for i in 30:
		var goal: String = goals[i % goals.size()]
		var clock := Time.get_ticks_msec()
		var map := Maps.create("hill_camp", 2820 + i, {"difficulty": 1 + i % 5, "objective": goal})
		slow = maxi(slow, Time.get_ticks_msec() - clock)
		tries += map.get("attempts", 1000)
		var g := Grid.new()
		var spawns := Maps.fill(map, g)
		var start: Array = spawns.filter(func(s: Array) -> bool: return s[0] == "P")
		if start.size() != 1 or map["hill"].size() < 100 or not g.unsupported().is_empty():
			bad.append([i, goal, "rakenne"])
			continue
		var cost := g.routes_to(start[0][1])
		if not spawns.all(func(s: Array) -> bool: return cost.has(s[1])):
			bad.append([i, goal, "reitti"])
		for foot: Vector3i in map["slopes"]:
			if not g.ladders.has(foot):
				bad.append([i, goal, "portaat", foot])
		tops += g.floors.keys().filter(func(c: Vector3i) -> bool: return c.z == 2 and g.floors[c].kind == "_").size()
	_check(bad.is_empty() and tops > 50 and slow < 15000, "30 kukkulaleiriä on pelattavia, yrityksiä %.1f, hitain %d ms: %s" % [tries / 30.0, slow, bad])
	var b: Node = await _open_battle("hill_camp", "kill", 2822)
	var p: Unit = b.player
	var foot: Vector3i = b.grid.ladders.keys().filter(func(c: Vector3i) -> bool: return b.grid.slopes.has(c) and c.z == 0 and b.grid.is_free(c) and b.grid.is_free(b.grid.ladders[c]))[0]
	for e: Unit in b.enemies:
		e.alert = false
	_place(b, p, foot)
	p.start_turn()
	b._refresh_player_view()
	_check(b._reach["cost"].has(b.grid.ladders[foot]), "portaita pääsee laelle")
	b._rig._distance = 14.0
	b._rig.focus(p.position, true)
	await _wait(0.8)
	await _shot("182_portaat")
	b._rig._distance = 30.0
	b._rig.focus(Vector3(30, 0, 27), true)
	await _wait(0.8)
	await _shot("182_kukkulat")
	b.explode(foot, "tnt", null)
	await _wait(0.5)
	_check(p.hp < p.max_hp and b.state != b.State.BUSY or b.state == b.State.OVER, "räjähdys kukkulan vieressä toimii")
	if b.state == b.State.OVER:
		return
	p.max_hp = 9999
	p.hp = 9999
	for i in 4:
		var turn: int = b.turn_number
		b.end_turn()
		await _until(func() -> bool: return b.state == b.State.PLAYER and b.turn_number > turn or b.state == b.State.OVER)
	_check(b.turn_number > 4 or b.state == b.State.OVER, "vihollisten vuorot kulkevat kukkuloilla")


## Kohdat 184-186: raajat, levyhaarniska ja farmin tarvikkeet.
func _test_limbs() -> void:
	Engine.time_scale = 6.0
	Campaign.save_path = "user://testi_%d.json" % OS.get_process_id()
	Campaign.grave_path = "user://testihaudat_%d.json" % OS.get_process_id()
	# Säännöt
	var hurt: Array = ["kasi", "kammen", "olka", "kasi", "vatsa"]
	hurt.append(Rules.lose_limb(hurt, "arm"))
	_check(hurt == ["kasi", "vatsa", "kasi_pois"] and Rules.fits_injury("kammen", hurt) and not Rules.fits_injury("kasi", hurt), "käsi vie omat vammansa: %s" % [hurt])
	hurt.append(Rules.lose_limb(hurt, "arm"))
	_check(hurt == ["vatsa", "kasi_pois", "kasi_pois"] and not Rules.fits_injury("olka", hurt) and not Rules.fits_injury("kasi_pois", hurt) and Rules.curable(hurt) == ["vatsa"], "ilman käsiä ei uusia käden vammoja: %s" % [hurt])
	_check(Rules.injury_text("kasi_pois", hurt) == "et voi hyökätä" and Rules.injury_text("kasi_pois", ["kasi_pois"]) != "et voi hyökätä", "kahden käden menetys on oma tekstinsä")
	# Lääkäri
	Campaign.start(false, {"first": "Bob", "last": "", "woman": false})
	var s := Campaign.state
	s["money"] = 700
	s["injuries"] = ["kasi_pois", "jalka_pois", "vatsa"]
	_check(not Campaign.heal_injury("kasi_pois") and Campaign.fit_limb("kasi_pois") and Campaign.fit_limb("jalka_pois") and s["injuries"] == ["puukasi", "puujalka", "vatsa"] and s["money"] == 100, "puinen raaja maksaa 300 $: %d" % s["money"])
	_check(not Campaign.fit_limb("kasi_pois"), "korviketta ei voi ostaa turhaan")
	s["injuries"] = ["kasi_pois", "kasi_pois"]
	_check(Campaign.on_credit() and Campaign.fit_limb("kasi_pois") and s["money"] == -200 and not Campaign.on_credit() and not Campaign.fit_limb("kasi_pois"), "yhden puukäden saa velaksi: %d $" % s["money"])
	# Haarniska
	s["injuries"] = []
	s["money"] = 4000
	_check(Campaign.buy_gear("haarniska") and Campaign.number("armour") == 150 and Campaign.effects()["steel"] == 35, "haarniska ostetaan ehjänä")
	s["armour"] = 0
	s["iron"] = 2
	_check(not Campaign.effects().has("steel") and Campaign.mend_armour() and Campaign.number("armour") == 30 and Campaign.number("iron") == 1, "hajonnut ei suojaa eikä paina, ja rauta korjaa sitä")
	# Farmi
	s["money"] = 3000
	_check(not Campaign.build("bed") and Campaign.lacking("bed") == {"planks": 10, "nails": 5}, "huone vaatii tarvikkeet")
	_check(Campaign.buy_material("planks") and Campaign.buy_material("planks") and Campaign.buy_material("nails") and s["money"] == 2940 and Campaign.build("bed") and s["money"] == 2190 and Campaign.material("planks") == 0, "tarvikkeet kuluvat rakentaessa: %d $" % s["money"])
	var got := 0
	for i in 20:
		for n: int in Campaign._material_reward(1 + i % 5).values():
			got += n
	_check(got > 150 and got < 700, "tehtävistä tulee tarvikkeita farmille: %d" % got)
	# Vanha tallennus
	for key: String in ["scars", "armour", "materials"]:
		s.erase(key)
	Campaign._update_old_save()
	_check(s["scars"] == [] and s["armour"] == 0 and s["materials"] == {} and Campaign.has_room("bed"), "vanha tallennus saa uudet tiedot ja pitää huoneensa")

	# Taistelu
	var b: Node = await _open_battle("bandit_camp", "kill", 1841, {"weapons": ["revolver", "rifle"]})
	var p: Unit = b.player
	p.start_turn()
	b._take_limb(p, "arm")
	_check(p.arms() == 1 and not b._can_use("rifle") and b._can_use("revolver") and p.ammo["rifle"] > 0 and not p._arms[1][1].visible and p._arms[0][1].visible, "yhdellä kädellä vain yhden käden aseet")
	b.weapon = "rifle"
	_check(b._why_not() == "Tämä ase vaatii molemmat kädet", "syy kerrotaan")
	b.weapon = "revolver"
	p.injuries[p.injuries.find("kasi_pois")] = "puukasi"
	p.refresh_stats()
	_check(b._can_use("rifle") and p.stat("hit") == -2.0 and p._arms[1][1].visible, "puukäsi pitelee kivääriä, -2 osumiin")
	p.injuries = ["kasi_pois", "kasi_pois", "jalka_pois", "jalka_pois"]
	p.refresh_stats()
	p.start_turn()
	_check(p.move_range == 1.0 and not b._can_use("revolver") and not b._can_use("tnt") and not b._can_use("fists") and p.shots_left == 0, "ilman raajoja: 1 ruutu eikä hyökkäyksiä")
	_check(p.held() == "", "ase ei jää ilmaan ilman käsiä")
	p.injuries = ["jalka_pois"]
	p.refresh_stats()
	_check(p.move_range == float(p.data["move"]) - 1.0, "yksi jalka poissa: -1 liikettä")
	p.injuries = []
	p.refresh_stats()
	# Todennäköisyys: 100 vauriota vartaloon
	p.max_hp = 9999
	var lost := 0
	var most := 0
	for i in 200:
		p.injuries = []
		p.hp = 9999
		b._hurt(p, 100, false, "torso")
		most = maxi(most, p.injuries.size())
		lost += int(not Rules.stumps(p.injuries, "arm").is_empty() or not Rules.stumps(p.injuries, "leg").is_empty())
	_check(lost > 30 and lost < 72 and most == 1, "raaja lähtee noin 25 %% osumista: %d / 200, vammoja kerralla %d" % [lost, most])
	for i in 60:
		p.injuries = []
		b._hurt(p, 99, false, "torso")
		b._hurt(p, 200, false, "head")
		if Rules.curable(p.injuries).size() != p.injuries.size():
			lost = -1
	_check(lost > 0, "alle 100 vauriota tai osuma päähän ei vie raajaa")
	# Haarniska
	p.injuries = []
	var usual: float = Rules.section("injury")["chance"]
	Rules.section("injury")["chance"] = 0.0   # vamma leikkaisi HP:n kesken mittauksen
	p.effects["steel"] = 35
	p.armour = 150
	p.hp = 1000
	b._hurt(p, 30, false, "torso")
	_check(p.hp == 1000 and p.armour == 120 and b._lost(p, 50, null) == 15, "haarniska voi pysäyttää kaiken")
	b._hurt(p, 100, false, "head")
	for i in 3:
		b._hurt(p, 35, false, "any")
	_check(p.hp == 1000 - 65 - 20 and p.armour == 0, "haarniska hajoaa 150 vauriosta: HP %d, jäljellä %d" % [p.hp, p.armour])
	Rules.section("injury")["chance"] = usual
	p.effects.erase("steel")
	# Vihollinen
	var e: Unit = b.enemies.filter(func(one: Unit) -> bool: return not one.weapons.is_empty())[0]
	b._take_limb(e, "arm")
	b._take_limb(e, "arm")
	_check(e.arms() == 0 and e.tnt == 0 and EnemyAI.is_retreating(e) and not e.can_reload(e.weapons[0]), "käsivammainen vihollinen pakenee")
	e.alert = true
	p.hp = 9999
	p.injuries = []
	p.refresh_stats()
	p.max_hp = 9999
	p.hp = 9999
	for i in 4:
		var turn: int = b.turn_number
		if b.state == b.State.PLAYER:
			b.end_turn()
		await _until(func() -> bool: return b.state == b.State.PLAYER and b.turn_number > turn or b.state == b.State.OVER)
	_check(b.turn_number > 3 or b.state == b.State.OVER, "vuorot kulkevat, vaikka vihollisella ei ole käsiä")


## Kohta 184: vammat, arvet ja raajat kuvina.
func _test_limb_looks() -> void:
	var b: Node = await _open_battle("bandit_camp", "kill", 1842)
	var p: Unit = b.player
	for c: Vector3i in b.grid.props:
		b.grid.props[c].node.visible = Combat.distance(c, p.cell) > 6
	b._rig._distance = 5.0
	var sets := [["silma", "korva", "kammen", "haava"], ["kallo", "olka", "jalka", "palo"], ["kasi_pois", "jalka_pois"], ["puukasi", "puujalka"], ["kasi_pois", "kasi_pois", "jalka_pois", "jalka_pois"], []]
	for i in sets.size():
		p.injuries = sets[i].duplicate()
		p.scars = ["silma", "kallo", "leuka", "palo", "kasi"] if sets[i].is_empty() else []
		p.refresh_stats()
		p._model.rotation.y = PI * 0.75
		b._rig.focus(p.position, true)
		await _wait(1.2)
		await _shot("184_vammat%d" % i)
	_check(p.move_range == float(p.data["move"]), "hahmo on terve kuvien jälkeen")


## Kohta 188: vapaa liikkuminen kartalla.
func _test_world() -> void:
	Campaign.save_path = "user://testi_%d.json" % OS.get_process_id()
	Campaign.grave_path = "user://testihaudat_%d.json" % OS.get_process_id()
	World.build()
	# Maailma
	var across := World.hours(Vector2i(2, 24), World.route(Vector2i(2, 24), Vector2i(81, 30)))
	_check(across > 30.0 and across < 55.0, "koko kartan yli %.0f h" % across)
	_check(World.pace(World.TOWN) == 1.0 and World._land.keys().all(func(c: Vector2i) -> bool: return not World._river.has(c) or World._cross.has(c) or not World.is_open(c)), "joen yli vain silloista ja kahlaamoista")
	_check(World.RUINS.values().all(func(c: Vector2i) -> bool: return not World.route(World.TOWN, c).is_empty()) and not World.route(World.TOWN, World.FARM).is_empty(), "jokaiseen paikkaan pääsee")
	var bad := []
	var longest := 0.0
	for i in 12:
		Campaign.start(false, {"first": "Bob", "last": "", "woman": false})
		World.settle(Campaign.state["missions"])
		for m: Dictionary in Campaign.state["missions"]:
			var way := World.route(World.TOWN, World.cell_of(m))
			longest = maxf(longest, World.hours(World.TOWN, way))
			if way.is_empty() or World.biome(World.cell_of(m)) != m["biome"]:
				bad.append([m["place"], m["biome"], World.cell_of(m)])
	_check(bad.is_empty() and longest < 40.0, "tehtävät ovat oikeassa maastossa, kaukaisin %.0f h: %s" % [longest, bad])
	# Ryhmät
	var s := Campaign.state
	World.fill_bands()
	_check(World.bands().filter(func(b: Dictionary) -> bool: return b["kind"] == "bandits").size() == 5 and World.bands().size() >= 9, "ryhmiä %d" % World.bands().size())
	s["bands"] = []
	s["at"] = [30, 31]
	var band := World._spawn(World._dice(), "bandits", Vector2i(24, 30))
	band["skulls"] = 2
	_check(World.mood(band, Vector2(30, 31)) == "chase", "vahvempi ajaa takaa")
	s["level"] = 20
	band["skulls"] = 1
	_check(World.mood(band, Vector2(30, 31)) == "flee", "heikompi pakenee")
	s["level"] = 1
	band["skulls"] = 2
	_check(World.mood(band, Vector2(World.TOWN)) == "" and not World.is_seen(band, Vector2(60, 31)) and World.is_seen(band, Vector2(30, 31)), "kaupungin lähellä on turvassa, kaukaa ryhmää ei näe")
	var hit := {}
	for i in 60:
		hit = World.move(0.2, Vector2(30, 31)) if hit.is_empty() else hit
	_check(hit == band, "paikallaan olevan saa kiinni")
	World.part_from(band, false)
	_check(World.move(0.2, Vector2(30, 31)).is_empty() and World.mood(band, Vector2(30, 31)) == "", "kohtaamisen jälkeen on hetki rauhaa")
	# Aika
	s["clock"] = 20.0
	var day := Campaign.number("day")
	Campaign.pass_hours(30.0)
	_check(Campaign.number("day") == day + 2 and is_equal_approx(s["clock"], 2.0) and World.is_dark(), "aika kuluu matkalla")
	_check(Campaign.travel_days(6) == 9 and Campaign.travel_days(1) == 2, "kauppa täydentyy matkapäivien mukaan")

	# Näkymä: kaupungista tehtävään, taistelu ja takaisin
	Engine.time_scale = 4.0
	Campaign.start(false, {"first": "Bob", "last": "", "woman": false})
	s = Campaign.state
	s["town_seen"] = true
	change_scene_to_file("res://town.tscn")
	await _wait(1.0)
	var town := current_scene
	var clock := Time.get_ticks_msec()
	town.open("map")
	await process_frame
	await process_frame
	var map: Control = town._panel
	_check(map != null and map.size.x > 100.0, "kartta aukeaa %d ms" % (Time.get_ticks_msec() - clock))
	s["bands"] = []
	await _wait(0.4)
	await _shot("188_kartta")
	var goal: Dictionary = s["missions"][0]
	map.select(0)
	await _wait(0.2)
	await _shot("188_tehtava")
	map.ride(goal)
	await _wait(0.5)
	_check(World.is_away() and map.is_moving(), "matka alkaa")
	await _shot("188_matkalla")
	map.stop()
	var at := World.here()
	var hour := World.now()
	await _wait(0.5)
	_check(World.here() == at and World.now() > hour, "paikallaankin aika kulkee")
	map.set_paused(true)
	hour = World.now()
	await _wait(0.3)
	_check(World.now() == hour, "tauolla aika ei kulu")
	town.close()
	_check(town._panel == map, "matkalla karttaa ei voi sulkea")
	# Kohtaaminen
	var foe := World._spawn(World._dice(), "bandits", at + Vector2i(1, 0) if World.is_open(at + Vector2i(1, 0)) else at)
	foe["skulls"] = 1
	s["calm"] = 0.0
	map.go(World.TOWN)
	await _until(func() -> bool: return map._met)
	_check(map._met, "ryhmä saa kiinni")
	await _wait(0.2)
	await _shot("188_kohtaaminen")
	map.fight(foe)
	await _until(func() -> bool: return current_scene != null and current_scene.get("state") != null and current_scene.state == current_scene.State.PLAYER)
	var b := current_scene
	_check(b.mission.get("band", 0) == foe["id"] and b.enemies.all(func(e: Unit) -> bool: return e.alert), "taistelu alkaa ryhmää vastaan")
	day = Campaign.number("day")
	for e: Unit in b.enemies.duplicate():
		e.last_breath_used = true
		b._hurt(e, 9999)
	await _go_home(b)
	await _until(func() -> bool: return b.state == b.State.OVER)
	_check(World.bands().is_empty() and Campaign.number("day") == day and int(s["tries"]) == 0 and s["missions"].has(goal), "voitettu ryhmä katoaa, ja tehtävät pysyvät")
	change_scene_to_file("res://town.tscn")
	await _until(func() -> bool: return current_scene != null and current_scene.name == "Town" and current_scene._panel != null)
	town = current_scene
	map = town._panel
	_check(map != null and World.is_away() and Vector2(World.here() - at).length() < 4.0, "taistelun jälkeen ollaan kartalla samassa paikassa")
	# Kauppiaat, seriffi ja hylätty paikka
	s["bands"] = []
	s["money"] = 500
	s["calm"] = 0.0
	map._meet(World._spawn(World._dice(), "traders", at))
	await _wait(0.2)
	await _shot("188_kauppiaat")
	map._go_on()
	map._meet(World._spawn(World._dice(), "law", at))
	map._go_on()
	map._search("kaivos")
	_check("kaivos" in s["searched"], "hylätty paikka tutkitaan kerran")
	map._go_on()
	# Kuljetus (kohta 194)
	map.set_paused(true)
	var fetch: Dictionary = s["missions"].filter(func(m: Dictionary) -> bool: return m.has("slot"))[0]
	fetch.erase("way")
	fetch.merge({"objective": "rescue", "challenge": "", "taken": true}, true)
	s["road"] = s["story"].keys()
	var others: Array = s["missions"].filter(func(m: Dictionary) -> bool: return m != fetch).map(func(m: Dictionary) -> String: return m["place"])
	Campaign.travel(fetch)
	var cash := Campaign.number("money")
	s["bands"] = []
	Rules.section("missions")["cargo_hunt"] = 1.0
	var got := Campaign.finish({"turns": 20, "outcome": "win", "kills": 1, "hp": 90, "tnt": 0, "bandages": 0, "kits": 0, "healed": 0, "injuries": [], "freed": {"name": "Ella", "woman": true}})
	_check(got["money"] == 0 and got["deliver"] > 0 and Campaign.number("money") == cash and s["cargo"].size() == 1, "palkkio odottaa kaupungissa: %d" % got.get("deliver", 0))
	_check(others.all(func(name: String) -> bool: return s["missions"].any(func(m: Dictionary) -> bool: return m["place"] == name)) and s["missions"].size() == 8, "muut tehtävät pysyvät, tehty vaihtuu")
	_check(World.bands().size() == 1 and World.bands()[0].has("cargo"), "sieppaajat lähtevät perään")
	var thieves: Dictionary = World.bands()[0]
	s["calm"] = 0.0
	_check(World.mood(thieves, Vector2(30, 31)) == "chase", "sieppaajat ajavat takaa")
	_check(Campaign.resume() and Campaign.state["cargo"].size() == 1, "kuljetus tallentuu")
	s = Campaign.state
	thieves = World.bands()[0]
	s["mission"] = Campaign.band_mission(thieves, "preeria")
	var lost := Campaign.finish({"turns": 3, "outcome": "flee", "kills": 0, "hp": 80, "tnt": 0, "bandages": 0, "kits": 0, "healed": 0, "injuries": []})
	_check(lost.has("robbed") and s["cargo"].is_empty() and World.bands().is_empty(), "pakeneva menettää lastin")
	s["cargo"] = [{"what": "rescue", "money": 300, "freed": {"name": "Ella", "woman": true}}]
	cash = Campaign.number("money")
	map.select(-1)
	await _wait(0.2)
	await _shot("194_kuljetus")
	# Kotiin
	s["bands"] = []
	map.fast = true
	map.go_home()
	await _until(func() -> bool: return not World.is_away())
	await _wait(0.3)
	_check(not World.is_away() and town._panel == null, "kotona kartta sulkeutuu")
	_check(Campaign.number("money") == cash + 300 and not s.has("cargo"), "palkkio maksetaan perillä")
	s["day"] = int(s.get("rolled", 1)) + 2
	var list: Array = s["missions"].map(func(m: Dictionary) -> int: return m["seed"])
	Campaign._roll_due()
	_check(list == s["missions"].map(func(m: Dictionary) -> int: return m["seed"]), "tehtävät eivät vaihdu kesken jakson")
	s["day"] += 1
	Campaign._roll_due()
	_check(list != s["missions"].map(func(m: Dictionary) -> int: return m["seed"]), "kolmantena päivänä tulee uusia tehtäviä")
	_check(Campaign.resume() and Campaign.state.has("clock"), "tallennus säilyttää kellon")


## Kohta 187: yksi pelaaja, kaksi hahmoa.
func _test_pair() -> void:
	Engine.time_scale = 6.0
	Campaign.save_path = "user://testi_%d.json" % OS.get_process_id()
	Campaign.grave_path = "user://testihaudat_%d.json" % OS.get_process_id()
	Campaign.start(false, {"first": "Bob", "last": "", "woman": false})
	var alone := Campaign.enemy_text({"difficulty": 5, "seed": 3, "objective": "kill"})
	_check(not Campaign.has_partner(), "yksi hahmo on oletus")
	Campaign.start(false, {"first": "Bob", "last": "", "woman": false, "second": {"first": "Mary", "last": "", "woman": true}})
	var s := Campaign.state
	s["town_seen"] = true
	_check(Campaign.partner_name() == "Mary" and Campaign.name_of(s) == "Bob" and Campaign.enemy_text({"difficulty": 5, "seed": 3, "objective": "kill"}) != alone, "kaksi hahmoa ja enemmän vihollisia: %s, yksin %s" % [Campaign.enemy_text({"difficulty": 5, "seed": 3, "objective": "kill"}), alone])
	s["perks"] = ["hp1"]
	Campaign.swap_hero()
	_check(Campaign.name_of(s) == "Mary" and s["perks"].is_empty() and s["partner"]["perks"] == ["hp1"], "perkit ovat omia")
	s["hp"] = 20
	Campaign.swap_hero()
	s["hp"] = 30
	s["money"] = 500
	_check(Campaign.rest() and s["hp"] == Campaign.max_hp() and int(s["partner"]["hp"]) == 100, "yö parantaa molemmat")
	Campaign.save()
	_check(Campaign.resume() and Campaign.partner_name() == "Mary", "tallennus säilyttää parin")
	s = Campaign.state

	# Aloitusvalikko: yksi, kaksi hahmoa tai kaksi pelaajaa
	change_scene_to_file("res://main.tscn")
	await _wait(0.8)
	var menu: Node = current_scene
	menu.choose_count({"first": "Bob", "last": "", "woman": false, "coop": true}, false)
	await _wait(0.2)
	var picks: Array = menu._panel.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.text == "Valitse")
	_check(picks.size() == 3 and menu._panel.find_children("*", "Label", true, false).any(func(x: Label) -> bool: return x.text == "Kaksi pelaajaa"), "valikossa on kolme vaihtoehtoa: %d" % picks.size())
	await _shot("187_valikko")
	picks[2].pressed.emit()
	await _wait(0.2)
	_check(menu._panel.get_script().resource_path.ends_with("license.gd"), "toinen pelaaja täyttää oman luvan")
	Campaign.start(false, {"first": "Bob", "last": "", "woman": false, "second": {"first": "Mary", "last": "", "woman": true}, "coop": true})
	_check(Campaign.state.get("coop", false) and Campaign.has_partner(), "kahden pelaajan seikkailu alkaa")
	Campaign.state = s
	# Kaupunki
	change_scene_to_file("res://town.tscn")
	await _wait(0.8)
	current_scene.swap_hero()
	_check(Campaign.name_of(s) == "Mary" and current_scene._player.display_name == "Mary", "kaupungissa voi vaihtaa hahmoa")
	await _wait(0.2)
	await _shot("187_kaupunki")
	current_scene.swap_hero()
	# Taistelu
	s["bandages"] = 2
	s["kits"] = 0
	var b := await _mission("kill", 2)
	var bob: Unit = b.player
	var mary: Unit = b._mate
	_check(bob.display_name == "Bob" and mary.display_name == "Mary" and mary in b.friends and mary.side == 0 and b._beside(bob.cell, mary.cell) or Combat.distance(bob.cell, mary.cell) < 5, "molemmat ovat kentällä")
	for e: Unit in b.enemies:
		e.alert = false
		e.route = []
	b._errands = false
	var before: int = bob.actions
	mary.effects["prone"] = 1.0   # maihinmeno on halpa tapa kuluttaa toimintoja
	b._on_command("swap")
	_check(b.player == mary and b._mate == bob and bob in b.friends and not mary in b.friends and Campaign.name_of(s) == "Mary", "vaihto antaa vuoron toiselle")
	_check(b._hud._guns.get_child_count() == b._arsenal().size(), "asepaikat vaihtuvat hahmon mukana")
	await b.try_prone()
	_check(mary.actions == before - 1 and bob.actions == before, "toiminnot ovat omia: %d, %d, ennen %d" % [mary.actions, bob.actions, before])
	await b.try_prone()
	await _until(func() -> bool: return b.player == bob)
	_check(b.state == b.State.PLAYER and b.player == bob and b.turn_number == 1, "toiminnot loppuivat: toinen jatkaa samalla vuorolla")
	await _wait(0.2)
	await _shot("187_taistelu")
	# Kaksi pelaajaa: välilyönti antaa vuoron toiselle, ja vasta molempien jälkeen tulevat viholliset
	s["coop"] = true
	bob.actions = before
	mary.actions = before
	b._show_player_turn()
	b._refresh_player_view()
	_check(b._hud._turn.text == "Vuoro 1: Bob" and b._hud._buttons["end"].text == "[Space] Anna vuoro: Mary", "kahden pelaajan vuoro näkyy: %s, %s" % [b._hud._turn.text, b._hud._buttons["end"].text])
	await _wait(0.2)
	await _shot("187_coop")
	b.end_turn()
	_check(b.state == b.State.PLAYER and b.player == mary and b.turn_number == 1 and b._hud._turn.text == "Vuoro 1: Mary" and b._hud._buttons["end"].text == "[Space] Päätä vuoro", "vuoro siirtyi toiselle pelaajalle: %s, %s" % [b._hud._turn.text, b._hud._buttons["end"].text])
	b.end_turn()
	_check(b.state == b.State.ENEMY or b.turn_number == 2, "molempien jälkeen on vihollisten vuoro")
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	_check(b.turn_number == 2 and bob.actions > 0 and mary.actions > 0, "uusi vuoro antaa molemmille toiminnot")
	s.erase("coop")
	if b.player != bob:
		b.swap_hero()
	b.turn_number = 1
	# Maahan ja ylös
	_place(b, mary, b.grid.nearest_free(bob.cell))
	b._hurt(mary, 500)
	_check(mary.downed and mary.hp == 100 and b.state == b.State.PLAYER and mary in b.friends, "kaatunut jää maahan 100 HP:lla: %s, %d, tila %s" % [mary.downed, mary.hp, b.state])
	_check(not mary in b._can_bandage(), "side ei nosta")
	await _wait(0.6)
	b._refresh_player_view()
	b._rig.focus(mary.position, true)
	await _wait(0.3)
	await _shot("187_maassa")
	b._on_command("swap")
	_check(b.player == bob, "maassa oleva ei voi ottaa vuoroa")
	b.end_turn()
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	_check(mary.hp == 90 and bob.actions == before and mary.actions == 0, "maassa vuotaa 10 HP vuorossa: %d" % mary.hp)
	_check(b._action_here() == "raise", "viereltä voi nostaa")
	await b.act()
	_check(not mary.downed and mary.hp == mini(90, floori(mary.max_hp * 0.5)) and bob.bandages == 0 and bob.actions == 0, "nosto vie 2 toimintoa ja 2 sidettä: HP %d" % mary.hp)
	await _until(func() -> bool: return b.state == b.State.PLAYER)
	s["setting"] = "hard"
	_check(Campaign.downed_bleed() == 20, "Vaikealla vuotaa 20 HP")
	s["setting"] = "normal"
	# Vuorossa oleva kaatuu: toinen jatkaa
	if b.player != bob:
		b._on_command("swap")
	b._hurt(bob, 500)
	b._finish_player_action()
	_check(bob.downed and b.player == mary and b.state == b.State.PLAYER, "vuorossa olevan kaaduttua toinen jatkaa")
	# Voitto: molempien tiedot tallentuvat, maassa oleva selviää 1 HP:lla
	for e: Unit in b.enemies.duplicate():
		e.last_breath_used = true
		b._blame(mary, "revolver")
		b._hurt(e, 9999)
	await _go_home(b)
	await _until(func() -> bool: return b.state == b.State.OVER)
	_check(Campaign.name_of(s) == "Mary" and int(s["hp"]) > 1 and int(s["partner"]["hp"]) == 1 and int(s["xp"]) == int(s["partner"]["xp"]) and int(s["kills"]) > 0 and int(s["partner"]["kills"]) == 0, "tulokset: Mary %d HP, Bob %d HP, tapot %d / %d" % [s["hp"], s["partner"]["hp"], s["kills"], s["partner"]["kills"]])
	await _wait(0.5)
	await _shot("187_tulos")
	# Lopullinen kuolema: toinen jatkaa yksin
	s["hp"] = 100
	s["partner"]["hp"] = 100
	var graves := Campaign.graves().size()
	b = await _mission("kill", 1)
	var left: Unit = b.player
	var gone: Unit = b._mate
	b._hurt(gone, 500)
	b._hurt(gone, 500)
	_check(b._mate == null and b.state == b.State.PLAYER and b.player == left and not b.grid.units.values().has(gone), "maassa kuollut ei lopeta taistelua")
	for e: Unit in b.enemies.duplicate():
		e.last_breath_used = true
		b._hurt(e, 9999)
	await _go_home(b)
	await _until(func() -> bool: return b.state == b.State.OVER)
	_check(not Campaign.has_partner() and Campaign.graves().size() == graves + 1 and "revolver" in s["stash"], "hauta tehdään, ja seikkailu jatkuu yhdellä")
	# Molemmat maassa: tappio, kumpikin saa haudan
	Campaign.start(true, {"first": "Bob", "last": "", "woman": false, "second": {"first": "Mary", "last": "", "woman": true}})
	graves = Campaign.graves().size()
	b = await _mission("kill", 1)
	b._hurt(b.player, 500)
	b._hurt(b._mate, 500)
	await _until(func() -> bool: return b.state == b.State.OVER)
	_check(b.state == b.State.OVER and Campaign.graves().size() == graves + 2 and not Campaign.has_save(), "molempien kaaduttua seikkailu päättyy, kaksi hautaa")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Campaign.grave_path))


## Verkkopeli kahdella ohjelmalla: tämä on isäntä, vieras käynnistetään omana ohjelmanaan. Vain koneen sisäinen osoite.
func _test_net() -> void:
	Engine.time_scale = 12.0
	await process_frame
	Rules.section("units")["player"]["hp"] = 9000   # molemmissa ohjelmissa: testin pelaaja ei väistele
	Campaign.save_path = "user://testi_%d.json" % OS.get_process_id()
	Campaign.grave_path = "user://testihaudat_%d.json" % OS.get_process_id()
	var h: Node = root.get_node("Net")
	h.trace = true
	var Net: GDScript = h.get_script()
	_check(Net.is_public("85.76.1.2") and not Net.is_public("192.168.1.5") and not Net.is_public("100.70.0.1") and not Net.is_public("10.0.0.1") and not Net.is_public(""), "netin osoite tunnistetaan")
	var port := 28000 + OS.get_process_id() % 2000
	_check(h.host("127.0.0.1", port) and h.code.length() == 6, "isännöinti alkaa: %s" % h.status)
	# Väärä koodi ja roskaviestit
	var g: Node = Net.new()
	root.add_child(g)
	g.join("127.0.0.1", "VAARA1", port)
	await _until(func() -> bool: return g.role == g.Role.NONE)
	_check(not h.joined and g.status == "Väärä koodi", "väärä koodi ei pääse sisään: %s" % g.status)
	g.join("127.0.0.1", "VAARA1", port)
	await _until(func() -> bool: return g._peer == null or g._peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED)
	g._send(1, ["act", 0, 0, ["do", "end"]])
	g._send(1, ["key", {"s:money": [9999]}])
	await _wait(0.5)
	g.stop()
	g.queue_free()
	# Valikko
	change_scene_to_file("res://main.tscn")
	await _wait(0.8)
	await _shot("187_paavalikko")
	current_scene.choose_net()
	await _wait(0.3)
	_check(current_scene._panel.find_children("*", "Label", true, false).any(func(x: Label) -> bool: return h.code in x.text), "valikko näyttää liittymiskoodin")
	await _shot("187_isanta")
	# Kaupunki ensin yksin, sitten kaveri liittyy
	Campaign.start(false, {"first": "Bob", "last": "", "woman": false, "second": {"first": "Mary", "last": "", "woman": true}, "coop": true})
	Campaign.state["money"] = 500
	Campaign.state["hp"] = 9000
	Campaign.state["partner"]["hp"] = 9000
	Campaign.state["town_seen"] = true
	change_scene_to_file("res://town.tscn")
	await _wait(0.8)
	var paper := "user://verkkoraportti_%d.txt" % OS.get_process_id()
	OS.set_environment("VERKKO", "%d %s %s" % [port, h.code, paper])
	var args := ["--log-file", ProjectSettings.globalize_path("user://verkkovieras_%d.log" % OS.get_process_id()), "--path", ProjectSettings.globalize_path("res://"), "--script", "res://tests/test.gd", "--", "net_guest"] + Array(OS.get_cmdline_user_args().slice(1))
	if DisplayServer.get_name() == "headless":
		args.push_front("--headless")
	var pid := OS.create_process(OS.get_executable_path(), args)
	await _net_until(func() -> bool: return h.joined, 40)
	_check(h.joined, "kaveri liittyy omasta ohjelmastaan")
	await _net_until(func() -> bool: return Campaign.number("bandages") + int(Campaign.state["partner"]["bandages"]) > 2, 30)
	_check(int(Campaign.state["partner"]["bandages"]) == 5 and Campaign.number("money") == 470, "kaverin ostos näkyy: rahaa %d, siteitä %d" % [Campaign.number("money"), int(Campaign.state["partner"]["bandages"])])
	Campaign.state["money"] = Campaign.number("money") - 20
	Campaign.state["tnt"] = 3
	await _wait(1.0)
	_check(current_scene._friend != null and current_scene._friend.visible and current_scene._friend.display_name == "Mary" and Campaign.name_of(Campaign.state) == "Bob", "kaverin hahmo näkyy kaupungissa")
	await _shot("187_verkkokaupunki")
	# Ensimmäinen taistelu: isäntä lähtee, kaveri tulee mukaan
	var mission: Dictionary = Campaign.state["missions"][-1].duplicate(true)
	mission.merge({"objective": "kill", "kind": "ranch", "difficulty": 2, "seed": 321, "elite": false, "named": false, "boss": ""}, true)
	mission.erase("way")
	current_scene.travel(mission)
	var bytes: int = h.sent_bytes
	await _net_battle(h)
	_check(h._log.any(func(e: Array) -> bool: return e[3][0] == "attack") and h.replays == 0, "taistelu pysyi samana: tekoja %d, toistoja %d, lähetetty %.0f kt" % [h._log.size(), h.replays, (h.sent_bytes - bytes) / 1024.0])
	await _wait(1.5)
	# Toinen taistelu: kaveri aloittaa, peli erotetaan tahallaan ja yhteys katkeaa kesken
	current_scene._to_town()
	await _net_until(func() -> bool: return current_scene != null and current_scene.scene_file_path == "res://town.tscn", 10)
	await _wait(1.0)
	_check(Campaign.seat() == 0 and h.together(), "takaisin kaupungissa omana hahmona: paikka %d, kaveri %s, tulos %s" % [Campaign.seat(), h.together(), Campaign.active])
	# Yhteinen ratsastus: isäntä johtaa, kaveri seuraa
	current_scene.open("map")
	var map: Node = current_scene._panel
	Campaign.state["bands"] = []
	var from := World.here()
	Engine.time_scale = 1.0
	map._start()
	_check(map.go(World.FARM), "ratsastus alkaa")
	await _net_until(func() -> bool: return World.here() != from, 20)
	await _shot("187_johtaja")
	await _net_until(func() -> bool: return current_scene._panel == null or not current_scene._panel.is_moving(), 30)
	Engine.time_scale = 12.0
	await _net_until(func() -> bool: return current_scene != null and current_scene.scene_file_path == "res://battle.tscn", 30)
	_check(current_scene.scene_file_path == "res://battle.tscn", "kaveri voi aloittaa tehtävän")
	await _net_battle(h)
	_check(h.replays >= 1 and h.replays <= h.MAX_REPLAYS, "ero korjattiin toistamalla: %d" % h.replays)
	await _wait(2.0)
	h.stop()
	await _net_until(func() -> bool: return not OS.is_process_running(pid), 30)
	_check(not OS.is_process_running(pid), "kaverin ohjelma päättyi")
	var text := FileAccess.get_file_as_string(paper)
	print("--- vieras\n" + text + "---")
	_check("VALMIS" in text and not "VIRHE" in text, "vieraan omat tarkistukset")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(paper))


func _net_until(condition: Callable, seconds: float) -> void:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000.0)
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await process_frame


## Pelaa omalla vuorolla taistelun loppuun. each: kutsutaan ennen jokaista omaa tekoa.
func _net_battle(net: Node, each := Callable()) -> void:
	await _net_until(func() -> bool: return current_scene != null and current_scene.scene_file_path == "res://battle.tscn" and current_scene.get("state") != null, 20)
	var b := current_scene
	var stuck := Time.get_ticks_msec() + 180000
	var before := 0
	var tried := {}
	while is_instance_valid(b) and b == current_scene and b.state != b.State.OVER and Time.get_ticks_msec() < stuck:
		await process_frame
		if not is_instance_valid(b) or b != current_scene:
			break
		if b.state != b.State.PLAYER or not net.mine() or not net._orders.is_empty() or b.is_filming():
			continue
		if each.is_valid() and await each.call(b):
			if b != current_scene or not is_instance_valid(b):
				await _net_battle(net, each)
				return
			continue
		if b.turn_number > 9 and not b._done:
			b.player.hp = b.player.hp   # ei muutosta, taistelu vain jatkuu
		if b._done:
			b.give(["do", "return"])
			continue
		var act := _twin_pick(b)
		var now: int = net._sum(b)
		if now != before:
			tried.clear()
		before = now
		tried[str(act)] = int(tried.get(str(act), 0)) + 1
		if tried[str(act)] > 2:   # peli ei hyväksynyt tekoa
			act = ["end"]
		match act[0]:
			"attack":
				if b.weapon != act[2]:
					b.give(["do", act[2]])
				else:
					b.give(["attack", act[1]])
			"move": b.give(["move", act[1]])
			"load": b.give(["do", "reload"])
			"end": b.give(["do", "end"])
	if current_scene == null or not is_instance_valid(b) or b != current_scene:
		await _net_battle(net, each)
		return
	_check(current_scene.get("state") == Battle.State.OVER, "taistelu päättyi: vuoro %s, tila %s, tekoja %d" % [current_scene.get("turn_number"), current_scene.get("state"), net._log.size()])


var _notes: Array = []
var _broke := false
var _dropped := false

func _net_say(fine: bool, text: String, paper: String) -> void:
	_notes.append(("ok    " if fine else "VIRHE ") + text)
	var file := FileAccess.open(paper, FileAccess.WRITE)
	file.store_string("\n".join(_notes) + "\n")


func _net_guest() -> void:
	Engine.time_scale = 7.0
	await process_frame
	Rules.section("units")["player"]["hp"] = 9000
	var words := OS.get_environment("VERKKO").split(" ")
	var paper := words[2]
	var net: Node = root.get_node("Net")
	net.trace = true
	Campaign.save_path = "user://testi_%d.json" % OS.get_process_id()
	Campaign.grave_path = "user://testihaudat_%d.json" % OS.get_process_id()
	var own := Campaign.save_path
	net.join("127.0.0.1", words[1], int(words[0]))
	await _net_until(func() -> bool: return current_scene != null and current_scene.scene_file_path == "res://town.tscn", 30)
	await _wait(0.8)
	_net_say(net.together() and Campaign.seat() == 1 and Campaign.name_of(Campaign.state) == "Mary", "vieras on kaupungissa omana hahmonaan", paper)
	_net_say(Campaign.save_path != own, "vieraan oma tallennus on turvassa", paper)
	await _wait(1.0)
	await _shot("187_vieras_kaupunki")
	Campaign.state["money"] = Campaign.number("money") - 30
	Campaign.state["bandages"] = 5
	await _net_until(func() -> bool: return int(Campaign.state["partner"]["tnt"]) == 3, 10)
	_net_say(Campaign.number("money") == 450 and int(Campaign.state["partner"]["tnt"]) == 3, "isännän ostos näkyy: %d" % Campaign.number("money"), paper)
	await _net_battle(net)
	_net_say(net._log.size() > 3, "ensimmäinen taistelu: tekoja %d, rahaa %d" % [net._log.size(), Campaign.number("money")], paper)
	await _wait(1.0)
	current_scene._to_town()
	await _net_until(func() -> bool: return current_scene != null and current_scene.scene_file_path == "res://town.tscn", 10)
	await _wait(0.3)
	_net_say(Campaign.name_of(Campaign.state) == "Mary" and current_scene._player.display_name == "Mary", "kaupungissa taas omana hahmona", paper)
	await _net_until(func() -> bool: return current_scene._panel != null and current_scene._panel.get("watch") == true, 20)
	_net_say(current_scene._panel != null and current_scene._panel.get("watch") == true, "kaverin ratsastus avaa kartan", paper)
	var at := World.here()
	await _net_until(func() -> bool: return World.here() != at, 20)
	_net_say(World.here() != at, "ratsastaja liikkuu: %s -> %s" % [at, World.here()], paper)
	await _shot("187_seuraaja")
	await _net_until(func() -> bool: return not Campaign.state.has("at") and current_scene._panel == null, 30)
	_net_say(current_scene._panel == null, "perillä kartta sulkeutuu", paper)
	var mission: Dictionary = Campaign.state["missions"][-1].duplicate(true)
	mission.merge({"objective": "kill", "kind": "bandit_camp", "difficulty": 2, "seed": 31, "elite": false, "named": false, "boss": ""}, true)
	mission.erase("way")
	current_scene.travel(mission)
	var secret := words[1]
	var trouble := func(b: Node) -> bool:
		if not _broke and b.turn_number >= 2:
			_broke = true
			b.enemies[0].hp -= 7   # ero isännän peliin
			return false
		if _broke and not _dropped and b.turn_number >= 4:
			_dropped = true
			net.stop()
			await _wait(1.0)
			net.join("127.0.0.1", secret, int(words[0]))
			await _net_until(func() -> bool: return net.joined and current_scene != null and current_scene.scene_file_path == "res://battle.tscn" and current_scene != b, 20)
			return true
		return false
	await _net_battle(net, trouble)
	_net_say(_broke, "eron jälkeen peli jatkui, katkaistu %s, tekoja %d" % [_dropped, net._log.size()], paper)
	await _net_until(func() -> bool: return net.role == net.Role.NONE, 30)
	await _wait(0.5)
	_net_say(Campaign.save_path == own and current_scene.scene_file_path == "res://main.tscn", "isännän lopetettua valikkoon ja omiin tallennuksiin: %s %s" % [Campaign.save_path == own, current_scene.scene_file_path], paper)
	_net_say(true, "VALMIS", paper)


## Sama taistelu kahdesti eri nopeudella ja ruudunpäivityksellä: tulosten pitää olla samat (verkkopeli).
func _test_twin(part: String) -> void:
	var Dice: GDScript = load("res://scripts/dice.gd")
	Campaign.save_path = "user://testi_%d.json" % OS.get_process_id()
	Campaign.grave_path = "user://testihaudat_%d.json" % OS.get_process_id()
	var cases: Array = [["kill", "forest_camp", 3, 77], ["rescue", "ghost_town", 2, 5], ["kill", "bandit_camp", 5, 31], ["person", "ranch", 3, 8]] if part == "twin" else [["boss", "treetops", 3, 44], ["train", "train", 2, 9], ["kill", "hill_camp", 4, 12], ["demolition", "mine", 4, 21]]
	for case: Array in cases:
		Dice.share(4711 + int(case[3]))
		Campaign.start(false, {"first": "Bob", "last": "", "woman": false, "second": {"first": "Mary", "last": "", "woman": true}, "coop": true})
		Campaign.state["hp"] = 100
		var start: Dictionary = Campaign.state.duplicate(true)
		var first := await _twin_run(Dice, case, start, [], 20.0, 0)
		var second := await _twin_run(Dice, case, start, first[1], 9.0, 40)
		var same := 0
		while same < mini(first[0].size(), second[0].size()) and first[0][same] == second[0][same]:
			same += 1
		_check(same == first[0].size() and same == second[0].size(), "%s: %d tilaa samat, tekoja %d, vuoroja %d" % [case, same, first[1].size(), first[2]])
		if same < mini(first[0].size(), second[0].size()):
			print("ERO tekoon %d %s" % [same, first[1][same - 1] if same > 0 else "alku"])
			for i in maxi(first[0][same].size(), second[0][same].size()):
				var a: String = first[0][same][i] if i < first[0][same].size() else "-"
				var b: String = second[0][same][i] if i < second[0][same].size() else "-"
				if a != b:
					print("  A %s\n  B %s" % [a, b])
	Dice.unshare()
	Engine.max_fps = 0


func _twin_run(Dice: GDScript, case: Array, start: Dictionary, script: Array, speed: float, fps: int) -> Array:
	Engine.time_scale = speed
	Engine.max_fps = fps
	Campaign.state = start.duplicate(true)
	Dice.share(99)
	var b := await _mission(case[0], case[2], {"kind": case[1], "seed": case[3]})
	var prints := [b.fingerprint()]
	var acts := []
	while b.state != b.State.OVER and acts.size() < 90 and b.turn_number < 14:
		await _until(func() -> bool: return b.state in [b.State.PLAYER, b.State.OVER])
		if b.state == b.State.OVER:
			break
		if b._done or (not script.is_empty() and acts.size() >= script.size()):
			break
		var act: Array = _twin_pick(b) if script.is_empty() else script[acts.size()]
		acts.append(act)
		match act[0]:
			"attack":
				b.weapon = act[2]
				b.mode = ""
				await b.try_attack(act[1])
			"move": await b.try_move(act[1])
			"load": b.try_reload(act[1])
			"end": b.end_turn()
		await process_frame
		await _until(func() -> bool: return b.state in [b.State.PLAYER, b.State.OVER])
		prints.append(b.fingerprint())
	return [prints, acts, b.turn_number]


## Valinta vain taistelun tilasta, ei arvontaa.
func _twin_pick(b: Node) -> Array:
	var p: Unit = b.player
	if p.actions <= 0:
		return ["end"]
	for foe: Unit in b.enemies:
		if b._seen(foe) and Combat.can_see(b.grid, p.cell, foe.cell):
			if b.turn_number % 3 == 0 and p.count("tnt") > 0 and Combat.distance(p.cell, foe.cell) > 4:
				return ["attack", foe.cell, "tnt"]
			if p.ammo.get("revolver", 0) > 0 and p.shots_left > 0:
				return ["attack", foe.cell, "revolver"]
			if p.ammo.get("revolver", 1) == 0:
				return ["load", "revolver"]
	if b.enemies.is_empty():
		return ["end"]
	var away: Dictionary = b.grid.routes_to(b.enemies[0].cell)
	var best := p.cell
	for c: Vector3i in b._reach["cost"]:
		if away.get(c, INF) < away.get(best, INF) or (away.get(c, INF) == away.get(best, INF) and str(c) < str(best)):
			best = c
	return ["move", best] if best != p.cell else ["end"]


## Kohdat 198, 200, 202 ja 204: tehtäväkirja, kartan valo ja oma dynamiitti.
func _test_jobs() -> void:
	Campaign.save_path = "user://testi_%d.json" % OS.get_process_id()
	Campaign.grave_path = "user://testihaudat_%d.json" % OS.get_process_id()
	Campaign.start(false, {"first": "Bob", "last": "", "woman": false})
	Campaign.state["town_seen"] = true
	Campaign.state["tnt"] = 0
	change_scene_to_file("res://town.tscn")
	await _wait(0.8)
	var town := current_scene
	town.open("map")
	await _wait(0.3)
	_check(town._panel._pins.size() == 2, "kartalla ei ole tehtäviä ennen hyväksymistä: %d" % town._panel._pins.size())
	await _shot("202_tyhja_kartta")
	town._panel.to_board.emit()
	await _wait(0.3)
	var found: Array = town._panel.find_children("*", "HBoxContainer", true, false).filter(func(n: Node) -> bool: return n.has_method("show_job"))
	_check(found.size() == 1, "kartalta pääsee tehtäväkirjaan")
	var jobs: Node = found[0]
	var all: Array = Campaign.state["missions"]
	all[6].merge({"objective": "demolition", "kind": "mine", "reward": Campaign.base_reward("demolition", 2), "difficulty": 2}, true)
	_check(int(all[6]["reward"]) == roundi(float(Rules.section("campaign")["rewards"][1]) * 1.4 / 5.0) * 5 + 120, "räjäytyksen palkkio korvaa dynamiitin: %d" % int(all[6]["reward"]))
	for i: int in [0, 6, 7]:
		jobs.show_job(i)
		jobs._set_taken(true)
	jobs.show_job(6)
	await _wait(0.2)
	_check(jobs.find_children("*", "Label", true, false).any(func(x: Label) -> bool: return "Vaatii dynamiittia" in x.text and "ei ole" in x.text), "kirja varoittaa puuttuvasta dynamiitista")
	_check(town._root.get_global_rect().encloses(town._panel.get_child(0).get_global_rect()), "kirja mahtuu ruudulle")
	await _shot("202_kirja")
	jobs.show_job(1)
	jobs._set_taken(true)
	_check(Campaign.taken().size() == 3 and not all[1].get("taken", false), "enintään kolme tehtävää")
	# Hyväksytyt säilyvät, kun muut vaihtuvat
	var kept := [all[0].duplicate(true), all[6].duplicate(true), all[7].duplicate(true)]
	var other: int = all[5]["seed"]
	Campaign.state["stock"]["tnt"] = 0
	Campaign.roll_missions()
	var now: Array = Campaign.state["missions"]
	_check(now.size() == 8 and now[0] == kept[0] and now[6] == kept[1] and now[7] == kept[2] and now[5]["seed"] != other, "hyväksytyt tehtävät säilyvät")
	_check(Campaign.in_stock("tnt") == 3, "kaupassa on dynamiittia räjäytystä varten")
	town.open("map")
	await _wait(0.3)
	var map: Node = town._panel
	_check(map._pins.size() == 8, "kolme tehtävää näkyy kartalla: %d" % map._pins.size())
	var looks := {}
	for hour: float in [2.0, 6.0, 12.0, 20.0]:
		map._light(hour)
		looks[[map._sun.light_color, map._sun.rotation_degrees]] = true
		map.set_process(false)
		await _wait(0.2)
		await _shot("198_klo_%d" % int(hour))
	_check(looks.size() == 4 and map._lamps[0].light_energy < 3.0, "valo muuttuu kellonajan mukaan")
	# Aloitettu tehtävä poistuu kirjasta
	Campaign.state["calm"] = 999999.0
	var mission: Dictionary = now[6]
	mission["rode"] = true
	Campaign.travel(mission)
	_check(Campaign.taken().size() == (2 if not Campaign.state["mission"].has("road") else 3), "aloitettu tehtävä poistuu kirjasta: %d" % Campaign.taken().size())
	# Viattoman tappama ei saa etsintäkuulutettua tappajaa
	var b := await _open_battle("ranch", "kill", 12, {"difficulty": 1})
	b.mission = {"objective": "kill", "difficulty": 1, "biome": "preeria", "seed": 1}
	b._attacker = b.enemies[0]
	b._weapon_used = "revolver"
	_check(not b._slayer().is_empty(), "rosvosta tulee etsintäkuulutettu")
	b.enemies[0].unit_id = "farmer"
	_check(b._slayer().is_empty(), "viattomasta ei tule etsintäkuulutettua")
	b.mission = {}
