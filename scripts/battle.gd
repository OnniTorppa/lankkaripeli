extends Node3D
## Taistelu: rakentaa kentän, pyörittää vuoroja ja toteuttaa toiminnot.

const Lang := preload("res://scripts/lang.gd")
const Rules := preload("res://scripts/rules.gd")
const Dice := preload("res://scripts/dice.gd")
const Pictures := preload("res://scripts/pictures.gd")
const Grid := preload("res://scripts/grid.gd")
const Unit := preload("res://scripts/unit.gd")
const Prop := preload("res://scripts/prop.gd")
const Crops := preload("res://scripts/crops.gd")
const Cow := preload("res://scripts/cow.gd")
const Combat := preload("res://scripts/combat.gd")
const EnemyAI := preload("res://scripts/enemy_ai.gd")
const Voxels := preload("res://scripts/voxels.gd")
const Ground := preload("res://scripts/ground.gd")
const Scenery := preload("res://scripts/scenery.gd")
const Debris := preload("res://scripts/debris.gd")
const Effects := preload("res://scripts/effects.gd")
const Flames := preload("res://scripts/flames.gd")
const CameraRig := preload("res://scripts/camera_rig.gd")
const TileOverlay := preload("res://scripts/tile_overlay.gd")
const Hud := preload("res://scripts/hud.gd")
const Maps := preload("res://scripts/maps.gd")
const Campaign := preload("res://scripts/campaign.gd")
const Notebook := preload("res://scripts/notebook.gd")
const Pause := preload("res://scripts/pause.gd")
const Shades := preload("res://scripts/shades.gd")
const ThrowArc := preload("res://scripts/throw_arc.gd")
const Foes := preload("res://scripts/foes.gd")
const Looks := preload("res://scripts/looks.gd")
const Fog := preload("res://scripts/fog.gd")
const Pals := preload("res://scripts/pals.gd")
const VoxelProps := preload("res://scripts/voxel_props.gd")
const Train := preload("res://scripts/train.gd")
const Sounds := preload("res://scripts/sounds.gd")
const Daily := preload("res://scripts/daily.gd")

const NO_CELL := Vector3i(-1, -1, 0)
const BOSS_LOOK := {
	"coat": Color("1f1c20"), "vest": Color("8a1f22"), "shirt": Color("f0e8d8"), "trousers": Color("26242a"),
	"hat": Color("151316"), "scarf": Color("d9a83c"), "hair": Color("8d8a86"),
}
## Pomojen asut eivät vaihdu. Muiden ulkonäkö: looks.gd
const BOSS_LOOKS := {"boss": BOSS_LOOK,
	"boss_jack": {"coat": Color("16151a"), "vest": Color("2c2a30"), "shirt": Color("f0e8d8"), "trousers": Color("1e1d22"), "hat": Color("0e0d10"), "scarf": Color("a01c1c"), "hair": Color("1a1614")},
	"boss_rautaleuka": {"coat": Color("5c4a3a"), "vest": Color("8d939c"), "shirt": Color("a89878"), "trousers": Color("3c3a40"), "hat": Color("6a6e76"), "scarf": Color("8d939c"), "hair": Color("b0502a")},
	"boss_tex": {"coat": Color("3f5a34"), "vest": Color("5a4a2c"), "shirt": Color("c8c0a0"), "trousers": Color("46402c"), "hat": Color("4a5a3a"), "scarf": Color("20201c"), "hair": Color("c8b890")},
	"boss_kalkkaro": {"coat": Color("a8804c"), "vest": Color("4a6a2c"), "shirt": Color("d8c088"), "trousers": Color("6a5030"), "hat": Color("8a6a3a"), "scarf": Color("5a9a3a"), "hair": Color("16120e"), "mask": true},
	"boss_hopea": {"coat": Color("d8d4c8"), "vest": Color("aab4c0"), "shirt": Color("ffffff"), "trousers": Color("8a8a90"), "hat": Color("e8e4d8"), "scarf": Color("6a7a9a"), "hair": Color("d8d8d8")},
}
const TOOLS := ["hook", "hands", "duel", "bandage"]
const FRIEND_COLOR := Color("a8e08a")
const EXIT_COLOR := Color(0.35, 0.85, 0.4, 0.45)
const ONE_ACTION := Color(0.15, 0.6, 1.0, 0.85)
const TWO_ACTIONS := Color(1.0, 0.95, 0.75, 0.75)
const TARGET := Color(0.95, 0.12, 0.08, 1.0)
const THROW_OK := Color(0.2, 0.9, 0.25, 1.0)
const PLAYER_COLOR := Color("ffe2a8")
const ENEMY_COLOR := Color("ff7a5c")


static func enemy_look(id: String, person: Dictionary = {}) -> Dictionary:
	return BOSS_LOOKS[id] if BOSS_LOOKS.has(id) else Looks.marked(id, person)


## Uusi ihminen, joka ei näytä samalta kuin kukaan muu kentässä.
func _stranger(id: String) -> Dictionary:
	var out := {}
	for i in 30:
		out = Looks.stranger(_faces)
		var look := enemy_look(id, out)
		var outfit := ["top", "coat", "hat_style", "hat", "trousers"].map(func(key: String) -> String: return str(look[key]))
		if not outfit in _outfits:
			_outfits.append(outfit)
			break
	return out


## Nimetyn ja nemesiksen ulkonäkö on tallessa, muiden arvotaan kentän siemenluvusta.
func _person_of(id: String) -> Dictionary:
	if BOSS_LOOKS.has(id):
		return {}
	if not id in ["named", "nemesis"]:
		return _stranger(id)
	var foe: Dictionary = {} if mission.is_empty() else (Campaign.named_foe(mission) if id == "named" else Campaign.target_foe(mission))
	if foe.has("person"):
		return foe["person"]
	var out := _stranger(id) if foe.is_empty() else Looks.known(foe["name"])
	Looks.dress(out, _faces, 0, Campaign.flairs())
	return out


static func player_look(person: Dictionary) -> Dictionary:
	return Looks.model(person)


static var mission: Dictionary = {}    # tyhjä = harjoitus
static var practice: Dictionary = {}   # harjoituksen varusteet: {"weapons", "melee", "perks"}
static var map_kind := ""              # "" = arvotaan, "test" = testikenttä
static var map_seed := 0               # 0 = arvotaan

const SENSE := Color(1.0, 0.25, 0.15, 0.6)
const THROWN: Array[String] = ["tnt", "smoke", "fire", "nail", "trap"]
const HERO_VARS: Array[String] = ["_spare", "_loan", "_loan_used", "_traps", "_slam", "_slam_used", "_next", "_next_used", "_run_shot", "_run_used", "_shadows", "_dragged", "_rest", "_fuse", "_kills", "tally"]
const ARROWS: Array[String] = ["fire_arrow", "poison_arrow"]
const CARRIED: Array[String] = ["tnt", "bandages", "kits", "smoke", "fire", "nail", "ap", "slug"]

enum State { PLAYER, BUSY, ENEMY, OVER }

signal player_turn_started
signal battle_over(won: bool)
@warning_ignore("unused_signal")
## Poistumisen kysymys yhden elämän pelissä: otsikko, teksti ja nappi.
const LEAVE: Array = ["Jätätkö taistelun kesken?", "Yhden elämän pelissä se on pako: palaat kaupunkiin 1 HP:lla ja saat yhden vamman. Et saa palkkiota, kokemusta, tappoja etkä saalista.", "Jätä taistelu"]

signal _never   # ei tule koskaan, katso _stay

var grid := Grid.new()
var player: Unit
var enemies: Array[Unit] = []
var friends: Array[Unit] = []         # toverit, ja kahden hahmon pelissä se hahmo, joka ei ole vuorossa
var _mate: Unit                    # kohta 187: toinen oma hahmo. player on aina vuorossa oleva
var _other: Dictionary = {}           # toisen hahmon arvot, ks. HERO_VARS
var _felled: Dictionary = {}          # kuka kaatoi hahmon maahan
var _gone: Dictionary = {}            # lopullisesti kuollut hahmo
var tnt_list: Array[Dictionary] = []  # {cell, turns, node, owner, kind, wire}
var fires: Dictionary = {}            # palava ruutu -> {turns, owner, fresh, plank, age}. Esine palaa, kunnes se hajoaa, paljas maa vuorojen ajan
var _planks: Dictionary = {}   # Vector2i, lautalattiat jotka voivat vielä syttyä
var _scorched: Dictionary = {} # Vector2i, kerran palaneet maaruudut: tuli ei hyppää niihin uudestaan
var _scorched_now: Dictionary = {} # hahmot, joita tuli poltti tämän kierroksen lopussa
var _smoulder := false   # vaurio tulee jo palavasta tulesta: se ei kerro, missä sytyttäjä on
var _fire_near: Dictionary = {} # ks. _fire_map, tyhjä = laskettava uudestaan
var smokes: Array[Dictionary] = []    # {cells, turns, node}
var loot: Dictionary = {}             # poimittu saalis: {"iron": 2, "guns": [..]}
var _bags: Array[Dictionary] = []     # maassa oleva saalis: {cell, loot, node}
var task: Dictionary = {}             # tehtävä tai harjoituksen vastaava: objective, boss
var state := State.ENEMY
var turn_number := 0
var rng := RandomNumberGenerator.new()
var weapon := ""   # "" = liikkuminen, muuten tähdättävä ase
var mode := ""     # hyökkäystapa: "" = tavallinen, muut: katso _modes
var tally := {"shots": 0, "hits": 0, "heads": 0, "hardest": 0, "longest": 0, "injuries": 0, "own_tnt": 0, "knives_lost": 0, "by": {}}

var hour := 0.0    # kellonaika, muuttaa vain valaistusta

var _scenery := Scenery.new()
var _rig := CameraRig.new()
var _hud := Hud.new()
var _effects := Effects.new()
var _flames := Flames.new()
var _fog := Fog.new()
var _danger_overlay := TileOverlay.new(0.9, 0.016)   # vihollisten overwatch-alueet
var _death := {"killer": "", "cause": ""}
var _debris := Debris.new()
var _ground := Ground.new()
var _range_overlay := TileOverlay.new(0.92, 0.02)
var _path_overlay := TileOverlay.new(0.4, 0.035)
var _cursor_overlay := TileOverlay.new(0.98, 0.028)
var _arc := ThrowArc.new()
var _cover_labels: Array[Label3D] = []
var _reach: Dictionary = {"cost": {}, "from": {}}
var _veiled: Dictionary = {}   # piilossa olevan ruutu -> lähin viereinen, johon pääsee: ruutu näyttää tyhjältä
var _roofs := 0       # 0 = piilota vain hahmojen päältä, 1 = näytä kaikki, 2 = piilota kaikki
var _ladder_nodes: Dictionary = {}  # alapää -> malli
var _roof_state: Array = []
var _met: Dictionary = {}   # viholliset, jotka pelaajan puoli on jo nähnyt
var _watchers: Array = []   # ks. _look_out
var _exit_overlay := TileOverlay.new(0.96, 0.012)
var _sense_overlay := TileOverlay.new(0.98, 0.011)   # hiipiessä: missä viholliset huomaisivat pelaajan (kohta 151)
var _senses: Dictionary = {}     # vihollinen -> ruudut
var _sense_of: Unit              # vain tämän alue näkyy, null = kaikkien
var _crops := Crops.new()
var _tint_old := false
var _goal_label := Label3D.new()
var _start := NO_CELL            # lähtöpaikka, josta tehtävästä poistutaan
var _safe := NO_CELL
var _safe_open := false
var _has_code := false
var _looted := false
var _code_holder: Unit
var _boss: Unit
var _target := NO_CELL           # tehtävän kohde
var _target_node: Node3D
var _marks: Array = []           # tuhottavat tarvikkeet
var _ward: Unit                  # suojeltava kohde
var _prisoner: Unit
var _hung_gun: Node3D            # vangin ase paalussa
var _wanted: Unit                # etsintäkuulutettu, tyrmätään eikä tapeta
var _bodies: Array[Dictionary] = []
var _corpses: Array[Dictionary] = []   # ruumiit: {cell, node, side, seen}
var _dragged: Dictionary = {}    # ruumis, jota pelaaja raahaa
var _bell := NO_CELL             # leirin hälytyskello ja sen naru
var _rope := NO_CELL
var _runner: Unit                # juoksee soittamaan kelloa
var _news := 0                   # juokseva numero: uudempi havainto korvaa vanhan
var _alarm_fresh := false        # joku huomasi pelaajan viime vuoron jälkeen
var _slipped := false            # bossi karkasi omasta tehtävästään
var _rival: Dictionary = {}      # hänen tietonsa
var _faces := RandomNumberGenerator.new()   # ulkonäöt kentän siemenluvusta
var _outfits: Array = []
var _elite := false              # eliittikenttä: puolet vihollisista, tuplasti perkkejä
var _named: Unit                 # nimetty vihollinen
var _named_foe: Dictionary = {}  # hänen nimensä, aseensa ja omat perkkinsä
var _named_left := false         # hän karkasi
var _bounty_ours := true         # bossin tappoi pelaajan puoli, joten etsintäkuulutuksen palkkio maksetaan
var _hover_unit: Unit
var _map: Dictionary = {}
var _weather: Dictionary = {}    # rules.json "weather", tyhjä = selkeää
var _rainfall: CPUParticles3D    # sade tai hiekka kameran ympärillä
var _night := false
var _cave := false             # luolakenttä: aina pimeää
var _tunnel := 0               # vuoroja jäljellä tunnelissa, 0 = ulkona
var _tunnels: Array = []       # [varoitusvuoro, kesto]
var _tunnel_rng := RandomNumberGenerator.new()
var _ducked: Array[Unit] = []  # nousevat ylös, kun tunneli loppuu
var _on_lamp := false            # hiiri on lyhdyn päällä
var _challenge := ""
var _challenge_lost := false
var _herds: Array[Dictionary] = []     # aitauksessa olevat laumat: {pen, cows}
var _cows: Array[Cow] = []             # elävät lehmät, myös karanneet
var _carcasses: Array[Cow] = []
var _spooked: Array = []               # [lauma, mistä osuma tuli, kuka osui]
var _cow_dice := RandomNumberGenerator.new()   # omat nopat, joten taistelun muut heitot eivät muutu
var _spills: Array[Vector3i] = []      # kaatuvat vesitornit
var _stampedes: Array = []             # [lauma, rikottu aidan ruutu, kuka rikkoi]
var _waiting: Array[Unit] = []         # väijytykseen saapuvat viholliset
var _entry := NO_CELL
var _step := 0                         # prologin vaihe
var _sounds := Sounds.new()
var _song := ""   # tämän taistelun musiikki, arvotaan ensimmäisestä hälytyksestä
var _train: Train                      # vain junakentällä
var _cuts: Array[Vector3i] = []        # rikotut kytkimet
var _exit_from := 0                    # vuoro, jolloin hevonen ehtii junan uuteen perään
var _returning: Array = []             # junasta pudonneet toverit palaavat kaupunkiin
var _fail_title := ""
var _broken: Array = []        # romahtaneet sillat
var _cut_off := false          # silta romahti: tarkistetaan, pääseekö vielä perille
var _fell_off := false
var _batch := 0                        # samaan aikaan osuvat vauriot: loppu katsotaan vasta niiden jälkeen
var _check_due := false
var _loan_used := 0
var _unaware: Array = []               # lyönnin tai heiton alussa tietämättömät viholliset
var _acting: Unit = null                # vihollinen, jonka vuoro on kesken
var _sneak := false                    # kukaan ei ollut hälytettynä sen alussa
var _shadows := 0                      # Varjotappajan toiminnot tällä vuorolla
var _errands := true                   # testi voi pysäyttää vihollisten arjen
var _done := false                     # tehtävä on suoritettu, pelaaja palaa kaupunkiin napista (kohta 127)
var _last_kill: Variant = null         # paikka, jossa kentän viimeinen vihollinen kuoli
var _filming := false
var _film_cell := NO_CELL
var _film_speed := 1.0
var _traps := 0                        # väijytykseen lainatut ansalangat alussa
var _loan := 0                         # tehtävää varten lainattu TNT
var _duel_until := 0             # vuoro, jonka alussa kaksintaistelu loppuu
var _lost_pals: Array = []
var _ransom := 0                 # antautuneista saadut rahat
var _shades := Shades.new()
var _kills := 0          # pelaajan omat
var _reputation := 0     # tekojen vaikutus maineeseen
var _betrayed := 0       # pelaajan itse tappamat farmarit ja apulaissheriffit
var _culprit: Unit       # kenen teosta tämä vaurio lopulta johtuu, myös romahduksessa ja putoamisessa
var _cut_by := {}        # kuka aiheutti verenvuodon tai myrkytyksen
var _team_kills := 0     # toverien ja liittolaisten: vain XP:tä
var _flee_asked := false
var _whistled := false           # hevosen voi kutsua kerran tehtävässä
var _horse_turn := 0             # vuoro, jonka alussa hevonen saapuu
var _horse_cell := NO_CELL
var _horse: Node3D
var _fast := false               # vihollisen vuoroa nopeutetaan
var _normal_speed := 1.0
var _fuse := 0                   # perkillä valittu TNT:n viive, 0 = satunnainen
var _slam := false               # seuraava haulikon laukaus on ilmainen
var _slam_used := false
var _next := false               # Seuraava!: ilmainen laukaus tapon jälkeen
var _next_used := false
var _run_shot := false           # Juoksuammunta: ilmainen laukaus liikkeen jälkeen
var _run_used := false
var _weapon_used := ""           # millä viimeisin vaurio tehtiin: ase, "tnt", "keg", "fall" tai "debris"
var _spare: Array = []   # varastoon menevät puukot, kun mukana on lyömäase
var _dropped: Array[Dictionary] = []   # maassa olevat puukot: {cell, knife, node, own}
var _kegs: Array[Vector3i] = []  # ruutitynnyrit, jotka räjähtävät seuraavaksi
var _attacker: Unit              # kuka ampui viimeksi, null = räjähdys tai romahdus
## Keskeytyneen liikkeen loppumatka (kohta 167): "left" = ruutuja jäljellä, "free" = niistä jo maksetut, "price" = lopun hinta. Tyhjä = ei ole.
var _hover_door := NO_CELL              # viereinen ovi hiiren alla
var _walkers: Array = [0]                # montako tietämätöntä vihollista on matkalla
var _rest: Dictionary = {}
var _move_cost: Dictionary = {}  # hinnat kaikkiin ruutuihin, myös niihin joihin ei voi pysähtyä
var _hover := NO_CELL
var _mouse := Vector2(-1, -1)
var begun: Dictionary = {}       # tila taistelun alussa vikaraporttia varten
var deeds: Array = []            # pelaajan kaikki teot: [vuoro, ruutu, ase, tapa, teko, kohde]


func _ready() -> void:
	Dice.wake(rng)
	if mission.is_empty() and practice.has("daily"):
		rng.seed = hash(practice["daily"])
	begun = {"rng": {"seed": rng.seed, "state": rng.state}, "practice": practice.duplicate(true), "mission": mission.duplicate(true),
		"map_kind": map_kind, "map_seed": map_seed, "seikkailu": Campaign.state.duplicate(true)}
	add_child(_sounds)
	hour = float(Rules.section("time")["start_hour"])
	var options := {"difficulty": int(practice.get("difficulty", Rules.section("campaign")["practice_difficulty"]))}
	task = practice if mission.is_empty() else mission
	if mission.is_empty():
		if Maps.BOSS_KINDS.has(map_kind):
			task = practice.merged({"objective": "boss"}, true)
		options["objective"] = _goal()
		if practice.get("biome", "") != "":
			options["biome"] = practice["biome"]
		options["gang"] = Maps.BOSS_KINDS.get(map_kind, practice.get("gang", ""))
	else:
		map_kind = mission["kind"]
		map_seed = int(mission["seed"])
		hour = float(mission["hour"])
		options = {"difficulty": int(mission["difficulty"]), "objective": mission["objective"], "biome": mission["biome"], "gang": mission.get("gang", mission.get("series", "")), "extra": Campaign.extra_foes(mission), "pair": Campaign.has_partner()}
	_elite = practice.get("elite", false) if mission.is_empty() else Campaign.elite_of(mission)
	options["elite"] = _elite
	options["named"] = practice.get("named", false) if mission.is_empty() else Campaign.named_of(mission)
	if map_kind == "":
		map_kind = Rules.section("objectives")[_goal()].get("kinds", Maps.KINDS).pick_random()
	if map_seed == 0:
		map_seed = 1 + Dice.number() % 99999
	_hud.in_mission = not mission.is_empty()
	var map := Maps.create(map_kind, map_seed, options)
	_map = map
	var sky: String = practice.get("weather", "") if mission.is_empty() else Campaign.weather_of(mission)
	_weather = Rules.section("weather").get(sky, {})
	_challenge = practice.get("challenge", "") if mission.is_empty() else Campaign.challenge_of(mission)
	hour = float(practice.get("hour", hour)) if mission.is_empty() else hour
	_build_map(map)
	_cave = map_kind == "tunnel"
	if _cave:
		_scenery.go_dark(true)
		_hud.dial.dark = true
	EnemyAI.lit = {}
	_set_sight()
	_prepare_units(options["difficulty"])
	EnemyAI.scare = player.stat("scare")
	_join_pals()
	_prepare_goal(map)
	_bell = map.get("bell", NO_CELL)
	_rope = map.get("rope", NO_CELL)
	_plan_patrols()
	add_child(_scenery)
	_scenery.setup(grid.size, hour, map)
	_hud.dial.hour = hour
	_rainfall = _scenery.set_weather(sky)
	_set_sight()
	_add_herds()
	_crops.setup(map.get("crops", {}))
	for overlay: TileOverlay in [_range_overlay, _sense_overlay, _danger_overlay, _path_overlay, _cursor_overlay]:
		overlay.changed.connect(func() -> void: _tint_old = true)
	_fog.setup(grid.size)
	for overlay: TileOverlay in [_danger_overlay, _sense_overlay, _exit_overlay, _range_overlay, _path_overlay]:
		overlay.shown = _is_shown
	for node: Node in [_fog, _crops, _danger_overlay, _sense_overlay, _exit_overlay, _range_overlay, _path_overlay, _cursor_overlay, _arc, _rig, _effects, _flames, _debris, _hud]:
		add_child(node)
	for i in 4:
		var label := Label3D.new()
		label.font_size = 36
		label.outline_size = 12
		label.pixel_size = 0.006
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.hide()
		add_child(label)
		_cover_labels.append(label)
	_rig.bounds = grid.size
	_rig.focus(player.position, true)
	_hud.command.connect(func(id: String) -> void: give(["do", id]))
	_show_slots()
	_hud.add_log(map["name"] if mission.is_empty() else mission["place"])
	if _elite:
		_hud.show_elite(options["difficulty"])
	player.hold(player.weapons[0])
	player.face(enemies[0].cell)
	if _group() == "ambush":
		_send_away()
	elif _group() == "prologue":
		_begin_prologue()
	if mission.has("part"):
		_hud.add_log(Lang.f("Osa %d / %d", [int(mission["part"]), int(mission["parts"])]))
	if mission.has("road"):
		_wake_all()
		_hud.add_log(Lang.f("Väijytys! %s ja jengi odottivat sinua. Voit paeta ilman haittaa [G]", Rules.section("bosses")[mission["gang"]]["name"]))
	elif mission.has("band"):
		_wake_all()
		_hud.add_log(Lang.t("Viholliset huomasivat sinut jo kartalla"))
	for enemy in enemies:
		if enemy.alert:
			enemy.face(player.cell)
		else:
			enemy.face(enemy.cell + Grid.DIRS[rng.randi_range(0, 7)] if enemy.route.is_empty() else enemy.route[1])
	if not _weather.is_empty():
		_hud.add_log(Lang.f("%s: %s", [_weather["name"], _weather["text"]]))
	if not mission.is_empty() or _group() in ["fetch", "destroy", "rescue", "capture", "message", "passage"]:
		_exit_overlay.show_tiles(_exit_tiles())
	if not mission.is_empty():
		for one: Array in [["yo", _night], ["saa_" + sky, sky != ""], ["eliitti", _elite], ["juna", _train != null], ["vartijat", _is_quiet() and not enemies.is_empty()]]:
			if one[1]:
				Campaign.meet(one[0])
	_sounds.loop("train" if _train != null else "wind", 0.0 if _weather.is_empty() else 8.0)
	if _train != null:
		_hud.add_log(Lang.t("Juna liikkuu"))
	_update_fog()
	_start_player_turn()


## Rakentaa kentän mallit ja hahmot kartasta (maps.gd).
func _build_map(map: Dictionary) -> void:
	var spawns := Maps.fill(map, grid)
	Unit.sunken = grid.water
	_faces.seed = hash([map_seed, "ulkonäkö"])
	_debris.grid = grid
	add_child(_ground)
	add_child(_shades)
	if map.has("train"):
		_train = Train.new()
		add_child(_train)
		_train.setup(map, grid.size)
	else:
		var kinds := Maps.ground_kinds(map)
		for c: Vector2i in kinds:
			if kinds[c] == Ground.Kind.PLANK:
				_planks[c] = true
		_ground.setup(grid.size, kinds, Maps.Biomes.of(map["biome"]))
	_ladder_nodes = Maps.add_models(grid, self)
	for one: Array in map.get("hinges", []):
		var door := Prop.new("o", one[0], "", one[1])
		add_child(door.build_node())
		grid.doors[one[0]] = door
		if one[2]:
			grid.props[one[0]] = door
		door.swing(0.0 if one[2] else 1.0)
	grid.changed()
	for spawn: Array in spawns:
		match spawn[0]:
			"P": player = _spawn("player", spawn[1], Voxels.person(player_look(Campaign.state.get("person", {}) if not mission.is_empty() else practice.get("person", {}))), PLAYER_COLOR)
			_:
				var id: String = Maps.ENEMIES[spawn[0]]
				var person := _person_of(id)
				for i in mission.get("gone", []).count(float(enemies.size())):
					person = _stranger(id)   # edellinen tappoi hahmon ja lähti omille teilleen
				enemies.append(_spawn(id, spawn[1], Voxels.person(enemy_look(id, person)), ENEMY_COLOR))
				enemies[-1].person = person
				enemies[-1].set_meta("spot", enemies.size() - 1)
				enemies[-1].post = map.get("guards", {}).get(spawn[1], enemies[-1].post)
				enemies[-1].show_victims(int(person.get("skulls", 0)))

				if id.begins_with("boss") or id == "nemesis":
					_boss = enemies[-1]
				elif id == "named":
					_named = enemies[-1]


## Perkit, varusteet ja vammat pelaajalle, vaikeustaso vihollisille.
func _prepare_units(difficulty: int) -> void:
	Unit.foe_rules = Rules.section("settings")[practice.get("setting", "normal") if mission.is_empty() else Campaign.state.get("setting", "normal")].get("foes", {})
	if map_kind != "test" and not (mission.is_empty() and practice.get("plain", false)):
		var luck := RandomNumberGenerator.new()
		luck.seed = hash([map_seed, map_kind])
		var setting: String = practice.get("setting", "normal") if mission.is_empty() else Campaign.state.get("setting", "normal")
		for enemy in enemies:
			if enemy.unit_id == "nemesis":
				_rival = {} if mission.is_empty() else Campaign.target_foe(mission).duplicate(true)
				if _rival.is_empty():
					_rival = Foes.new_named(luck, difficulty, setting, enemy.person.get("woman", false))
				_rival["person"] = enemy.person
				_rival["gun"] = Foes.gun_for(_rival, difficulty)
				Foes.prepare_nemesis(enemy, _rival, difficulty, luck, Voxels.guns())
				continue
			if enemy == _named:
				_named_foe = {} if mission.is_empty() else Campaign.named_foe(mission).duplicate(true)
				if _named_foe.is_empty():
					_named_foe = Foes.new_named(luck, difficulty, setting, enemy.person.get("woman", false))
				_named_foe["person"] = enemy.person
				_named_foe["gun"] = Foes.gun_for(_named_foe, difficulty)
				Foes.prepare_named(enemy, _named_foe, difficulty, _elite, luck, Voxels.guns())
				continue
			Foes.prepare(enemy, setting, difficulty, luck, Voxels.guns(), _elite)
		for enemy in enemies:
			if "pahamaine" in enemy.perks:
				for other in enemies:
					if Combat.distance(other.cell, enemy.cell) <= int(Rules.section("campaign")["group_gap"]):
						other.retreat_at = float(Rules.section("social")["group_retreat"])
			if "lanka" in enemy.perks:
				_lay_wire(enemy, luck)
	else:
		for enemy in enemies:
			enemy.alert = true
	if mission.is_empty():
		player.bandages = 1
		if not practice.is_empty():
			for key: String in ["tnt", "bandages", "kits"]:
				player.set(key, int(practice.get(key, player.get(key))))
			if practice.has("person"):
				var words := Campaign.name_of(practice)
				player.display_name = words if words != "" else "Pyssymies"
			if practice.has("own_knives"):
				player.knives.assign(practice["own_knives"].duplicate(true))
			for i in int(practice.get("knives", 1)) - player.knives.size():
				player.knives.append(Campaign.new_knife())
			player.items = practice.get("items", {}).duplicate()
			player.arm(practice["weapons"], practice["melee"], player.knives, Voxels.guns())
			player.equip(Campaign.effects_of(practice["perks"], practice.get("gear", []), int(practice.get("healed", 4))), [])
			player.perks = practice["perks"]
			_wear_plate(player)
			player.show_tnt()
		return
	_equip_hero()
	if _boss != null and mission.get("boss", "") != "":
		_boss.display_name = mission["boss"]
		_boss.heal(0)
	_join_partner()


## Vuorossa olevan hahmon varusteet seikkailusta.
func _equip_hero() -> void:
	var s := Campaign.state
	if Campaign.name_of(s) != "":
		player.display_name = Campaign.name_of(s)
	player.arm(Campaign.weapons(), s["arms"]["melee"], s["knives"].duplicate(true), Voxels.guns())
	if player.melee_weapon != "":
		_spare = s["knives"].duplicate(true)
	player.scars = s["scars"].duplicate()
	player.equip(Campaign.effects(), s["injuries"].duplicate())
	player.armour = Campaign.number("armour") if player.stat("steel") > 0.0 else 0
	player.hp = mini(player.max_hp, int(s["hp"]))
	player.heal(0)
	player.tnt = int(s["tnt"])
	player.bandages = int(s["bandages"])
	player.kits = int(s["kits"])
	for id: String in ["smoke", "fire", "nail", "ap", "slug", "plate", "fire_arrow", "poison_arrow"]:
		player.items[id] = int(s[id])
	if not Campaign.plenty:
		player.set_rounds(s["rounds"])
	_wear_plate(player)
	player.perks = s["perks"]
	player.show_tnt()


# --- Kaksi hahmoa (kohta 187) ---

func _join_partner() -> void:
	if not Campaign.has_partner():
		return
	var first := player
	var kept := {}
	for key in HERO_VARS:
		kept[key] = get(key)
		_other[key] = get(key).duplicate(true) if get(key) is Array or get(key) is Dictionary else get(key)
	Campaign.swap_hero()
	_mate = _spawn("player", _pal_spot(), Voxels.person(player_look(Campaign.state["person"])), FRIEND_COLOR)
	player = _mate
	_spare = []
	_equip_hero()
	_other["_spare"] = _spare
	Campaign.swap_hero()
	player = first
	_spare = kept["_spare"]
	player.hero = true
	_mate.hero = true
	friends.append(_mate)


## Voiko hahmo toimia.
func _is_up(unit: Unit) -> bool:
	return unit != null and is_instance_valid(unit) and unit.hp > 0 and not unit.downed


## Toinen hahmo vuoroon. Ei tarkista, onko se sallittua.
func _switch() -> void:
	Campaign.swap_hero()
	var old := player
	player = _mate
	_mate = old
	friends.erase(player)
	if old.hp > 0:
		friends.append(old)
	for key in HERO_VARS:
		var kept: Variant = get(key)
		set(key, _other[key])
		_other[key] = kept


func _show_slots() -> void:
	_hud.set_slots(_arsenal(), Voxels.guns().merged({"trap": Voxels.trap(), "bandage": Pictures.item("bandages")}))


## Kaksi pelaajaa: kumpikin ohjaa omaa hahmoaan ja päättää oman osuutensa vuorosta.
func _is_coop() -> bool:
	return _mate != null and Campaign.state.get("coop", false)


## Toinen pelaaja ei ole vielä pelannut osuuttaan.
func _mate_waits() -> bool:
	return _is_coop() and _is_up(_mate) and _mate.actions > 0


func swap_hero() -> void:
	if state != State.PLAYER or not _is_up(_mate):
		return
	_note("vaihto")
	_switch()
	weapon = ""
	mode = ""
	_flee_asked = false
	_show_slots()
	_rig.focus(player.position)
	if _is_coop():
		_show_player_turn()
	_refresh_player_view()


## Maahan jäänyt hahmo ei voi olla vuorossa.
func _settle_heroes() -> void:
	if _mate != null and not _is_up(player) and _is_up(_mate):
		_switch()
		_show_slots()


## Oman hahmon HP loppui. Palauttaa true, jos peli jatkuu: hän jää maahan, tai kuolee lopullisesti toisen jäädessä henkiin.
func _falls(unit: Unit) -> bool:
	if _mate == null or not unit in [player, _mate]:
		return false
	if not _is_up(_mate if unit == player else player):
		if unit != player:
			_switch()
		return false
	if unit.aiming != null:
		_stop_aiming(unit)
	if unit.downed:
		_lose_hero(unit)
		return true
	_felled = {"killer": _killer(), "cause": _cause()}
	if is_instance_valid(unit.duel):
		unit.duel.duel = null
		unit.duel = null
	unit.set_downed(true, int(Rules.section("partner")["downed_hp"]))
	_float(unit, Vector3(0, 0.9, 0), Lang.t("Maassa!"), Color("ff5040"))
	_hud.add_log(Lang.f("%s on maassa ja vuotaa verta. Nosta hänet", unit.display_name))
	return true


func _lose_hero(unit: Unit) -> void:
	if unit == player:
		_switch()
	_gone = _felled
	_gone["name"] = unit.display_name
	_mate = null
	friends.erase(unit)
	grid.units.erase(unit.cell)
	unit.hide_marker()
	_corpses.append({"cell": unit.cell, "node": unit, "side": 0, "seen": []})
	for other: Unit in enemies:
		if other.aiming == unit:
			_stop_aiming(other)
	_hud.add_log(Lang.f("%s kuoli", unit.display_name))


func _can_raise() -> bool:
	return _mate != null and _mate.downed and _beside(_mate.cell, player.cell) and player.actions >= int(Rules.section("partner")["raise_actions"]) \
			and (player.kits > 0 or player.bandages >= int(Rules.section("partner")["raise_bandages"]))


## Nosto kuluttaa ensin siteet, sitten lääkärinlaukun.
func _raise() -> void:
	var rules := Rules.section("partner")
	_begin_busy()
	player.actions -= int(rules["raise_actions"])
	if player.bandages >= int(rules["raise_bandages"]):
		player.bandages -= int(rules["raise_bandages"])
	else:
		player.kits -= 1
	player.face(_mate.cell)
	_mate.set_downed(false, maxi(1, mini(_mate.hp, floori(_mate.max_hp * float(rules["raised"])))))
	_effects.text(_mate.position, Lang.t("Ylös!"), Color("8fe070"))
	_hud.add_log(Lang.f("Nostit ylös: %s", _mate.display_name))
	await _pause(0.6)
	_finish_player_action()


## Vuorossa olevan hahmon omat tiedot seikkailuun.
func _own_result() -> Dictionary:
	var items := player.items.duplicate()
	items.erase("trap")   # käyttämättömät lainalangat palautetaan
	items["plate"] = maxi(0, player.count("plate") - int(player.plate <= 0))
	player.tnt = maxi(0, player.tnt - maxi(0, _loan - _loan_used))   # laina kuluu ensin, loput palautetaan
	return {"items": items, "rounds": {} if Campaign.plenty else player.all_rounds(), "knives": player.knives.duplicate(true) + _spare, "tally": tally, "kills": _kills, "hp": 1 if player.downed else player.hp, "tnt": player.tnt,
			"bandages": player.bandages, "kits": player.kits, "healed": player.healed, "injuries": player.injuries.duplicate(), "scars": player.scars.duplicate(), "armour": player.armour}


## Toverit tulevat pelaajan viereen.
func _join_pals() -> void:
	for pal: Dictionary in (practice.get("pals", []) if mission.is_empty() else Campaign.state["pals"]):
		var look := Looks.model({"woman": pal["person"]["woman"], "look": Pals.look_of(pal)})
		Pals.prepare(_add_friend("companion", _pal_spot(), look), pal, Voxels.guns())


## Vihollisen valmis ansalanka ryhmän lähellä. Pelaaja huomaa sen vasta läheltä.
func _lay_wire(enemy: Unit, luck: RandomNumberGenerator) -> void:
	var spots: Array = grid.flood(enemy.cell, 5.0)["cost"].keys().filter(func(c: Vector3i) -> bool:
			return c.z == enemy.cell.z and Combat.distance(c, enemy.cell) >= 3 and grid.is_free(c))
	if spots.is_empty():
		return
	var c: Vector3i = spots[luck.randi_range(0, spots.size() - 1)]
	var node := Voxels.build(Voxels.dynamite())
	add_child(node)
	node.position = Unit.cell_to_world(c)
	node.hide()
	tnt_list.append({"cell": c, "turns": 0, "node": node, "owner": enemy, "kind": "tnt", "wire": true, "hidden": true})


## Palauttaa true, jos pelaaja huomasi uuden ansalangan.
func _notice_wires() -> bool:
	var found := false
	for tnt in tnt_list:
		if tnt.get("hidden", false) and Combat.distance(tnt["cell"], player.cell) <= int(Rules.section("social")["wire_sight"]) and Combat.can_see(grid, player.cell, tnt["cell"]):
			tnt["hidden"] = false
			tnt["node"].show()
			found = true
			_effects.text(Unit.cell_to_world(tnt["cell"]), Lang.t("Ansalanka!"), Color("ff9040"))
			_hud.add_log(Lang.t("Huomasit ansalangan, kierrä se"))
	return found


func _wire_cells() -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for tnt in tnt_list:
		if tnt["wire"] and tnt.has("hidden") and not tnt["hidden"]:
			for d: Vector3i in [Vector3i.ZERO] + Combat.ORTHOGONAL:
				out.append(tnt["cell"] + d)
	return out


func _begin_duel(a: Unit, b: Unit, until: int) -> void:
	a.duel_used = true
	for unit: Unit in [a, b]:
		if is_instance_valid(unit.duel):
			unit.duel.duel = null
	a.duel = b
	b.duel = a
	_duel_until = until
	_effects.text(a.position + Vector3(0, 0.6, 0), Lang.t("Kaksintaistelu!"), Color("ffd040"))
	_hud.add_log(Lang.f("%s haastoi: %s. Suojat eivät auta", [a.display_name, b.display_name]))


## Vihollinen antautuu: lasketaan tapoksi, tuo rahaa ja jättää tavaransa.
func _surrender(foe: Unit) -> void:
	_judge(foe, "spare")
	_ransom += int(Rules.section("social")["hands_money"])
	_effects.text(foe.position, Lang.f("Antautuu! +%d $", int(Rules.section("social")["hands_money"])), Color("ffc861"))
	_hud.add_log(Lang.f("%s antautui", foe.display_name))
	if foe == _wanted:
		foe.hp = 0
		_knock_out(foe)
		return
	if foe.aiming != null:
		_stop_aiming(foe)
	for other: Unit in enemies + friends:
		if other.aiming == foe:
			_stop_aiming(other)
	foe.hp = 0
	_kills += 1
	_drop_loot(foe)
	if foe == _code_holder and not _looted:
		_has_code = true
		_hud.add_log(Lang.t("Sait kassakaapin koodin"))
	enemies.erase(foe)
	grid.units.erase(foe.cell)
	foe.hide()


## Teko muuttaa mainetta tehtävän jälkeen.
func _judge(unit: Unit, deed: String) -> void:
	var change := int(Rules.section("reputation")[deed])
	_reputation += change
	if not mission.is_empty():
		_effects.text(unit.position + Vector3(0, 1.3, 0), Lang.f("Maine %+d", change), Color("8fe070") if change > 0 else Color("ff5040"))


## Liittolaiset, jotka selvisivät tehtävästä hengissä.
func _saved_allies() -> int:
	var rules := Rules.section("reputation")
	var saved := friends.filter(func(f: Unit) -> bool: return f.hp > 0 and not f.captive and not f.hero and not f.data.get("thing", false)).size() + _returning.size()
	return mini(saved * int(rules["ally_saved"]), int(rules["ally_saved_max"]))


## Kun vihollinen perääntyy ensimmäisen kerran, hän voi päättää paeta lopullisesti.
func _may_bolt(unit: Unit) -> bool:
	if unit.side != 1 or unit in [_boss, _named, _wanted] or unit.data.get("boss", false) or unit.data.get("thing", false) or unit.unit_id in ["nemesis", "named"] or _group() == "prologue":
		return false
	var odds := float((Campaign.reputation() if not mission.is_empty() else Rules.section("reputation")["levels"][2])["flee"])
	return rng.randf() < odds


## Valkoinen liina kädessä kentän reunalle. Saarrettu tai pelaajan lähellä heikkona oleva antautuu, junassa aina.
func _bolt(unit: Unit) -> void:
	var rules := Rules.section("reputation")
	var on_edge := func(c: Vector3i) -> bool: return c.z == 0 and (c.x == 0 or c.y == 0 or c.x == grid.size.x - 1 or c.y == grid.size.y - 1)
	var weak := unit.hp < unit.max_hp * float(Rules.section("social")["hands_hp"]) and Combat.distance(unit.cell, player.cell) <= int(rules["surrender_range"])
	var path: Array[Vector3i] = []
	if _train == null and not weak and not on_edge.call(unit.cell):
		_stand_up(unit)
		path = _escape(unit, on_edge)
	if weak or _train != null or (path.is_empty() and unit.actions > 0 and not on_edge.call(unit.cell)):
		_surrender(unit)
		await _beat(unit, 0.6)
		_check_over()
		return
	if not path.is_empty():
		await _move_unit(unit, path, unit.actions)
	if state == State.OVER or unit.hp <= 0 or not on_edge.call(unit.cell):
		return
	_judge(unit, "spare")
	_hud.add_log(Lang.f("%s pakeni", unit.display_name))
	if unit == _code_holder and not _looted and not _has_code:
		_has_code = true
		_hud.add_log(Lang.t("Hän pudotti kassakaapin koodin: sait sen"))
	for other: Unit in friends + [player]:
		if other.aiming == unit:
			_stop_aiming(other)
	enemies.erase(unit)
	grid.units.erase(unit.cell)
	unit.hide()
	_check_over()


static func _wear_plate(unit: Unit) -> void:
	unit.plate = 1 + int(unit.stat("plate")) if unit.count("plate") > 0 else 0


func _prepare_goal(map: Dictionary) -> void:
	_start = player.cell
	var goal: Dictionary = Rules.section("objectives")[_goal()]
	_target = map.get("safe", map.get("target", NO_CELL))
	if map.has("mouth"):
		grid.props[map["mouth"]].hp = float(Rules.section("missions")["rubble_hp"])   # irtokivet: yksi dynamiitti riittää aina
	_loan = int(goal.get("tnt", 0)) if mission.is_empty() else 0   # seikkailussa pelaaja varustautuu itse (kohta 204)
	player.tnt += _loan
	player.show_tnt()
	if goal.has("traps") and mission.is_empty():
		_traps = Campaign.traps(int(mission.get("difficulty", practice.get("difficulty", 1))))
		player.items["trap"] = _traps
	if goal.has("deadline"):
		var gallows := Voxels.build(VoxelProps.thing("gallows"))
		add_child(gallows)
		gallows.position = Unit.cell_to_world(_target)
	_goal_label.modulate = Color("ffc861")
	_goal_label.font_size = 40
	_goal_label.outline_size = 14
	_goal_label.pixel_size = 0.006
	_goal_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_goal_label.no_depth_test = true
	add_child(_goal_label)
	_goal_label.hide()
	match goal["group"]:
		"fetch":
			if map.has("safe"):
				_safe = map["safe"]
				_code_holder = enemies[map_seed % enemies.size()]
			else:
				_target_node = Voxels.build(VoxelProps.thing(_goal()))
				add_child(_target_node)
				_target_node.position = Unit.cell_to_world(_target)
		"destroy":
			_marks = map["supplies"].duplicate()
			for c: Vector3i in _marks:
				var label := _goal_label.duplicate() as Label3D
				label.text = Lang.t(goal["label"])
				label.position = Vector3(0, 1.3, 0)
				label.show()
				grid.props[c].node.add_child(label)
		"rescue":
			grid.blocked.erase(_target)
			_prisoner = _add_friend("prisoner", _target)
			_prisoner.captive = true
			_prisoner.display_name = goal["label"]
			_hung_gun = Voxels.build(Voxels.guns()["revolver"], Voxels.PERSON_SIZE)
			add_child(_hung_gun)
			_hung_gun.position = Unit.cell_to_world(_target) + Vector3(0.42, 0.9, 0.3)
			_hung_gun.rotation_degrees.x = -80
			_prisoner.heal(0)
		"capture":
			var common := enemies.filter(func(e: Unit) -> bool: return e != _named)   # nimetty voisi karata
			_wanted = common[map_seed % common.size()]
			_wanted.display_name = goal["label"]
			_wanted.heal(0)
			_target = NO_CELL
		"defend":
			_ward = _add_friend(goal["ward"], _pal_spot())
			_wake_all()
		"faction":
			for i in rng.randi_range(int(Rules.section("missions")["allies"][0]), int(Rules.section("missions")["allies"][1])):
				_add_friend(goal["ally"], _pal_spot())
			_wake_all()
	if _target != NO_CELL:
		_goal_label.text = Lang.t(goal["label"])
		_goal_label.position = Unit.cell_to_world(_target) + Vector3(0, 1.9 if _safe != NO_CELL else 2.7 if _prisoner != null else 2.0, 0)
		_goal_label.show()


## Hälytys kaikille heti alussa: taistelu on jo käynnissä tai kohteen kimppuun on lähdetty.
func _wake_all() -> void:
	for enemy in enemies:
		enemy.alert = true
	_lose_challenge("quiet")


## Toveri, vanki tai suojeltava kohde pelaajan puolelle.
func _add_friend(id: String, c: Vector3i, look := {}) -> Unit:
	var data := Rules.unit(id)
	var parts := {}
	var person := {}
	if not data.get("thing", false):
		if look.is_empty():
			person = _stranger(id)
		parts = Voxels.person(Looks.marked(id, person) if look.is_empty() else look)
	var unit := _spawn(id, c, parts, FRIEND_COLOR)
	unit.person = person
	unit.side = 0
	if data.get("thing", false):
		unit.add_child(Voxels.build(VoxelProps.thing(id)))
	elif not unit.weapons.is_empty():
		unit.hold(unit.weapons[0])
	friends.append(unit)
	return unit


func _exit_tiles() -> Dictionary:
	var out := {}
	if _done:
		return out
	for center: Vector3i in [_start, _target] if _group() in ["message", "passage"] else [_start]:
		for x in range(-4, 5):
			for y in range(-4, 5):
				var c := center + Vector3i(x, y, 0)
				if _group() == "passage" and center == _target and Vector2(x, y).length() >= 1.5:
					continue
				if (_is_exit(c, center) and grid.is_free(c)) or c == center:
					out[c] = EXIT_COLOR
	if _horse_cell != NO_CELL:
		for d: Vector3i in Grid.DIRS + [Vector3i.ZERO]:
			if grid.is_free(_horse_cell + d):
				out[_horse_cell + d] = EXIT_COLOR
	return out


func _is_exit(c: Vector3i, center := NO_CELL) -> bool:
	return c.z == 0 and turn_number >= _exit_from and Combat.plan(c - (_start if center == NO_CELL else center)).length() <= float(Rules.section("campaign")["exit_radius"])


func _spawn(id: String, c: Vector3i, voxels: Dictionary, color: Color) -> Unit:
	var unit := Unit.new()
	unit.setup(id, c, voxels, color)
	add_child(unit)
	unit.stepped.connect(func() -> void:
		if unit.visible:
			_sounds.play("step", unit.position))
	grid.units[c] = unit
	return unit


# --- Vuorot ---

func _start_player_turn() -> void:
	_mind_fire(null)
	turn_number += 1
	_settle_heroes()
	if _is_up(_mate):
		_mate.start_turn(_foes_left())
		_mate.watch = {}
		if _mate.fallen:
			_mate.fallen = false
			_mate.actions = 0
		for key: String in ["_slam", "_slam_used", "_next", "_next_used", "_run_shot", "_run_used"]:
			_other[key] = false
		_other["_shadows"] = 0
		_other["_rest"] = {}
	var healed := player.start_turn(_foes_left())
	if healed > 0:
		_effects.text(player.position, Lang.f("+%d HP", healed), Color("8fe070"))
	_slam = false
	_slam_used = false
	_next = false
	_next_used = false
	_run_shot = false
	_run_used = false
	_shadows = 0
	player.watch = {}
	if _duel_until > 0 and turn_number >= _duel_until:
		_duel_until = 0
		for unit: Unit in grid.units.values():
			unit.duel = null
	if turn_number > 1:
		_set_hour(hour + float(Rules.section("time")["minutes_per_turn"]) / 60.0)
	_check_over()
	if state == State.OVER:
		return
	if _horse_turn > 0 and turn_number >= _horse_turn and _horse == null:
		_bring_horse()
	var deadline: int = Rules.section("objectives")[_goal()].get("deadline", 999)
	if turn_number > deadline and not _looted:
		_hud.add_log(Lang.t("Tuomittu hirtettiin"))
		_finish("fail")
		return
	if turn_number > int(Rules.section("challenge")["turns"]):
		_lose_challenge("turns")
	if _group() == "ambush" and not _waiting.is_empty() and turn_number > int(Rules.section("nature")["ambush_turns"]):
		await _arrive()
		if state == State.OVER:
			return
	if _train != null:
		_exit_overlay.show_tiles(_exit_tiles())
	if _tunnel_due():
		_sounds.play("rumble", Vector3(grid.size.x, 3, grid.size.y / 2.0))
		_effects.text(player.position + Vector3(0, 0.8, 0), Lang.t("Tunneli tulee!"), Color("ffd040"))
		_hud.add_log(Lang.f("Tunneli tulee, kestää %d vuoroa", _tunnel_at(turn_number)))
	_sounds.play("turn", player.position)
	_show_player_turn()
	if player.fallen:
		player.fallen = false
		player.actions = 0
		if _is_up(_mate) and _mate.actions > 0:
			_enter_player_state()
			swap_hero()
			player_turn_started.emit()
			return
		_update_status()
		await _pause(1.0)
		if is_inside_tree() and state != State.OVER:
			_run_enemy_turn()
		return
	_enter_player_state()
	player_turn_started.emit()


func _net() -> Node:
	return get_node_or_null("/root/Net") if is_inside_tree() else null


func _online() -> bool:
	return _net() != null and _net().active() and not mission.is_empty()


## Onko tämän koneen pelaajan hahmo vuorossa. Yksin pelatessa aina.
func _my_turn() -> bool:
	return not _online() or _net().mine()


func is_filming() -> bool:
	return _filming


## Pelaajan teko. Verkkopelissä sama teko tehdään myös kaverin koneella.
func give(act: Array) -> void:
	if _filming:
		_filming = false
	elif not _online():
		obey(act)
	elif not _net().order(self, act) and state == State.PLAYER and not _net().mine():
		_hud.show_hint(Lang.f("Vuorossa: %s", player.display_name))


func obey(act: Array) -> void:
	match act[0]:
		"do": _on_command(str(act[1]))
		"door": try_door(act[1])
		"move": try_move(act[1])
		"attack": try_attack(act[1])
		"kit": try_kit(str(act[1]))

## Taistelun tila riveinä. Verkkopelissä kumpikin kone laskee nämä ja vertaa.
func fingerprint() -> Array[String]:
	var out: Array[String] = ["vuoro %d tila %d noppa %d" % [turn_number, state, rng.state]]
	var heroes: Array = [player] + ([_mate] if _mate != null else [])
	var all: Array = enemies + friends.filter(func(f: Unit) -> bool: return not f.hero) + heroes
	for i in all.size():
		var unit: Unit = all[i]
		out.append("%d %s hp %d toim %d am %s vam %s %s%s" % [i, unit.cell, unit.hp, unit.actions, unit.ammo, unit.injuries, "h" if unit.alert else "", "p" if unit.prone else ""])
	var covers := []
	for c: Vector3i in grid.props:
		covers.append("%s %d" % [c, grid.props[c].hp])
	covers.sort()
	out.append("esteet %d %d" % [covers.size(), hash(covers)])
	return out


func _show_player_turn() -> void:
	if _is_coop():
		_hud.show_turn("Vuoro %d: %s", PLAYER_COLOR, turn_number, player.display_name)
	else:
		_hud.show_turn("Vuoro %d: sinä", PLAYER_COLOR, turn_number)


func _set_hour(value: float) -> void:
	hour = value
	_hud.dial.hour = hour
	_scenery.go_to(hour)
	if Campaign.is_night(hour) != _night:
		_set_sight()
		if _night and not mission.is_empty():
			Campaign.meet("yo")


func _enter_player_state() -> void:
	state = State.PLAYER
	_refresh_player_view()


func _begin_busy(next := State.BUSY) -> void:
	state = next
	weapon = ""
	mode = ""
	_hud.show_guns({}, {}, "")
	_hud.show_buttons({}, {})
	_hud.show_action("")
	_hud.close_choice()
	_hud.show_hint("")
	for overlay: TileOverlay in [_range_overlay, _path_overlay, _cursor_overlay]:
		overlay.show_tiles({})
	_arc.hide()
	_show_cover_labels(NO_CELL)


## Jokaisen pelaajan toiminnon jälkeen.
func _finish_player_action() -> void:
	_settle_heroes()
	_update_status()
	_check_over()
	if state == State.OVER:
		return
	_spot()
	if not _rest.is_empty():
		_find_reach()
		if _reach["cost"].size() < 2:
			_rest = {}   # loppumatka ei riitä mihinkään
	if player.actions <= 0 and _rest.is_empty() and not player.weapons.any(_can_use) and Rules.section("turn")["auto_end_when_no_actions"]:
		await _pause(0.5)
		if _is_up(_mate) and _mate.actions > 0:   # toisella hahmolla on vielä toimintoja
			_enter_player_state()
			swap_hero()
			return
		_run_enemy_turn()
	else:
		_enter_player_state()


func end_turn() -> void:
	if state == State.PLAYER:
		_note("vuoro")
		if _mate_waits():
			player.actions = 0
			_rest = {}
			swap_hero()
			return
		_run_enemy_turn()


func _run_enemy_turn() -> void:
	_begin_busy(State.ENEMY)
	player.actions = 0
	if _mate != null:
		_mate.actions = 0
	_rest = {}
	_hud.show_hint(Lang.t("[Space] pohjassa: nopeuta"))
	if not player.watch.is_empty():
		_range_overlay.show_tiles(_watch_tiles(player.watch["weapon"], player.watch["aim"]))
	_update_status()
	_danger_overlay.show_tiles({})
	_sense_overlay.show_tiles({})
	if friends.any(func(f: Unit) -> bool: return not f.captive and not f.hero and not f.data.get("thing", false)):
		_hud.show_turn("Vuoro %d: toverit", FRIEND_COLOR, turn_number)
		for friend: Unit in friends.duplicate():
			if friend.hp > 0:
				await _run_friend(friend)
			if state == State.OVER:
				return
	_hud.show_turn("Vuoro %d: rosvot", ENEMY_COLOR, turn_number)
	var awake := enemies.filter(func(e: Unit) -> bool: return e.alert)
	await _bleed()
	if state == State.OVER:
		return
	_catch_beside()
	var before := {}
	for enemy in enemies:
		before[enemy] = enemy.cell
	await _patrol()
	if not is_inside_tree():
		return   # taistelusta poistuttiin kesken kävelyn
	for enemy: Unit in enemies.duplicate():
		if before[enemy] != enemy.cell:
			await _watch_fire(enemy)
			if enemy.hp > 0:
				await _check_wires(enemy)
			if state == State.OVER:
				return
	_spot()
	if state == State.OVER:
		return
	_pick_runner()
	for enemy: Unit in awake:
		if enemy.hp <= 0:
			continue  # kuoli esimerkiksi romahduksessa ennen vuoroaan
		_acting = enemy
		await _run_unit(enemy)
		_acting = null
		if is_instance_valid(enemy):
			enemy.ambushed = false
			enemy.cowed = maxi(0, enemy.cowed - 1)
		if state == State.OVER:
			return
	await _tick_tnt()
	if state == State.OVER:
		return
	await _herd_turn()
	if not is_inside_tree():
		return
	if _tunnel > 1:
		_tunnel -= 1
	elif _tunnel == 1:
		await _leave_tunnel()
	elif _tunnel_due():
		await _enter_tunnel()
		if state == State.OVER:
			return
	_rig.focus(player.position)
	_start_player_turn()


# --- Hälytys: viholliset eivät tiedä pelaajasta ennen kuin näkevät tai kuulevat ---

func _is_quiet() -> bool:
	return not enemies.any(func(e: Unit) -> bool: return e.alert)


## Pelaaja liikkuu pidempään, kun kukaan ei ole huomannut.
## Pelaajan oma tahti: ruumiin raahaaminen puolittaa liikkeen.
func _own_pace() -> float:
	return _pace() * (1.0 if _dragged.is_empty() else float(Rules.section("abilities")["drag_pace"]))


func _pace() -> float:
	return float(Rules.section("turn")["explore_pace"]) if _is_quiet() else 1.0


## Vihollinen huomaa sen, joka päätti vuoronsa hänen viereensä (kohta 130). Seinän läpi ei huomaa.
func _catch_beside() -> void:
	if player.hp <= 0:
		return
	for enemy in enemies:
		if not enemy.alert and not enemy.data.get("thing", false) and Combat.can_strike(grid, enemy.cell, player.cell):
			_hud.add_log(Lang.f("%s huomasi sinut", enemy.display_name))
			_raise_alarm(enemy, _news_of([player]))


## Tietämätön näkee selkänsä taakse vain lähelle. Hälytetty ja etsivä vilkuilee joka suuntaan (kohta 124).
func _notices(enemy: Unit, c: Vector3i, who: Unit = null) -> bool:
	var reach := mini(EnemyAI.notice, EnemyAI.lit_view if EnemyAI.lit.has(c) else EnemyAI.view)
	if _back_turned(enemy, c):
		reach = mini(reach, int(Rules.section("alert")["back_sight"]))
	if who == player:
		reach -= player.stealth()
	return Combat.distance(enemy.cell, c) <= reach and Combat.can_see(grid, enemy.cell, c)


func _back_turned(enemy: Unit, c: Vector3i) -> bool:
	return not enemy.alert and enemy.search <= 0 and enemy.is_behind(c)


## Näköetäisyys kentän, sään ja kellonajan mukaan. Pienin jää voimaan.
func _set_sight() -> void:
	var rules := Rules.section("alert")
	var day := mini(int(_map.get("sight", rules["sight"])), int(_weather.get("sight", 99)))
	_night = Campaign.is_night(hour)
	EnemyAI.lit_view = day
	EnemyAI.loud = mini(int(rules["gunshot"]), int(_weather.get("gunshot", 99)))
	EnemyAI.hushed = mini(int(Rules.section("unique")["quiet_noise"]), EnemyAI.loud)
	var dark := _night or _tunnel > 0 or _cave
	EnemyAI.view = mini(day, int(rules["night_sight"])) if dark else day
	EnemyAI.notice = int(_weather.get("notice", 99))
	EnemyAI.lit = _lit_cells() if dark else {}


## Ruudut, joihin palavan lyhdyn tai nuotion valo osuu.
func _lit_cells() -> Dictionary:
	var out := {}
	var sources: Array = _scenery.lamps.map(func(lamp: Dictionary) -> Array: return [lamp["cell"], lamp["reach"]])
	for fire: Vector2i in _map["fires"]:
		sources.append([Vector3i(fire.x, fire.y, 0), int(Rules.section("nature")["lamp_sight"])])
	for source: Array in sources:
		var from: Vector3i = source[0]
		if from.x < 0 or from.y < 0 or from.x >= grid.size.x or from.y >= grid.size.y:
			continue
		for x in range(-source[1], source[1] + 1):
			for y in range(-source[1], source[1] + 1):
				var c := from + Vector3i(x, y, 0)
				if Vector2(x, y).length() <= source[1] and grid.in_bounds(c) and not out.has(c) and Combat.can_see(grid, from, c):
					out[c] = true
	return out


## Kaikki, joiden kimppuun hahmo voi käydä.
func _foes(unit: Unit) -> Array[Unit]:
	if unit.side == 0:
		return enemies
	var out: Array[Unit] = friends.filter(func(f: Unit) -> bool: return not f.captive)
	if player.hp > 0:
		out.append(player)
	return out


## Näkeekö pelaajan puoli hahmon. Sumun ja seinien takana olevat ovat piilossa, paitsi jos laukaus paljasti paikan.
func _seen(unit: Unit) -> bool:
	return unit.side == 0 or unit.revealed or _in_sight(unit.cell)


## Sama sääntö kuin vihollisilla (kohta 149): etäisyys riittää ja mikään ei katkaise näkölinjaa.
func _in_sight(c: Vector3i) -> bool:
	return _spies(player, c) or friends.any(func(f: Unit) -> bool: return not f.captive and _spies(f, c))


## Riittääkö etäisyys. Esteitä ei katsota.
func _in_range(c: Vector3i) -> bool:
	return EnemyAI.sees(player, player.cell, c) or friends.any(func(f: Unit) -> bool: return not f.captive and EnemyAI.sees(f, f.cell, c))


## Pelaajan puolen katselijat: [ruutu, näköetäisyys, hahmo]. Näköetäisyyden laskenta on raskas,
## joten piirtäminen laskee sen kerran ruudunpäivityksessä. Säännöt käyttävät aina funktiota _in_sight.
func _look_out() -> Array:
	var out: Array = []
	for unit: Unit in [player] + friends:
		if is_instance_valid(unit) and not unit.captive:
			out.append([unit.cell, EnemyAI.sight(unit, unit.cell), unit])
	return out


func _glimpsed(c: Vector3i) -> bool:
	for one: Array in _watchers:
		var glow := EnemyAI.lit_view + int(one[2].stat("sight")) if EnemyAI.lit.has(c) else 0
		if Combat.distance(one[0], c) <= maxi(one[1], glow) and Combat.can_see(grid, one[0], c):
			return true
	return false


func _update_fog() -> void:
	var eyes: Array = []
	_watchers = _look_out()
	for one: Array in _watchers:
		if one[2].hp > 0 or one[2] == player:
			eyes.append([one[2].position, one[1], one[0]])
	var lights: Array = []
	if _night or _tunnel > 0 or _cave:
		for lamp in _scenery.lamps:
			var away := Vector2(lamp["at"].x - player.position.x, lamp["at"].z - player.position.z).length()
			if away <= EnemyAI.lit_view:
				lights.append([away, lamp["at"], lamp["reach"]])
		lights.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	_fog.look(eyes + lights.map(func(l: Array) -> Array: return [l[1], l[2]]), _scenery.fog_color())
	if _rainfall != null:
		_rainfall.position = _rig.position + Vector3(0, 9.0 if _rainfall.direction == Vector3.DOWN else 2.5, 0)
	for enemy in enemies:
		enemy.visible = enemy.revealed or _glimpsed(enemy.cell) or eyes.any(func(eye: Array) -> bool: return Vector2(enemy.position.x - eye[0].x, enemy.position.z - eye[0].z).length() < eye[1] + 0.5 and Combat.can_see(grid, eye[2], enemy.cell))
		if enemy.visible:
			_met[enemy] = true
	for body in _corpses:
		if not body["node"].visible and _glimpsed(body["cell"]):
			body["node"].show()
	if not grid.crop.is_empty():
		var near: Array = ([player] + friends + enemies.filter(func(e: Unit) -> bool: return e.visible)).map(func(u: Unit) -> Vector4: return Vector4(u.position.x, 0, u.position.z, 1.15))
		if _hover != NO_CELL:
			near.push_front(Vector4(_hover.x + 0.5, 0, _hover.y + 0.5, 0.8))
		_crops.fade(near)
	for cow in _cows:
		cow.node.visible = _glimpsed(cow.cell) or _glimpsed(Vector3i(floori(cow.node.position.x), floori(cow.node.position.z), 0))
	for cow in _carcasses:
		if not cow.node.visible and _glimpsed(cow.cell):
			cow.node.show()
	if _prisoner != null and _prisoner.captive:
		_prisoner.visible = _glimpsed(_prisoner.cell)
		if _hung_gun != null:
			_hung_gun.visible = _prisoner.visible


func _spot() -> void:
	for enemy in enemies:
		if enemy.alert:
			continue
		var found: Array = _foes(enemy).filter(func(f: Unit) -> bool: return _notices(enemy, f.cell, f))
		if not found.is_empty():
			_hud.add_log(Lang.f("%s huomasi sinut", enemy.display_name))
			_raise_alarm(enemy, _news_of(found))
	_find_corpses()


## who = äänen aiheuttaja, jos hänen paikkansa kuulee äänestä.
func _noise(at: Vector3i, reach: int, who: Unit = null) -> void:
	_news += 1
	var heard := {player: {"cell": at, "news": _news}}
	if who != null:
		_forget_dead(who)
		heard = {who: {"cell": at, "news": _news}} if who.side == 0 else who.known.duplicate()
	for enemy in enemies:
		if Combat.distance(enemy.cell, at) > enemy.hears(reach):
			continue
		if not enemy.alert:
			_raise_alarm(enemy, heard)
		elif who != null and who.side == 0:
			_learn(enemy, heard)


# --- Muisti: hälytetty vihollinen tietää vain, missä vastustaja viimeksi nähtiin tai kuultiin ---

## Osaako hahmo käytöksen (rules.json, ai.smart). 0 = kaikilla tasoilla, 1 = Normaalista ylöspäin, 2 = Vaikea, 9 = ei kukaan.
## Toverit ovat aina Normaalin tasoa.
func _smart(unit: Unit, what: String) -> bool:
	var wits := 1
	if unit.side == 1:
		wits = maxi(0, ["easy", "normal", "hard"].find(practice.get("setting", "normal") if mission.is_empty() else Campaign.state.get("setting", "normal")))
	return int(Rules.section("ai")["smart"][what]) <= wits


func _news_of(found: Array) -> Dictionary:
	_news += 1
	var out := {}
	for foe: Unit in found:
		out[foe] = {"cell": foe.cell, "news": _news}
	return out


## Uusi havainto muistiin. Se leviää lähellä oleville hälytetyille samalla matkalla kuin hälytys.
func _learn(enemy: Unit, news: Dictionary) -> void:
	var fresh := {}
	for foe: Unit in news:
		if enemy.known.get(foe, {"news": 0})["news"] < news[foe]["news"]:
			fresh[foe] = news[foe]
	if fresh.is_empty():
		return
	enemy.known.merge(fresh, true)
	enemy.informed = true
	enemy.hunt = 0
	for other in enemies:
		if other.alert and other != enemy and Combat.distance(other.cell, enemy.cell) <= _shout(enemy):
			_learn(other, fresh)


## Kuinka kauas vihollisen huuto kantaa.
func _shout(enemy: Unit) -> int:
	return int(Rules.section("social")["alarm"] if "maine" in enemy.perks else Rules.section("alert")["spread"])


func _spies(unit: Unit, c: Vector3i) -> bool:
	return EnemyAI.sees(unit, unit.cell, c) and Combat.can_see(grid, unit.cell, c)


## Hälytetyt näkevät pelaajan puolen liikkeen: viimeinen näkyvissä ollut ruutu jää muistiin.
func _track(unit: Unit, path: Array[Vector3i]) -> void:
	for c in path:
		for enemy in enemies:
			if enemy.alert and enemy.hp > 0 and _spies(enemy, c):
				_news += 1
				_learn(enemy, {unit: {"cell": c, "news": _news}})


## Kuolleet ja kentältä poistuneet pois muistista. Viimeisen paikalta alkaa etsintä.
func _forget_dead(unit: Unit) -> void:
	var foes := _foes(unit)
	for foe: Variant in unit.known.keys():
		if not is_instance_valid(foe) or foe.hp <= 0 or not foe in foes:
			unit.search_at = unit.known[foe]["cell"]
			unit.hunt_goal = unit.search_at
			unit.known.erase(foe)


## Vihollinen katsoo ympärilleen: näkyvät muistiin, tyhjäksi todetut paikat pois.
func _look(unit: Unit) -> void:
	_forget_dead(unit)
	var foes := _foes(unit).filter(func(f: Unit) -> bool: return f.hp > 0)
	if not unit.informed:
		_news += 1
		for foe: Unit in foes:
			unit.known[foe] = {"cell": foe.cell, "news": _news}
		unit.informed = true
	var found: Array = foes.filter(func(f: Unit) -> bool: return _spies(unit, f.cell))
	if not found.is_empty():
		_learn(unit, _news_of(found))
	for foe: Unit in foes:
		if unit.known.has(foe) and not foe in found and (unit.cell == unit.known[foe]["cell"] or _spies(unit, unit.known[foe]["cell"])):
			unit.search_at = unit.known[foe]["cell"]
			unit.hunt_goal = unit.search_at
			unit.known.erase(foe)
			if unit.known.is_empty():
				_say(unit, Lang.t("kadotti sinut ja etsii"), "?", Color("ffd040"))


## Missä hahmo luulee vastustajan olevan.
func _aim_at(unit: Unit, target: Unit) -> Vector3i:
	return unit.known[target]["cell"] if unit.side == 1 and _smart(unit, "memory") and unit.known.has(target) else target.cell


## Kadonneen etsintä viimeisen paikan ympäriltä, joka vuoro vähän laajemmalta. true = joku löytyi ja toimintoja jäi.
func _hunt(unit: Unit) -> bool:
	unit.hunt += 1
	if unit.prone and not _under_rock(unit):
		_stand_up(unit)
	var gun: String = unit.weapons[0]
	while unit.actions > 0 and unit.hp > 0 and state != State.OVER:
		if _smart(unit, "reload") and unit.can_reload(gun):
			unit.actions -= 1
			unit.reload(gun)
			_sounds.play("reload", unit.position)
			_say(unit, Lang.t("lataa aseen"), Lang.t("Lataa"))
			await _beat(unit, 0.6)
			continue
		var danger := _danger_for(unit)
		if Combat.distance(unit.cell, unit.hunt_goal) <= 1:
			var area := int(Rules.section("alert")["search_area"]) + unit.hunt * int(Rules.section("ai")["hunt_widen"])
			var spots: Array = grid.routes_to(unit.cell).keys().filter(func(c: Vector3i) -> bool: return Combat.distance(c, unit.search_at) <= area and not danger.has(c) and grid.is_free(c))
			if spots.is_empty():
				return false
			unit.hunt_goal = spots[rng.randi_range(0, spots.size() - 1)]
		var path := _path_towards(unit, unit.hunt_goal, unit.move_range)
		if path.is_empty() or danger.has(path[-1]):
			unit.hunt_goal = unit.cell   # sinne ei pääse: ensi kerralla uusi paikka
			return false
		await _move_unit(unit, path, 1)
		if unit.hp <= 0 or state == State.OVER:
			return false
		_look(unit)
		if not unit.known.is_empty():
			return unit.actions > 0
		await _beat(unit, 0.25)
	return false


## Hälytys leviää lähellä oleviin. news = mitä hälytetty sai tietää vastustajien paikoista.
func _raise_alarm(enemy: Unit, news := {}) -> void:
	if news.is_empty():
		news = _news_of([player])
	enemy.known.merge(news, true)
	enemy.informed = true
	enemy.alert = true
	enemy.search = 0
	enemy.march = false
	enemy.errand = {}
	if player.sneaking:
		player.set_sneaking(false)
	_alarm_fresh = true
	_lose_challenge("quiet")
	enemy.idle_turns = 0
	enemy.face(player.cell)
	_float(enemy, Vector3.ZERO, "!", Color("ffd040"))
	for other in enemies:
		if not other.alert and Combat.distance(other.cell, enemy.cell) <= _shout(enemy):
			_raise_alarm(other, news)


## Tietämättömät: yksi ryhmästä kiertää reittiään, muut pysyvät paikallaan. Ruumiin löytänyt etsii. Kaikki yhtä aikaa.
func _patrol() -> void:
	var walking := [0]   # montako on vielä matkalla
	_walkers = walking
	var free := [maxi(1, enemies.size() / 2) - enemies.filter(func(e: Unit) -> bool: return not e.alert and _under_way(e)).size(), 1]
	var order: Array = enemies.filter(_is_chief) + enemies.filter(func(e: Unit) -> bool: return not _is_chief(e))   # pomo valitsee ensin
	for enemy: Unit in order:
		if enemy.alert:
			continue
		_mind_fire(enemy)
		var path := _fire_exit(enemy, enemy.move_range * 2.0, true)
		if not path.is_empty():
			enemy.errand = {}
			enemy.march = false
			enemy.search = int(Rules.section("alert")["search_turns"])
			enemy.search_at = _nearest_fire(enemy.cell)
			if path.any(func(c: Vector3i) -> bool: return fires.has(c)):
				await _move_unit(enemy, path, 0)
				if state == State.OVER:
					return
				continue
		elif enemy.search > 0:
			enemy.errand = {}
			path = _search_path(enemy)
		elif _lives(enemy):
			path = _errand_path(enemy, free)
		elif not enemy.route.is_empty():
			path = _next_on_route(enemy)
		elif enemy.cell != enemy.home:
			path = _path_towards(enemy, enemy.home, enemy.move_range * (2.0 if enemy.march else 1.0))
		if not path.is_empty() and _fire_map()["front"].has(path[-1]):
			path.clear()   # tulen viereen ei palata
			enemy.errand = {}
		if path.is_empty():
			enemy.march = false
			if enemy.errand.is_empty() and enemy.search <= 0:
				_glance_around(enemy)
			continue
		path = _stop_at_wire(enemy, path)
		grid.units.erase(enemy.cell)
		grid.units[path[-1]] = enemy
		_stroll(enemy, path, walking)
	_mind_fire(null)
	while walking[0] > 0 and is_inside_tree():
		await get_tree().process_frame
	await _stay()


## Paikallaan seisova kääntyy joka toisella vuorolla. Seinää ei jäädä tuijottamaan, jos muutakin on.
func _glance_around(enemy: Unit) -> void:
	if enemy.data.get("thing", false) or posmod(turn_number + enemy.cell.x + enemy.cell.y, int(Rules.section("alert")["turn_every"])) != 0:
		return
	var ways: Array = Grid.DIRS.filter(func(d: Vector3i) -> bool: return d.x * enemy.looks.y != d.y * enemy.looks.x or d.x * enemy.looks.x + d.y * enemy.looks.y < 0)
	var open: Array = ways.filter(func(d: Vector3i) -> bool: return grid.in_bounds(enemy.cell + d * 2) and Combat.can_see(grid, enemy.cell, enemy.cell + d * 2))
	if not open.is_empty():
		ways = open
	enemy.turn_to(ways[rng.randi_range(0, ways.size() - 1)])


## Matka katkeaa ensimmäiseen ruutuun, jossa toisen puolen ansalanka laukeaa.
func _stop_at_wire(unit: Unit, path: Array[Vector3i]) -> Array[Vector3i]:
	for i in path.size():
		for tnt: Dictionary in tnt_list:
			var owner: Unit = tnt["owner"] if is_instance_valid(tnt["owner"]) else null
			if tnt["wire"] and (owner == null or owner.side != unit.side) and tnt["cell"].z == path[i].z and Combat.plan(tnt["cell"] - path[i]).length() <= 1.01 and not grid.units.has(path[i]):
				return path.slice(0, i + 1)
	return path


func _stroll(unit: Unit, path: Array[Vector3i], walking: Array) -> void:
	walking[0] += 1
	await _walk(unit, path)
	walking[0] -= 1


## Paras kohde: hyvä laukaus ratkaisee, sitten läheisyys. null = ei ketään, ketä vastaan toimia.
func _pick_target(unit: Unit) -> Unit:
	var best: Unit = null
	var best_score := -INF
	for foe in _foes(unit):
		if foe.hp <= 0 or (unit.side == 0 and not _seen(foe)) or (unit.side == 1 and _smart(unit, "memory") and not unit.known.has(foe)):
			continue
		var value := EnemyAI.shot_value(grid, unit, unit.cell, foe.cell)
		if _smart(unit, "finish"):
			value = EnemyAI.worth(unit, foe, value)
		var score := 60.0 * value - Combat.plan(_aim_at(unit, foe) - unit.cell).length()
		if score > best_score:
			best = foe
			best_score = score
	return best


## Katsojan tahti: sumussa olevan vuoro menee nopeasti ohi.
func _beat(unit: Unit, seconds: float) -> void:
	if _seen(unit):
		await _pause(seconds)


## Kelluva teksti hahmon päällä. Piilossa olevasta ei näy mitään.
func _float(unit: Unit, up: Vector3, text: String, color: Color) -> void:
	if _seen(unit):
		_effects.text(unit.position + up, text, color)


func _say(unit: Unit, text: String, words := "", color := Color.WHITE) -> void:
	if _seen(unit):
		if words != "":
			_effects.text(unit.position, words, color)
		_hud.add_log(Lang.f("%s %s", [unit.display_name, text]))


## Toveri taistelee, kun vihollinen on näkyvissä ja hälytys on päällä. Muuten hän seuraa pelaajaa.
## Vapautettu ottaa aseensa läheltä. Hän ampuu, mutta pysyy pelaajan lähellä (kohta 194).
func _arm_prisoner() -> void:
	_prisoner.data = _prisoner.data.merged({"shots_per_turn": 1, "weapons": ["revolver"]}, true)
	_prisoner.arm(["revolver"], "", [], Voxels.guns())
	_prisoner.equip({}, [])
	_prisoner.hold("revolver")
	if _hung_gun != null:
		_hung_gun.queue_free()
		_hung_gun = null


func _run_friend(friend: Unit) -> void:
	if friend.captive or friend.hero or friend.data.get("thing", false):
		return
	if _sits_out(friend):
		await _beat(friend, 0.5)
		return
	if _boxed_in():
		await _follow(friend)
	elif friend == _prisoner or friend == _ward:
		await _follow(friend)
		if state != State.OVER and friend.hp > 0 and not friend.weapons.is_empty() and not _is_quiet() and _pick_target(friend) != null:
			var legs := friend.move_range
			friend.move_range = 0
			await _run_unit(friend)
			friend.move_range = legs
	elif not friend.weapons.is_empty() and not _is_quiet() and (friend.flight > 0 or _pick_target(friend) != null):
		await _run_unit(friend)
	else:
		await _follow(friend)


## Ovatko toverit tukkineet pelaajan tien. mover = toveri, joka kuvitellaan ruutuun at.
func _boxed_in(mover: Unit = null, at := NO_CELL) -> bool:
	var units := grid.units
	var budget := player.move_range * 2.0
	grid.units = units.duplicate()
	for friend in friends:
		grid.units.erase(friend.cell)
	var room: int = grid.flood(player.cell, budget)["cost"].size()
	for friend in friends:
		if friend != mover:
			grid.units[friend.cell] = friend
	if at != NO_CELL:
		grid.units[at] = player   # ruutu on varattu, kuka tahansa kelpaa
	var left: int = grid.flood(player.cell, budget)["cost"].size()
	grid.units = units
	return left < 8 and left * 2 < room


## Toverin aloitusruutu: lähin vapaa, joka ei tuki pelaajan tietä.
func _pal_spot() -> Vector3i:
	var routes := grid.routes_to(player.cell)
	var spots: Array = routes.keys().filter(func(c: Vector3i) -> bool: return routes[c] <= 6.0 and c != player.cell and c.z == player.cell.z and grid.is_free(c))
	spots.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return routes[a] < routes[b])
	for c: Vector3i in spots:
		if not _boxed_in(null, c):
			return c
	return grid.nearest_free(player.cell)


func _follow(friend: Unit) -> void:
	friend.start_turn(_foes_left())
	friend.watch = {}
	if friend.prone and not _under_rock(friend):
		friend.set_prone(false)
		friend.actions -= 1
	if await _leave_fire(friend):
		return
	await _ai_douse(friend)
	if friend.actions <= 0 or friend.hp <= 0 or state == State.OVER:
		return
	var danger := _danger_for(friend)
	var routes := grid.routes_to(player.cell)
	var boxed := _boxed_in()
	if routes.get(friend.cell, 99.0) <= 2.0 and not danger.has(friend.cell) and not boxed:
		return
	var reach := grid.flood(friend.cell, friend.move_range * friend.actions * _pace())
	var best := friend.cell
	var best_score := INF
	for c: Vector3i in reach["cost"]:
		var score: float = absf(routes.get(c, 99.0) - 1.5) + 0.02 * reach["cost"][c] + (100.0 if danger.has(c) else 0.0) + (2.0 if c.z == 0 and _is_exit(c) and not _looted else 0.0)
		if boxed and _boxed_in(friend, c):
			score = 60.0 - minf(routes.get(c, 0.0), 40.0) + (100.0 if danger.has(c) else 0.0)   # tie yhä tukossa: niin kauas kuin pääsee
		if score < best_score:
			best = c
			best_score = score
	var path := Grid.path_to(reach, best)
	if not path.is_empty():
		await _move_unit(friend, path, friend.actions)


## Ruudut, joissa räjähtää tai palaa pian. Vihollisen virittämää lankaa ei huomaa.
func _danger_for(unit: Unit) -> Dictionary:
	_mind_fire(unit)
	var danger := {}
	if rng.randf() < float(unit.data.get("flee_tnt_chance", 1.0)):
		for tnt in tnt_list:
			if not tnt["wire"]:
				for c in Combat.blast_cells(grid, tnt["cell"], tnt["kind"]):
					danger[c] = true
	danger.merge(fires)
	danger.merge(_fire_map()["front"])
	if unit.burning > 0:   # palava ei jää omiensa viereen
		for other: Unit in friends + [player] if unit.side == 0 else enemies:
			if other != unit and other.hp > 0:
				for d: Vector3i in Grid.DIRS:
					danger[other.cell + d] = true
	if unit.side == 0:
		for c in _wire_cells():
			danger[c] = true
	return danger


## Kiikarin välähdys sumussa kertoo suunnan ennen seuraavaa laukausta.
func _glint(unit: Unit) -> void:
	if _seen(unit) or Combat.distance(unit.cell, player.cell) > EnemyAI.sight(unit, unit.cell) + 2:
		return
	var way := Combat.plan(unit.cell - player.cell)
	var names := [Lang.t("idässä"), "kaakossa", Lang.t("etelässä"), "lounaassa", Lang.t("lännessä"), "luoteessa", "pohjoisessa", "koillisessa"]
	_hud.add_log(Lang.f("Kiikari välähtää %s", names[posmod(roundi(way.angle() / (PI / 4.0)), 8)]))
	_effects.text(player.position + Vector3(way.x, 0, way.y).normalized() * 6.0 + Vector3(0, 1.5, 0), Lang.t("* välähdys *"), Color("fff0a0"))


## Toveri, jolla on kaksi erilaista asetta, ottaa tilanteeseen paremman.
func _best_gun_first(unit: Unit, target: Unit) -> void:
	var all := unit.weapons.duplicate()
	var best: Array = all
	var score := EnemyAI.shot_value(grid, unit, unit.cell, target.cell) if unit.ammo[all[0]] > 0 else 0.0
	for i in range(1, all.size()):
		var order := all.duplicate()
		order.push_front(order.pop_at(i))
		unit.weapons = order
		var value := EnemyAI.shot_value(grid, unit, unit.cell, target.cell) if unit.ammo[order[0]] > 0 else 0.0
		if value > score + 0.05:
			best = order
			score = value
	unit.weapons = best


## Vihollisella on 40-100 % enimmäismäärästä panoksia (kohta 177). Arvotaan omilla nopilla hänen ensimmäisellä vuorollaan.
func _ration(unit: Unit) -> void:
	if unit.side != 1 or unit.rationed:
		return
	unit.rationed = true
	var part: Array = Rules.section("campaign")["foe_rounds"]
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([map_seed, "panokset", enemies.find(unit)])
	var share := dice.randf_range(float(part[0]), float(part[1]))
	for kind: String in unit.rounds:
		var most := int(Rules.section("rounds")[kind]["max"])
		unit.rounds[kind] = maxi(0, unit.rounds[kind] - roundi(most * (1.0 - share)))


## Panokset loppuivat: toinen ase käteen tai kohti lähitaistelua. Palauttaa false, jos kumpikaan ei onnistu.
func _run_dry(unit: Unit, aim: Vector3i) -> bool:
	if unit.arms() == 0:
		return false
	for i in range(1, unit.weapons.size()):
		if unit.ammo[unit.weapons[i]] > 0 or unit.can_reload(unit.weapons[i]):
			unit.weapons.push_front(unit.weapons.pop_at(i))
			unit.hold(unit.weapons[0])
			return true
	if unit.prone:
		unit.actions -= 1
		unit.set_prone(false)
		return true
	var path := _path_towards(unit, aim, unit.move_range)
	if path.is_empty():
		return false
	_say(unit, Lang.t("panokset loppuivat"), Lang.t("Panokset loppu!"), Color("ffd890"))
	await _move_unit(unit, path, 1)
	return true


## Tekoälyn vuoro. Sama koodi ohjaa vihollisia ja tovereita.
func _run_unit(unit: Unit) -> void:
	_mind_fire(unit)
	_ration(unit)
	if _sits_out(unit):
		await _beat(unit, 0.5)
		return
	var healed := unit.start_turn(_foes_left())
	unit.revealed = turn_number < unit.shown_until
	unit.watch = {}
	if unit.ambushed:
		unit.shots_left = 0
	if healed > 0 and _seen(unit):
		_effects.text(unit.position, Lang.f("+%d HP", healed), Color("8fe070"))
	if await _leave_fire(unit):
		return
	await _ai_douse(unit)
	if unit.actions <= 0 or unit.hp <= 0 or state == State.OVER:
		return
	if unit == _runner:
		if _bell_works():
			await _run_to_bell(unit)
			return
		_runner = null
	if unit.unit_id in ["nemesis", "named"] and unit.hp < unit.max_hp * float(Rules.section("nemesis")["escape_hp"]):
		if await _slip_away(unit):
			return
	var asked := not unit.bolting and not unit.retreat_shown and not unit.cloth_asked and unit.side == 1 and EnemyAI.is_retreating(unit)
	unit.cloth_asked = unit.cloth_asked or asked
	if asked and _may_bolt(unit):
		unit.retreat_shown = true
		unit.wave_cloth()
		if unit.aiming != null:
			_stop_aiming(unit)
		if not mission.is_empty():
			Campaign.meet("liina")
		_say(unit, Lang.t("luovuttaa ja pakenee"), Lang.t("Pakenee!"), Color("ffffff"))
		await _beat(unit, 0.6)
	if unit.bolting:
		await _bolt(unit)
		return
	if unit.ambushed:
		await _take_shock(unit)
		return
	var remembers := unit.side == 1 and _smart(unit, "memory")
	if remembers:
		_look(unit)
	if await _withdraw(unit):
		return
	var target := _pick_target(unit)
	if target == null and remembers and await _hunt(unit):
		target = _pick_target(unit)
	if target == null:
		unit.idle_turns += 1
		return
	if not unit.pal.is_empty() and unit.pal["gun"] != "":
		_best_gun_first(unit, target)
	var gun: String = unit.weapons[0]
	unit.hold(gun)
	if _seen(unit):
		_rig.focus(unit.position)
	await _beat(unit, 0.5)
	if unit.aiming != null:
		var ready := unit.aiming as Unit
		_stop_aiming(unit)
		if ready.hp > 0 and unit.ammo[gun] > 0 and EnemyAI.shot_value(grid, unit, unit.cell, ready.cell) > 0.0:
			unit.actions = 0
			await _fire_gun(unit, ready, gun)
			unit.idle_turns = 0
			return
	var danger := _danger_for(unit)
	var moved := false
	var fired := false
	var aim := _aim_at(unit, target)
	if _shies(unit) and not unit.retreat_shown and (not _smart(unit, "retreat") or EnemyAI.can_hide(grid, unit, _eyes(unit, aim), danger)):
		unit.retreat_shown = true
		_say(unit, Lang.t("perääntyy"), Lang.t("Perääntyy!"), Color("ffd890"))
	if unit.prone and not _under_rock(unit) and (unit.prone_turns >= int(Rules.section("ai")["prone_turns"]) or danger.has(unit.cell)):
		unit.actions -= 1
		unit.set_prone(false)
		_say(unit, Lang.t("nousee ylös"))
		await _beat(unit, 0.4)
	while unit.actions > 0 and unit.hp > 0 and state != State.OVER:
		if remembers:
			_look(unit)
		if target.hp <= 0 or (remembers and not unit.known.has(target)):
			target = _pick_target(unit)
			if target == null and remembers and await _hunt(unit):
				target = _pick_target(unit)
			if target == null:
				break
		aim = _aim_at(unit, target)
		var eyes := _eyes(unit, aim)
		var spotted := _spies(unit, target.cell)
		var fleeing := _shies(unit)
		if fleeing and _smart(unit, "retreat"):
			fleeing = EnemyAI.can_hide(grid, unit, eyes, danger)
		if unit.data.get("medic", false) and await _ai_medic(unit, danger):
			continue
		var value := EnemyAI.shot_value(grid, unit, unit.cell, target.cell)
		if unit.side == 0 and Rules.weapon(gun).has("cone_deg") and Combat.in_cone(grid, unit.cell, target.cell, player.cell, unit.stats(gun)):
			value = 0.0   # toveri ei ammu haulikolla pelaajan yli
		if unit.shots_left > 0 and not unit.prone and Combat.can_strike(grid, unit.cell, target.cell) and _prefers_melee(unit, gun, target):
			fired = true
			unit.shots_left -= 1
			unit.actions = unit.actions - 1 if unit.shots_left > 0 else 0
			await _strike(unit, target, unit.best_melee())
			await _beat(unit, 0.25)
			continue
		if unit.stat("hands") > 0.0 and not unit.hands_used and target.hp < target.max_hp * float(Rules.section("social")["hands_hp"]) \
				and Combat.distance(unit.cell, target.cell) <= int(Rules.section("social")["hands_range"]) and Combat.can_see(grid, unit.cell, target.cell):
			unit.hands_used = true
			unit.actions -= 1
			target.stunned += 1
			_say(unit, Lang.f("huutaa: kädet ylös! %s menettää toiminnon", target.display_name), Lang.t("Kädet ylös!"), Color("ffd040"))
			await _beat(unit, 0.6)
			continue
		if unit.stat("duel") > 0.0 and not unit.duel_used and unit.shots_left > 0 and not _shies(unit) and not Rules.weapon(gun).has("cone_deg") \
				and Combat.can_see(grid, unit.cell, target.cell) and Combat.cover_for(grid, target.cell, unit.cell) != null:
			_begin_duel(unit, target, turn_number + (1 if unit.side == 0 else 2))
			value = EnemyAI.shot_value(grid, unit, unit.cell, target.cell)
		if _ai_treat(unit, value):
			await _beat(unit, 0.6)
			continue
		if unit.count("smoke") > 0 and _shies(unit) and Combat.can_see(grid, unit.cell, target.cell):
			unit.actions -= 1
			await _throw_item(unit, unit.cell, "smoke")
			await _beat(unit, 0.3)
			continue
		if unit.data.get("rush", false) and unit.count("smoke") > 0 and not grid.smoke.has(unit.cell) and Combat.distance(unit.cell, target.cell) > 3 \
				and Combat.can_see(grid, unit.cell, target.cell) and rng.randf() < 0.6:
			unit.actions -= 1
			await _throw_item(unit, unit.cell, "smoke")
			continue
		var bomb := _ai_bomb(unit)
		if bomb != "" and _ai_wants_tnt(unit, target, value, danger, bomb):
			unit.actions -= 1
			await _throw_item(unit, target.cell, bomb, Combat.roll(rng, Rules.section("ai")["foe_fuse"]))
			for c in Combat.blast_cells(grid, target.cell, bomb):
				danger[c] = true
			await _beat(unit, 0.3)
			continue
		if unit.shots_left > 0 and value <= 0.0 and unit.ammo[gun] > 0 and unit.count("slug") > 0 and Rules.has_tag(gun, "shotgun") and not danger.has(unit.cell) and EnemyAI.sees(unit, unit.cell, target.cell) \
				and Combat.distance(unit.cell, target.cell) <= int(Rules.weapon("slug")["optimal_range"]) and Combat.can_see(grid, unit.cell, target.cell):
			fired = true
			unit.actions = unit.actions - 1 if unit.shots_left > 1 else 0
			await _shoot(unit, gun, "slug", target, 0)
			continue
		if unit.ammo[gun] == 0 and not unit.can_reload(gun) and not fleeing:
			if not await _run_dry(unit, aim):
				break
			gun = unit.weapons[0]
			await _beat(unit, 0.25)
			continue
		if unit.ammo[gun] == 0 and unit.can_reload(gun) and unit.quick.get(gun, 0) == 0 and unit.actions >= 2 and not moved and not unit.prone and _smart(unit, "reload"):
			var shelter := EnemyAI.hide_path(grid, unit, eyes, danger)   # tyhjän aseen kanssa ensin suojaan
			if not shelter.is_empty():
				await _move_unit(unit, shelter, 1)
				moved = true
				await _beat(unit, 0.25)
				continue
		var unseen := value <= 0.0 and not spotted and not fleeing and _smart(unit, "reload")
		if unit.can_reload(gun) and (unit.ammo[gun] == 0 or unseen and unit.ammo[gun] < unit.capacity(gun) and (moved or unit.ammo[gun] * 2 <= unit.capacity(gun))):
			if unit.quick.get(gun, 0) > 0:
				unit.quick[gun] -= 1
			else:
				unit.actions -= 1
			unit.reload(gun)
			_sounds.play("reload", unit.position)
			_say(unit, Lang.t("lataa aseen"), Lang.t("Lataa"))
			await _beat(unit, 0.6)
			continue
		var can_shoot: bool = unit.shots_left > 0 and unit.ammo[gun] > 0 and value > 0.0 and unit.fired.get(gun, 0) < int(Rules.weapon(gun).get("max_shots", 99))
		if can_shoot and Rules.weapon(gun).get("actions", 1) > 1 and not danger.has(unit.cell):
			# Norsupyssyllä tähdätään näkyvästi vuoro ennen laukausta.
			unit.actions = 0
			_start_aiming(unit, target)
			await _beat(unit, 0.6)
			fired = true
			break
		if can_shoot and unit.data.has("relocate") and not danger.has(unit.cell):
			# Laukaus ja heti uusi paikka.
			fired = true
			unit.actions -= 1
			await _ai_shoot(unit, gun, target)
			var perch: Array[Vector3i] = []
			if state != State.OVER and unit.hp > 0 and not unit.prone:
				perch = EnemyAI.new_perch(grid, unit, target.cell, danger)
			if not perch.is_empty():
				await _move_unit(unit, perch, unit.actions)
			_glint(unit)
			break
		if can_shoot and not moved and unit.actions >= 2 and unit.shots_left == 1 and not unit.prone and value >= float(Rules.section("ai")["step_min"]) \
				and not unit.data.get("rush", false) and _smart(unit, "step") and not EnemyAI.hide_path(grid, unit, eyes, danger).is_empty():
			# Ammu ja siirry: laukaus ensin, sitten suojaan.
			fired = true
			unit.actions -= 1
			await _ai_shoot(unit, gun, target)
			if state != State.OVER and unit.hp > 0 and unit.actions > 0:
				var away := EnemyAI.hide_path(grid, unit, eyes, danger)   # laukaus on voinut rikkoa suojan
				if not away.is_empty():
					await _move_unit(unit, away, unit.actions)
			unit.actions = 0
			break
		var breaks: bool = not can_shoot and unit.shots_left > 0 and spotted and not fleeing and not _shies(unit) and Rules.weapon(gun).has("cone_deg")
		var path: Array[Vector3i] = []
		if not (moved and can_shoot) and (not unit.prone or _under_rock(unit)) and not (can_shoot and not fleeing and _shies(unit)):
			var mind := {"flee": fleeing, "hide": fleeing and _smart(unit, "retreat"), "careful": not spotted and _smart(unit, "careful"), "breach": breaks}
			if _smart(unit, "danger"):
				mind["eyes"] = eyes
				mind["watched"] = _watched_by(unit)
			path = EnemyAI.best_path(grid, unit, aim, danger, mind)
		if breaks and not danger.has(unit.cell) and (moved or unit.actions < 2 or path.is_empty() or not _hits_from(unit, path[-1], target)) and await _ai_breach(unit, gun, target):
			fired = true
			await _beat(unit, 0.25)
			continue
		if moved and not can_shoot and _ai_wants_watch(unit, gun, aim):
			unit.actions = 0
			unit.watch = {"weapon": gun, "aim": aim, "seen": {}}
			unit.face(aim)
			_say(unit, Lang.t("vartioi aluetta"), Lang.t("Vartio"), Color("ff9a40"))
			await _beat(unit, 0.5)
			break
		if not path.is_empty():
			if _in_sight(path[-1]):
				_rig.focus(Unit.cell_to_world(path[-1]))
			# Suojaan perääntyvä voi käyttää koko vuoron matkan.
			await _move_unit(unit, path, unit.actions if fleeing and not grid.flood(unit.cell, unit.move_range)["cost"].has(path[-1]) else 1)
			_mind_fire(unit)
			moved = true
		elif can_shoot:
			fired = true
			# Laukaus päättää vihollisen vuoron, mutta pomo voi ampua kahdesti.
			unit.actions = unit.actions - 1 if unit.shots_left > 1 else 0
			await _ai_shoot(unit, gun, target)
		elif _ai_wants_prone(unit, aim):
			unit.actions -= 1
			unit.set_prone(true)
			_say(unit, Lang.t("menee maihin"))
			await _beat(unit, 0.4)
		elif unit.stat("dual") > 0.0 and unit.weapons.any(func(id: String) -> bool: return unit.ammo[id] == 0 and unit.can_reload(id)):
			# Kahden aseen toinen puoli ladataan toiminnolla, kuten pelaajallakin.
			unit.actions -= 1
			for id: String in unit.weapons:
				if unit.ammo[id] == 0 and unit.can_reload(id):
					unit.reload(id)
					_sounds.play("reload", unit.position)
					break
			_say(unit, Lang.t("lataa toisen aseen"), Lang.t("Lataa"))
			await _beat(unit, 0.6)
		else:
			break
		await _beat(unit, 0.25)
	unit.prone_turns = unit.prone_turns + 1 if unit.prone else 0
	unit.idle_turns = 0 if fired else unit.idle_turns + 1
	if state != State.OVER and unit.hp > 0 and target != null and unit.watch.is_empty() and unit.pose == "":
		unit.face(_aim_at(unit, target))


# --- Perääntyminen (kohta 122) ---

## Pomot, nimetyt, etsityt ja junan viholliset perääntyvät vain lähimpään suojaan, kuten ennen.
func _stands_firm(unit: Unit) -> bool:
	return not _smart(unit, "retreat") or (unit.side == 1 and (_train != null or unit in [_boss, _named, _wanted] or unit.data.get("boss", false) or unit.unit_id in ["nemesis", "named"] or _group() == "prologue"))


func _can_mend(unit: Unit) -> bool:
	return unit.bandages > 0 or (unit.kits > 0 and not Rules.curable(unit.injuries).is_empty()) or unit.stat("regen") > 0.0


## Viholliset eivät peräänny, kun heitä on vähän jäljellä, ja kukin vain kerran. Toveri niin usein kuin voi parantaa itseään.
func _may_withdraw(unit: Unit) -> bool:
	if unit.side == 1:
		return (unit.flights == 0 or unit.flight > 0) and enemies.filter(func(e: Unit) -> bool: return e.hp > 0).size() + _waiting.size() > int(Rules.section("ai")["flight"]["least_foes"])
	return unit.flight > 0 or unit.flights == 0 or (_can_mend(unit) and unit.hp < unit.flight_hp)


## Haluaako hahmo pois: varoo, hoitaa itseään ja puolustautuu suojasta, jos ei pääse perääntymään.
func _shies(unit: Unit) -> bool:
	return EnemyAI.is_retreating(unit) and (_stands_firm(unit) or _may_withdraw(unit))


## Perääntyvän vuoro. Palauttaa false, jos hahmo taistelee tällä vuorolla tavalliseen tapaan.
func _withdraw(unit: Unit) -> bool:
	if _stands_firm(unit) or unit.aiming != null:
		return false
	var rules: Dictionary = Rules.section("ai")["flight"]
	if not EnemyAI.is_wounded(unit) or not _may_withdraw(unit):
		_end_flight(unit)
		return false
	var seen: Array = _foes(unit).filter(func(f: Unit) -> bool: return f.hp > 0 and _spies(unit, f.cell))
	for foe: Unit in unit.known:
		unit.flight_eyes[foe] = unit.known[foe]["cell"]
	for foe: Unit in seen:
		unit.flight_eyes[foe] = foe.cell
	for foe: Variant in unit.flight_eyes.keys():
		if not is_instance_valid(foe) or foe.hp <= 0:
			unit.flight_eyes.erase(foe)
	var eyes: Array = unit.flight_eyes.values()
	if unit.flight == 2:
		unit.flight_turns += 1
	if unit.flight > 0 and (eyes.is_empty() or unit.flight_turns >= int(rules["wait"]) or (unit.flight == 2 and not seen.is_empty())):
		_end_flight(unit)
		return false
	if eyes.is_empty():
		return false
	var danger := _danger_for(unit)
	if not EnemyAI.is_away(grid, unit.cell, eyes):
		var close := seen.any(func(f: Unit) -> bool: return Combat.is_adjacent(unit.cell, f.cell))
		if close or EnemyAI.flee_path(grid, unit, eyes, danger, maxi(1, unit.actions), _pull_of(unit, eyes)).is_empty():
			unit.flight_turns += int(unit.flight > 0)
			return false
		if unit.flight == 0:
			unit.flight = 1
			unit.flights += 1
			unit.flight_turns = 0
			unit.retreat_shown = true
			_say(unit, Lang.t("perääntyy"), Lang.t("Perääntyy!"), Color("ffd890"))
		unit.flight = 1
		if _seen(unit):
			_rig.focus(unit.position)
		await _beat(unit, 0.5)
		if unit.prone and unit.actions > 0 and not _under_rock(unit):
			unit.actions -= 1
			_stand_up(unit)
			await _beat(unit, 0.4)
		if unit.count("smoke") > 0 and unit.actions >= 2 and not seen.is_empty() and not grid.smoke.has(unit.cell):
			unit.actions -= 1
			await _throw_item(unit, unit.cell, "smoke")
			await _beat(unit, 0.3)
		if await _flee_and_shoot(unit, eyes, danger, seen):
			return true
		if unit.actions > 0 and unit.hp > 0 and state != State.OVER:
			var path := EnemyAI.flee_path(grid, unit, eyes, danger, unit.actions, _pull_of(unit, eyes))
			if not path.is_empty():
				await _move_unit(unit, path, 1 if grid.flood(unit.cell, unit.move_range)["cost"].has(path[-1]) else unit.actions)
	elif unit.flight == 0:
		return false   # haavoittunut, mutta jo kaukana: ei tarvitse lähteä mihinkään
	if unit.hp <= 0 or state == State.OVER:
		return true
	if EnemyAI.is_away(grid, unit.cell, eyes):
		unit.flight = 2
		await _recover(unit)
	return true


## Vihollinen hakeutuu omiensa luo, toveri pelaajan taakse.
func _pull_of(unit: Unit, eyes: Array) -> Callable:
	if unit.side == 0:
		var front := EnemyAI.gap(player.cell, eyes)
		return func(c: Vector3i) -> float: return (8.0 if EnemyAI.gap(c, eyes) > front else 0.0) - 0.8 * minf(Combat.plan(c - player.cell).length(), 20.0)
	var mates: Array = enemies.filter(func(e: Unit) -> bool: return e != unit and e.hp > 0 and e.flight == 0 and not e.bolting).map(func(e: Unit) -> Vector3i: return e.cell)
	return func(c: Vector3i) -> float: return 0.0 if mates.is_empty() else -0.8 * minf(EnemyAI.gap(c, mates), 20.0)


## Pysähtyy matkalla kauempana olevaan suojaan ja ampuu sieltä. Näin perässä ei voi juosta avoimella.
func _flee_and_shoot(unit: Unit, eyes: Array, danger: Dictionary, seen: Array) -> bool:
	var gun: String = unit.weapons[0]
	if unit.actions < 2 or unit.shots_left <= 0 or unit.ammo[gun] <= 0 or unit.prone or int(Rules.weapon(gun).get("actions", 1)) > 1:
		return false
	var path := EnemyAI.flee_cover(grid, unit, eyes, danger, seen.map(func(f: Unit) -> Vector3i: return f.cell))
	if path.is_empty():
		return false
	await _move_unit(unit, path, 1)
	if unit.hp <= 0 or state == State.OVER:
		return true
	var target := _pick_target(unit)
	if unit.actions <= 0 or target == null or EnemyAI.shot_value(grid, unit, unit.cell, target.cell) <= 0.0 \
			or (unit.side == 0 and Rules.weapon(gun).has("cone_deg") and Combat.in_cone(grid, unit.cell, target.cell, player.cell, unit.stats(gun))):
		return false
	unit.hold(gun)
	await _beat(unit, 0.25)
	unit.actions = 0
	await _ai_shoot(unit, gun, target)
	return true


## Turvassa: sitoo haavansa ja lataa.
func _recover(unit: Unit) -> void:
	while unit.actions > 0:
		if _ai_treat(unit, 0.0):
			await _beat(unit, 0.6)
			continue
		var empty: Array = unit.weapons.filter(func(gun: String) -> bool: return unit.can_reload(gun))
		if empty.is_empty():
			return
		unit.actions -= 1
		unit.reload(empty[0])
		_sounds.play("reload", unit.position)
		_say(unit, Lang.t("lataa aseen"), Lang.t("Lataa"))
		await _beat(unit, 0.6)


func _end_flight(unit: Unit) -> void:
	if unit.flight == 0:
		return
	unit.flight = 0
	unit.flight_eyes = {}
	unit.flight_hp = unit.hp
	unit.idle_turns = 0


## Vastustajien ruudut, joista hahmo tietää olevansa vaarassa. Ilman koko vaaran arviota vain kohde.
func _eyes(unit: Unit, aim: Vector3i) -> Array:
	var out: Array = [aim]
	if _smart(unit, "danger"):
		for foe in _foes(unit):
			if foe.hp > 0 and not foe.cell in out and _spies(unit, foe.cell):
				out.append(foe.cell)
	return out


## Nähtyjen vastustajien overwatch-alueet.
func _watched_by(unit: Unit) -> Dictionary:
	var out := {}
	for foe in _foes(unit):
		if foe.hp > 0 and not foe.watch.is_empty() and _spies(unit, foe.cell):
			out.merge(_watch_tiles(foe.watch["weapon"], foe.watch["aim"], foe))
	return out


## Voiko kohdetta vahingoittaa ruudusta c: laukaus tai rynnäköijän isku.
func _hits_from(unit: Unit, c: Vector3i, target: Unit) -> bool:
	return EnemyAI.shot_value(grid, unit, c, target.cell) > 0.0 or (unit.data.get("rush", false) and Combat.can_strike(grid, c, target.cell))


## Haulikko ampuu kohteen korkean suojan rikki, kun häneen ei osu (kohta 166). Palauttaa true, jos ampui.
func _ai_breach(unit: Unit, gun: String, target: Unit) -> bool:
	var stats := unit.stats(gun)
	var cover := EnemyAI.breach(grid, unit, unit.cell, target.cell, stats)
	if cover == null or unit.ammo[gun] <= 0 or (unit.side == 0 and Combat.in_cone(grid, unit.cell, cover.cell, player.cell, stats)):
		return false
	unit.actions = unit.actions - 1 if unit.shots_left > 1 else 0
	_say(unit, Lang.t("ampuu suojaa"))
	await _fire_shotgun(unit, gun, cover.cell, mini(2, unit.ammo[gun]), _cone_targets(unit, gun, cover.cell))
	return true


## Paras tapa ampua: kaksi asetta tai Fanhammer, jos niistä on enemmän hyötyä.
func _ai_shoot(unit: Unit, gun: String, target: Unit) -> void:
	if Rules.weapon(gun).has("cone_deg"):
		var both: bool = unit.ammo[gun] >= 2 and unit.stat("shock") > 0.0
		await _fire_shotgun(unit, gun, target.cell, 2 if both else 1, _cone_targets(unit, gun, target.cell))
		if unit.stat("slamfire") > 0.0 and not unit.slammed and unit.ammo[gun] > 0 and target.hp > 0 and unit.hp > 0 and state != State.OVER and EnemyAI.shot_value(grid, unit, unit.cell, target.cell) > 0.0:
			unit.slammed = true
			unit.shots_left += 1
			await _fire_shotgun(unit, gun, target.cell, 1, _cone_targets(unit, gun, target.cell))
		return
	var best := _hit_info(unit, target, gun, false, "", 0)["chance"] as float
	var how := ""
	if unit.stat("fan") > 0.0 and Rules.has_tag(gun, "revolver") and unit.ammo[gun] >= 3:
		var total := 0.0
		for penalty: float in Rules.section("techniques")["fan"]:
			total += _hit_info(unit, target, gun, false, "fan", int(penalty))["chance"]
		if total > best:
			best = total
			how = "fan"
	var other := _partner(gun, unit)
	if other != "":
		var extra := int(Rules.section("techniques")["dual"])
		var total: float = _hit_info(unit, target, gun, false, "", extra)["chance"] + _hit_info(unit, target, other, false, "", extra)["chance"]
		if total > best:
			how = "dual"
	await _shoot(unit, gun, how, target, int(Rules.section("techniques")["dual"]) if how == "dual" else 0)


func _cone_targets(shooter: Unit, gun: String, aim: Vector3i) -> Array:
	var stats := shooter.stats(gun)
	return _foes(shooter).filter(func(foe: Unit) -> bool: return Combat.in_cone(grid, shooter.cell, aim, foe.cell, stats))


## Side tai leikkaussarja, kun kukaan ei ole ampumalinjalla. Palauttaa true, jos hoiti.
func _ai_treat(unit: Unit, value: float) -> bool:
	if value > 0.0 and not _shies(unit):
		return false
	if unit.kits > 0 and unit.actions >= int(Rules.section("abilities")["kit_actions"]) and not Rules.curable(unit.injuries).is_empty():
		unit.kits -= 1
		unit.actions -= int(Rules.section("abilities")["kit_actions"])
		unit.scars.append(Rules.curable(unit.injuries)[0])
		unit.injuries.erase(unit.scars[-1])
		unit.healed += 1
		unit.refresh_stats()
		unit.heal(Campaign.kit_heal(unit.max_hp, unit.effects, unit.injuries))
		_stop_wound(unit)
		_say(unit, Lang.t("hoitaa vammansa"), Lang.t("Lääkärinlaukku"), Color("8fe070"))
		return true
	if unit.bandages > 0 and unit.hp < unit.max_hp * float(Rules.section("ai")["heal_below"]):
		unit.bandages -= 1
		unit.actions -= 1
		var amount := unit.bandage_heal(unit)
		unit.heal(amount)
		unit.wound = 0
		_say(unit, Lang.t("sitoo haavansa"), Lang.f("+%d HP", amount), Color("8fe070"))
		return true
	return false


## Puoskari hoitaa viereistä toveria tai menee haavoittuneen luo. Palauttaa true, jos toiminto kului.
func _ai_medic(unit: Unit, danger: Dictionary) -> bool:
	if unit.bandages <= 0 or unit.prone:
		return false
	var hurt: Array = (enemies if unit.side == 1 else friends).filter(func(o: Unit) -> bool: return o != unit and o.hp > 0 and o.max_hp - o.hp >= o.bandage_heal(unit) - 5)
	hurt.sort_custom(func(a: Unit, b: Unit) -> bool: return a.hp < b.hp)
	for other: Unit in hurt:
		if _beside(unit.cell, other.cell):
			unit.bandages -= 1
			unit.actions -= 1
			unit.face(other.cell)
			var amount := other.bandage_heal(unit)
			other.heal(amount)
			other.wound = 0
			if _seen(other):
				_effects.text(other.position, Lang.f("+%d HP", amount), Color("8fe070"))
			_say(unit, Lang.f("hoitaa: %s +%d HP", [other.display_name, amount]))
			await _beat(unit, 0.6)
			return true
	if hurt.is_empty() or unit.actions < 2:
		return false
	var reach := grid.flood(unit.cell, unit.move_range)
	for other: Unit in hurt:
		var best := NO_CELL
		for d: Vector3i in Grid.DIRS:
			var c := other.cell + d
			if reach["cost"].has(c) and c != unit.cell and not danger.has(c) and (best == NO_CELL or reach["cost"][c] < reach["cost"][best]):
				best = c
		if best != NO_CELL:
			_say(unit, Lang.t("kiirehtii hoitamaan toveria"))
			await _move_unit(unit, Grid.path_to(reach, best), 1)
			return true
	return false


static func _beside(a: Vector3i, b: Vector3i) -> bool:
	return a.z == b.z and Combat.plan(a - b).length() < 1.5


## Dynamiitti ajaa liikkeelle kohteen, johon on vaikea osua.
static func _ai_bomb(unit: Unit) -> String:
	for id: String in ["fire", "nail", "tnt"]:
		if unit.count(id) > 0:
			return id
	return ""


## Heittokäsi pidentää kaikkien heitettävien kantamaa. Heittokoukku ei ole heitettävä vaan kiipeilyväline.
static func _throw_range(unit: Unit, id: String) -> int:
	return int(Rules.weapon(id)["throw_range"]) + int(unit.stat("throw"))


func _ai_wants_tnt(unit: Unit, target: Unit, value: float, danger: Dictionary, bomb := "tnt") -> bool:
	if danger.has(target.cell) or tnt_list.any(func(tnt: Dictionary) -> bool: return Combat.distance(tnt["cell"], target.cell) <= 1):
		return false
	if Combat.distance(unit.cell, target.cell) > _throw_range(unit, bomb) or not Combat.can_see(grid, unit.cell, target.cell):
		return false
	for c in Combat.blast_cells(grid, target.cell, bomb):
		if grid.units.has(c) and grid.units[c].side == unit.side:
			return false
	var cover := Combat.cover_for(grid, target.cell, unit.cell)
	var hiding: bool = target.prone or (cover != null and cover.level == Prop.Level.FULL)
	return hiding or value < float(Rules.section("ai")["throw_if_worse"]) or rng.randf() < float(Rules.section("ai")["throw_chance"])


func _ai_wants_watch(unit: Unit, gun: String, aim: Vector3i) -> bool:
	return unit.stat("overwatch") > 0.0 and unit.ammo[gun] > 0 and not unit.prone \
			and Combat.distance(unit.cell, aim) <= Combat.optimal_range(gun, unit.cell, unit.stats(gun)) + 4 and rng.randf() < float(Rules.section("ai")["watch_chance"])


func _ai_wants_prone(unit: Unit, aim: Vector3i) -> bool:
	return unit.stat("prone") > 0.0 and not unit.prone and unit.prone_turns == 0 and Combat.distance(unit.cell, aim) > int(Rules.section("abilities")["prone_near"]) \
			and (_shies(unit) or EnemyAI.sheltered(grid, unit.cell))


func _start_aiming(unit: Unit, target: Unit) -> void:
	unit.aiming = target
	unit.face(target.cell)
	_say(unit, Lang.t("tähtää norsupyssyllä!"), Lang.t("Tähtää!"), Color("ff5040"))
	var from := unit.muzzle()
	var to := target.position + Vector3(0, target.aim_height(), 0)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.03, 0.03, from.distance_to(to))
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("ff3020")
	mesh.material = material
	var line := MeshInstance3D.new()
	line.mesh = mesh
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line)
	line.look_at_from_position((from + to) / 2.0, to)
	unit.aim_line = line


func _stop_aiming(unit: Unit) -> void:
	unit.aiming = null
	if unit.aim_line != null:
		unit.aim_line.queue_free()
		unit.aim_line = null


## Yksi laukaus tai räjähdys osuu ensin kaikkiin kohteisiin, ja vasta sitten ratkaistaan taistelun loppu.
func _begin_batch() -> void:
	_batch += 1


func _end_batch() -> void:
	_batch -= 1
	if _batch == 0 and _check_due:
		_check_due = false
		_check_over()
		_last_kill = null


func _check_over() -> void:
	if state == State.OVER:
		return
	if _batch > 0:
		_check_due = true
		return
	if player.hp <= 0:
		_finish("death")
		return
	if _fell_off:
		_finish("fail")
		return
	if _cut_off:
		_cut_off = false
		if _stranded():
			_fail_title = "Reitti katkesi"
			_finish("fail")
			return
	if _done:
		return   # suoritettua tehtävää ei voi enää menettää kohteen tai vangin takia
	if not _marks.is_empty() and not _looted and _marks.all(func(c: Vector3i) -> bool: return not grid.props.has(c)):
		_looted = true
		_hud.add_log(Lang.t("Kohde on tuhottu, palaa lähtöpaikalle"))
	var won := false
	match _group():
		"fetch", "destroy", "capture": won = _looted and _is_exit(player.cell)
		"rescue":
			if _prisoner.hp <= 0:
				_finish("fail")
				return
			won = _looted and _is_exit(player.cell) and Combat.distance(_prisoner.cell, player.cell) <= int(Rules.section("missions")["escort_range"])
		"boss": won = _boss == null or _boss.hp <= 0
		"message": won = _is_exit(player.cell, _target)
		"passage": won = _way_open() and player.cell.z == 0 and Combat.plan(player.cell - _target).length() < 1.5
		"prologue": won = _lesson()
		"defend":
			if _ward.hp <= 0:
				_finish("fail")
				return
			won = enemies.is_empty() or turn_number > int(Rules.section("missions")["defend_turns"])
		_: won = enemies.is_empty() and _waiting.is_empty()
	if not won:
		return
	if mission.is_empty() or _group() == "prologue":
		_finish("win")
		return
	_done = true
	_effects.text(player.position + Vector3(0, 0.8, 0), Lang.t("Tehtävä suoritettu"), Color("ffd040"))
	_hud.add_log(Lang.t("Tehtävä suoritettu"))
	_hud.show_buttons({"return": "Seuraavaan osaan" if mission.has("next") else "Palaa kaupunkiin"}, {"return": state == State.PLAYER})
	_exit_overlay.show_tiles({})
	if _last_kill != null and DisplayServer.get_name() != "headless":
		_film(_last_kill)


## Luolan suuaukko on tukossa, kunnes kivet on räjäytetty.
func _way_open() -> bool:
	return not grid.props.has(_map.get("mouth", NO_CELL))


## Onko kentällä vielä vihollisia, tai onko niitä tulossa?
func _foes_left() -> bool:
	return not enemies.is_empty() or not _waiting.is_empty()


func _goal() -> String:
	return task.get("objective", "kill")


func _group() -> String:
	return Rules.section("objectives")[_goal()]["group"]


## outcome: "win", "flee" tai "death"
func _finish(outcome: String) -> void:
	_begin_busy(State.OVER)
	if outcome == "death":
		if _death["killer"] == "":
			_note_death()
	_hud.show_turn(_end_title(outcome), PLAYER_COLOR if outcome == "win" else ENEMY_COLOR)
	if _group() == "prologue":
		_epilogue()
	elif mission.is_empty() and practice.has("daily"):
		var line := func() -> String: return Daily.line(practice["daily"], outcome, turn_number, _kills, player.hp, player.max_hp, tally["hits"], tally["shots"])
		_show_end(func() -> Array: return [_end_title(outcome), line.call(), [
			[Lang.t("Kopioi tulos"), func() -> void:
				DisplayServer.clipboard_set(line.call())
				_hud.add_log(Lang.t("Tulos on kopioitu"))],
			[Lang.t("Yritä uudelleen"), restart.bind(false)], [Lang.t("Päävalikko"), to_menu]]])
	elif mission.is_empty():
		_show_end(func() -> Array: return [_end_title(outcome), Lang.f("Vuoroja %d, tappoja %d", [turn_number, _kills]), [
			[Lang.t("Uusi kenttä"), restart.bind(true)], [Lang.t("Sama kenttä uudelleen"), restart.bind(false)]]
			+ ([[Lang.t("Hautausmaalle"), _to_graves]] if practice.has("back") else []) + [[Lang.t("Päävalikko"), to_menu]]])
	else:
		var ironman: bool = Campaign.state["ironman"]
		# Voiton jälkeen omat heitetyt puukot palaavat, paetessa ne jäävät kentälle.
		for item in _dropped:
			if item["own"] and outcome == "win" and _knife_room():
				player.knives.append(item["knife"])
			elif item["own"]:
				tally["knives_lost"] += 1
		if outcome == "win" and not _foes_left():   # muuten vain itse poimittu saalis
			for bag in _bags:
				_gain(bag["loot"])
		var result := {"turns": turn_number, "challenge": _challenge != "" and not _challenge_lost, "ransom": _ransom, "pals": _pals_left(), "loot": loot, "outcome": "flee" if outcome == "fail" else outcome, "killer": _death["killer"], "cause": _death["cause"], "slayer": _death.get("slayer", {}), "escaped": Foes.escaped(_rival) if _slipped and not _rival.is_empty() else (Foes.escaped(_named_foe) if _named_left else {}), "slain": _slain(), "ours": _bounty_ours, "betrayed": _betrayed, "reputation": _reputation + (_saved_allies() if outcome == "win" else 0), "freed": _prisoner.person if _prisoner != null else (_ward.person if _ward != null else {}), "team_kills": _team_kills}
		result.merge(_own_result())
		if not _gone.is_empty():
			result["lost"] = _gone
		elif _mate != null and outcome != "death":
			_switch()
			result["partner"] = _own_result()
			_switch()
			result["partner"]["kills"] += _mate.slain   # tapot, kun toinen oli vuorossa
			result["team_kills"] -= _mate.slain
		var gained := Campaign.finish(result)
		if outcome != "death":
			gained["pals"] = Pals.grow(int(gained["team_xp"]))
		if outcome == "death" and not ironman and not _death.get("slayer", {}).is_empty():
			Campaign.note_loaded_kill(Foes.as_copy(_death["slayer"]), _death["spot"], _death["named"], _death["own"])
		if outcome == "death":
			_show_end(func() -> Array: return [_end_title(outcome), (Lang.again(_death["killer"]) + Lang.t("\nHahmo on haudattu hautausmaalle, ja tallennus on poistettu.") + _growth()) if ironman else (Lang.again(_death["killer"]) + _growth() + Lang.t("\nLataa tallennus ja yritä uudelleen, tai hautaa hahmo ja päätä seikkailu.")),
					[[Lang.t("Odotetaan isäntää"), func() -> void: pass]] if _online() and _net().role == _net().Role.GUEST else ([] if ironman else [[Lang.t("Lataa tallennus"), _retry], [Lang.t("Hautaa hahmo"), _bury]]) + ([[Lang.t("Hautausmaalle"), _to_graves], [Lang.t("Päävalikko"), to_menu]] if ironman else [])])
		else:
			_show_end(_result_page.bind(outcome, gained))
	if _online():
		_net().battle_ended()
	battle_over.emit(outcome == "win")


## Voiton tai paon tulos: palkkio ja muut rivit valitulla kielellä.
func _result_page(outcome: String, gained: Dictionary) -> Array:
	var text := Lang.f("Palkkio %d $\nKokemus %d XP", [gained["money"], gained["xp"]])
	if outcome == "win" and mission.has("next"):
		text = Lang.t("Reitti eteenpäin on auki.")
	if gained.has("deliver"):
		text = Lang.f("Vie perille: %s. Palkkio %d $ kaupungissa\nKokemus: %d XP", [Lang.t(Campaign.CARRY[mission["objective"]]), gained["deliver"], gained["xp"]])
	if gained.has("robbed"):
		text = Lang.f("Rosvot veivät lastin: %s", Lang.t(gained["robbed"])) + "\n" + text
	if gained.has("interest"):
		text = Lang.f("Pankki kiittää: +%d $ korkoa\n", gained["interest"]) + text
	if gained.has("bounty"):
		text = Lang.f("Etsintäkuulutus: +%d $\n", gained["bounty"]) + text
	if gained.has("betrayed"):
		text = Lang.f("Tapoit %s: -%d $\n", ["liittolaisen" if _betrayed == 1 else Lang.f("%d liittolaista", _betrayed), gained["betrayed"]]) + text
	if gained.has("challenge"):
		text = Lang.f("Haaste onnistui: +%d $\n", gained["challenge"]) + text
	if _slipped:
		text = Lang.f("%s karkasi ja muistaa sinut. Hän tulee vielä vastaan.\n", _boss.display_name) + text
	if _named_left:
		text = Lang.f("%s karkasi. Hän voi tulla vastaan toisessa kentässä.\n", _named.display_name) + text
	if not _gone.is_empty():
		text += Lang.f("\n%s kuoli", _gone["name"])
	for pal: Dictionary in _lost_pals:
		text += Lang.f("\n%s kuoli", Campaign.name_of(pal))
	for one: Dictionary in gained.get("pals", []):
		text += Lang.f("\n%s saa uuden perkin. Valitse se saluunassa.", one["name"]) if one["choose"] else Lang.f("\n%s oppi: %s", [one["name"], Lang.join(", ", Rules.names(one["perks"], "perks"))])
	var words := _loot_words(gained.get("loot", {}))
	if words != "":
		text += Lang.t("\nSaalis: ") + words
	if gained.has("story"):
		var boss_name: String = Rules.section("bosses")[gained["story"]]["name"]
		if gained["victory"]:
			text += Lang.t("\nKaikki viisi gangsteria ovat kuolleet. Farmi ja kultakala on kostettu!\nVoit jäädä eläkkeelle kartalta tai jatkaa sivutehtäviä.")
		elif gained["camp_found"]:
			text += Lang.f("\nLöysit jengin leirin! %s odottaa kartalla.", boss_name)
		elif _goal() != "boss":
			text += Lang.f("\n%s: %d / %d tehtävää", [boss_name, int(Campaign.state["story"][gained["story"]]["done"]), Campaign.story_length()])
	if gained.has("branch"):
		var steps := Campaign.branch_length() - 1
		text += (Lang.f("\nLöysit leirin! %s odottaa kartalla.", gained["branch"])) if Campaign.branch_done() == steps else Lang.f("\n%s: %d / %d tehtävää", [gained["branch"], Campaign.branch_done(), steps])
	if gained["levels"] > 0:
		text += Lang.t("\nUusi taso!")
	if gained["kill_points"] > 0:
		text += Lang.t("\nUusi tappopuun piste!")
	if gained.has("partner"):
		if gained["partner"]["levels"] > 0:
			text += Lang.f("\n%s: uusi taso!", gained["partner"]["name"])
		if gained["partner"]["kill_points"] > 0:
			text += Lang.f("\n%s: uusi tappopuun piste!", gained["partner"]["name"])
	if gained.has("materials"):
		text += Lang.t("\nFarmille: ") + Lang.join(", ", gained["materials"].keys().map(func(id: String) -> String: return Lang.f("%s %d", [Rules.section("building")[id]["name"].to_lower(), gained["materials"][id]])))
	if not player.injuries.is_empty():
		text += Lang.t("\nVammat: ") + Lang.join(", ", player.injuries.map(func(id: String) -> String: return Rules.section("injuries")[id]["name"]))
	var buttons: Array = [[Lang.t("Palaa kaupunkiin"), _to_town]]
	if outcome == "win" and mission.has("next"):
		buttons = [[Lang.f("Jatka: osa %d / %d", [int(mission["part"]) + 1, int(mission["parts"])]), func() -> void:
			_start_again(Campaign.go_on())],
			[Lang.t("Palaa kaupunkiin"), func() -> void:
			Campaign.turn_back()
			_to_town()]]
	if Campaign.state.has("at"):
		buttons[-1][0] = Lang.t("Palaa kartalle")
	if mission.has("road"):
		var road: Dictionary = mission["road"]
		buttons.push_front([Lang.f("Jatka matkaa: %s", road["place"]), func() -> void:
			_start_again(Campaign.travel(road))])
	if _online() and _net().role == _net().Role.GUEST:
		buttons = [[Lang.t("Odotetaan isäntää"), func() -> void: pass]] if mission.has("next") or mission.has("road") else [buttons[-1]]
	return [_end_title(outcome), text, buttons]


## Seuraava osa tai sama taistelu uudelleen. Verkkopelissä isäntä aloittaa sen molemmille.
func _start_again(next: Dictionary) -> void:
	if _online():
		_net().launch(next)
		return
	mission = next
	get_tree().reload_current_scene()


func _to_town() -> void:
	if _online():
		_net().to_town()
	get_tree().change_scene_to_file("res://town.tscn")


func _end_title(outcome: String) -> String:
	if outcome == "win" and mission.has("next"):
		return "Pääsit läpi"
	if outcome == "fail" and _fail_title != "":
		return _fail_title
	return {"win": "Voitit!", "flee": "Pakenit", "fail": "Tehtävä epäonnistui", "death": "Kuolit"}[outcome]


## Voittoon johtanut tappo näytetään ensin hidastettuna läheltä.
## page palauttaa [otsikko, teksti, napit], jotta kielen voi vaihtaa loppuruudussakin.
func _show_end(page: Callable) -> void:
	if _last_kill != null and DisplayServer.get_name() != "headless":
		await _film(_last_kill)
		await _stay()
	_hud.show_end(page)


func _film(at: Vector3) -> void:
	_set_fast(false)
	_filming = true
	_film_speed = Engine.time_scale
	Engine.time_scale = _film_speed * float(Rules.section("last_shot")["speed"])
	_rig.film(at)
	_film_cell = Vector3i(floori(at.x), floori(at.z), roundi(at.y / Unit.cell_to_world(Vector3i(0, 0, 1)).y))
	_hud.show_hint(Lang.t("Klikkaa: ohita"))
	# Oikea aika, mutta vikaraportin kirjoittaminen ei kuluta sitä.
	var left := int(float(Rules.section("last_shot")["seconds"]) * 1000.0)
	var seen := Time.get_ticks_msec()
	var tree := get_tree()   # näkymä voi vaihtua kesken kuvan
	while _filming and is_inside_tree() and (left > 0 or tree.paused):
		await tree.process_frame
		var now := Time.get_ticks_msec()
		if not tree.paused:
			left -= now - seen
		seen = now
	_stop_film()
	_hud.show_hint("")


func _stop_film() -> void:
	if _film_speed > 0.0 and Engine.time_scale < _film_speed:
		Engine.time_scale = _film_speed
	_film_speed = 0.0
	_filming = false


## Elossa olevat toverit HP:ineen ja vammoineen.
func _pals_left() -> Array:
	var out: Array = []
	for unit: Unit in friends:
		if not unit.pal.is_empty():
			unit.pal["hp"] = unit.hp
			unit.pal["kills"] = int(unit.pal.get("kills", 0)) + unit.slain
			unit.slain = 0
			unit.pal["injuries"] = unit.injuries.duplicate()
			unit.pal["scars"] = unit.scars.duplicate()
			out.append(unit.pal)
	out.append_array(_returning)
	_lost_pals = Campaign.state["pals"].filter(func(pal: Dictionary) -> bool: return not out.any(func(p: Dictionary) -> bool: return p["seed"] == pal["seed"]))
	return out


func _retry() -> void:
	if Campaign.resume():
		_start_again(Campaign.state["mission"])


func _bury() -> void:
	Campaign.state["kills"] = Campaign.number("kills") + _kills
	Campaign.forget_boss(_slain())
	Campaign.bury(_death["killer"], tally, _death["cause"], false, _death.get("slayer", {}))
	_to_graves()


func _to_graves() -> void:
	get_tree().change_scene_to_file("res://graveyard.tscn")


## Kerrotaan, mitä tappajasta tuli.
func _growth() -> String:
	var foe := Campaign.rival(_death.get("slayer", {}).get("name", ""))
	if foe.is_empty():
		return ""
	return Lang.f("\n%s on nyt %s%s.", [foe["name"], Campaign.rank(foe), Lang.t(" ja saa oman tehtävähaaran") if foe.get("major", false) else ""])


## Kaatunut bossi on lopullisesti poissa. "" = ei kukaan.
func _slain() -> String:
	if not _rival.is_empty() and _boss.hp <= 0 and not _slipped:
		return _rival["name"]
	return _named_foe["name"] if _named != null and _named.hp <= 0 and not _named_left else ""


## Vihollinen, joka tappoi hahmon ja jäi henkiin, odottaa seuraavaa seikkailua. Tyhjä = ei bossia.
func _slayer() -> Dictionary:
	if mission.is_empty() or _group() == "prologue" or not is_instance_valid(_attacker) or _attacker.side != 1 or _attacker.hp <= 0 or _attacker.unit_id in Rules.section("missions")["innocent"] \
			or _attacker.unit_id.begins_with("boss") or _weapon_used in ["fall", "debris", "herd", "cart", ""]:
		return {}
	return Foes.new_nemesis(_attacker, Campaign.spoils(tally["by"]), int(mission["difficulty"]), Campaign.state.get("setting", "normal"), player.display_name, _named_foe if _attacker == _named else _rival,
			{"gun": Rules.base(_weapon_used), "place": Maps.Biomes.of(mission["biome"])["name"]})


func _cause() -> String:
	return "" if _weapon_used == "" else (_weapon_used if _weapon_used in ["fall", "debris", "fire"] else Rules.base(_weapon_used))


## Kuolinsyy otetaan talteen heti, koska samassa räjähdyksessä voi vielä tapahtua muuta.
func _note_death() -> void:
	_death = {"killer": _killer(), "cause": _cause(), "slayer": _slayer()}
	if not _death["slayer"].is_empty():
		_death.merge({"spot": int(_attacker.get_meta("spot", -1)), "named": _attacker == _named, "own": _attacker == _boss})


## Mihin pelaaja kuoli.
func _killer() -> String:
	match _weapon_used:
		"fall": return "Putosi liian korkealta"
		"debris": return "Jäi romahduksen alle"
		"tnt": return "Oma dynamiitti" if _attacker == null or _attacker == player else "%s, dynamiitti" % _attacker.display_name
		"fire": return "Paloi tuleen"
		"nail": return "Naulapommi"
		"keg": return "Ruutitynnyri"
		"herd": return "Karjalauman jalkoihin"
		"cart": return "Kaivosvaunun alle"
	if _attacker == null or _weapon_used == "":
		return "Kuoli haavoihinsa"
	return "%s, %s" % [_attacker.display_name, Rules.weapon(_weapon_used)["name"].to_lower()]


func restart(new_map: bool) -> void:
	if new_map and not practice.has("daily"):
		map_seed = 0
		map_kind = practice.get("kind", "")
	get_tree().reload_current_scene()


## F10. Ironmanissa kesken jättäminen on pako, joten sitä kysytään ensin.
func _leave() -> void:
	if state == State.OVER or mission.is_empty() or not Campaign.leaving_counts():
		to_menu()
		return
	_hud.show_choice(Lang.t(LEAVE[0]), Lang.t(LEAVE[1]), [[Lang.t(LEAVE[2]), _abandon]])


func _abandon() -> void:
	if state != State.OVER and Campaign.leaving_counts():
		_begin_busy(State.OVER)
		Campaign.abandon()
	to_menu()


## Esc: asetukset ja poistuminen. Peli on sen ajan pysähdyksissä.
func _open_menu() -> void:
	var asks := state != State.OVER and not mission.is_empty() and Campaign.leaving_counts()
	add_child(Pause.new(_sounds, _translate, "Päävalikko", _abandon if asks else to_menu, LEAVE if asks else [], _hud.in_mission))


## Kieli vaihtui kesken taistelun.
func _translate() -> void:
	_hud.relabel()
	for sign: Label3D in find_children("*", "Label3D", true, false):
		sign.text = Lang.again(sign.text)
	for unit: Unit in [player] + enemies + friends:
		unit.heal(0)
	if state == State.PLAYER:
		_refresh_player_view()
	else:
		_update_goal()


func to_menu() -> void:
	get_tree().change_scene_to_file("res://main.tscn")


func _pause(seconds: float) -> void:
	if is_inside_tree():
		await get_tree().create_timer(seconds).timeout
	await _stay()


## Pelaaja poistui kesken vuoron tai teon: se jää tähän, eikä poistettu taistelu jatku.
func _stay() -> void:
	if not is_inside_tree():
		await _never


# --- Pelaajan toiminnot ---

## Vikaraportti toistaa taistelun näistä.
func _note(what: String, target: Variant = null) -> void:
	deeds.append([turn_number, player.cell, weapon, mode, what, target])
	if not what in ["liike", "näppäin", "ovi"]:
		_rest = {}   # muu teko päättää keskeytyneen liikkeen


## Viljassa kulkeminen kahisee, hiipiminen ei.
func _rustle(path: Array[Vector3i]) -> void:
	if player.sneaking or player.hp <= 0:
		return
	for c in path:
		if grid.crop.has(c):
			_noise(c, int(Rules.section("nature")["crop"]["rustle"]), player)


## Ruutujen värit viljaan. Myöhempi alue peittää aiemman kuten maassakin.
func _tint_crops() -> void:
	_tint_old = false
	if grid.crop.is_empty():
		return
	var tiles := {}
	for overlay: TileOverlay in [_range_overlay, _sense_overlay, _danger_overlay, _path_overlay, _cursor_overlay]:
		for c: Vector3i in overlay._tiles:
			if grid.crop.has(c):
				# Kahden toiminnon kellertävä ei erottuisi viljasta, joten se on latvoissa valkoinen.
				tiles[Vector2i(c.x, c.y)] = Color(1.0, 1.0, 1.0, 1.2) if overlay._tiles[c] == TWO_ACTIONS else overlay._tiles[c]
	_crops.tint(tiles)


## Vilja paloi tai kaatui eikä enää rajoita näkemistä.
func _fell_crop(c: Vector3i, how: String) -> void:
	if grid.crop.erase(c):
		_crops.mark(Vector2i(c.x, c.y), how)
		grid.sight.clear()


## Näkyykö ruudusta vihollinen, jota pelaajan puoli ei nyt näe. Taistelussa pysäyttää vain ennen näkemätön.
func _meets(c: Vector3i) -> bool:
	return enemies.any(func(e: Unit) -> bool:
		return e.hp > 0 and not _seen(e) and (_is_quiet() or not _met.has(e)) and EnemyAI.sees(player, c, e.cell) and Combat.can_see(grid, c, e.cell))


# --- Ovet (kohta 175) ---

func _at_door(c: Vector3i) -> bool:
	return grid.doors.has(c) and Combat.can_strike(grid, player.cell, c)


## Ovea ei voi sulkea, jos aukossa on joku tai jotain.
func _can_shut(c: Vector3i) -> bool:
	return not grid.units.has(c) and not fires.has(c) and _cow_at(c) == null and not (_dropped + _bags + _bodies + _corpses + tnt_list).any(func(item: Dictionary) -> bool: return item["cell"] == c)


## Kuinka kauas pelaajan avaama ovi kuuluu.
func _creak() -> int:
	return int(Rules.section("alert")["door_sneak" if player.sneaking else "door"])


## Pelaaja avaa tai sulkee viereisen oven. Ei maksa toimintoa.
func try_door(c: Vector3i) -> bool:
	if state != State.PLAYER or not _at_door(c) or not (grid.is_shut(c) or _can_shut(c)):
		return false
	_note("ovi", c)
	_swing_door(c, grid.is_shut(c), player)
	_finish_player_action()
	return true


func _swing_door(c: Vector3i, open: bool, who: Unit) -> void:
	var door: Prop = grid.doors[c]
	if open:
		grid.props.erase(c)
	else:
		grid.props[c] = door
	grid.changed()
	door.node.create_tween().tween_method(door.swing, 0.0 if open else 1.0, 1.0 if open else 0.0, 0.25)
	_sounds.play("door", Unit.cell_to_world(c))
	if who.side == 0:
		_noise(c, _creak() if who == player else int(Rules.section("alert")["door"]), who)
	elif not _in_sight(c) and Combat.distance(player.cell, c) <= player.hears(int(Rules.section("alert")["door"])):
		_effects.text(Unit.cell_to_world(c), Lang.t("Ovi narahti"), Color("ffe0b0"))


## Ovi, jonka levyn päällä hiiri on.
func _door_under_mouse() -> Vector3i:
	if weapon != "" or state != State.PLAYER:
		return NO_CELL
	var origin := _rig.camera.project_ray_origin(_mouse)
	var direction := _rig.camera.project_ray_normal(_mouse)
	var best := NO_CELL
	var best_distance := INF
	for c: Vector3i in grid.doors:
		var door: Prop = grid.doors[c]
		if not is_instance_valid(door.node) or not door.node.visible or not (grid.is_shut(c) or _at_door(c)):
			continue
		var point: Variant = door.leaf_box(not grid.is_shut(c)).intersects_ray(origin, direction)
		if point != null and origin.distance_to(point) < best_distance:
			best = c
			best_distance = origin.distance_to(point)
	return best


## Kohta reitillä, johon liike pysähtyy: joku huomaa pelaajan tai pelaaja näkee uuden vihollisen. Matkan ovet avataan kokeeksi,
## koska niiden takaa voi paljastua joku. Palauttaa reitin pituuden.
func _stop_on_way(path: Array[Vector3i]) -> int:
	var quiet := _is_quiet()
	var tried: Array[Vector3i] = []
	var out := path.size()
	for i in path.size() - 1:
		var next := path[i + 1]
		var heard := false
		if grid.is_shut(next):
			tried.append(next)
			grid.props.erase(next)
			grid.changed()
			heard = quiet and enemies.any(func(e: Unit) -> bool: return Combat.distance(e.cell, next) <= e.hears(_creak()))
		if heard or (quiet and enemies.any(func(e: Unit) -> bool: return _notices(e, path[i], player))) or (grid.is_free(path[i]) and _meets(path[i])):
			out = i + 1
			break
	for c in tried:
		grid.props[c] = grid.doors[c]
	if not tried.is_empty():
		grid.changed()
	return out


## Pelaajan liike. Palauttaa false, jos ruutuun ei pääse.
func try_move(target: Vector3i) -> bool:
	if state != State.PLAYER or target == player.cell or not _reach["cost"].has(target):
		return false
	_note("liike", target)
	var path := Grid.path_to(_reach, target)
	if grid.is_shut(path[0]):   # ovi aukeaa ennen ensimmäistä askelta
		var calm := _is_quiet()
		_swing_door(path[0], true, player)
		if _meets(player.cell) or (calm and not _is_quiet()):
			_finish_player_action()
			return true
	var wanted := target
	var steps := _stop_on_way(path)
	var gate := path[steps] if steps < path.size() and grid.is_shut(path[steps]) else NO_CELL
	path = path.slice(0, steps)
	target = path[-1]
	var cost := _move_price(target)
	var rest := _rest_after(wanted, target, cost)
	_rest = {}
	_begin_busy()
	var level := player.cell.z
	var jump: int = _reach["jump"].get(target, 0)
	var from := player.cell
	var pull := _pull_body(path)
	await _move_unit(player, path, cost)
	_drop_behind(from, path, pull)
	if gate != NO_CELL and player.cell == target and player.hp > 0 and grid.is_shut(gate):
		_swing_door(gate, true, player)
	_rustle(path.slice(0, path.find(player.cell) + 1))
	_pick_up(path.slice(0, path.find(player.cell) + 1))
	_run_shot = player.stat("run_shot") > 0.0 and not _run_used
	if player.cell.z != level:
		_rig.focus(player.position)
	if jump > 0 and player.cell == target and player.hp > 0:
		_fall_damage(player, jump, Lang.t("hyppäsi"))
		await _pause(0.4)
	elif player.cell == target and player.hp > 0 and not player.prone and not player.fallen and float(rest.get("left", 0.0)) >= 0.99:
		_rest = rest
		var tiles := floori(float(rest["left"]) + 0.01)
		_effects.text(player.position + Vector3(0, 0.5, 0), Lang.t("1 ruutu jäljellä") if tiles == 1 else Lang.f("%d ruutua jäljellä", tiles), Color("ffd890"))
	_finish_player_action()
	return true


func try_reload(id: String) -> bool:
	var free: bool = player.quick.get(id, 0) > 0
	if state != State.PLAYER or (player.actions <= 0 and not free) or not _needs_reload(id):
		return false
	_note("lataus", id)
	var aiming := weapon
	var how := mode
	_begin_busy()
	if free:
		player.quick[id] -= 1
	else:
		player.actions -= 1
	player.reload(id)
	_sounds.play("reload", player.position)
	_effects.text(player.position, Lang.t("Lataa"), Color.WHITE)
	_hud.add_log(Lang.f("%s ladattu", Rules.weapon(id)["name"]))
	await _pause(0.4)
	weapon = aiming   # ladattu ase jää tähtäykseen
	mode = how if how in _modes(weapon) else ""
	_finish_player_action()
	return true


## Leikkaussarja lopettaa vuodon vain, jos se paransi haavan.
func _stop_wound(unit: Unit) -> void:
	if unit.stat("wound") <= 0.0:
		unit.wound = 0


## Side parantaa ja maksaa toiminnon.
func try_heal(who: Unit = player) -> bool:
	if state != State.PLAYER or player.actions <= 0 or player.bandages <= 0 or not who in _can_bandage():
		return false
	_note("side", who.cell)
	_begin_busy()
	player.actions -= 1
	player.bandages -= 1
	var amount := who.bandage_heal(player)
	who.heal(amount)
	who.wound = 0
	if who != player:
		player.face(who.cell)
	_effects.text(who.position, Lang.f("+%d HP", amount), Color("8fe070"))
	_hud.add_log(Lang.t("Sidoit haavasi") if who == player else Lang.f("Hoidit: %s", who.display_name))
	await _pause(0.5)
	_finish_player_action()
	return true


## Ketä siteellä voi hoitaa: pelaaja itse ja viereiset toverit.
func _can_bandage() -> Array[Unit]:
	var out: Array[Unit] = []
	for unit: Unit in [player] + friends:
		if unit.hp > 0 and not unit.downed and unit.hp < unit.max_hp and not unit.captive and not unit.data.get("thing", false) and _beside(unit.cell, player.cell):
			out.append(unit)
	return out


func _can_use_kit() -> bool:
	return player.kits > 0 and player.actions >= int(Rules.section("abilities")["kit_actions"]) and not Rules.curable(player.injuries).is_empty()


func choose_injury() -> void:
	if state != State.PLAYER or not _can_use_kit() or not _my_turn():
		return
	var options: Array = []
	for id: String in Rules.curable(player.injuries):
		var injury: Dictionary = Rules.section("injuries")[id]
		options.append([Lang.f("%s (%s)", [injury["name"], Rules.injury_text(id, player.injuries)]), give.bind(["kit", id])])
	_hud.show_choice(Lang.t("Lääkärinlaukku"), Lang.t("Minkä vamman hoidat? Maksaa 2 toimintoa."), options)


## Leikkaussarja parantaa valitun vamman ja osan HP:stä.
func try_kit(id: String) -> bool:
	if state != State.PLAYER or not _can_use_kit() or not id in Rules.curable(player.injuries):
		return false
	_note("leikkaussarja", id)
	_begin_busy()
	player.actions -= int(Rules.section("abilities")["kit_actions"])
	player.kits -= 1
	player.healed += 1
	player.injuries.erase(id)
	player.scars.append(id)
	player.refresh_stats()
	var amount := Campaign.kit_heal(player.max_hp, player.effects, player.injuries)
	player.heal(amount)
	_stop_wound(player)
	_effects.text(player.position, Lang.f("+%d HP", amount), Color("8fe070"))
	_hud.add_log(Lang.f("Parani: %s", Rules.section("injuries")[id]["name"]))
	await _pause(0.6)
	_finish_player_action()
	return true


## Maihin tai ylös.
func try_prone() -> bool:
	if state != State.PLAYER or player.actions <= 0 or not _can_lie() or (player.prone and _under_rock(player)):
		return false
	_note("maihin")
	_begin_busy()
	player.actions -= 1
	_dragged = {}
	player.set_prone(not player.prone)
	_hud.add_log(Lang.t("Menit maihin") if player.prone else Lang.t("Nousit ylös"))
	await _pause(0.4)
	_finish_player_action()
	return true


# --- Lyhdyt, vesitornit, karja ja vaunut ---

func _lamp_at(c: Vector3i) -> Dictionary:
	for lamp in _scenery.lamps:
		if lamp["cell"] == c:
			return lamp
	return {}


func _shoot_lamp(shooter: Unit, id: String, lamp: Dictionary) -> void:
	shooter.face(lamp["cell"])
	await shooter.draw(id)
	_spend_shot(shooter, id, 1, lamp["cell"])
	_effects.tracer(shooter.muzzle(), lamp["at"])
	_break_lamp(lamp, shooter)
	await _pause(0.5)


## Rikottu lyhty pimentää alueen, ja palava öljy putoaa sen alle.
func _break_lamp(lamp: Dictionary, owner: Unit) -> void:
	if not lamp in _scenery.lamps:
		return
	_scenery.put_out(lamp)
	_hud.add_log(Lang.t("Lyhty meni rikki"))
	if _night or _tunnel > 0 or _cave:
		EnemyAI.lit = _lit_cells()
	if grid.in_bounds(lamp["cell"]):
		var cells: Array[Vector3i] = [lamp["cell"]]
		_ignite(lamp["cell"], owner, cells)


## Vesitornin vesi kaataa lähellä olevat: he menettävät yhden toiminnon. Vesi sammuttaa myös tulet.
func _spill(center: Vector3i) -> void:
	var area := float(Rules.section("nature")["tower_area"])
	var near := func(c: Vector3i) -> bool: return c.z == center.z and Combat.plan(c - center).length() <= area
	var wet: Array = []
	for x in range(-3, 4):
		for y in range(-3, 4):
			if near.call(center + Vector3i(x, y, 0)):
				wet.append(Unit.cell_to_world(center + Vector3i(x, y, 0)))
	var water := _effects.cloud(wet, Color(0.45, 0.7, 0.95, 0.7), 0.5, 0.22, 8)
	water.create_tween().tween_callback(water.queue_free).set_delay(1.2)
	_hud.add_log(Lang.t("Vesitorni kaatui!"))
	_noise(center, int(Rules.section("alert")["gunshot"]))
	_put_out(near)
	for unit: Unit in grid.units.values():
		if unit.hp <= 0 or unit.data.get("thing", false) or not near.call(unit.cell):
			continue
		_put_off(unit)
		_float(unit, Vector3.ZERO, Lang.t("Kaatui! -1 toiminto"), Color("9fd0ff"))
		if unit == player and state != State.ENEMY:
			player.actions = maxi(0, player.actions - 1)
		else:
			unit.stunned += 1
		if not unit.prone:
			unit.knocked = true
			unit.set_prone(true)
	if player.knocked and state != State.ENEMY:
		player.knocked = false
		create_tween().tween_callback(player.set_prone.bind(false)).set_delay(0.7)


## Karjan mallit aitauksiin.
func _add_herds() -> void:
	for herd: Dictionary in _map.get("herds", []):
		var kept := {"pen": herd["pen"], "cows": herd["cows"]}
		for c: Vector3i in herd["cows"]:
			var node := Voxels.build(VoxelProps.thing("cow"))
			node.position = Unit.cell_to_world(c)
			node.rotation.y = float(absi(hash(c)) % 4) * PI / 2.0 + 0.3
			add_child(node)
			var cow := Cow.new(c, kept)
			cow.node = node
			_cows.append(cow)
		_herds.append(kept)
	_cow_dice.seed = hash([map_seed, "lehmät"])


func _cow_at(c: Vector3i) -> Cow:
	for cow in _cows:
		if cow.cell == c:
			return cow
	return null


func _heads(herd: Dictionary) -> Array:
	return _cows.filter(func(cow: Cow) -> bool: return is_same(cow.herd, herd))


## Osuma lehmään: koko lauma lähtee karkuun, kun vauriot on laskettu (_settle).
func _hurt_cow(cow: Cow, amount: int, from: Vector3i) -> void:
	if cow.level == Prop.Level.NONE or amount <= 0:
		return
	cow.damage(amount)
	var at := Unit.cell_to_world(cow.cell)
	if _in_sight(cow.cell):
		_effects.text(at, Lang.f("%s -%d", [cow.display_name, amount]), Color("ffe0b0"))
		_effects.smoke(at + Vector3(0, 0.6, 0), 3, 0.6)
	if cow.level == Prop.Level.NONE:
		_cows.erase(cow)
		_carcasses.append(cow)
		grid.blocked.erase(cow.cell)
		grid.forget_routes()
		cow.node.create_tween().tween_property(cow.node, "rotation:z", PI / 2.0, 0.35)
		if _in_sight(cow.cell):
			_hud.add_log(Lang.t("Lehmä kuoli"))
	if not _spooked.any(func(s: Array) -> bool: return is_same(s[0], cow.herd)):
		_spooked.append([cow.herd, from, _attacker])


## Aitauksessa oleva lauma murtaa aidan poispäin ampujasta, karannut juoksee heti.
func _spook(herd: Dictionary, from: Vector3i, owner: Variant) -> void:
	var heads := _heads(herd)
	if heads.is_empty() or _stampedes.any(func(s: Array) -> bool: return is_same(s[0], herd)):
		return
	for cow: Cow in heads:
		cow.scare(from, int(Rules.section("nature")["cow"]["scared"]))
	if herd in _herds:
		var gap := _way_out(herd, from)
		if gap != NO_CELL:
			_attacker = owner if is_instance_valid(owner) else null
			_damage_prop(grid.props[gap], ceili(grid.props[gap].hp), heads[0].cell)
			return
	_drive(heads)


## Aidan kohta, josta lauma pääsee ulos mahdollisimman suoraan poispäin.
func _way_out(herd: Dictionary, from: Vector3i) -> Vector3i:
	var pen: Rect2i = herd["pen"]
	var middle := pen.position + pen.size / 2
	var away := Vector2(middle.x - from.x, middle.y - from.y).normalized()
	var best := NO_CELL
	var best_score := -INF
	for x in range(pen.position.x, pen.end.x):
		for y in range(pen.position.y, pen.end.y):
			var c := Vector3i(x, y, 0)
			var side := Vector2i(int(x == pen.end.x - 1) - int(x == pen.position.x), int(y == pen.end.y - 1) - int(y == pen.position.y))
			if absi(side.x) + absi(side.y) != 1 or not grid.props.has(c) or grid.props[c].kind != "f":
				continue
			var beyond := c + Vector3i(side.x, side.y, 0)
			if not grid.in_bounds(beyond) or grid.props.has(beyond):
				continue
			var score := Vector2(side).dot(away) * 100.0 - Vector2(x - middle.x, y - middle.y).length()
			if score > best_score:
				best = c
				best_score = score
	return best


## Ääni säikäyttää lähellä olevat lehmät, myös seinän läpi. Ne juoksevat kierroksen lopussa.
func _startle(at: Vector3i, reach: int) -> void:
	for cow in _cows:
		if Combat.distance(cow.cell, at) <= reach:
			cow.scare(at, int(Rules.section("nature")["cow"]["scared"]))


## Kaikki lehmät liikkuvat yhtä aikaa ennen pelaajan vuoroa.
func _herd_turn() -> void:
	if _cows.is_empty():
		return
	var time := _drive(_cows)
	for cow in _cows:
		cow.scared = maxi(0, cow.scared - 1)
	if time > 0.0:
		await _pause(time)


## Siirtää lehmät ja palauttaa näkyvän liikkeen keston.
func _drive(cows: Array) -> float:
	var longest := 0.0
	for cow: Cow in cows:
		var path := _cow_path(cow)
		if path.is_empty():
			continue
		var shown := _in_sight(cow.cell) or path.any(_in_sight)
		grid.blocked.erase(cow.cell)
		cow.cell = path[-1]
		grid.blocked[cow.cell] = cow.display_name
		var step := minf(0.3, 0.8 / path.size())
		var tween := cow.node.create_tween()
		var before := cow.node.position
		for c in path:
			var next := Unit.cell_to_world(c)
			var way := next - before
			tween.tween_callback(func() -> void: cow.node.rotation.y = atan2(-way.x, -way.z))
			tween.tween_property(cow.node, "position", next, step)
			before = next
		if shown:
			longest = maxf(longest, step * path.size())
	grid.forget_routes()
	return longest


## Säikähtänyt lehmä juoksee poispäin, rauhallinen siirtyy joskus ruudun.
func _cow_path(cow: Cow) -> Array[Vector3i]:
	var rules: Dictionary = Rules.section("nature")["cow"]
	var dangers: Array = fires.keys().filter(func(c: Vector3i) -> bool: return Combat.distance(c, cow.cell) <= int(rules["fire_sight"]) and Combat.can_see(grid, cow.cell, c))
	if cow.scared > 0:
		dangers.append(cow.fear)
	# Aitauksesta ei kävellä ulos portista, vain ryntäys vie ulos.
	var penned: bool = _herds.any(func(h: Dictionary) -> bool: return is_same(h, cow.herd))
	var fits := func(c: Vector3i) -> bool: return (not penned or cow.herd["pen"].grow(-1).has_point(Vector2i(c.x, c.y))) and _cow_fits(c)
	var none: Array[Vector3i] = []
	if dangers.is_empty():
		if _cow_dice.randf() >= float(rules["wander"]):
			return none
		var ways: Array = Combat.ORTHOGONAL.map(func(d: Vector3i) -> Vector3i: return cow.cell + d).filter(fits)
		if ways.is_empty():
			return none
		none.append(ways[_cow_dice.randi_range(0, ways.size() - 1)])
		return none
	var hot := grid.hot
	grid.hot = fires
	var reach := grid.flood(cow.cell, float(rules["run"]))
	grid.hot = hot
	var gap := func(c: Vector3i) -> float:
		return dangers.map(func(d: Vector3i) -> float: return Combat.plan(c - d).length()).min()
	var best := cow.cell
	var best_score: float = gap.call(best)
	for c: Vector3i in reach["cost"]:
		var score: float = gap.call(c) - 0.1 * reach["cost"][c]
		if score > best_score and fits.call(c):
			best = c
			best_score = score
	return Grid.path_to(reach, best)


## Lehmä ei jää sisälle, kapeaan kulkuaukkoon, tavaroiden päälle eikä tehtävän kohteen eteen.
func _cow_fits(c: Vector3i) -> bool:
	if c.z != 0 or c == _start or not grid.is_free(c) or fires.has(c) or grid.floors.has(c - Grid.BELOW):
		return false
	var shut := func(d: Vector3i) -> bool: return not grid.in_bounds(c + d) or grid.props.has(c + d) or grid.blocked.has(c + d)
	if (shut.call(Vector3i(1, 0, 0)) and shut.call(Vector3i(-1, 0, 0))) or (shut.call(Vector3i(0, 1, 0)) and shut.call(Vector3i(0, -1, 0))):
		return false
	for spot: Vector3i in [_target, _safe, _horse_cell]:
		if spot != NO_CELL and Combat.distance(spot, c) <= 1:
			return false
	return not (_dropped + _bags + _bodies + _corpses + tnt_list).any(func(item: Dictionary) -> bool: return item["cell"] == c)

## Lauma juoksee rikotusta aidan kohdasta suoraan ulos kolmen ruudun levyisenä.
func _stampede(herd: Dictionary, gap: Vector3i, owner: Unit) -> void:
	var pen: Rect2i = herd["pen"]
	var out := Vector3i.ZERO
	if gap.x == pen.position.x:
		out.x = -1
	elif gap.x == pen.end.x - 1:
		out.x = 1
	elif gap.y == pen.position.y:
		out.y = -1
	else:
		out.y = 1
	var across := Vector3i(out.y, out.x, 0)
	var rules := Rules.section("nature")
	var lane := {}
	var far := gap
	for side: int in [0, -1, 1]:
		for i in range(0, int(rules["herd_run"]) + 1):
			var c := gap + across * side + out * i
			if not grid.in_bounds(c) or (grid.props.has(c) and i > 0):
				break
			lane[c] = true
			if side == 0:
				far = c
	var heads := _heads(herd)
	if heads.is_empty():
		return
	for cow: Cow in heads:
		grid.blocked.erase(cow.cell)
	grid.changed()
	_hud.add_log(Lang.t("Karja karkasi aitauksesta!"))
	_noise(gap, int(Rules.section("alert")["gunshot"]))
	for unit: Unit in grid.units.values():
		if not lane.has(unit.cell) or unit.hp <= 0 or state == State.OVER:
			continue
		_step_aside(unit, lane)
		var amount := Combat.roll(rng, rules["herd_damage"])
		if _seen(unit):
			_hud.add_log(Lang.f("%s jäi karjan jalkoihin, %d vauriota", [unit.display_name, _lost(unit, amount, owner)]))
		_blame(owner if is_instance_valid(owner) else null, "herd")
		_hurt(unit, amount)
	# Lauma jää kentälle radan loppupäähän.
	var spots := lane.keys()
	for i in heads.size():
		var cow: Cow = heads[i]
		var want := far + across * (i % 3 - 1)
		spots.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return Combat.plan(a - want).length() < Combat.plan(b - want).length())
		var end := grid.nearest_free(want)
		for c: Vector3i in spots:
			if _cow_fits(c):
				end = c
				break
		cow.cell = end
		cow.scare(gap, int(rules["cow"]["scared"]))
		grid.blocked[end] = cow.display_name
		var node := cow.node
		var tween := node.create_tween()
		node.look_at(Unit.cell_to_world(gap) + Vector3(0, 0.001, 0), Vector3.UP)
		tween.tween_property(node, "position", Unit.cell_to_world(gap + across * (i % 3 - 1)) if i > 0 else Unit.cell_to_world(gap), 0.35)
		tween.tween_callback(func() -> void: node.rotation = Vector3(0, atan2(-out.x, -out.y), 0))
		tween.tween_property(node, "position", Unit.cell_to_world(end), 0.09 * maxf(4.0, Combat.plan(end - gap).length())).set_delay(i * 0.08)
	grid.changed()


## Siirtää hahmon lähimpään vapaaseen ruutuun, joka ei ole kielletty.
func _step_aside(unit: Unit, avoid: Dictionary) -> bool:
	if unit.data.get("thing", false) or unit.captive:
		return false
	var best := NO_CELL
	for x in range(-2, 3):
		for y in range(-2, 3):
			var c := unit.cell + Vector3i(x, y, 0)
			if grid.is_free(c) and not avoid.has(c) and (best == NO_CELL or Combat.plan(c - unit.cell).length() < Combat.plan(best - unit.cell).length()):
				best = c
	if best == NO_CELL:
		return false
	grid.units.erase(unit.cell)
	grid.units[best] = unit
	unit.slide_to(best)
	return true


## Kaivosvaunu, jonka pelaaja voi työntää kiskoja pitkin: seistävä sen takana, ei sivulla.
func _cart_near() -> Vector3i:
	for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(1, 1, 0), Vector3i(1, -1, 0), Vector3i(-1, 1, 0), Vector3i(-1, -1, 0)]:
		var c := player.cell + d
		if _is_cart(c) and _on_rails(c + Vector3i(d.x, 0, 0)) and not grid.props.has(c + Vector3i(d.x, 0, 0)):
			return c
	return NO_CELL


func _is_cart(c: Vector3i) -> bool:
	return _on_rails(c) and grid.props.has(c) and grid.props[c].kind == "M"


func _on_rails(c: Vector3i) -> bool:
	return c.z == 0 and _map["rails"].has(Vector2i(c.x, c.y))


## Työntää vaunua 4 ruutua. Tielle jäänyt saa vauriota ja siirtyy sivuun. TNT kulkee kyydissä.
func try_push() -> bool:
	var from := _cart_near()
	if state != State.PLAYER or from == NO_CELL or player.actions <= 0 or player.prone:
		return false
	_note("työntö", from)
	_begin_busy()
	player.actions -= 1
	player.face(from)
	var way := Vector3i(from.x - player.cell.x, 0, 0)
	var cart: Prop = grid.props[from]
	var cargo: Array = tnt_list.filter(func(tnt: Dictionary) -> bool: return tnt["cell"] == from)
	grid.props.erase(from)
	cart.cast_own_shadow(true)
	var track := {}   # väistävä ei jää kiskoille vaunun tielle
	for i in range(-1, int(Rules.section("nature")["cart_push"]) + 2):
		track[from + way * i] = true
	for i in int(Rules.section("nature")["cart_push"]):
		var next := cart.cell + way
		if not _on_rails(next) or grid.props.has(next) or grid.blocked.has(next):
			break
		var hit: Unit = grid.units.get(next)
		if hit != null:
			if not _step_aside(hit, track):
				break
			var amount := Combat.roll(rng, Rules.section("nature")["cart_damage"])
			_hud.add_log(Lang.f("%s jäi vaunun alle, %d vauriota", [hit.display_name, _lost(hit, amount, player)]))
			_blame(player, "cart")
			_hurt(hit, amount)
		cart.cell = next
		var tween := create_tween().set_parallel()
		for node: Node3D in [cart.node] + cargo.map(func(tnt: Dictionary) -> Node3D: return tnt["node"]):
			tween.tween_property(node, "position:x", node.position.x + way.x, 0.16)
		await tween.finished
	grid.props[cart.cell] = cart
	for tnt: Dictionary in cargo:
		tnt["cell"] = cart.cell
	Prop.changes += 1
	grid.changed()
	_noise(cart.cell, int(Rules.section("melee")["noise"]))
	_hud.add_log(Lang.f("Työnsit vaunua %d ruutua", absi(cart.cell.x - from.x)))
	if state != State.OVER:
		_settle()
		_finish_player_action()
	return true


# --- Prologi: farmin palo ---

func _begin_prologue() -> void:
	grid.blocked.erase(_map["target"])
	grid.changed()
	_waiting.assign(enemies)
	enemies.clear()
	for enemy in _waiting:
		grid.units.erase(enemy.cell)
		enemy.hide()
	_fuse = 1
	_target_node = Voxels.build(VoxelProps.thing("fish"))
	add_child(_target_node)
	_target_node.position = Unit.cell_to_world(_map["target"])
	for burning: Array in [[Rect2i(4, 9, 8, 7), 3.0], [Rect2i(14, 21, 9, 6), 3.0]]:
		var rect: Rect2i = burning[0]
		var spots: Array = []
		for x in range(rect.position.x, rect.end.x):
			for y in range(rect.position.y, rect.end.y):
				if (x + y) % 2 == 0:
					spots.append(Vector3(x + 0.5, burning[1], y + 0.5))
		_effects.cloud(spots, Color(1.0, 0.42, 0.08, 0.95), 1.6, 0.18, 14)
		var glow := OmniLight3D.new()
		glow.light_color = Color("ff8a3a")
		glow.light_energy = 3.0
		glow.omni_range = 11.0
		glow.position = Vector3(rect.get_center().x, 5.0, rect.get_center().y)
		add_child(glow)
	_set_step(0)


func _set_step(step: int) -> void:
	_step = step
	var data: Dictionary = Rules.section("prologue")["steps"][step]
	_target = Vector3i(int(data["at"][0]), int(data["at"][1]), 0)
	_goal_label.text = Lang.t(data["label"])
	_goal_label.position = Unit.cell_to_world(_target) + Vector3(0, 1.6, 0)
	_goal_label.visible = step != 2
	player.heal(player.max_hp)


## Siirtyy vaiheesta toiseen, kun pelaaja on oppinut sen. Palauttaa true, kun prologi on lopussa.
func _lesson() -> bool:
	var rules := Rules.section("prologue")
	match _step:
		0:
			if Combat.distance(player.cell, _target) <= 1:
				_set_step(1)
		1:
			if player.cell == _target:
				_set_step(2)
				for enemy in _waiting:
					enemy.cell = grid.nearest_free(_target)
					enemy.position = Unit.cell_to_world(enemy.cell)
					grid.units[enemy.cell] = enemy
					enemy.hp = int(rules["enemy_hp"])
					enemy.max_hp = enemy.hp
					enemy.heal(0)
					enemy.alert = true
					enemy.face(player.cell)
					enemies.append(enemy)
				_waiting.clear()
				_hud.add_log(Lang.t("Rosvo!"))
		2:
			if enemies.is_empty():
				_set_step(3)
				player.tnt = int(rules["tnt"])
				player.show_tnt()
				_hud.add_log(Lang.t("Lainasit naapurin dynamiitit"))
		3:
			if grid.routes_to(_target).has(player.cell):
				_set_step(4)
			elif player.tnt <= 0 and tnt_list.is_empty():
				player.tnt = int(rules["tnt"])
				player.show_tnt()
				_hud.add_log(Lang.t("Löysit lisää dynamiittia"))
		4:
			return Combat.distance(player.cell, _target) <= 1
	return false


## Viisi siluettia ratsastaa pois palavalta farmilta.
func _epilogue() -> void:
	_fog.hide()
	_goal_label.hide()
	_hud.show_turn("Farmi paloi", ENEMY_COLOR)
	_rig._distance = 19.0
	_rig.focus(Vector3(32, 0, 14))
	for i in 5:
		var rider := Voxels.build(VoxelProps.thing("rider"))
		add_child(rider)
		rider.position = Vector3(34.3 + 0.9 * (i % 2), 0, 22.0 + i * 1.7)
		var tween := rider.create_tween()
		tween.tween_property(rider, "position:z", rider.position.z - 30.0, 6.0)
		tween.tween_callback(rider.queue_free)
	await _pause(4.5)
	Campaign.mark_prologue()
	_hud.show_end(func() -> Array: return ["Farmi paloi", Rules.section("prologue")["end"], [[Lang.t("Lähde kostamaan"), func() -> void:
		Campaign.start(practice.get("ironman", true), practice.get("person", {}), practice.get("setting", "normal"))
		get_tree().change_scene_to_file("res://town.tscn")]]])


# --- Haaste ja väijytys ---

func _lose_challenge(id: String) -> void:
	if _challenge == id and not _challenge_lost and not _done:
		_challenge_lost = true
		_hud.add_log(Lang.f("Haaste epäonnistui: %s", Rules.section("challenges")[id]["text"].to_lower()))


## Väijytyksessä viholliset odottavat kentän ulkopuolella. He saapuvat reunalta ja kävelevät kentän keskelle.
func _send_away() -> void:
	_waiting.assign(enemies)
	enemies.clear()
	for enemy in _waiting:
		grid.units.erase(enemy.cell)
	var goal: Vector3i = _map.get("ambush", _waiting[0].cell)
	var routes := grid.routes_to(goal)
	# Jokaiselle oma paikka kohteen ympäriltä, yksi ruutu väliä.
	var spots: Array = routes.keys().filter(func(c: Vector3i) -> bool: return c.z == goal.z and posmod(c.x - goal.x + c.y - goal.y, 2) == 0 and routes[c] <= 12.0 and c != player.cell and grid.is_free(c))
	spots.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return routes[a] < routes[b] if routes[a] != routes[b] else a < b)
	for i in _waiting.size():
		_waiting[i].home = spots[i] if i < spots.size() else goal
		_waiting[i].route = []
		_waiting[i].errand = {}
		_waiting[i].hide()
	player.face(goal)
	var best := INF
	for x in grid.size.x:
		for y in grid.size.y:
			var c := Vector3i(x, y, 0)
			if (x in [1, grid.size.x - 2] or y in [1, grid.size.y - 2]) and grid.is_free(c) and routes.has(c) and Combat.distance(c, _start) >= int(Rules.section("nature")["ambush_away"]) and routes[c] < best:
				best = routes[c]
				_entry = c
	if _entry == NO_CELL:
		_entry = goal
	for sign: Array in [[_entry, Lang.t("Rosvot saapuvat tästä")], [goal, Lang.t("Rosvot menevät tänne")]]:
		var label := _goal_label.duplicate() as Label3D
		label.text = sign[1]
		add_child(label)
		label.position = Unit.cell_to_world(sign[0]) + Vector3(0, 1.8, 0)
		label.show()


func _arrive() -> void:
	for enemy in _waiting:
		var c := grid.nearest_free(_entry)
		enemy.cell = c
		enemy.position = Unit.cell_to_world(c)
		grid.units[c] = enemy
		enemy.march = true
		enemy.face(enemy.home)
		enemies.append(enemy)
	_waiting.clear()
	_hud.add_log(Lang.t("Rosvot saapuivat!"))
	for enemy: Unit in enemies.duplicate():
		if state != State.OVER and enemy.hp > 0:
			await _check_wires(enemy)   # lanka voi olla saapumisruudussa
	if state != State.OVER:
		_spot()


# --- Ruumiit ---

func _corpse_near() -> Dictionary:
	for body in _corpses:
		if _beside(body["cell"], player.cell):
			return body
	return {}


## Ruumiin raahaaminen: ote maksaa toiminnon, ja sen jälkeen liike on puolet. Ampuminen tai isku irrottaa otteen.
func try_drag() -> bool:
	if state != State.PLAYER:
		return false
	_note("raahaus")
	if not _dragged.is_empty():
		_dragged = {}
		_hud.add_log(Lang.t("Päästit ruumiista irti"))
		_refresh_player_view()
		return true
	var body := _corpse_near()
	if body.is_empty() or player.actions <= 0 or player.prone:
		return false
	_begin_busy()
	player.actions -= 1
	_dragged = body
	player.face(body["cell"])
	await _pause(0.3)
	_finish_player_action()
	return true


## Ruumis liukuu askeleen pelaajan perässä.
func _pull_body(path: Array[Vector3i]) -> Tween:
	if _dragged.is_empty() or path.is_empty() or path[0].z != player.cell.z:
		return null
	var tween := create_tween()
	var before := player.cell
	for next in path:
		if next.z != before.z:
			break
		tween.tween_property(_dragged["node"], "position", Unit.cell_to_world(before), Unit.STEP_TIME * Combat.plan(next - before).length())
		before = next
	return tween


## Ruumis jää ruutuun, josta pelaaja viimeksi lähti. Toiseen kerrokseen se ei tule mukana.
func _drop_behind(from: Vector3i, path: Array[Vector3i], pull: Tween) -> void:
	if pull != null:
		pull.kill()
	if _dragged.is_empty():
		return
	var body := _dragged
	var way: Array[Vector3i] = [from]
	way.append_array(path)
	for i in range(1, way.find(player.cell) + 1):
		if way[i].z != body["cell"].z:
			_dragged = {}
			_hud.add_log(Lang.t("Ruumis jäi jälkeen"))
			break
		body["cell"] = way[i - 1]
	body["node"].position = Unit.cell_to_world(body["cell"])


## Ruumiin nähnyt vihollinen etsii tappajaa, mutta ei tiedä, missä pelaaja on.
func _find_corpses() -> void:
	for body in _corpses:
		if body["side"] != 1:
			continue
		for enemy in enemies:
			if enemy.alert or enemy in body["seen"] or Combat.distance(enemy.cell, body["cell"]) > int(Rules.section("alert")["back_sight" if _back_turned(enemy, body["cell"]) else "corpse_sight"]) or not Combat.can_see(grid, enemy.cell, body["cell"]):
				continue
			body["seen"].append(enemy)
			enemy.search = int(Rules.section("alert")["search_turns"])
			enemy.search_at = body["cell"]
			enemy.face(body["cell"])
			_say(enemy, Lang.t("löysi ruumiin ja etsii tappajaa"), "?", Color("ffd040"))


# --- Vartiokierrokset ---

## Jokaisesta ryhmästä yksi vartija saa 6-10 ruudun lenkin.
func _plan_patrols() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash([map_seed, map_kind, "vartiot"])
	var laps := 0
	var left: Array = enemies.filter(func(e: Unit) -> bool: return not e.alert)
	while not left.is_empty():
		var group: Array = [left.pop_front()]
		var i := 0
		while i < group.size():
			for other: Unit in left.duplicate():
				if Combat.distance(other.cell, group[i].cell) <= 6:
					group.append(other)
					left.erase(other)
			i += 1
		group = group.filter(func(e: Unit) -> bool: return e.cell.z == 0 and not e.data.get("boss", false) and not Rules.has_tag(e.weapons[0], "rifle"))
		while not group.is_empty():
			var guard: Unit = group.pop_at(luck.randi_range(0, group.size() - 1))
			guard.route = _make_route(guard.cell, luck, guard)
			if not guard.route.is_empty():
				if laps < maxi(1, enemies.size() / 2):   # muut lähtevät kierrokselle myöhemmin
					_begin_lap(guard)
					laps += 1
				break
	var stay: Array = Rules.section("errands")["stay"]
	for enemy in enemies:
		enemy.idle = luck.randi_range(0, stay[1])


# --- Arki: tietämättömät viholliset kulkevat asioillaan (kohta 131) ---

## Tarkka-ampujat ja ylhäällä olevat pysyvät paikoillaan. Pomot liikkuvat aina, ylhäällä vain tasanteillaan.
func _lives(enemy: Unit) -> bool:
	if not _errands or enemy.march or enemy.data.get("thing", false) or enemy.weapons.is_empty() or _group() == "prologue":
		return false
	return _is_chief(enemy) or (enemy.cell.z == 0 and not Rules.has_tag(enemy.weapons[0], "rifle"))


func _is_chief(enemy: Unit) -> bool:
	return enemy == _boss or enemy == _named or enemy.data.get("boss", false)


## Pysyykö matka samalla tasolla: maassa maassa, ylhäällä tasanteilla ja silloilla.
func _keeps_level(enemy: Unit, reach: Dictionary, c: Vector3i) -> bool:
	return Grid.path_to(reach, c).all(func(step: Vector3i) -> bool: return (step.z > 0) == (enemy.cell.z > 0))


func _begin_lap(enemy: Unit) -> void:
	enemy.errand = {"kind": "lap", "left": enemy.route.size()}
	enemy.last_errand = "lap"


func _under_way(enemy: Unit) -> bool:
	return not enemy.errand.is_empty() and (enemy.errand["kind"] == "lap" or enemy.cell != enemy.errand["spot"])


func _end_errand(enemy: Unit) -> void:
	var rest: Array = Rules.section("errands")["rest"]
	enemy.errand = {}
	enemy.idle = rng.randi_range(rest[0], rest[1])


## Tämän vuoron matka. free = [montako saa vielä lähteä liikkeelle, montako saa vielä valita asian tällä vuorolla].
func _errand_path(enemy: Unit, free: Array) -> Array[Vector3i]:
	var none: Array[Vector3i] = []
	if enemy.errand.is_empty():
		if enemy.idle > 0:
			enemy.idle -= 1
			return none
		if free[0] <= 0 or free[1] <= 0:
			return none
		free[1] -= 1   # haku on raskas, joten yksi kerrallaan
		if not _pick_errand(enemy, free):
			return none
	var job := enemy.errand
	if job["kind"] == "lap":
		var lap := _next_on_route(enemy)
		job["left"] -= maxi(1, lap.size())
		if job["left"] <= 0:
			_end_errand(enemy)
		return lap.slice(0, int(Rules.section("errands")["pace"]))
	if enemy.cell == job["spot"]:
		if not job.has("there"):
			job["there"] = true
			enemy.turn_to(job["look"])
		var mate: Unit = job.get("mate")
		if mate == null or not is_instance_valid(mate) or mate.hp <= 0 or mate.alert or mate.errand.get("prop", NO_CELL) != job["prop"] or mate.errand.has("there"):
			job["wait"] -= 1
		if job["wait"] <= 0:
			_end_errand(enemy)
		return none
	if not grid.is_free(job["spot"]) or (not job["kind"] in ["warm", "stroll"] and not grid.props.has(job["prop"])):
		_end_errand(enemy)
		return none
	var steps := int(Rules.section("errands")["pace"])
	var path: Array[Vector3i] = []
	path.assign(job.get("way", []).slice(0, steps))
	if path.is_empty() or not path.all(grid.is_free):
		var reach := grid.flood(enemy.cell, float(Rules.section("errands")["reach"]) * 1.5)
		job["way"] = Array(Grid.path_to(reach, job["spot"])) if reach["cost"].has(job["spot"]) and _keeps_way(enemy, reach, job["spot"]) and _keeps_level(enemy, reach, job["spot"]) else []
		path.assign(job["way"].slice(0, steps))
	job["way"] = job["way"].slice(path.size())
	if path.is_empty():
		job["stuck"] = job.get("stuck", 0) + 1
		if job["stuck"] >= 2:
			_end_errand(enemy)
	elif not job.has("told") and job["kind"] != "stroll" and _seen(enemy):
		job["told"] = true
		_float(enemy, Vector3.ZERO, Lang.t(Rules.section("errands")["needs"][job["kind"]]["text"]), Color("fff0d0"))
	return path


## Valitsee tarpeen, jonka paikka on kentällä ja tarpeeksi lähellä.
func _pick_errand(enemy: Unit, free: Array) -> bool:
	var rules := Rules.section("errands")
	var needs: Dictionary = rules["needs"]
	var taken: Array = enemies.map(func(e: Unit) -> Vector3i: return e.errand.get("spot", NO_CELL))
	var reach := grid.flood(enemy.cell, float(rules["reach"]))
	var chief := _is_chief(enemy)
	var strolls: Array = []
	var options := {}   # tarve -> [[matka, ruutu, suunta, kohde], ...]
	for c: Vector3i in reach["cost"]:
		if (c.z > 0) != (enemy.cell.z > 0) or c == enemy.cell or c in taken or not grid.is_free(c):
			continue
		if chief and reach["cost"][c] >= 3.0 and reach["cost"][c] <= 9.0:
			strolls.append(c)
		for d: Vector3i in Grid.DIRS.slice(0, 4):
			var there := c + d
			var kind: String = "fire" if there.z == 0 and Vector2i(there.x, there.y) in _map["fires"] else (grid.props[there].kind if grid.props.has(there) else "")
			if kind == "":
				continue
			for need: String in needs:
				if kind == needs[need]["at"] or (kind != "fire" and needs[need]["at"] != "fire" and kind in needs[need]["at"]):
					if not options.has(need):
						options[need] = []
					options[need].append([reach["cost"][c], c, -d if needs[need].has("back") else d, there])
	var bag: Array = []
	for need: String in options:
		if need != enemy.last_errand:
			for i in int(needs[need]["weight"]):
				bag.append(need)
	if not enemy.route.is_empty() and enemy.last_errand != "lap":
		for i in int(rules["lap"]):
			bag.append("lap")
	if not strolls.is_empty():
		for i in int(rules["stroll"]):
			bag.append("stroll")
	while not bag.is_empty():
		var need: String = bag[rng.randi_range(0, bag.size() - 1)]
		if need == "lap":
			_begin_lap(enemy)
			free[0] -= 1
			return true
		if need == "stroll":
			for i in 6:
				var goal: Vector3i = strolls[rng.randi_range(0, strolls.size() - 1)]
				if _keeps_way(enemy, reach, goal) and _keeps_level(enemy, reach, goal):
					var look: Vector3i = Grid.DIRS[rng.randi_range(0, 7)]
					_set_errand(enemy, need, [0.0, goal, look, goal + look])
					enemy.errand["way"] = Array(Grid.path_to(reach, goal))
					free[0] -= 1
					return true
			bag = bag.filter(func(other: String) -> bool: return other != need)
			continue
		var spots: Array = options[need]
		spots.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var near := spots.slice(0, 12)
		var spot: Array = near[rng.randi_range(0, near.size() - 1)]
		if _keeps_way(enemy, reach, spot[1]) and _keeps_level(enemy, reach, spot[1]) and (not needs[need].has("pair") or _ask_mate(enemy, need, spot, spots, free)):
			if not needs[need].has("pair"):
				_set_errand(enemy, need, spot)
			enemy.errand["way"] = Array(Grid.path_to(reach, spot[1]))
			free[0] -= 1
			return true
		bag = bag.filter(func(other: String) -> bool: return other != need)
	enemy.idle = int(rules["rest"][1])
	return false


func _set_errand(enemy: Unit, need: String, spot: Array) -> void:
	var stay: Array = Rules.section("errands")["stay"]
	enemy.errand = {"kind": need, "spot": spot[1], "look": spot[2], "prop": spot[3], "wait": rng.randi_range(stay[0], stay[1])}
	enemy.last_errand = need


## Kortteihin tarvitaan kaksi: lähin joutilas tulee samaan pöytään.
func _ask_mate(enemy: Unit, need: String, spot: Array, spots: Array, free: Array) -> bool:
	if free[0] < 2:
		return false
	for other: Array in spots:
		if other[3] != spot[3] or other[1] == spot[1]:
			continue
		var routes := grid.routes_to(other[1])
		var best: Unit = null
		for mate in enemies:
			if mate != enemy and not mate.alert and mate.search <= 0 and mate.errand.is_empty() and _lives(mate) and (mate.cell.z > 0) == (enemy.cell.z > 0) and _keeps_post(mate, other[1]) \
					and routes.get(mate.cell, INF) <= float(Rules.section("errands")["reach"]) and (best == null or routes[mate.cell] < routes[best.cell]):
				best = mate
		if best != null:
			_set_errand(best, need, other)
			_set_errand(enemy, need, spot)
			best.errand["mate"] = enemy
			enemy.errand["mate"] = best
			free[0] -= 1
			return true
	return false


## Suorakaiteen kehä vartijan paikalta. Ahtaassa paikassa edestakainen reitti.
## Kohteen vartija pysyy lähellä kohdetta, kunnes hänet hälytetään.
func _keeps_post(guard: Unit, c: Vector3i) -> bool:
	return guard == null or guard.post.x < 0 or Combat.distance(c, guard.post) <= int(Rules.section("alert")["guard_range"])


## Pysyykö koko matka vartijan alueella. Hälytetty kulkee vapaasti.
func _keeps_way(guard: Unit, reach: Dictionary, c: Vector3i) -> bool:
	return guard.alert or guard.post.x < 0 or Grid.path_to(reach, c).all(func(step: Vector3i) -> bool: return _keeps_post(guard, step))


func _make_route(home: Vector3i, luck: RandomNumberGenerator, guard: Unit = null) -> Array:
	var found: Array = []
	for dims: Vector2i in [Vector2i(2, 3), Vector2i(3, 2), Vector2i(3, 3), Vector2i(2, 4), Vector2i(4, 2), Vector2i(3, 4), Vector2i(4, 3), Vector2i(2, 5), Vector2i(5, 2)]:
		var ring: Array = []
		for x in dims.x:
			ring.append(Vector3i(x, 0, 0))
		for y in range(1, dims.y):
			ring.append(Vector3i(dims.x - 1, y, 0))
		for x in range(dims.x - 2, -1, -1):
			ring.append(Vector3i(x, dims.y - 1, 0))
		for y in range(dims.y - 2, 0, -1):
			ring.append(Vector3i(0, y, 0))
		for i in ring.size():
			var way: Array = range(ring.size()).map(func(k: int) -> Vector3i: return home + ring[(i + k) % ring.size()] - ring[i])
			if way.all(func(c: Vector3i) -> bool: return (c == home or grid.is_free(c)) and _keeps_post(guard, c)):
				found.append(way)
	if not found.is_empty():
		var route: Array = found[luck.randi_range(0, found.size() - 1)]
		if luck.randf() < 0.5:
			route.append(route.pop_front())
			route.reverse()
		return route
	var reach := grid.flood(home, 5.0)
	var ends: Array = reach["cost"].keys().filter(func(c: Vector3i) -> bool: return c.z == home.z and Grid.path_to(reach, c).size() in [3, 4, 5])
	if ends.is_empty():
		return []
	var there: Array = [home] + Array(Grid.path_to(reach, ends[luck.randi_range(0, ends.size() - 1)]))
	if there.any(func(c: Vector3i) -> bool: return c.z != home.z or not _keeps_post(guard, c)):
		return []
	var back := there.slice(1, -1)
	back.reverse()
	return there + back


func _next_on_route(guard: Unit) -> Array[Vector3i]:
	var path: Array[Vector3i] = []
	if guard.route[guard.route_at] != guard.cell:
		var at := guard.route.find(guard.cell)
		if at < 0:
			path = _path_towards(guard, guard.route[guard.route_at], guard.move_range)
			return path
		guard.route_at = at
	for i in int(Rules.section("alert")["patrol_step"]):
		var next: Vector3i = guard.route[(guard.route_at + 1) % guard.route.size()]
		if not grid.is_free(next):
			break
		path.append(next)
		guard.route_at = (guard.route_at + 1) % guard.route.size()
	return path


## Vartijan reitti: seuraavat ruudut kirkkaimpina.
static func _route_tiles(guard: Unit) -> Dictionary:
	var out := {}
	for i in range(guard.route.size() - 1, 0, -1):
		out[guard.route[(guard.route_at + i) % guard.route.size()]] = Color(1.0, 0.55, 0.2, lerpf(1.0, 0.15, float(i - 1) / guard.route.size()))
	return out


func _path_towards(unit: Unit, goal: Vector3i, budget: float) -> Array[Vector3i]:
	var routes := grid.routes_to(goal)
	var reach := grid.flood(unit.cell, budget)
	var best := unit.cell
	for c: Vector3i in reach["cost"]:
		if routes.get(c, INF) < routes.get(best, INF) and _keeps_way(unit, reach, c):
			best = c
	return Grid.path_to(reach, best)


## Etsijä kiertelee kuolinpaikan ympärillä.
func _search_path(enemy: Unit) -> Array[Vector3i]:
	enemy.search -= 1
	if enemy.search == 0:
		_say(enemy, Lang.t("lopetti etsinnän"))
	var reach := grid.flood(enemy.cell, enemy.move_range * 2.0)
	var spots: Array = reach["cost"].keys().filter(func(c: Vector3i) -> bool: return c != enemy.cell and not _fire_map()["front"].has(c) and Combat.distance(c, enemy.search_at) <= int(Rules.section("alert")["search_area"]) and _keeps_way(enemy, reach, c))
	if spots.is_empty() and enemy.post.x >= 0:
		return []
	if spots.is_empty():
		return _path_towards(enemy, enemy.search_at, enemy.move_range * 2.0)
	return Grid.path_to(reach, spots[rng.randi_range(0, spots.size() - 1)])


# --- Hälytyskello ---

func _bell_works() -> bool:
	return _bell != NO_CELL and grid.props.has(_bell) and grid.props.has(_rope)


## Kun joku on huomannut pelaajan, lähin hereillä oleva lähtee soittamaan kelloa.
func _pick_runner() -> void:
	if not _alarm_fresh:
		return
	_alarm_fresh = false
	if not _bell_works() or (is_instance_valid(_runner) and _runner.hp > 0) or enemies.all(func(e: Unit) -> bool: return e.alert):
		return
	var routes := grid.routes_to(_rope)
	_runner = null
	for enemy in enemies:
		if enemy.alert and not enemy.bolting and not enemy.data.get("boss", false) and routes.has(enemy.cell) and (_runner == null or routes[enemy.cell] < routes[_runner.cell]):
			_runner = enemy
	if _runner != null:
		_say(_runner, Lang.t("juoksee soittamaan hälytyskelloa!"), Lang.t("Kellolle!"), Color("ffd040"))


func _run_to_bell(unit: Unit) -> void:
	_stand_up(unit)
	var near := func() -> bool: return unit.cell.z == _rope.z and Combat.plan(unit.cell - _rope).length() < 1.01
	if not near.call():
		var path := _path_towards(unit, _rope, unit.move_range * unit.actions)
		if path.is_empty():
			_runner = null   # tie on poikki
			return
		if _in_sight(path[-1]):
			_rig.focus(Unit.cell_to_world(path[-1]))
		await _move_unit(unit, path, unit.actions)
	if state == State.OVER or unit.hp <= 0 or not near.call() or not _bell_works():
		return
	unit.face(_rope)
	_runner = null
	_effects.text(Unit.cell_to_world(_bell) + Vector3(0, 1.5, 0), Lang.t("KLANG KLANG!"), Color("ffc861"))
	_sounds.play("bell", Unit.cell_to_world(_bell))
	_hud.add_log(Lang.t("Hälytyskello soi: koko kenttä tietää sinusta"))
	_wake_all()
	for enemy in enemies:
		enemy.search = 0
		_forget_dead(unit)
		if enemy != unit and not unit.known.is_empty():
			_learn(enemy, unit.known)
	await _pause(0.8)


func _stand_up(unit: Unit) -> void:
	if unit.prone:
		unit.set_prone(false)
		unit.actions -= 1


## Pahasti haavoittunut nemesis juoksee kentän reunalle ja karkaa, junassa hän hyppää kyydistä. Saarrettuna palauttaa false: hän taistelee.
func _slip_away(unit: Unit) -> bool:
	var on_edge := _by_drop if _train != null else func(c: Vector3i) -> bool: return c.z == 0 and (c.x == 0 or c.y == 0 or c.x == grid.size.x - 1 or c.y == grid.size.y - 1)
	if not on_edge.call(unit.cell):
		# Kohta 169: liikkumiseen menee vain osa toiminnoista, jotta karkaavan ehtii saada kiinni.
		var moves := maxi(1, floori(unit.actions * float(Rules.section("nemesis")["escape_actions"])))
		if _escape(unit, on_edge, moves).is_empty():
			return false
		_stand_up(unit)
		moves = mini(moves, unit.actions)
		if not unit.retreat_shown:
			unit.retreat_shown = true
			_float(unit, Vector3.ZERO, Lang.t("Karkuun!"), Color("ffd040"))
			if _seen(unit):
				_hud.add_log(Lang.f("%s yrittää karata kentän reunalle!" if _train == null else "%s yrittää hypätä junasta!", unit.display_name))
			await _pause(0.4)
		var path := _escape(unit, on_edge, moves)
		if not path.is_empty():
			if _in_sight(path[-1]):
				_rig.focus(Unit.cell_to_world(path[-1]))
			await _move_unit(unit, path, moves)
	if state == State.OVER or unit.hp <= 0:
		return true
	if not on_edge.call(unit.cell):
		await _parting_act(unit)
		return true
	if _train != null:
		_off_train(unit, Lang.t("hyppäsi junasta"))
		return true
	enemies.erase(unit)
	grid.units.erase(unit.cell)
	unit.hide()
	_hud.add_log(Lang.f("%s karkasi", unit.display_name))
	if unit == _named:
		_named_away()
		return true
	_slipped = true
	_finish("fail")
	return true


## Karkaavan loput toiminnot: laukaus, jos siitä on hyötyä, muuten lataus tai haavojen hoito. Ei liiku enää.
func _parting_act(unit: Unit) -> void:
	while unit.actions > 0 and unit.hp > 0 and state != State.OVER:
		_look(unit)
		var target := _pick_target(unit)
		if target != null and not unit.pal.is_empty() and unit.pal["gun"] != "":
			_best_gun_first(unit, target)
		if unit.weapons.is_empty():
			return
		var gun: String = unit.weapons[0]
		unit.hold(gun)
		var value := 0.0 if target == null else EnemyAI.shot_value(grid, unit, unit.cell, target.cell)
		if value > 0.0 and unit.ammo[gun] > 0 and unit.shots_left > 0 and unit.actions >= int(Rules.weapon(gun).get("actions", 1)) \
				and unit.fired.get(gun, 0) < int(Rules.weapon(gun).get("max_shots", 99)):
			unit.actions = unit.actions - int(Rules.weapon(gun).get("actions", 1)) if unit.shots_left > 1 else 0
			await _ai_shoot(unit, gun, target)
		elif unit.can_reload(gun) and (unit.ammo[gun] == 0 or unit.bandages + unit.kits <= 0):
			unit.actions -= 1
			unit.reload(gun)
			_sounds.play("reload", unit.position)
			_say(unit, Lang.t("lataa aseen"), Lang.t("Lataa"))
		elif not _ai_treat(unit, 0.0):
			if not unit.can_reload(gun):
				return
			unit.actions -= 1
			unit.reload(gun)
			_sounds.play("reload", unit.position)
			_say(unit, Lang.t("lataa aseen"), Lang.t("Lataa"))
		await _beat(unit, 0.4)


## Voiko ruudusta hypätä junan viereen maahan?
func _by_drop(c: Vector3i) -> bool:
	for step: Vector3i in [Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(1, 0, 0), Vector3i(-1, 0, 0)]:
		var next := c + step
		if not grid.in_bounds(next) or grid.props.has(next) or grid.units.has(next) or grid.blocked.has(next):
			continue
		while next.z >= 0 and not grid.standable(next):
			next += Grid.BELOW
		if next.z < 0:
			return true
	return false


func _nearest_drop(from: Vector3i) -> Vector3i:
	var routes := grid.routes_to(from)
	var best := NO_CELL
	for c: Vector3i in routes:
		if (best == NO_CELL or routes[c] < routes[best]) and grid.is_free(c) and _by_drop(c):
			best = c
	return best


## Nimetty karkasi. Tehtävä jatkuu ilman häntä.
func _named_away() -> void:
	_named_left = true
	for other: Unit in enemies + friends + [_named, player]:
		if other.aiming != null and (other == _named or other.aiming == _named):
			_stop_aiming(other)
	if _named == _code_holder and not _looted and not _has_code and not _safe_open:
		_has_code = true
		_hud.add_log(Lang.f("%s pudotti kassakaapin koodin: sait sen", _named.display_name))
	_named.hp = 0
	_named.hide_marker()
	_check_over()


# --- Hevosen vihellys ---

## Lähin kentän reunan ruutu, johon pelaaja pääsee kävellen.
func _nearest_edge(from := player.cell) -> Vector3i:
	var routes := grid.routes_to(from)
	var best := NO_CELL
	for c: Vector3i in routes:
		if c.z == 0 and (c.x == 0 or c.y == 0 or c.x == grid.size.x - 1 or c.y == grid.size.y - 1) and grid.is_free(c) \
				and (best == NO_CELL or routes[c] < routes[best]):
			best = c
	return best


## Hevosen paikka: lähin reunan ruutu, jossa hevonen ei tuki pelaajan reittiä. Jos sellaista ei ole, lähin.
func _horse_edge() -> Vector3i:
	var routes := grid.routes_to(player.cell).duplicate()
	var edges: Array = routes.keys().filter(func(c: Vector3i) -> bool:
		return c.z == 0 and (c.x == 0 or c.y == 0 or c.x == grid.size.x - 1 or c.y == grid.size.y - 1) and grid.is_free(c))
	edges.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return routes[a] < routes[b])
	for c: Vector3i in edges.slice(0, 40):
		if not _shuts_in(c):
			return c
	return NO_CELL if edges.is_empty() else edges[0]


## Jäisikö pelaaja suljettuun koloon, jos ruutu tukitaan.
func _shuts_in(c: Vector3i) -> bool:
	# Jos ruudun ympäri pääsee vierekkäisiä ruutuja pitkin, se ei voi katkaista reittiä. Koko kentän haku tarvitaan vain ahtaassa.
	var ring: Array = Grid.DIRS.map(func(d: Vector3i) -> Vector3i: return c + d).filter(func(n: Vector3i) -> bool: return n == player.cell or grid.is_free(n))
	var linked: Array = ring.slice(0, 1)
	for n: Vector3i in linked:
		for d: Vector3i in Combat.ORTHOGONAL:
			if n + d in ring and not n + d in linked:
				linked.append(n + d)
	if linked.size() == ring.size():
		return false
	var before: int = grid.routes_to(player.cell).size()
	grid.blocked[c] = ""   # vain haun ajaksi, joten muistissa olevat reitit ja näkölinjat pysyvät voimassa
	var after: int = grid.flood(player.cell, 15.0, true)["cost"].size()
	if after < 150:   # pieni alue: lasketaan loppuun, onko se umpikolo
		after = grid.flood(player.cell, INF, true)["cost"].size()
		grid.blocked.erase(c)
		return after < before / 2
	grid.blocked.erase(c)
	return false


## Kerran tehtävässä: hevonen saapuu lähimpään reunaan, ja sen vierestä voi paeta.
func try_whistle() -> bool:
	if state != State.PLAYER or player.actions <= 0 or mission.is_empty() or _whistled or _cave:
		return false
	_note("vihellys")
	var c := _horse_edge()
	if c == NO_CELL:
		_hud.add_log(Lang.t("Hevonen ei pääse luoksesi täältä"))
		return false
	_begin_busy()
	player.actions -= 1
	_whistled = true
	_horse_cell = c
	_horse_turn = turn_number + Campaign.horse_turns()
	_exit_overlay.show_tiles(_exit_tiles())
	_effects.text(player.position, Lang.t("Fiuuu!"), PLAYER_COLOR)
	_hud.add_log(Lang.f("Vihelsit hevosen: se saapuu kentän reunaan %d vuoron päästä", (_horse_turn - turn_number)))
	await _pause(0.5)
	_finish_player_action()
	return true


func _bring_horse() -> void:
	if not grid.is_free(_horse_cell) or _shuts_in(_horse_cell):
		var other := _horse_edge()
		if other == NO_CELL:
			return   # yritetään uudelleen seuraavalla vuorolla
		_horse_cell = other
	_horse = Voxels.build(VoxelProps.thing("horse"))
	add_child(_horse)
	_horse.position = Unit.cell_to_world(_horse_cell)
	# Pää kohti kenttää.
	var inside := Vector2(signf(grid.size.x / 2.0 - _horse_cell.x), 0) if _horse_cell.x in [0, grid.size.x - 1] else Vector2(0, signf(grid.size.y / 2.0 - _horse_cell.y))
	_horse.rotation.y = atan2(-inside.x, -inside.y)
	grid.blocked[_horse_cell] = Lang.t("Hevosesi: pakene sen vierestä")
	grid.changed()
	_exit_overlay.show_tiles(_exit_tiles())
	_hud.add_log(Lang.t("Hevosesi saapui. Pakene sen vierestä [G]"))


# --- Suojasta suojaan ---

func _sheltered(c: Vector3i) -> bool:
	return Combat.ORTHOGONAL.any(func(d: Vector3i) -> bool: return grid.props.has(c + d))


func _dash_bonus() -> float:
	if player.stat("dash") <= 0.0 or player.actions <= 0 or not _sheltered(player.cell):
		return 0.0
	return float(Rules.section("abilities")["dash_bonus"])


## Rynnäkkö: lisää liikettä, kun liike päättyy vihollisen viereen.
func _charge_bonus() -> float:
	return player.stat("charge") if player.actions > 0 else 0.0


func _bonus_at(c: Vector3i) -> float:
	var bonus := _dash_bonus() if _sheltered(c) else 0.0
	if _charge_bonus() > bonus and enemies.any(func(e: Unit) -> bool: return _seen(e) and Combat.can_strike(grid, c, e.cell)):
		bonus = _charge_bonus()
	return bonus


func _move_price(c: Vector3i) -> int:
	var distance: float = maxf(0.1, _move_cost[c] - _bonus_at(c))
	var price := clampi(player.action_cost(distance, _own_pace()), 1, maxi(1, player.actions))
	if _on_rest(c):
		return 0 if _move_cost[c] <= _rest["free"] + 0.001 else mini(price, _rest["price"])
	return price


## Riittääkö keskeytyneen liikkeen loppumatka ruutuun.
func _on_rest(c: Vector3i) -> bool:
	return not _rest.is_empty() and _move_cost[c] <= _rest["left"] + 0.001


## Loppumatka, kun matkalla ruutuun wanted pysähdytään ruutuun stop ja siitä maksetaan paid. Kutsu ennen liikettä.
func _rest_after(wanted: Vector3i, stop: Vector3i, paid: int) -> Dictionary:
	var gone: float = _move_cost[stop]
	if _on_rest(wanted):
		var price := int(_rest["price"])
		var left: float = _rest["left"] - gone
		return {"left": left, "free": left if paid > 0 or price == 0 else _rest["free"] - gone, "price": 0 if paid > 0 else price}
	if wanted == stop:
		return {}
	var left: float = _move_cost[wanted] - gone
	var unpaid := maxi(0, _move_price(wanted) - paid)
	var ready: float = paid * player.move_range * _own_pace() - gone
	return {"left": left, "free": left if unpaid == 0 else clampf(maxf(ready, float(_rest.get("free", 0.0)) - gone), 0.0, left), "price": unpaid}


## Mihin pelaaja pääsee. Pidennetyllä liikkeellä voi pysähtyä vain suojaan tai vihollisen viereen.
func _find_reach() -> void:
	var stuck := player.prone and not _under_rock(player)
	var budget := 0.0 if stuck else player.move_range * _own_pace() * player.actions
	var bonus := 0.0 if player.prone else maxf(_dash_bonus(), _charge_bonus())
	var rest := 0.0 if stuck else float(_rest.get("left", 0.0))
	grid.pace = _own_pace()
	_reach = grid.flood(player.cell, maxf(budget + bonus, rest), false, true)
	_move_cost = _reach["cost"].duplicate()
	for c: Vector3i in _move_cost:
		if _move_cost[c] > rest + 0.001 and _move_cost[c] > budget + 0.001 and _move_cost[c] > budget + _bonus_at(c) + 0.001:
			_reach["cost"].erase(c)


## Mitä pelaaja voi tehdä tässä ruudussa: "loot", "flee" tai "".
func _action_here() -> String:
	if _can_raise():
		return "raise"
	if _target != NO_CELL and not _looted and player.actions > 0 and player.cell.z == _target.z and Rules.section("objectives")[_goal()].has("act") \
			and Combat.plan(player.cell - _target).length() < 1.5 and (_safe == NO_CELL or _safe_open or _has_code):
		return "loot"
	if _coupling_near() != NO_CELL and player.actions >= int(Rules.section("train")["uncouple_actions"]):
		return "uncouple"
	if _done:
		return ""
	if _horse != null and player.cell.z == 0 and Combat.plan(player.cell - _horse_cell).length() < 1.5:
		return "flee"
	if not mission.is_empty() and not _looted and _is_exit(player.cell):
		return "flee"
	return ""


func act() -> void:
	if state != State.PLAYER:
		return
	_note("toimi", _action_here())
	match _action_here():
		"raise":
			await _raise()
		"loot":
			_begin_busy()
			player.actions -= 1
			player.face(_target)
			_looted = true
			_goal_label.hide()
			match _goal():
				"rescue", "hanging":
					_prisoner.captive = false
					_arm_prisoner()
					_effects.text(_prisoner.position, Lang.t("Kiitos!"), FRIEND_COLOR)
					_hud.add_log(Lang.f("%s seuraa sinua, vie hänet lähtöpaikalle", _prisoner.display_name))
				"burn":
					_effects.text(player.position, Lang.t("Pois täältä!"), Color("ff9040"))
					_hud.add_log(Lang.t("Lanka palaa, talo syttyy pian. Palaa lähtöpaikalle"))
					tnt_list.append({"cell": _target, "turns": int(Rules.section("missions")["burn_fuse"]), "node": _target_node, "owner": player, "kind": "fire", "wire": false})
					grid.blocked.erase(_target)
				_:
					if _target_node != null:
						_target_node.hide()
						grid.blocked.erase(_target)
						grid.changed()
					for body in _bodies:
						body["node"].hide()
					_effects.text(player.position, Lang.t("Mukana!"), Color("ffc861"))
					_hud.add_log(Lang.t("Palaa lähtöpaikalle"))
			await _pause(0.6)
			_finish_player_action()
		"uncouple":
			var c := _coupling_near()
			_begin_busy()
			player.actions -= int(Rules.section("train")["uncouple_actions"])
			player.face(c)
			_detach(c.x)
			if state == State.OVER:
				return
			await _pause(0.9)
			_finish_player_action()
		"flee":
			if _flee_asked:
				_finish("flee")
			else:
				_flee_asked = true
				_refresh_player_view()


# --- Liikkuva juna ---

func _can_lie() -> bool:
	return player.stat("prone") > 0.0 or player.prone or (_train != null and player.cell.z > 0)


## Tunnelit arvotaan kentän siemenestä: [varoitusvuoro, kesto]. Juna on sisällä varoitusta seuraavat vuorot.
func _tunnel_at(turn: int) -> int:
	var rules := Rules.section("train")
	if _tunnels.is_empty():
		_tunnel_rng.seed = hash([map_seed, "tunneli"])
		_tunnels.append([int(rules["tunnel_first"]), _tunnel_rng.randi_range(rules["tunnel_turns"][0], rules["tunnel_turns"][1])])
	while _tunnels[-1][0] < turn:
		var out: int = _tunnels[-1][0] + _tunnels[-1][1] + 1   # ensimmäinen vuoro ulkona
		_tunnels.append([out + _tunnel_rng.randi_range(rules["tunnel_gap"][0], rules["tunnel_gap"][1]), _tunnel_rng.randi_range(rules["tunnel_turns"][0], rules["tunnel_turns"][1])])
	for one: Array in _tunnels:
		if one[0] == turn:
			return one[1]
	return 0


## Varoitus näkyy pelaajan vuoron, ja juna menee tunneliin vihollisten vuoron jälkeen.
func _tunnel_due() -> bool:
	return _train != null and _tunnel == 0 and _tunnel_at(turn_number) > 0


## Onko hahmo tunnelissa katolla: hän ei voi nousta eikä liikkua muuten kuin tikkaita alas.
func _under_rock(unit: Unit) -> bool:
	return _tunnel > 0 and unit.cell.z > 0


func _enter_tunnel() -> void:
	_tunnel = _tunnel_at(turn_number)
	if not mission.is_empty():
		Campaign.meet("tunneli")
	grid.capped = true
	for unit: Unit in grid.units.values():
		if unit != player and unit.cell.z > 0 and not unit.prone and (unit.side == 0 or rng.randf() < float(Rules.section("train")["duck"])):
			unit.set_prone(true)
			_ducked.append(unit)
	_hud.show_turn("Tunneli", ENEMY_COLOR)
	_sounds.play("rumble", player.position, 7.0)
	_sounds.loop("train", -5.0, 0.7)
	_train.tunnel(true)
	_hud.dial.dark = true
	_scenery.go_dark(true)
	if _rainfall != null:
		_rainfall.hide()
	await _pause(0.8)
	for unit: Unit in grid.units.values():
		if state != State.OVER and unit.cell.z > 0 and not unit.prone:
			_off_train(unit, Lang.t("osui tunnelin kattoon ja putosi junasta"))
	if state == State.OVER:
		return
	_set_sight()
	_update_fog()
	await _pause(0.6)


func _leave_tunnel() -> void:
	_tunnel = 0
	grid.capped = false
	_train.tunnel(false)
	_hud.dial.dark = false
	_scenery.go_dark(false)
	_sounds.loop("train", 0.0 if _weather.is_empty() else 8.0)
	if _rainfall != null:
		_rainfall.show()
	for unit in _ducked:
		if is_instance_valid(unit) and unit.hp > 0 and unit.prone and unit.cell.z > 0:
			unit.set_prone(false)
	_ducked.clear()
	_set_sight()
	_update_fog()
	await _pause(0.8)


## Kytkin, jonka pelaaja voi irrottaa. Hänen pitää seistä veturin puolella, jotta hän ei jää kyydistä.
func _coupling_near() -> Vector3i:
	if _train != null and player.cell.z == 0:
		for y in [-1, 0, 1]:
			var c := player.cell + Vector3i(-1, y, 0)
			if grid.props.has(c) and grid.props[c].kind == "j":
				return c
	return NO_CELL


## Vaunut ruudusta x taaksepäin jäävät junasta. Kassakaapin vaunu on aina veturin puolella.
func _detach(x: int) -> void:
	if x < _start.x:
		return   # nämä vaunut irtosivat jo etummaisen kytkimen mukana
	var gone := Node3D.new()
	add_child(gone)
	for list: Dictionary in [grid.props, grid.floors]:
		for c: Vector3i in list.keys():
			if c.x <= x:
				list[c].node.reparent(gone)
				list.erase(c)
	for foot: Vector3i in grid.ladders.keys():
		if foot.x <= x:
			var top: Vector3i = grid.ladders[foot]
			var door := Vector3i(x + 1, _map["train"]["mid"], 0)
			grid.ladders.erase(foot)
			if top.x > x and grid.standable(door):
				grid.ladders[door] = top   # jäljelle jäävän vaunun päädyssä: niille noustaan nyt ovelta
				grid.hung[door] = foot
				_ladder_nodes[door] = _ladder_nodes[foot]
			else:
				_ladder_nodes[foot].reparent(gone)
			_ladder_nodes.erase(foot)
	for c: Vector2i in grid.deck.keys():
		if c.x <= x:
			grid.deck.erase(c)
	for lamp: Dictionary in _scenery.lamps.duplicate():
		if lamp["cell"].x <= x:
			_scenery.put_out(lamp)
	for list: Array in [_dropped, _bags, _corpses, tnt_list]:
		for item: Dictionary in list.duplicate():
			if item["cell"].x <= x:
				item["node"].reparent(gone)
				list.erase(item)
	for cloud: Dictionary in smokes.duplicate():
		if cloud["cells"].all(func(c: Vector3i) -> bool: return c.x <= x):
			cloud["node"].reparent(gone)
			smokes.erase(cloud)
	_flames.cut(x)
	_put_out(func(c: Vector3i) -> bool: return c.x <= x)
	if not _dragged.is_empty() and not _dragged in _corpses:
		_dragged = {}
	_update_smoke()
	_train.detach(x, gone)
	grid.changed()
	_sounds.play("collapse", Vector3(x, 0, player.position.z))
	_start = Vector3i(x + 1, _map["train"]["mid"], 0)
	_exit_from = turn_number + int(Rules.section("train")["horse_delay"])
	_exit_overlay.show_tiles(_exit_tiles())
	_hud.add_log(Lang.t("Kytkin irtosi, vaunut jäävät jälkeen"))
	var tween := create_tween()
	tween.tween_property(gone, "position:x", -90.0, 6.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(gone.hide)
	for unit: Unit in grid.units.values():
		if unit.cell.x <= x and state != State.OVER:
			unit.reparent(gone)
			_off_train(unit, Lang.t("jäi irronneeseen vaunuun"), false)


## Junasta pudonnut on karannut: ei tappoa eikä saalista. Pelaaja epäonnistuu mutta jää henkiin.
func _off_train(unit: Unit, words: String, falls := true) -> void:
	_hud.add_log(Lang.f("%s %s", [unit.display_name, words]))
	_effects.text(unit.position, (Lang.t("Hyppäsi junasta!") if words.begins_with(Lang.t("hyppäsi")) else Lang.t("Putosi junasta!")) if falls else Lang.t("Jäi jälkeen!"), Color("ffd040"))
	for other: Unit in enemies + friends:
		if (other == unit and other.aiming != null) or other.aiming == unit:
			_stop_aiming(other)
	grid.units.erase(unit.cell)
	enemies.erase(unit)
	friends.erase(unit)
	if falls:
		unit.fall_to(Vector3i(unit.cell.x, unit.cell.y, -1))
	if unit == player:
		_fail_title = "Putosit junasta" if falls else "Jäit junasta"
		_fell_off = true
		_check_over()
		return
	if not unit.pal.is_empty():
		unit.pal["hp"] = unit.hp
		unit.pal["injuries"] = unit.injuries.duplicate()
		unit.pal["scars"] = unit.scars.duplicate()
		_returning.append(unit.pal)
	elif unit == _boss:
		_slipped = true
	elif unit == _named:
		_named_left = true
	if unit == _code_holder and not _looted and not _has_code and not _safe_open:
		_has_code = true
		_hud.add_log(Lang.t("Kassakaapin koodi jäi junaan: sait sen"))
	unit.hp = 0
	unit.hide_marker()
	if falls:
		create_tween().tween_callback(unit.hide).set_delay(0.7)
	_check_over()


## Putoaako hahmo junasta, jos häntä työnnetään näin monta ruutua pelaajasta poispäin?
func _shoves_off(unit: Unit, tiles: int) -> bool:
	if _train == null or unit.data.get("thing", false):
		return false
	var way := Combat.plan(unit.cell - player.cell).normalized()
	var step := Vector3i(roundi(way.x), roundi(way.y), 0)
	var c := unit.cell
	for i in tiles:
		var next := c + step
		if not grid.in_bounds(next) or grid.props.has(next) or grid.units.has(next) or grid.blocked.has(next) \
				or (step.x != 0 and step.y != 0 and not Combat.can_strike(grid, c, next)):
			return false
		if not grid.standable(next):
			while not grid.standable(next):
				next += Grid.BELOW
			return next.z < 0
		c = next
	return false


func _shove_note(unit: Unit, tiles: int) -> String:
	return Lang.f("\nOsuma työntää junasta: %s karkaa, ei tappoa eikä saalista", unit.display_name) if _shoves_off(unit, tiles) else ""


# --- Aseen valinta ja tähtäys ---

## Pelaajan aseet järjestyksessä: [[näppäin, tunnus], ...].
func _arsenal() -> Array:
	var ones: Array = player.weapons.filter(func(id: String) -> bool: return Rules.weapon(id)["class"] == "one")
	var twos: Array = player.weapons.filter(func(id: String) -> bool: return Rules.weapon(id)["class"] == "two")
	var out: Array = []
	for i in ones.size():
		out.append([["1", "2"][i], ones[i]])
	for id: String in twos:
		out.append(["3", id])
	return out + [["4", player.melee_weapon if player.melee_weapon != "" else "knife"], ["5", "tnt"], ["6", "bandage"]] + ([["8", "trap"]] if _traps > 0 else [])


## Mitä valitulla aseella voi tehdä. H vaihtaa seuraavaan.
func _modes(id: String) -> Array[String]:
	var out: Array[String] = [""]
	match Rules.base(id) if id != "" else "":
		"", "tnt", "smoke", "fire", "nail", "trap", "hook", "hands", "duel", "bandage": return out
		"knife":
			if not player.knives.is_empty():
				out.append("throw")
			if player.stat("rain") > 0.0 and player.knives.size() > 1:
				out.append("rain")
		"axe": out.append("sweep")
		"machete": out.append("double")
	var data := Rules.weapon(id)
	if Rules.has_tag(id, "melee"):
		out.append("kick")
	if data.has("cone_deg"):
		if player.ammo[id] >= 2:
			out.append("both")
		if player.count("slug") > 0:
			out.append("slug")
	elif data.has("headshot_multiplier"):
		out.append("head")
		if player.stat("fan") > 0.0 and Rules.has_tag(id, "revolver"):
			out.append("fan")
		if Rules.has_tag(id, "bow"):
			out.append_array(ARROWS.filter(func(arrow: String) -> bool: return player.count(arrow) > 0))
		if _partner(id) != "":
			out.append_array(["dual", "dual_head"])
	return out


## Toinen ladattu yhden käden ase yhtäaikaiseen laukaukseen. Haulikot ampuvat aina erikseen.
func _partner(id: String, unit: Unit = player) -> String:
	if unit.stat("dual") <= 0.0 or Rules.weapon(id)["class"] != "one" or Rules.has_tag(id, "shotgun"):
		return ""
	for other: String in unit.weapons:
		if other != id and Rules.weapon(other)["class"] == "one" and not Rules.has_tag(other, "shotgun") and unit.ammo[other] > 0:
			return other
	return ""


func _mode_name() -> String:
	if Rules.weapon(weapon).has("cone_deg") and mode == "":
		return Lang.t("1 piippu")
	if Rules.has_tag(weapon, "melee") and mode == "":
		return "isku"
	return {"fire_arrow": Lang.t("tulinuoli"), "poison_arrow": Lang.t("myrkkynuoli"), "slug": Lang.t("täyteisluoti"), "": "vartalo", "head": Lang.t("pää"), "both": Lang.t("2 piippua"), "throw": "heitto", "rain": Lang.t("2 heittoa"), "kick": "potku", "sweep": "kaari",
			"double": Lang.t("2 iskua"), "fan": Lang.t("Pikasarja"), "dual": Lang.t("2 asetta"), "dual_head": Lang.t("2 asetta, pää"), "watch": "vartio"}[mode]


## Tekniikan vähennys osumiin.
func _extra() -> int:
	match mode:
		"dual", "dual_head": return int(Rules.section("techniques")["dual"])
		"double": return int(Rules.weapon(weapon)["double_hit"])
	return 0


## Mikä perkki antaisi ilmaisen laukauksen, tyhjä = ei mikään.
func _free_shot(id: String, how: String) -> String:
	if not player.ammo.has(id) or player.ammo[id] <= 0 or not how in ["", "head", "both", "slug"]:
		return ""
	if _slam and Rules.has_tag(id, "shotgun"):
		return "slam"
	if _next and Rules.weapon(id)["class"] == "one" and how != "both":
		return "next"
	if _run_shot and Rules.has_tag(id, "sawnoff") and player.shots_left > 0:
		return "run"   # säästää toiminnon mutta on yksi vuoron hyökkäyksistä
	return ""


func _spend_free(which: String) -> void:
	match which:
		"slam":
			_slam = false
			_slam_used = true
		"next":
			_next = false
			_next_used = true
		"run":
			_run_shot = false
			_run_used = true


## Käyttää valittua asetta ruutuun c.
func try_attack(c: Vector3i) -> bool:
	if state != State.PLAYER or weapon == "":
		return false
	var aim := _aim_info(c)
	if not aim["ok"]:
		return false
	if weapon == "bandage":
		return await try_heal(grid.units[c])
	_note("hyökkäys", {"ruutu": c, "viive": _fuse, "ap": player.ap_on})
	var used := weapon
	var how := mode
	var extra := _extra()
	var fuse := _fuse
	var free := _free_shot(used, how)
	if how == "watch":
		player.watch = {"weapon": used, "aim": c, "seen": {}}
		player.face(c)
		_hud.add_log(Lang.t("Vartioit aluetta"))
		_run_enemy_turn()
		return true
	_begin_busy()
	_dragged = {}
	if free != "":
		_spend_free(free)
		player.shots_left += int(free != "run")
	else:
		player.actions -= int(Rules.weapon(used).get("actions", 1))
	if Rules.has_tag(used, "shotgun") and free != "slam" and not _slam_used and player.stat("slamfire") > 0.0:
		_slam = true
	var before := _kills
	if _group() == "prologue":
		fuse = 1
	if used == "trap":
		fuse = -1
	if aim.has("lamp"):
		await _shoot_lamp(player, used, aim["lamp"])
	elif used in THROWN:
		await _throw_item(player, c, used, fuse)
	elif used == "hook":
		await _climb_rope(c)
	elif used == "hands":
		player.face(c)
		_surrender(grid.units[c])
		await _pause(0.6)
	elif used == "duel":
		_begin_duel(player, grid.units[c], turn_number + 1)
		weapon = player.weapons[0]
		player.hold(weapon)
	elif Rules.has_tag(used, "melee"):
		player.shots_left -= 1   # lyönti, potku ja puukon heitto ovat hyökkäyksiä
		await _melee_attack(used, how, c, aim["targets"], extra)
	elif Rules.weapon(used).has("cone_deg") and how != "slug":
		await _fire_shotgun(player, used, c, 2 if how == "both" else 1, aim["targets"])
	elif not grid.units.has(c):
		await _fire_at_prop(player, c, used, "slug" if how == "slug" else used, how)
	else:
		await _shoot(player, used, how, grid.units[c], extra)
	if _kills > before and player.stat("next") > 0.0 and not _next_used:
		_next = true
		_hud.add_log(Lang.t("Seuraava! Yksi ilmainen laukaus yhden käden aseella"))
	if state != State.OVER and not used in THROWN and not used in TOOLS:
		_keep_aim(used, how)
	_finish_player_action()
	return true


## Sama ase ja tapa jäävät valituiksi oman vuoron ajaksi. Vihollisen vuoro nollaa valinnan.
func _keep_aim(used: String, how: String) -> void:
	weapon = "fists" if used == "knife" and player.knives.is_empty() else used
	mode = how if how in _modes(weapon) else ""
	if weapon == "knife":
		player.hold("knife")   # heiton jälkeen seuraava puukko käteen


func _melee_attack(id: String, how: String, c: Vector3i, targets: Array, extra: int) -> void:
	match how:
		"throw", "rain":
			if targets.is_empty():
				await _throw_at_cow(_cow_at(c), 2 if how == "rain" else 1)
				return
			for i in 2 if how == "rain" else 1:
				if targets[0].hp > 0 and player.hp > 0:
					await _throw_knife(player, targets[0])
		"kick": await _strike(player, targets[0], "fists", "kick")
		"sweep":
			await _wind_up(player, id, c)
			_begin_batch()
			for target: Unit in targets:
				if target.hp > 0 and player.hp > 0:
					_melee_hit(player, target, id, "sweep", 0)
			_forget_unaware()
			_end_batch()
			await _pause(0.6)
		_:
			if targets.is_empty():
				await _strike_prop(player, c, id)
				return
			for i in 2 if how == "double" else 1:
				if targets[0].hp > 0 and player.hp > 0:
					await _strike(player, targets[0], id, "", extra)


## Pelaajan laukaus hahmoon valitulla tavalla.
func _shoot(shooter: Unit, id: String, how: String, target: Unit, extra: int) -> void:
	var head := how in ["head", "dual_head"]
	if how == "fan":
		var penalties: Array = Rules.section("techniques")["fan"]
		for i in mini(penalties.size(), shooter.ammo[id]):
			if target.hp > 0:
				await _fire_gun(shooter, target, id, false, "fan", int(penalties[i]), i > 0)
		return
	if how == "slug" or how in ARROWS:
		await _fire_gun(shooter, target, id, false, how)
		return
	if extra != 0:
		var other := _partner(id, shooter)
		shooter.hold(id)
		await shooter.hold_second(other)
		await _fire_gun(shooter, target, id, head, "", extra)
		if target.hp > 0:
			await _fire_gun(shooter, target, other, head, "", extra, true)
		if shooter.hp > 0:
			shooter.hold(id)
		return
	await _fire_gun(shooter, target, id, head)


## Miksi ruutuun ei näe: este, katto vai liian pitkä matka.
func _why_unseen(c: Vector3i) -> String:
	if not EnemyAI.sees(player, player.cell, c):
		return Lang.t("Sumussa, et näe sinne")
	return Lang.t("Katto on tiellä") if Combat.roof_between(grid, player.cell, c) else Lang.t("Este on tiellä")


func _why_not() -> String:
	if not weapon in TOOLS and not player.can_hold(weapon):
		return Lang.t("Et voi hyökätä ilman käsiä") if player.arms() == 0 else Lang.t("Tämä ase vaatii molemmat kädet")
	if weapon in THROWN and player.count(weapon) <= 0:
		return Lang.f("%s on loppu", Rules.weapon(weapon)["name"])
	if player.ammo.get(weapon, 1) == 0:
		return Lang.t("Ase on tyhjä. [R] lataa") if player.can_reload(weapon) else Lang.t("Panokset loppuivat")
	if player.actions < int(Rules.weapon(weapon).get("actions", 1)):
		return Lang.f("Vaatii %d toimintoa", int(Rules.weapon(weapon).get("actions", 1)))
	return Lang.t("Ei hyökkäyksiä jäljellä tällä vuorolla")


## Vaurion rajat perkkien kanssa.
func _limits(id: String, stats: Dictionary, both := false, times := 1.0) -> Array:
	return Rules.weapon(id)["damage_both" if both else "damage"].map(func(x: float) -> int: return roundi(x * (1.0 + float(stats["damage"])) * times))


func _watch_tiles(id: String, aim: Vector3i, unit: Unit = player, color := Color(1.0, 0.6, 0.15, 0.7)) -> Dictionary:
	var out := {}
	var stats := unit.stats(id)
	var reach := Combat.optimal_range(id, unit.cell, stats)
	for x in range(-reach, reach + 1):
		for y in range(-reach, reach + 1):
			for z in 4:
				var c := Vector3i(unit.cell.x + x, unit.cell.y + y, z)
				if grid.standable(c) and not grid.props.has(c) and Combat.in_watch(grid, unit.cell, aim, c, stats) and (unit.side == 0 or EnemyAI.sees(unit, unit.cell, c)):
					out[c] = color
	return out


## Kenet side hoitaisi: hoidettavat korostetaan, ja hiiren kohdalla näkyy, paljonko se parantaa (kohta 146).
func _bandage_info(c: Vector3i) -> Dictionary:
	var out := {"ok": false, "hint": Lang.t("Valitse itsesi tai vieressä oleva toveri"), "tiles": {}, "targets": []}
	for unit: Unit in _can_bandage():
		out["tiles"][unit.cell] = Color(THROW_OK, 0.45)
	var who: Unit = grid.units.get(c)
	if who == null or who.side != 0 or who.hp <= 0 or who.captive or who.data.get("thing", false):
		return out
	var called := Lang.t("Sinä") if who == player else Lang.t(who.display_name)
	if out["tiles"].has(c):
		out["ok"] = true
		out["tiles"][c] = THROW_OK
		out["hint"] = Lang.f("Sido haavat: %s, +%d HP", [called, mini(who.bandage_heal(player), who.max_hp - who.hp)])
	elif who.hp >= who.max_hp:
		out["hint"] = Lang.f("%s: täydet HP:t", called)
	return out


## Kertoo mitä valitulla aseella tapahtuisi ruutuun c: {ok, hint, tiles, targets}.
func _aim_info(c: Vector3i) -> Dictionary:
	var out := {"ok": false, "hint": "", "tiles": {}, "targets": []}
	if not _can_use(weapon):
		out["hint"] = _why_not()
		return out
	if weapon == "bandage":
		return _bandage_info(c)
	if c == NO_CELL or c == player.cell:
		out["hint"] = Lang.t("Valitse suunta") if mode == "watch" else Lang.t("Valitse kohde")
		return out
	if mode == "watch":
		out["tiles"] = _watch_tiles(weapon, c)
		out["ok"] = Combat.plan(c) != Combat.plan(player.cell)
		out["hint"] = Lang.f("Vartioi aluetta ja päätä vuoro. %s, panoksia %d", [Rules.weapon(weapon)["name"], player.ammo[weapon]])
		return out
	var unit: Unit = grid.units.get(c)
	if unit != null and (unit.side == 0 or not _seen(unit)):
		unit = null
	var prop := _thing(c)
	out["tiles"][c] = TARGET
	if weapon == "hook":
		out["ok"] = c.z == player.cell.z + 1 and Combat.distance(player.cell, c) <= int(Rules.weapon("hook")["throw_range"]) and grid.is_free(c) and not player.prone and _tunnel == 0
		out["hint"] = Lang.t("Kiipeä tänne, 1 toiminto") if out["ok"] else Lang.t("Valitse vapaa ruutu yhtä kerrosta ylempää, enintään 3 ruudun päästä")
		return out
	if weapon in ["hands", "duel"]:
		if unit == null:
			out["hint"] = Lang.t("Valitse näkyvä vihollinen")
		elif weapon == "duel":
			out["ok"] = true
			out["hint"] = Lang.f("Haasta %s kaksintaisteluun. Suojat eivät auta kumpaakaan ennen seuraavaa vuoroasi.", unit.display_name)
		elif unit.data.get("boss", false):
			out["hint"] = Lang.t("Pomo ei antaudu")
		elif Combat.distance(player.cell, c) > int(Rules.section("social")["hands_range"]):
			out["hint"] = Lang.f("Liian kaukana, enintään %d ruutua", int(Rules.section("social")["hands_range"]))
		elif unit.hp >= unit.max_hp * float(Rules.section("social")["hands_hp"]):
			out["hint"] = Lang.t("Vihollisella pitää olla alle 30 % HP:sta")
		else:
			out["ok"] = true
			out["hint"] = Lang.f("%s antautuu. Lasketaan tapoksi, +%d $", [unit.display_name, int(Rules.section("social")["hands_money"])])
		return out
	if weapon in THROWN:
		var blast := Combat.blast_cells(grid, c, weapon)
		if prop != null and not (prop.kind == "M" and weapon in ["tnt", "nail"]):
			out["hint"] = Lang.t("Heiton voi tähdätä vain vapaaseen ruutuun")
		elif not grid.standable(c):
			out["hint"] = Lang.t("Siinä ei ole lattiaa")
		elif Combat.distance(player.cell, c) > _throw_range(player, weapon):
			out["hint"] = Lang.t("Liian kaukana")
		elif not Combat.can_see(grid, player.cell, c):
			out["hint"] = Lang.t("Seinä on edessä")
		else:
			out["ok"] = true
			match weapon:
				"smoke": out["hint"] = Lang.t("Heitä savupommi")
				"fire": out["hint"] = Lang.t("Heitä polttopullo")
				_:
					var when := "1-4" if _fuse == 0 else ("%d-%d" % [maxi(1, _fuse - 1), _fuse + 1])
					out["hint"] = Lang.t("Viritä ansalanka. Räjähtää, kun vihollinen astuu viereen.") if weapon == "trap" or (_fuse < 0 and weapon == "tnt") else Lang.f("Heitä %s. Räjähtää %s vuoron päästä.", [Rules.weapon(weapon)["name"], when])
		out["color"] = THROW_OK if out["ok"] else TARGET
		out["tiles"][c] = out["color"]
		for b in blast:
			out["tiles"][b] = out["color"]
		if out["ok"] and weapon != "smoke" and player.cell in blast:
			out["tiles"][player.cell] = TARGET   # oma ruutu erottuu vihreästä alueesta
			out["hint"] += Lang.t("\nVAROITUS: olet vaara-alueella!")
		return out
	var cone: bool = Rules.weapon(weapon).has("cone_deg")
	var lamp := _lamp_at(c) if player.ammo.has(weapon) and (_on_lamp or (unit == null and prop == null and not cone)) else {}
	if not lamp.is_empty():
		if cone and Combat.distance(player.cell, c) > Combat.shotgun_range(player.cell, player.stats(weapon)):
			out["hint"] = Lang.t("Liian kaukana")
		elif not _in_sight(c) or not Combat.can_see(grid, player.cell, c):
			out["hint"] = _why_unseen(c)
		else:
			out["ok"] = true
			out["lamp"] = lamp
			out["hint"] = Lang.t("Ammu lyhty")
		return out
	if cone and mode != "slug":
		_aim_cone(c, prop, out)
		return out

	var id := "fists" if mode == "kick" else ("slug" if mode == "slug" else weapon)
	var data := Rules.weapon(player.full_id(id))
	var melee := Rules.has_tag(id, "melee")
	var thrown := mode in ["throw", "rain"]
	if mode == "sweep":
		var words: Array[String] = []
		for s in Combat.sweep_cells(grid, player.cell, c):
			out["tiles"][s] = TARGET
			if grid.units.has(s):
				out["targets"].append(grid.units[s])
				words.append(Lang.f("%s %d %%", [grid.units[s].display_name, roundi(_hit_info(player, grid.units[s], id, false, "sweep", 0)["chance"] * 100)]))
		out["ok"] = not words.is_empty()
		var limits := _limits(id, player.stats(id))
		out["hint"] = Lang.f("%s\nvaurio %d-%d, ei kriittistä osumaa", [Lang.join(", ", words), limits[0], limits[1]]) if out["ok"] else Lang.t("Ei vihollisia kaaressa")
		return out
	if unit == null and prop == null:
		out["hint"] = Lang.t("Valitse vihollinen tai suoja") if _in_sight(c) and Combat.can_see(grid, player.cell, c) else _why_unseen(c)
	elif unit == null and (mode == "kick" or (thrown and not prop is Cow)):
		out["hint"] = Lang.t("Valitse vihollinen")
	elif melee and not thrown and not Combat.can_strike(grid, player.cell, c):
		out["hint"] = Lang.t("Isku yltää vain viereiseen ruutuun")
	elif thrown and Combat.distance(player.cell, c) > _throw_range(player, player.full_id(id)):
		out["hint"] = Lang.f("Puukon heitto kantaa %d ruutua", _throw_range(player, player.full_id(id)))
	elif unit == null and not _in_range(c):
		out["hint"] = _why_unseen(c)
	elif not Combat.can_see(grid, player.cell, c) and not (prop != null and prop.kind == "-" and Combat.can_see(grid, player.cell, c + Grid.BELOW)):
		out["hint"] = _why_unseen(c)
	elif unit != null:
		out["ok"] = true
		out["targets"] = [unit]
		out["hint"] = _hit_hint(unit, id)
	elif _prop_factor(id, prop) <= 0.0:
		out["hint"] = Lang.f("%s ei tehoa metalliin", data["name"])
	else:
		out["ok"] = true
		out["hint"] = _prop_hint(prop, _limits(id, player.stats(id), false, _prop_factor(id, prop)))
	return out


func _hit_hint(unit: Unit, id: String) -> String:
	var head := mode in ["head", "dual_head"]
	var stats := _stats(player, id, unit, mode, _extra())
	var info := Combat.hit_info(grid, player.cell, unit.cell, head, stats)
	var limits := _limits(id, stats, false, _multiplier(id, stats, head))
	var parts: Array[String] = []
	for mod: Array in info["mods"]:
		parts.append(Lang.f("%s %+d", mod))
	if info["dice"] > 1:
		parts.append(Lang.f("%d noppaa, huonoin jää", info["dice"]))
	var crit := Lang.f("kriittisiä %d %% osumista", roundi(info["crit"] * 100))
	if info["crit"] <= 0.0:
		crit = Lang.t("ei kriittistä osumaa") if Rules.weapon(id)["crit_chance"] == 0 else Lang.t("liian kaukana kriittiseen osumaan")
	match mode:
		"dual", "dual_head": crit += Lang.t(", laukaus kummallakin aseella")
		"fan": crit += Lang.t(", 3 laukausta: 0 / -2 / -4")
		"double": crit += Lang.t(", kaksi iskua")
		"rain": crit += Lang.t(", kaksi heittoa")
		"kick": crit += Lang.t(", työntää 2 ruutua")
	if _free_shot(weapon, mode) != "":
		crit += Lang.t(", ilmainen laukaus")
	if id == "knife" and Rules.mod_text(player.full_id(id)) != "":
		crit += Lang.f("\n%s: %s", [Rules.weapon(player.full_id(id))["name"], Rules.mod_text(player.full_id(id))])
	if mode == "kick":
		crit += _shove_note(unit, int(Rules.section("melee")["kick_push"]))
	return Lang.f("%s: %d %% osuma, vaurio %d-%d\n%s\n%s", [unit.display_name, roundi(info["chance"] * 100), limits[0], limits[1], Lang.join(", ", parts), crit])


func _aim_cone(c: Vector3i, prop: Prop, out: Dictionary) -> void:
	var stats := player.stats(weapon)
	var limits := _limits(weapon, stats, mode == "both")
	var reach := Combat.shotgun_range(player.cell, stats)
	for x in range(-reach, reach + 1):
		for y in range(-reach, reach + 1):
			var cone_cell := Vector3i(player.cell.x + x, player.cell.y + y, c.z)
			if grid.standable(cone_cell) and Combat.in_cone(grid, player.cell, c, cone_cell, stats):
				out["tiles"][cone_cell] = TARGET
	var parts: Array[String] = []
	for enemy in enemies:
		if Combat.in_cone(grid, player.cell, c, enemy.cell, stats):
			out["targets"].append(enemy)
			var through := Combat.shotgun_share_unit(grid, player.cell, enemy.cell, c, enemy.defence_from(player), stats)
			parts.append(Lang.f("%s: vaurio %d-%d%s", [enemy.display_name, roundi(limits[0] * through),
					roundi(limits[1] * through), "" if through == 1.0 else Lang.t(" (suojassa)")]))
	for cow in _cows:
		if Combat.in_cone(grid, player.cell, c, cow.cell, stats):
			var through := Combat.shotgun_share(grid, player.cell, cow.cell, c, stats)
			parts.append(Lang.f("%s: vaurio %d-%d%s", [cow.display_name, roundi(limits[0] * through), roundi(limits[1] * through), ""]))
	var props := Combat.shotgun_props(grid, player.cell, c, stats)
	if out["targets"].any(_off_guard):
		stats["crit"] = float(stats["crit"]) + _ambush_crit(weapon)
	if not parts.is_empty():
		out["ok"] = true
		out["hint"] = Lang.f("%s\nkriittinen %d %%", [Lang.join(", ", parts), roundi(Combat.crit_chance(weapon, player.cell, c, mode == "both", stats) * 100)])
		if _free_shot(weapon, mode) != "":
			out["hint"] += Lang.t(", ilmainen laukaus")
		if not props.is_empty():
			out["hint"] += Lang.f(", osuu myös %d esteeseen", props.size())
		for foe: Unit in out["targets"]:
			var tiles := int(player.stat("shotgun_push")) if Combat.distance(player.cell, foe.cell) <= int(Rules.section("techniques")["push_range"]) else 0
			out["hint"] += _shove_note(foe, tiles + (int(Rules.section("unique")["bell_push"]) if Rules.mods(weapon).has("bell") else 0))
	elif props.has(c):
		out["ok"] = true
		out["hint"] = _prop_hint(prop, [roundi(limits[0] * props[c]), roundi(limits[1] * props[c])])
		if props.size() > 1:
			out["hint"] += Lang.f("\nosuu myös %d muuhun esteeseen", (props.size() - 1))
	else:
		out["hint"] = Lang.f("Ei kohdetta kartiossa (kantama %d ruutua)", reach)


func _prop_hint(prop: Prop, limits: Array) -> String:
	if prop is Cow:
		return Lang.f("%s, vaurio %d-%d", [_cow_text(prop), limits[0], limits[1]])
	return Lang.f("Kohteena suoja: %s, %s suoja %d / %d HP, vaurio %d-%d", [prop.display_name,
			"korkea" if prop.level == Prop.Level.FULL else "matala", ceili(prop.hp), prop.max_hp(), limits[0], limits[1]]) \
			+ ("\n" + Lang.f("Matala suoja, kun HP on enintään %d", prop.half_hp()) if prop.level == Prop.Level.FULL and prop.half_hp() > 0.0 else "")


# --- Toimintojen toteutus (pelaaja ja viholliset) ---

## Matka, jota pelaaja ei näe, kulkee ilman odotusta.
func _walk(unit: Unit, path: Array[Vector3i]) -> void:
	await _stay()
	for i in path.size():
		if grid.is_shut(path[i]):
			if i > 0:
				await _walk(unit, path.slice(0, i))
			if grid.is_shut(path[i]):
				_swing_door(path[i], true, unit)
			await _walk(unit, path.slice(i))
			return
	if unit.side == 1 and not _seen(unit) and not path.any(_in_sight):
		unit.warp(path)
		await get_tree().process_frame   # muuten koko vuoro laskettaisiin yhdessä ruudussa
		while is_inside_tree() and get_tree().paused:
			await get_tree().process_frame   # vikaraporttia kirjoitetaan
		await _stay()
	else:
		await unit.walk(path, grid.ladders, grid.hung)


func _move_unit(unit: Unit, path: Array[Vector3i], cost: int) -> void:
	unit.actions -= cost
	if unit.prone and _under_rock(unit) and path[-1].z == 0:
		unit.set_prone(false)   # tikkaita alas
	if unit.aiming != null:
		_stop_aiming(unit)
	if fires.is_empty() and not path.any(grid.is_shut) and tnt_list.all(func(tnt: Dictionary) -> bool: return not tnt["wire"]) and _foes(unit).all(func(foe: Unit) -> bool: return foe.watch.is_empty()):
		grid.units.erase(unit.cell)
		grid.units[path[-1]] = unit
		if unit.side == 0:
			_track(unit, path)
		await _walk(unit, path)
		_rinse(unit)
		return
	# Joku vartioi: jokaisen askeleen jälkeen katsotaan, ampuuko hän.
	var burned := false
	var singed := false   # yksi heitto liikettä kohti
	for next in path:
		var step: Array[Vector3i] = [next]
		if grid.is_shut(next):
			_swing_door(next, true, unit)
			if state == State.OVER or unit.hp <= 0:
				return
		grid.units.erase(unit.cell)
		grid.units[next] = unit
		if unit.side == 0:
			_track(unit, step)
		await _walk(unit, step)
		_rinse(unit)
		if not burned and fires.has(next):
			burned = true
			_blame(null, "fire")
			_culprit = _lit_by(next)
			_hurt(unit, Combat.roll(rng, Rules.weapon("fire")["damage"]))
		if not singed:
			singed = _singe(unit)
		if unit.hp > 0 and await _check_wires(unit):
			return   # ansa pysäyttää liikkeen
		if unit == player and _notice_wires():
			return
		if state == State.OVER or unit.hp <= 0 or unit.cell != next:
			return
		if await _watch_fire(unit) or unit.hp <= 0 or unit.cell != next or state == State.OVER:
			return


## Overwatch: laukaus alueella liikkuvaan, jokaista kerran kierroksessa. Palauttaa true, jos osuma pysäytti kohteen.
func _watch_fire(target: Unit) -> bool:
	if target.bolting:
		return false   # pakenevan voi ampua vain itse valitsemalla
	for watcher in _foes(target).duplicate():
		if not watcher.watch.is_empty() and await _watch_shot(watcher, target):
			return true
	return false


func _watch_shot(watcher: Unit, target: Unit) -> bool:
	var watch := watcher.watch
	if target.hp <= 0 or watcher.hp <= 0 or watch["seen"].has(target) or (target.side == 1 and not _seen(target)):
		return false
	var id: String = watch["weapon"]
	if watcher.ammo[id] <= 0 or not Combat.in_watch(grid, watcher.cell, watch["aim"], target.cell, watcher.stats(id)) \
			or (watcher.side == 1 and not EnemyAI.sees(watcher, watcher.cell, target.cell)):
		return false
	watch["seen"][target] = true
	_rig.focus(target.position)
	_effects.text(watcher.position, Lang.t("Vartio!"), Color("ffd040"))
	var hp := target.hp
	var stops := watcher.stat("watcher") > 0.0 and Rules.has_tag(id, "kivaari")
	if Rules.weapon(id).has("cone_deg"):
		await _fire_shotgun(watcher, id, target.cell, 1, [target])
	else:
		await _fire_gun(watcher, target, id, false, "", 0 if stops else int(Rules.section("techniques")["overwatch"]))
	if Rules.weapon(id).has("max_shots"):
		watcher.watch = {}
	return stops and target.hp < hp


func _stats(shooter: Unit, id: String, target: Unit, how := "", extra := 0) -> Dictionary:
	var out := shooter.stats(id, how, extra).merged(target.defence_from(shooter))
	# Pelaaja yllättää, kun yksikään vihollinen ei ole hälytettynä (kohta 128).
	if shooter == player and _off_guard(target) and (_sneak or _is_quiet()):
		out["surprise"] = int(Rules.section("alert")["surprise"])
	if shooter == player and _off_guard(target):
		out["crit"] = float(out["crit"]) + _ambush_crit(id)
	return out


## Yllättäjä: lisä crittiin tietämätöntä vastaan.
func _ambush_crit(id: String) -> float:
	return player.stat("ambush") * (float(Rules.section("abilities")["sneak_factor"]) if Unit.is_quiet_weapon(id) else 1.0)


## Lyönnin ja heiton ääni hälyttää ennen osumaa, joten tietämättömät muistetaan alusta loppuun.
func _mark_unaware(who: Unit) -> void:
	_unaware = enemies.filter(func(e: Unit) -> bool: return not e.alert) if who == player else []
	_sneak = who == player and _is_quiet()


func _forget_unaware() -> void:
	_ambush(_unaware)
	_unaware = []
	_sneak = false


## Viholliset, jotka pelaajan hyökkäys voi yllättää: ne, jotka eivät vielä tiedä hänestä.
func _nappers(owner: Variant) -> Array:
	return enemies.filter(func(e: Unit) -> bool: return not e.alert) if is_instance_valid(owner) and owner == player else []


## Hyökkäyksestä hälyttyneet eivät ehdi hyökätä ensimmäisellä vuorollaan (kohta 171).
func _ambush(who: Array) -> void:
	for enemy: Variant in who:
		if is_instance_valid(enemy) and enemy.hp > 0 and enemy.alert and not enemy.data.get("thing", false):
			enemy.ambushed = true


## Yllätetyn vuoro: suojaan tai pois näkyvistä, sitten lataus tai haavojen hoito.
func _take_shock(unit: Unit) -> void:
	_say(unit, Lang.t("yllätettiin, ei ehdi hyökätä"), Lang.t("Yllätetty!"), Color("ffd040"))
	if _seen(unit):
		_rig.focus(unit.position)
	await _beat(unit, 0.5)
	if unit.side == 1 and _smart(unit, "memory"):
		_look(unit)
	var target := _pick_target(unit)
	var eyes: Array = unit.known.values().map(func(k: Dictionary) -> Vector3i: return k["cell"]) if target == null else _eyes(unit, _aim_at(unit, target))
	if not eyes.is_empty() and not unit.prone and unit.actions > 0:
		var danger := _danger_for(unit)
		var hide := EnemyAI.can_hide(grid, unit, eyes, danger)
		var path := EnemyAI.best_path(grid, unit, eyes[0], danger, {"flee": not hide, "hide": hide, "eyes": eyes})
		if not path.is_empty():
			if _in_sight(path[-1]):
				_rig.focus(Unit.cell_to_world(path[-1]))
			await _move_unit(unit, path, 1 if grid.flood(unit.cell, unit.move_range)["cost"].has(path[-1]) else unit.actions)
			await _beat(unit, 0.25)
	if unit.hp > 0 and state != State.OVER:
		await _recover(unit)
	if unit.hp > 0 and state != State.OVER and not eyes.is_empty() and unit.pose == "":
		unit.face(eyes[0])


func _off_guard(target: Unit) -> bool:
	return target.side == 1 and (not target.alert or target in _unaware)


func _hit_info(shooter: Unit, target: Unit, id: String, headshot: bool, how: String, extra: int) -> Dictionary:
	return Combat.hit_info(grid, shooter.cell, target.cell, headshot, _stats(shooter, id, target, how, extra))


func _multiplier(id: String, stats: Dictionary, headshot: bool) -> int:
	return int(Rules.weapon(id)["headshot_multiplier"]) + int(stats["head_multiplier"]) if headshot else 1


## Osumaheitto. Palauttaa {hit, line}.
func _roll_hit(shooter: Unit, target: Unit, info: Dictionary, headshot := false) -> Dictionary:
	var dice := Combat.roll_d20(rng, info["dice"])
	var die: int = dice.min()
	var hit: bool = die >= info["needed"]
	if shooter == player:
		tally["shots"] += 1
		if hit and target.side == 1:
			tally["hits"] += 1
			tally["heads"] += int(headshot)
			tally["longest"] = maxi(tally["longest"], Combat.distance(shooter.cell, target.cell))
	return {"hit": hit, "line": Lang.f("%s: d20 %s %+d = %d, ", [shooter.display_name,
			Lang.join("/", dice.map(func(d: int) -> String: return str(d))), info["total"], die + info["total"]])}


## Osuman vaurio ja kirjaus. Palauttaa vaurion ennen panssaria.
func _land(shooter: Unit, target: Unit, id: String, info: Dictionary, stats: Dictionary, line: String, headshot := false, bonus := 0) -> int:
	var damage := roundi(Combat.roll(rng, Rules.weapon(id)["damage"]) * (1.0 + float(stats["damage"]))) * _multiplier(id, stats, headshot) + bonus
	if Rules.has_tag(id, "bow") and shooter.stat("silent_kill") > 0.0 and shooter == player and _off_guard(target):
		damage *= int(Rules.section("techniques")["silent_kill"])
	var tuned := Rules.mods(stats["weapon"])
	if shooter == player and _off_guard(target):
		damage = roundi(damage * (1.0 + tuned.get("assassin", 0) / 100.0))
	var crit := rng.randf() < float(info["crit"])
	if crit:
		damage *= int(Rules.section("combat")["crit_multiplier"])
	_hud.add_log(Lang.join("", [line, Lang.f("%s%s, %d vauriota", [Lang.t("pääosuma") if headshot else "osuma", Lang.t(" KRIITTINEN") if crit else "", _lost(target, damage, shooter, "head" if headshot else "torso")])]))
	_blame(shooter, id)
	target.slowed = maxi(target.slowed, tuned.get("hook", 0))
	_hurt(target, damage, crit, "head" if headshot else "torso", float(stats["injury"]))
	return damage


func _blame(who: Unit, what: String) -> void:
	if who != null:
		_culprit = who   # romahdus ja putoaminen eivät vaihda syyllistä
	_attacker = who
	_weapon_used = what


## Yksi laukaus yhteen kohteeseen. ready: ase on jo kädessä.
func _fire_gun(shooter: Unit, target: Unit, id: String, headshot := false, how := "", extra := 0, ready := false) -> void:
	shooter.face(target.cell)
	if not ready:
		await shooter.draw(id)
	var kind := "slug" if how == "slug" else id
	if shooter != player:
		shooter.ap_on = shooter.count("ap") > 0
	_mark_unaware(shooter)
	var stats := _stats(shooter, kind, target, how, extra)
	var info := Combat.hit_info(grid, shooter.cell, target.cell, headshot, stats)
	var at := target.cell
	_spend_shot(shooter, id, 1, at, not ready)
	if how == "slug":
		shooter.add_item("slug", -1)
		shooter.give_back(id)
		_blame(shooter, "slug")
	elif how in ARROWS:
		shooter.add_item(how, -1)
		shooter.give_back(id)
	if headshot and stats.get("aim", false):
		shooter.aim_used = true
	var to := target.position + Vector3(0, target.aim_height(headshot), 0)
	if Rules.has_tag(id, "bow"):
		await _fly(Voxels.arrow(), shooter.muzzle(), to, 0.22)
	else:
		_effects.tracer(shooter.muzzle(), to)
	_begin_batch()
	var result := _roll_hit(shooter, target, info, headshot)
	if result["hit"]:
		var damage := _land(shooter, target, kind, info, stats, result["line"], headshot)
		_after_hit(shooter, kind, at, damage)
		if how == "poison_arrow" and is_instance_valid(target) and target.hp > 0:
			target.poison = int(Rules.section("unique")["venom_turns"])
			_float(target, Vector3(0, 1.2, 0), Lang.t("Myrkytys"), Color("90e050"))
		elif how == "fire_arrow" and state != State.OVER:
			_ignite(at, shooter, [at] as Array[Vector3i])
	else:
		_float(target, Vector3.ZERO, Lang.t("Huti"), Color.WHITE)
		_sounds.play("miss", target.position)
		var cover: Prop = info["cover"]
		if cover != null and rng.randf() < float(Rules.section("combat")["miss_hits_cover_chance"]):
			_hud.add_log(Lang.join("", [result["line"], "huti, osuu suojaan"]))
			_damage_prop(cover, roundi(Combat.roll(rng, _limits(kind, stats)) * _prop_factor(kind, cover)), shooter.cell)
		else:
			_hud.add_log(Lang.join("", [result["line"], "huti"]))
			_stray(shooter, kind, at, stats)
	_forget_unaware()
	_settle()
	_end_batch()
	await _pause(0.3 if how == "fan" else 0.6)


## Ohi mennyt luoti voi osua ensimmäiseen kohteen takana olevaan hahmoon tai esineeseen (kohta 176). Vankia se ei satuta.
func _stray(shooter: Unit, id: String, at: Vector3i, stats: Dictionary) -> void:
	if rng.randf() >= float(Rules.section("combat")["stray_chance"]):
		return
	var list := grid.props.duplicate()
	for cow in _cows:
		list[cow.cell] = cow
	for c: Vector3i in grid.units:
		if grid.units[c] != shooter and grid.units[c] != _prisoner and not grid.units[c].captive:
			list[c] = grid.units[c]
	var line := Combat.beyond(list, grid.size, shooter.cell, at)
	if line.is_empty():
		return
	var hit: Variant = list[line[0]]
	var damage := Combat.roll(rng, _limits(id, stats))
	_effects.tracer(Unit.cell_to_world(at) + Vector3(0, 1.1, 0), Unit.cell_to_world(line[0]) + Vector3(0, 0.8, 0))
	_blame(shooter, id)
	if hit is Unit:
		if _seen(hit):
			_hud.add_log(Lang.f("Harhaluoti osui: %s, %d vauriota", [hit.display_name, _lost(hit, damage, shooter, "torso")]))
		_hurt(hit, damage, false, "torso", float(stats["injury"]))
	else:
		_damage_prop(hit, roundi(damage * _prop_factor(id, hit)), shooter.cell)


## Läpi meni ja Sirpalekuula.
func _after_hit(shooter: Unit, id: String, at: Vector3i, damage: int) -> void:
	var rules := Rules.section("techniques")
	if shooter.stat("pierce") > 0.0 and Rules.has_tag(id, "rifle"):
		var next: Unit = null
		for foe in _foes(shooter):
			if Combat.passes_through(grid, shooter.cell, at, foe.cell) and (next == null or Combat.distance(shooter.cell, foe.cell) < Combat.distance(shooter.cell, next.cell)):
				next = foe
		if next != null:
			_hud.add_log(Lang.f("Luoti meni läpi: %s", next.display_name))
			_blame(shooter, id)
			_hurt(next, roundi(damage * float(rules["pierce"])), false, "torso")
	if shooter.stat("shrapnel") > 0.0 and Rules.has_tag(id, "norsu"):
		_shrapnel(shooter, at, roundi(damage * float(rules["shrapnel"])))


func _shrapnel(shooter: Unit, at: Vector3i, amount: int) -> void:
	_effects.smoke(Unit.cell_to_world(at) + Vector3(0, 0.8, 0), 14, 1.4)
	for d in Combat.RING:
		var c := at + d
		if grid.units.has(c) and grid.units[c] != shooter:
			_blame(shooter, "elephant")
			_hurt(grid.units[c], amount)
		if grid.props.has(c):
			_damage_prop(grid.props[c], amount, at)
		if _cow_at(c) != null:
			_hurt_cow(_cow_at(c), amount, at)


## Haulikko osuu kaikkeen kartiossa. Ensimmäinen linjalla ottaa täyden vaurion,
## ja takana olevat ottavat vaurion kuin olisivat sen suojassa.
func _fire_shotgun(shooter: Unit, id: String, aim: Vector3i, barrels: int, targets: Array) -> void:
	shooter.face(aim)
	await shooter.draw(id)
	var stats := shooter.stats(id)
	var limits := _limits(id, stats, barrels == 2)
	# Osuudet lasketaan ennen kuin yksikään suoja rikkoutuu.
	var props := Combat.shotgun_props(grid, shooter.cell, aim, stats)
	var shares: Array[float] = []
	for target: Unit in targets:
		shares.append(Combat.shotgun_share_unit(grid, shooter.cell, target.cell, aim, target.defence_from(shooter), stats))
		var cover := Combat.cover_for(grid, target.cell, shooter.cell)
		if cover != null and not props.has(cover.cell) and not Combat.is_own_cover(shooter.cell, cover.cell, aim):
			props[cover.cell] = Combat.shotgun_share(grid, shooter.cell, cover.cell, aim, stats)
	var herd: Array = _cows.filter(func(cow: Cow) -> bool: return Combat.in_cone(grid, shooter.cell, aim, cow.cell, stats)).map(func(cow: Cow) -> Array: return [cow, Combat.shotgun_share(grid, shooter.cell, cow.cell, aim, stats)])
	_mark_unaware(shooter)
	_spend_shot(shooter, id, barrels, aim)
	_effects.tracer(shooter.muzzle(), Unit.cell_to_world(aim) + Vector3(0, 0.8, 0))
	for c: Vector3i in props:
		var amount := roundi(Combat.roll(rng, limits) * props[c] * _prop_factor(id, grid.props[c]))
		if amount > 0:
			_damage_prop(grid.props[c], amount, shooter.cell)
	for hit: Array in herd:
		_hurt_cow(hit[0], roundi(Combat.roll(rng, limits) * hit[1]), shooter.cell)
	_begin_batch()
	for i in targets.size():
		var target: Unit = targets[i]
		if shooter.stat("suppress") > 0.0 and target.hp > 0:
			target.cowed = 2 if target == _acting else maxi(target.cowed, 1)
			_float(target, Vector3(0, 0.45, 0), Lang.t("Lamautettu"), Color("b8d8ff"))
		var sharp := stats if shooter != player or not _off_guard(target) else stats.merged({"crit": float(stats["crit"]) + _ambush_crit(id)}, true)
		var crit := shares[i] > 0.0 and rng.randf() < Combat.crit_chance(id, shooter.cell, target.cell, barrels == 2, sharp)
		var damage := Combat.roll(rng, limits) * (int(Rules.section("combat")["crit_multiplier"]) if crit else 1)
		var passed := roundi(damage * shares[i])
		_effects.tracer(shooter.muzzle(), target.position + Vector3(0, target.aim_height(), 0))
		_hud.add_log(Lang.f("%s: haulikko%s, %d vauriota%s", [shooter.display_name, Lang.t(" KRIITTINEN") if crit else "", _lost(target, passed, shooter, "torso"),
				"" if shares[i] == 1.0 else Lang.f(", suoja pysäytti %d", (damage - passed))]))
		if passed > 0:
			_blame(shooter, id)
			_hurt(target, passed, crit, "torso")
			if target.hp > 0 and barrels == 2 and shooter.stat("shock") > 0.0 and Rules.has_tag(id, "haulikko"):
				target.stunned = 1
				_float(target, Vector3(0, 0.9, 0), Lang.t("Järkyttyi"), Color("ffd040"))
			if target.hp > 0 and shooter.stat("shotgun_push") > 0.0 and Combat.distance(shooter.cell, target.cell) <= int(Rules.section("techniques")["push_range"]):
				_push(target, shooter.cell, int(shooter.stat("shotgun_push")))
			if target.hp > 0 and Rules.mods(id).has("bell"):
				_float(target, Vector3(0, 0.9, 0), Lang.t("Kirkonkello!"), Color("ffd040"))
				_push(target, shooter.cell, int(Rules.section("unique")["bell_push"]))
		else:
			_float(target, Vector3.ZERO, Lang.t("Suoja pysäytti"), Color.WHITE)
	_forget_unaware()
	_settle()
	_end_batch()
	await _pause(0.6)


func _cow_text(cow: Cow) -> String:
	return Lang.f("%s %d / %d HP", [cow.display_name, ceili(cow.hp), cow.max_hp()])


## Vaurion kerroin esteisiin. Hakku ei tehoa metalliin.
func _prop_factor(id: String, prop: Prop) -> float:
	if prop is Cow:
		return 1.0
	return float(Rules.weapon(id).get("metal_multiplier" if prop.material == "metalli" else "prop_multiplier", 1.0))


## Este tai riippusilta, johon voi ampua.
func _thing(c: Vector3i) -> Prop:
	var prop: Prop = grid.props.get(c)
	if prop == null and grid.floors.has(c) and grid.floors[c].kind == "-":
		prop = grid.floors[c]
	return _cow_at(c) if prop == null else prop


## Laukaus suoraan esteeseen.
func _fire_at_prop(shooter: Unit, c: Vector3i, id: String, kind := id, how := "") -> void:
	shooter.face(c)
	await shooter.draw(id)
	var damage := Combat.roll(rng, _limits(kind, shooter.stats(kind)))
	_spend_shot(shooter, id, 1, c)
	if kind == "slug":
		shooter.add_item("slug", -1)
		shooter.give_back(id)
	elif how in ARROWS:
		shooter.add_item(how, -1)
		shooter.give_back(id)
	_effects.tracer(shooter.muzzle(), Unit.cell_to_world(c) + Vector3(0, 0.6, 0))
	_damage_prop(_thing(c), roundi(damage * _prop_factor(kind, _thing(c))), shooter.cell)
	if shooter.stat("shrapnel") > 0.0 and Rules.has_tag(id, "norsu"):
		_shrapnel(shooter, c, roundi(damage * float(Rules.section("techniques")["shrapnel"])))
	if how == "fire_arrow" and state != State.OVER:
		_ignite(c, shooter, [c] as Array[Vector3i])
	_settle()
	await _pause(0.5)


## counts: kuluttaako yhden vuoron laukauksista. Tekniikan jatkolaukaukset eivät kuluta.
func _spend_shot(shooter: Unit, id: String, amount: int, aim: Vector3i, counts := true) -> void:
	_blame(shooter, id)
	if shooter == player:
		_lose_challenge("melee")
	shooter.exposed = true
	if counts:
		shooter.shots_left -= 1
	shooter.fired[id] = shooter.fired.get(id, 0) + 1
	shooter.ammo[id] -= amount
	if shooter.has_ap(id):
		shooter.add_item("ap", -1)
		shooter.give_back(id)
	shooter.face(aim)
	shooter.recoil()
	_sounds.play(Sounds.of_weapon(id), shooter.position)
	shooter.show_ammo()
	if not Rules.weapon(id).get("silent", false):
		var loud := int(Rules.section("unique")["quiet_noise"] if Rules.mods(id).has("quiet") else Rules.section("alert")["gunshot"])
		loud = mini(loud, int(_weather.get("gunshot", 99)))
		_noise(shooter.cell, loud, shooter)
		_startle(shooter.cell, mini(loud, int(Rules.section("nature")["cow"]["shot"])))
		# Kuuloetäisyydeltä sumusta ammuttu laukaus paljastaa ampujan.
		if shooter.side == 1 and not _seen(shooter) and Combat.distance(shooter.cell, player.cell) <= player.hears(loud):
			shooter.revealed = true
			_hud.add_log(Lang.f("Laukaus paljasti: %s", shooter.display_name))


# --- Lähitaistelu ja puukot ---

## Viholliset lyövät, kun se kannattaa enemmän kuin laukaus.
func _prefers_melee(enemy: Unit, gun: String, target: Unit = player) -> bool:
	if enemy.ammo[gun] == 0:
		return true
	var id := enemy.best_melee()
	var middle := func(weapon_id: String) -> float: return (float(Rules.weapon(weapon_id)["damage"][0]) + float(Rules.weapon(weapon_id)["damage"][1])) / 2.0
	return _hit_info(enemy, target, id, false, "", 0)["chance"] * middle.call(id) > EnemyAI.shot_value(grid, enemy, enemy.cell, target.cell) * middle.call(gun)


## Ase käteen ja lyönti.
func _wind_up(attacker: Unit, id: String, c: Vector3i) -> void:
	_mark_unaware(attacker)
	attacker.face(c)
	await attacker.draw("" if id == "fists" else id)
	attacker.exposed = true
	_sounds.play("swing", attacker.position)
	await attacker.swing()
	_noise(attacker.cell, int(Rules.section("melee")["noise"]), attacker)


func _strike(attacker: Unit, target: Unit, id: String, how := "", extra := 0) -> void:
	if how == "kick":
		_mark_unaware(attacker)
		attacker.face(target.cell)
		attacker.exposed = true
		await attacker.kick()
		_noise(attacker.cell, int(Rules.section("melee")["noise"]), attacker)
	else:
		await _wind_up(attacker, id, target.cell)
	if target.stat("parry") > 0.0 and target.parry_on:
		await _parry(attacker, target, id, how, extra)
	else:
		_melee_hit(attacker, target, id, how, extra)
	_forget_unaware()
	_settle()
	await _pause(0.6)


func _melee_hit(attacker: Unit, target: Unit, id: String, how: String, extra: int) -> void:
	var stats := _stats(attacker, id, target, how, extra)
	var info := Combat.hit_info(grid, attacker.cell, target.cell, false, stats)
	var result := _roll_hit(attacker, target, info)
	if not result["hit"]:
		_float(target, Vector3.ZERO, Lang.t("Huti"), Color.WHITE)
		_hud.add_log(Lang.join("", [result["line"], "isku meni ohi"]))
		return
	_land(attacker, target, id, info, stats, result["line"])
	_melee_effects(attacker, target, id, how)


func _melee_effects(attacker: Unit, target: Unit, id: String, how: String) -> void:
	if target.hp <= 0:
		return
	if how == "kick":
		_push(target, attacker.cell, int(Rules.section("melee")["kick_push"]))
	_cut_by[target] = attacker
	if Rules.mods(id).has("venom"):
		target.poison = int(Rules.section("unique")["venom_turns"])
		_float(target, Vector3(0, 1.2, 0), Lang.t("Myrkytys"), Color("90e050"))
	if Rules.has_tag(id, "machete") and attacker.stat("machete_bleed") > 0.0:
		target.bleed = int(Rules.section("melee")["bleed_turns"])
		_float(target, Vector3(0, 0.9, 0), Lang.t("Vuotaa verta"), Color("ff7060"))


## Molemmat heittävät. Torjuja lyö takaisin, jos hänen tuloksensa on parempi.
func _parry(attacker: Unit, target: Unit, id: String, how: String, extra: int) -> void:
	var stats := _stats(attacker, id, target, how, extra)
	var info := Combat.hit_info(grid, attacker.cell, target.cell, false, stats)
	var own := target.best_melee()
	var own_info := _hit_info(target, attacker, own, false, "", 0)
	var his: int = Combat.roll_d20(rng, info["dice"]).min() + info["total"]
	var mine: int = Combat.roll_d20(rng, own_info["dice"]).min() + own_info["total"]
	var line := Lang.f("Torjunta: %s %d, %s %d, ", [attacker.display_name, his, target.display_name, mine])
	if his > mine:
		_land(attacker, target, id, info, stats, line, false, int(Rules.section("melee")["parry_damage"]))
		_melee_effects(attacker, target, id, how)
		return
	_float(target, Vector3.ZERO, Lang.t("Torjui!"), Color("ffd040"))
	_hud.add_log(Lang.join("", [line, "torjui ja lyö takaisin" if mine > his else "torjui"]))
	if mine > his:
		await _wind_up(target, own, attacker.cell)
		_melee_hit(target, attacker, own, "", 0)


func _strike_prop(attacker: Unit, c: Vector3i, id: String) -> void:
	await _wind_up(attacker, id, c)
	_forget_unaware()
	_blame(attacker, id)
	var prop := _thing(c)   # myös riippusillan lankku
	_damage_prop(prop, roundi(Combat.roll(rng, _limits(id, attacker.stats(id))) * _prop_factor(id, prop)), attacker.cell)
	_settle()
	await _pause(0.5)


## Siirtää hahmoa poispäin ruudusta from. Este tai toinen hahmo pysäyttää, reunalta putoaa.
func _push(unit: Unit, from: Vector3i, tiles: int) -> void:
	if unit.data.get("thing", false):
		return
	var way := Combat.plan(unit.cell - from).normalized()
	var step := Vector3i(roundi(way.x), roundi(way.y), 0)
	for i in tiles:
		var next := unit.cell + step
		if not grid.in_bounds(next) or grid.props.has(next) or grid.units.has(next) or grid.blocked.has(next) \
				or (step.x != 0 and step.y != 0 and not Combat.can_strike(grid, unit.cell, next)):
			return
		grid.units.erase(unit.cell)
		grid.units[next] = unit
		unit.slide_to(next)
		if not grid.standable(next):
			_fall(unit)
			return


func _bleed() -> void:
	for unit: Unit in grid.units.values():
		if unit.downed and state != State.OVER:
			var drop := Campaign.downed_bleed()
			unit.take_damage(drop)
			_float(unit, Vector3.ZERO, "-%d" % drop, Color("ff6040"))
			if unit.hp <= 0:
				_lose_hero(unit)
			await _beat(unit, 0.3)
			continue
		if unit.hp > 0 and unit.wound > 0 and state != State.OVER:
			unit.wound -= 1
			var amount := mini(roundi(int(Rules.section("injury")["wound_hp"]) * (1.0 + unit.stat("frail"))), unit.hp - 1)   # avohaava ei tapa
			if amount > 0:
				unit.take_damage(amount)
				if _seen(unit):
					_float(unit, Vector3.ZERO, "-%d" % amount, Color("ff6040"))
				_say(unit, Lang.t("haava vuotaa"))
				await _beat(unit, 0.3)
		for part: Array in [["bleed", Lang.t("vuotaa verta"), int(Rules.section("melee")["bleed"])], ["poison", Lang.t("kärsii myrkystä"), int(Rules.section("unique")["venom"])]]:
			if unit.hp <= 0 or int(unit.get(part[0])) <= 0 or state == State.OVER:
				continue
			unit.set(part[0], int(unit.get(part[0])) - 1)
			_culprit = null
			_blame(player if unit.side == 1 else _cut_by.get(unit, _boss), "machete")
			_say(unit, part[1])
			_hurt(unit, part[2])
			await _beat(unit, 0.3)


## Esine lentää suoraan paikasta toiseen.
func _fly(voxels: Dictionary, from: Vector3, to: Vector3, seconds: float) -> void:
	var node := Voxels.build(voxels, Voxels.PERSON_SIZE, Vector3(-0.5, -0.5, -0.5), false)
	add_child(node)
	node.position = from
	if from.distance_to(to) > 0.1:
		node.look_at(to)
	var tween := create_tween()
	tween.tween_property(node, "position", to, seconds)
	await tween.finished
	node.queue_free()


func _throw_knife(thrower: Unit, target: Unit) -> void:
	thrower.face(target.cell)
	await thrower.draw("knife")
	_mark_unaware(thrower)
	var stats := _stats(thrower, "knife", target, "throw")
	var info := Combat.hit_info(grid, thrower.cell, target.cell, false, stats)
	var from := thrower.muzzle()
	var at := target.cell
	var knife: Dictionary = thrower.knives.pop_front()
	thrower.release_knife()
	thrower.exposed = true
	_noise(thrower.cell, int(Rules.section("melee")["noise"]), thrower)
	await _fly(Voxels.knife(), from, target.position + Vector3(0, target.aim_height(), 0), 0.25)
	var result := _roll_hit(thrower, target, info)
	_drop_knife(at, knife, thrower == player)
	if result["hit"]:
		_land(thrower, target, "knife", info, stats, result["line"])
	else:
		_float(target, Vector3.ZERO, Lang.t("Huti"), Color.WHITE)
		_hud.add_log(Lang.join("", [result["line"], "puukko meni ohi"]))
	_forget_unaware()
	_settle()
	await _pause(0.5)


## Puukko osuu lehmään aina, kuten muutkin aseet.
func _throw_at_cow(cow: Cow, times: int) -> void:
	var at := cow.cell
	_begin_batch()
	for i in times:
		player.face(at)
		await player.draw("knife")
		_mark_unaware(player)
		var limits := _limits("knife", player.stats(player.full_id("knife")))
		var from := player.muzzle()
		var knife: Dictionary = player.knives.pop_front()
		player.release_knife()
		player.exposed = true
		_noise(player.cell, int(Rules.section("melee")["noise"]), player)
		await _fly(Voxels.knife(), from, Unit.cell_to_world(at) + Vector3(0, 0.7, 0), 0.25)
		_drop_knife(at, knife, true)
		_blame(player, "knife")
		_damage_prop(cow, Combat.roll(rng, limits), player.cell)
	_forget_unaware()
	_end_batch()
	_settle()   # lauma lähtee heti
	await _pause(0.5)


func _drop_knife(c: Vector3i, knife: Dictionary, own: bool) -> void:
	var node := Voxels.build(Voxels.knife(), Voxels.PERSON_SIZE * 1.4, Vector3(-0.5, 0, 0), false)
	node.rotation = Vector3(0, rng.randf() * TAU, PI / 2.0)
	add_child(node)
	node.position = Unit.cell_to_world(c) + Vector3(0.2, 0.08, 0.2)
	_dropped.append({"cell": c, "knife": knife, "node": node, "own": own})


func _knife_limit() -> int:
	return int(Rules.section("melee")["max_knives"]) + 2 * int(player.stat("pockets"))


func _knife_room() -> bool:
	return player.knives.size() + _spare.size() < _knife_limit()


## Kaatuneelta jää käyttämättömiä esineitä, tarvikkeita ja parannettu ase.
func _drop_loot(unit: Unit) -> void:
	var rules := Rules.section("loot")
	var found := {}
	for id in CARRIED:
		if unit.count(id) > 0:
			found[id] = unit.count(id)
	var wanted := float(rules["chance"]) * (1.0 + player.stat("loot"))
	for i in floori(wanted) + int(rng.randf() < wanted - floorf(wanted)):
		var id := Campaign.roll_kind(rng)
		found[id] = found.get(id, 0) + 1
	if player.stat("workshop") > 0.0 and rng.randf() < float(rules["workshop_iron"]):
		found["iron"] = found.get("iron", 0) + 1
	var guns: Array = (unit.weapons + ([unit.melee_weapon] if unit.melee_weapon != "" else [])).filter(func(id: String) -> bool: return Rules.tier(id) > 0 or unit == _named or (unit == _boss and not _rival.is_empty()))
	if (unit == _named and _named_foe.has("victims")) or (unit == _boss and _rival.has("victims")):
		guns = []   # muistetun bossin aseet tulevat voiton palkkiona
	if not guns.is_empty():
		var whole: bool = Rules.base(guns[0]) == "knife" or (unit == _boss and _rival.is_empty())   # tarinapomon ase on ehjä
		found["guns"] = [Rules.with_mark(guns[0], "" if whole else "0")]
	for id: String in unit.weapons:   # vain lippaassa olevat (kohta 177)
		if unit.side == 1 and unit.ammo.get(id, 0) > 0:
			var kind: String = "rounds:" + Rules.weapon(id)["rounds"]
			found[kind] = found.get(kind, 0) + unit.ammo[id]
	if found.is_empty():
		return
	var node := Voxels.build(Voxels.loot_bag(), Voxels.PERSON_SIZE * 1.3, Vector3(-0.5, 0, -0.5))
	add_child(node)
	node.position = Unit.cell_to_world(unit.cell) + Vector3(-0.2, 0.0, -0.15)
	_bags.append({"cell": unit.cell, "loot": found, "node": node})


func _gain(more: Dictionary) -> void:
	for id: String in more:
		if id.begins_with("rounds:"):   # heti käyttöön, sen verran kuin mahtuu
			var kind := id.trim_prefix("rounds:")
			var room := int(Rules.section("rounds")[kind]["max"]) - int(player.all_rounds().get(kind, 0))
			player.rounds[kind] = int(player.rounds.get(kind, 0)) + clampi(more[id], 0, maxi(0, room))
			continue
		loot[id] = loot.get(id, []) + more[id] if id == "guns" else loot.get(id, 0) + more[id]


static func _loot_words(what: Dictionary) -> String:
	var out: Array[String] = []
	for id: String in what:
		if id == "guns":
			out.append_array(what[id].map(func(gun: String) -> String: return Rules.weapon(gun)["name"]))
		else:
			out.append(Lang.f("%s %d", [Campaign.item_name(id).to_lower(), what[id]]))
	return Lang.join(", ", out)


## Puukot ja saalis poimitaan ohi kulkiessa, jos niille on tilaa.
func _pick_up(path: Array[Vector3i]) -> void:
	for bag: Dictionary in _bags.duplicate():
		if bag["cell"] in path:
			_gain(bag["loot"])
			_bags.erase(bag)
			bag["node"].queue_free()
			_effects.text(player.position, Lang.t("Saalis"), Color("ffc861"))
			_hud.add_log(Lang.f("Poimit: %s", _loot_words(bag["loot"])))
	for item: Dictionary in _dropped.duplicate():
		if item["cell"] in path and _knife_room():
			if player.melee_weapon != "":
				_spare.append(item["knife"])
				_hud.add_log(Lang.t("Puukko menee varastoon"))
			else:
				player.knives.append(item["knife"])
				player.show_knife()
			_dropped.erase(item)
			item["node"].queue_free()
			_effects.text(player.position, Lang.t("Puukko"), Color("ffe0b0"))

## Varjotappaja: lisätoiminnolla voi myös hyökätä uudelleen, vaikka aseen vuororaja olisi täynnä.
func _shadow_kill() -> void:
	var most := int(Rules.section("abilities")["shadow_kills"])   # 0 = rajatta
	if player.stat("shadow") <= 0.0 or state != State.BUSY or (most > 0 and _shadows >= most):
		return
	_shadows += 1
	player.actions += 1
	player.shots_left += 1
	if player.fired.get(_weapon_used, 0) > 0:
		player.fired[_weapon_used] -= 1
	_effects.text(player.position + Vector3(0, 0.8, 0), Lang.t("+1 toiminto"), Color("ffd040"))
	_hud.add_log(Lang.t("Varjotappaja! +1 toiminto"))


## Helpolla vihollisten aiheuttama vaurio on pienempi (rules.json settings.easy.foes). by = kuka sen teki.
func _dealt(amount: int, by: Variant) -> int:
	if amount <= 0 or not is_instance_valid(by) or by.side != 1:
		return amount
	return maxi(1, roundi(amount * float(Unit.foe_rules.get("damage", 1.0))))


## Vaurio vaikeustason, panssarin, rintalevyn ja palovamman jälkeen.
func _softened(unit: Unit, amount: int, by: Variant, place := "any") -> int:
	amount = roundi(_dealt(amount, by) * (1.0 - minf(unit.stat("armor"), 0.8)))
	if unit == player and _group() == "prologue":
		amount = clampi(amount, 0, maxi(0, unit.hp - 1))   # prologissa ei voi kuolla
	if place == "torso" and unit.plate > 0 and amount > 0:
		amount = maxi(1, roundi(amount * float(Rules.section("abilities")["plate_part"])))
	amount = roundi(amount * (1.0 + unit.stat("frail")))
	return amount - _caught(unit, amount)


## Levyhaarniskan pysäyttämä osa vauriosta. Se voi pysäyttää kaiken (kohta 185).
func _caught(unit: Unit, amount: int) -> int:
	return clampi(mini(amount, int(unit.stat("steel"))), 0, unit.armour)


## Viimeinen hengähdys pelastaa tältä osumalta.
func _clings(unit: Unit, amount: int) -> bool:
	return unit.hp > 0 and amount >= unit.hp and unit.stat("last_breath") > 0.0 and not unit.last_breath_used


## Lokiin: vaurio, jonka hahmo oikeasti ottaa.
func _lost(unit: Unit, amount: int, by: Variant, place := "any") -> int:
	var final := _softened(unit, amount, by, place)
	return unit.hp - 1 if _clings(unit, final) else final


## place: "head", "torso" tai "any", vaikuttaa siihen mikä vamma voi tulla.
## injury_bonus: lisä vamman todennäköisyyteen.
func _hurt(unit: Unit, amount: int, crit := false, place := "any", injury_bonus := 0.0) -> void:
	var plated := place == "torso" and unit.plate > 0 and amount > 0
	var worn := unit.armour
	unit.armour = 0
	amount = _softened(unit, amount, _attacker if is_instance_valid(_attacker) else _culprit, place)
	unit.armour = worn
	var stopped := _caught(unit, amount)
	if stopped > 0:
		amount -= stopped
		unit.armour -= stopped
		_float(unit, Vector3(0, 1.2, 0), Lang.f("Haarniska -%d", stopped) if unit.armour > 0 else Lang.t("Haarniska hajosi"), Color("c8d0d8"))
		if unit.armour <= 0:
			_hud.add_log(Lang.t("Levyhaarniska hajosi. Korjaa se raudalla muistikirjassa"))
		if amount <= 0:
			_sounds.play("hit", unit.position)
			return
	if plated:
		unit.plate -= 1
		_float(unit, Vector3(0, 0.9, 0), Lang.t("Rintalevy!") if unit.plate > 0 else Lang.t("Rintalevy hajosi"), Color("c8d0d8"))
	var saved := _clings(unit, amount)
	if saved:
		unit.last_breath_used = true
		amount = unit.hp - 1
		_float(unit, Vector3(0, 0.9, 0), Lang.t("Viimeinen hengähdys!"), Color("ffd040"))
		if _seen(unit):
			_hud.add_log(Lang.f("%s: viimeinen hengähdys", unit.display_name))
	if unit.side == 1 and _attacker == player:
		tally["hardest"] = maxi(tally["hardest"], amount)
	unit.take_damage(amount)
	if unit.hp <= 0:
		_put_off(unit)
		if _falls(unit):
			return
	if _attacker != null and is_instance_valid(_attacker) and _attacker != unit:
		_attacker.scored[unit] = true
	if unit == _wanted and unit.hp <= 0:
		_float(unit, Vector3.ZERO, Lang.t("Tyrmätty!"), Color("ffd040"))
		_knock_out(unit)
		return
	_sounds.play("hit", unit.position)
	_float(unit, Vector3.ZERO, Lang.f("%s-%d", [Lang.t("KRIITTINEN ") if crit else "", amount]), Color("ff5040"))
	var blood: Array = []
	for i in mini(24, 6 + amount / 8):
		blood.append([unit.position + Vector3(randf() - 0.5, 1.6 + randf(), randf() - 0.5) * 0.5, Color("c8203c")])
	if _seen(unit):
		_debris.burst(blood, Voxels.PERSON_SIZE, unit.position + Vector3(0, 0.7, 0), 2.5)
	if unit.hp > 0:
		if unit.side == 1:
			var hitter: Unit = _attacker if _attacker != null and is_instance_valid(_attacker) and _attacker.side == 0 and not _smoulder else null
			if not unit.alert:
				# Ilman ampujaa (putoaminen, tuli) hän alkaa etsiä omalta paikaltaan.
				_news += 1
				_raise_alarm(unit, {player: {"cell": unit.cell, "news": _news}} if hitter == null else _news_of([hitter]))
			elif hitter != null:
				_learn(unit, _news_of([hitter]))   # osuma kertoo, mistä ammuttiin
		var injury := Rules.section("injury")
		if not plated and place != "head" and amount >= int(injury["limb_damage"]) and rng.randf() < float(injury["limb_chance"]) and _maim(unit):
			pass   # yhdestä vauriosta tulee enintään yksi vamma
		elif saved or (not plated and amount >= int(injury["threshold"]) and rng.randf() < float(injury["chance"]) + injury_bonus):
			_injure(unit, place)
		return
	if unit.aiming != null:
		_stop_aiming(unit)
	for other: Unit in enemies + friends:
		if other.aiming == unit:
			_stop_aiming(other)
	if unit.unit_id in Rules.section("missions")["innocent"] and _culprit == player:
		_betray(unit)
	if _culprit == player and unit != player:
		if unit.side == 0 and not unit.data.get("thing", false):
			_judge(unit, "ally_kill")
		elif unit.bolting:
			_judge(unit, "flee_kill")
	if unit.side == 1:
		if unit in [_boss, _named]:
			_bounty_ours = _attacker == null or not is_instance_valid(_attacker) or _attacker.side != 1
		_count_kill()
		if _attacker == player and _off_guard(unit):
			_shadow_kill()
		var cause := Rules.base(_weapon_used)
		if _attacker == null or _attacker == player:
			tally["by"][cause] = tally["by"].get(cause, 0) + 1
		for knife: Dictionary in unit.knives:
			_drop_knife(unit.cell, knife, false)
		_drop_loot(unit)
		if unit == _code_holder and not _looted:
			_has_code = true
			_effects.text(unit.position, Lang.t("Kassakaapin koodi!"), Color("ffc861"))
			_hud.add_log(Lang.t("Löysit kassakaapin koodin"))
	_hud.add_log(Lang.f("%s kuoli", unit.display_name))
	if unit == player or unit.data.get("thing", false) or _weapon_used in ["tnt", "nail", "keg"]:
		_debris.burst(unit.shatter(), Voxels.PERSON_SIZE, unit.position, 3.5, 450)
		_effects.smoke(unit.position + Vector3(0, 0.8, 0), 10, 0.8)
	else:
		unit.hide_marker()
		unit.set_prone(true)
		_corpses.append({"cell": unit.cell, "node": unit, "side": unit.side, "seen": []})
	grid.units.erase(unit.cell)
	enemies.erase(unit)
	friends.erase(unit)
	if unit == player:
		_note_death()
	_last_kill = unit.position if unit.side == 1 else null
	_check_over()
	if _batch == 0:
		_last_kill = null


## Etsintäkuulutettu jää maahan makaamaan, kunnes pelaaja ottaa hänet mukaan.
## Pelaaja tappoi farmarin tai apulaissheriffin: palkkio pienenee.
func _betray(unit: Unit) -> void:
	_betrayed += 1
	if mission.is_empty():
		return
	var left := maxi(0, 100 - roundi(_betrayed * float(Rules.section("missions")["innocent_cut"]) * 100.0))
	_effects.text(unit.position + Vector3(0, 0.9, 0), Lang.t("Palkkio pienenee!"), Color("ff5040"))
	_hud.add_log(Lang.f("Tapoit liittolaisen! Palkkiosta jäljellä %d %%", left))


func _count_kill() -> void:
	if _attacker == null or _attacker == player:
		_kills += 1
	elif _attacker.side == 0:
		_team_kills += 1
		_attacker.slain += 1


func _knock_out(unit: Unit) -> void:
	for other: Unit in enemies + friends:
		if other == unit and other.aiming != null or other.aiming == unit:
			_stop_aiming(other)
	enemies.erase(unit)
	grid.units.erase(unit.cell)
	_count_kill()
	_drop_loot(unit)
	unit.hide_marker()
	unit.set_prone(true)
	_target = unit.cell
	_bodies.append({"cell": unit.cell, "node": unit})
	_goal_label.text = Lang.t("Etsintäkuulutettu")
	_goal_label.position = Unit.cell_to_world(_target) + Vector3(0, 1.4, 0)
	_goal_label.show()
	_hud.add_log(Lang.t("Tyrmäsit etsintäkuulutetun. Ota hänet mukaan"))
	_check_over()


func _injure(unit: Unit, place: String) -> void:
	if unit.data.get("thing", false) or _group() == "prologue":
		return
	var all := Rules.section("injuries")
	var options := all.keys().filter(func(id: String) -> bool:
			return (place == "any" or all[id]["place"] == place) and all[id].get("only", "") in (["", "player"] if unit == player else [""]) and Rules.fits_injury(id, unit.injuries))
	if options.is_empty():
		return
	_give_injury(unit, options[rng.randi_range(0, options.size() - 1)])


## Kova osuma vie raajan. Palauttaa false, jos omia raajoja ei ole.
func _maim(unit: Unit) -> bool:
	if unit.data.get("thing", false) or _group() == "prologue":
		return false
	var own: Array = []
	for part: String in ["arm", "leg"]:
		for i in 2 - Rules.stumps(unit.injuries, part).size():
			own.append(part)
	if own.is_empty():
		return false
	_take_limb(unit, own[rng.randi_range(0, own.size() - 1)])
	return true


func _take_limb(unit: Unit, part: String) -> void:
	_give_injury(unit, Rules.lose_limb(unit.injuries, part))
	unit.drop_useless()
	if unit.aiming != null and (unit.weapons.is_empty() or not unit.can_hold(unit.weapons[0])):
		_stop_aiming(unit)
	if unit.arms() < 2:
		unit.watch = {}
	if unit.arms() == 0:
		unit.shots_left = 0
		unit.hold("")


func _give_injury(unit: Unit, id: String) -> void:
	var all := Rules.section("injuries")
	unit.injuries.append(id)
	unit.open_wounds([id])
	tally["injuries"] += int(unit == player)
	unit.refresh_stats()
	unit.heal(0)
	_float(unit, Vector3(0, 0.5, 0), all[id]["name"], Color("ff9a40"))
	if _seen(unit):
		_hud.add_log(Lang.f("%s: %s (%s)", [unit.display_name, all[id]["name"].to_lower(), Rules.injury_text(id, unit.injuries)]))


## from: ruutu, josta vaurio tulee. Voxelit irtoavat esteen siltä puolelta.
## quiet: palava esine hajoaa vähitellen ilman lukuja ja lokirivejä.
func _damage_prop(prop: Prop, amount: int, from: Vector3i, strength := 4.0, quiet := false) -> void:
	if prop is Cow:
		_hurt_cow(prop, amount, from)
		return
	var tall := prop.level == Prop.Level.FULL
	var changed := prop.damage(amount)
	var at := Unit.cell_to_world(prop.cell)
	var side := Unit.cell_to_world(from) - at
	side.y = 0.0
	var impact := at + side.normalized() * 0.5 + Vector3(0, 0.9 if prop.level == Prop.Level.FULL else 0.6, 0)
	var is_floor := prop.kind in Prop.FLOORS
	_debris.burst(prop.carve(impact), Voxels.SIZE, impact, strength, 60 if is_floor else 260)
	if prop.kind in "X^":
		for d in Combat.ORTHOGONAL:
			var beside: Prop = grid.props.get(prop.cell + d)
			if beside != null and beside.kind in "X^":
				beside.show_sides()
	if not is_floor and not quiet:
		_effects.text(at, Lang.f("%s -%d", [prop.display_name, amount]), Color("ffe0b0"))
		_effects.smoke(impact, 8 if changed else 3, 0.8)
	if not changed:
		return
	grid.changed()
	_check_rally(prop)
	if prop.kind == "x" and tall:
		_spills.append(prop.cell)
	if prop.cell == _safe and prop.kind == "S" and not _safe_open:
		_safe_open = true
		_hud.add_log(Lang.t("Kassakaappi on auki"))
	if prop.level == Prop.Level.NONE:
		prop.node.queue_free()
		if is_floor:
			grid.floors.erase(prop.cell)
			return
		grid.props.erase(prop.cell)
		if grid.doors.get(prop.cell) == prop:
			grid.doors.erase(prop.cell)
		if not quiet:
			_hud.add_log(Lang.f("%s tuhoutui", prop.display_name))
		if prop.kind == "D":
			_kegs.append(prop.cell)
		elif prop.kind == "j":
			_cuts.append(prop.cell)
		elif prop.kind == "f":
			for herd in _herds:
				if herd["pen"].has_point(Vector2i(prop.cell.x, prop.cell.y)):
					_herds.erase(herd)
					_stampedes.append([herd, prop.cell, _attacker])
					break
	elif not quiet:
		_hud.add_log(Lang.f("%s: enää matala suoja", prop.display_name))


## Vihollinen rikkoi pelaajan viereisen suojan.
func _check_rally(prop: Prop) -> void:
	if _attacker == null:
		return
	for unit in _foes(_attacker):
		if unit.stat("rally") <= 0.0 or not (prop.cell - unit.cell) in Combat.ORTHOGONAL:
			continue
		unit.rally_turns = int(Rules.section("abilities")["rally_turns"])
		if _seen(unit):
			_effects.text(unit.position + Vector3(0, 0.5, 0), Lang.t("+1 toiminto!"), Color("ffd040"))
			_hud.add_log(Lang.f("%s: suoja hajosi, +1 toiminto kahdeksi vuoroksi", unit.display_name))


## Pudottaa kaiken, millä ei ole enää tukea. Kutsutaan jokaisen vaurion jälkeen.
func _settle() -> void:
	var victims: Array[Unit] = []
	var dust := 0
	var loose := grid.unsupported()
	while true:
		for f in loose:
			var below: Unit = grid.units.get(f + Grid.BELOW)
			if below != null and not below in victims:
				victims.append(below)
			_shed(grid.floors[f])
			grid.floors.erase(f)
			if dust < 8:
				_effects.smoke(Unit.cell_to_world(f) - Vector3(0, 0.8, 0), 6, 1.0)
				dust += 1
		var loose_props := grid.props.keys().filter(func(p: Vector3i) -> bool: return not grid.standable(p))
		for p: Vector3i in loose_props:
			_shed(grid.props[p])
			grid.props.erase(p)
			grid.doors.erase(p)
		loose = grid.unsupported()
		if loose.is_empty():
			break
	for c: Vector3i in grid.doors.keys():
		if not grid.standable(c):   # avoin ovi, jonka lattia katosi
			_shed(grid.doors[c])
			grid.doors.erase(c)
	for foot: Vector3i in grid.ladders.keys():
		var top: Vector3i = grid.ladders[foot]
		if not grid.standable(foot) or not grid.floors.has(top) or not (grid.props.has(top + Grid.BELOW) or grid.on_branch(top)):
			grid.ladders.erase(foot)
			_ladder_nodes[foot].queue_free()
	grid.changed()
	_debris.release()
	if dust > 0:
		_hud.add_log(Lang.t("Rakenne romahti!"))
		_sounds.play("collapse", Unit.cell_to_world(player.cell))
	_prune_fires()
	_begin_batch()
	for unit in victims:
		if unit.hp > 0:
			var amount := Combat.roll(rng, Rules.section("combat")["debris_damage"])
			if _seen(unit):
				_hud.add_log(Lang.f("%s jäi romahduksen alle, %d vauriota", [unit.display_name, _lost(unit, amount, _culprit)]))
			_blame(null, "debris")
			_hurt(unit, amount)
	for unit: Unit in grid.units.values():
		if not grid.standable(unit.cell):
			_fall(unit)
	while not _cuts.is_empty() and state != State.OVER:
		_detach(_cuts.pop_back().x)
	for item: Dictionary in _dropped + _bags + _bodies + _corpses:
		while not grid.standable(item["cell"]):
			item["cell"] += Grid.BELOW
			item["node"].position = Unit.cell_to_world(item["cell"]) + Vector3(0.2, 0.08, 0.2)
	if not _bodies.is_empty():
		_target = _bodies[0]["cell"]
		_goal_label.position = Unit.cell_to_world(_target) + Vector3(0, 1.4, 0)
	for tnt in tnt_list:
		while not grid.standable(tnt["cell"]):
			tnt["cell"] += Grid.BELOW
			create_tween().tween_property(tnt["node"], "position", Unit.cell_to_world(tnt["cell"]), 0.35)
	if _train != null:
		for list: Array in [_dropped, _bags, _corpses, tnt_list]:
			for item: Dictionary in list.duplicate():
				if item["cell"].z < 0:   # putosi radan varteen
					list.erase(item)
					item["node"].hide()
	while not _spills.is_empty() and state != State.OVER:
		_spill(_spills.pop_back())
	while not _spooked.is_empty() and state != State.OVER:
		_spook.callv(_spooked.pop_back())
	while not _stampedes.is_empty() and state != State.OVER:
		_stampede.callv(_stampedes.pop_back())
	if not _kegs.is_empty():
		explode(_kegs.pop_back(), "keg")
	_end_batch()
	_attacker = null
	_culprit = null


func _shed(prop: Prop) -> void:
	prop.level = Prop.Level.NONE
	_debris.burst(prop.carve(Vector3.ZERO), Voxels.SIZE, Unit.cell_to_world(prop.cell) + Vector3(0, 0.5, 0), 1.5, 70)
	prop.node.queue_free()


func _fall(unit: Unit) -> void:
	unit.set_prone(false)
	var c := unit.cell
	var levels := 0
	while not grid.standable(c):
		c += Grid.BELOW
		levels += 1
	if c.z < 0:
		_off_train(unit, Lang.t("putosi junasta"))
		return
	grid.units.erase(unit.cell)
	c = grid.nearest_free(c)
	grid.units[c] = unit
	unit.fall_to(c)
	_fall_damage(unit, levels, "putosi")
	if unit.hp > 0 and levels >= int(Rules.section("combat")["fall_lost_turn"]):
		if not unit.data.get("thing", false):
			unit.fallen = true
			unit.watch = {}
			if unit.aiming != null:
				_stop_aiming(unit)
			_hud.add_log(Lang.f("%s menettää seuraavan vuoronsa", unit.display_name))
		if unit.side == 1:
			unit.shown_until = turn_number + 1
			unit.revealed = true


## Korkealta pudonnut hahmo ei tee vuorollaan mitään.
func _sits_out(unit: Unit) -> bool:
	if not unit.fallen:
		return false
	unit.fallen = false
	unit.start_turn()
	unit.actions = 0
	unit.watch = {}
	unit.revealed = turn_number < unit.shown_until
	if unit.aiming != null:
		_stop_aiming(unit)
	return true


## Vaurio kerrotaan pudottujen kerrosten määrällä.
func _fall_damage(unit: Unit, levels: int, what: String) -> void:
	var amount := Combat.roll(rng, Rules.section("combat")["fall_damage"]) * levels
	_hud.add_log(Lang.f("%s %s %d krs, %d vauriota", [unit.display_name, what, levels, _lost(unit, amount, _culprit)]))
	_blame(null, "fall")
	_hurt(unit, amount)


## fuse: viive vuoroina, 0 = satunnainen
func _throw_item(thrower: Unit, c: Vector3i, kind := "tnt", fuse := 0) -> void:
	thrower.face(c)
	await thrower.draw("tnt" if kind == "tnt" else "")
	thrower.add_item(kind, -1)
	thrower.exposed = true
	if thrower == player:
		_loan_used += int(kind == "tnt")
		_lose_challenge("melee")
		if kind in ["tnt", "nail", "trap"]:
			_lose_challenge("bombs")
	var from := thrower.muzzle()
	if kind == "tnt":
		thrower.release_tnt()
	elif not thrower.weapons.is_empty():
		thrower.hold(thrower.weapons[0])
	var node := Voxels.build(Voxels.dynamite() if kind in ["tnt", "trap"] else Voxels.bomb(kind))
	var label := Label3D.new()
	label.text = {"tnt": Lang.t("LANKA") if fuse < 0 else Lang.t("Dynamiitti"), "nail": Lang.t("NAULAPOMMI"), "trap": Lang.t("LANKA")}.get(kind, "")
	label.modulate = Color("ff5040")
	label.font_size = 40
	label.outline_size = 14
	label.pixel_size = 0.006
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position.y = 0.7
	node.add_child(label)
	add_child(node)
	var to := Unit.cell_to_world(c) + Vector3(0, 0.55 if grid.props.has(c) else 0.0, 0)
	var fly := func(t: float) -> void: node.position = ThrowArc.point(from, to, t)
	var tween := create_tween()
	tween.tween_method(fly, 0.0, 1.0, 0.5)
	await tween.finished
	if fuse < 0:
		_hud.add_log(Lang.f("%s viritti ansalangan", thrower.display_name))
	else:
		_hud.add_log(Lang.f("%s heitti: %s", [thrower.display_name, Rules.weapon(kind)["name"]]))
	if kind in ["smoke", "fire"]:
		node.queue_free()
		if kind == "smoke":
			_make_smoke(c)
		else:
			_ignite(c, thrower)
		await _pause(0.3)
		return
	if fuse > 0 and thrower == player and _group() != "prologue":
		fuse = maxi(1, fuse + rng.randi_range(-1, 1))   # kotitekoinen lanka palaa epätasaisesti
	if kind == "trap":
		kind = "tnt"   # räjähtää kuin TNT
	tnt_list.append({"cell": c, "turns": fuse if fuse > 0 else Combat.roll(rng, Rules.weapon(kind)["fuse_turns"]), "node": node, "owner": thrower, "kind": kind, "wire": fuse < 0})


## Savu estää näkemisen molempiin suuntiin.
func _make_smoke(center: Vector3i) -> void:
	var cells := Combat.blast_cells(grid, center, "smoke")
	var node := _effects.cloud(cells.map(Unit.cell_to_world), Color(0.86, 0.84, 0.8, 0.62), 1.5)
	smokes.append({"cells": cells, "turns": int(Rules.weapon("smoke")["turns"]), "node": node})
	_update_smoke()


func _update_smoke() -> void:
	grid.smoke.clear()
	for cloud in smokes:
		for c: Vector3i in cloud["cells"]:
			grid.smoke[c] = true
	grid.sight.clear()


# --- Tuli: palava esine palaa, kunnes se hajoaa, ja sytyttää viereisiä. Maa palaa hetken eikä sytytä uutta maata ---

## Tuli polttaa heti ja uudestaan seuraavan kierroksen lopusta alkaen.
func _ignite(center: Vector3i, owner: Unit, cells: Array[Vector3i] = []) -> void:
	var nappers := _nappers(owner)
	if cells.is_empty():
		cells = Combat.blast_cells(grid, center, "fire")
	for c in cells:
		_kindle(c, owner, int(Rules.weapon("fire")["turns"]), true)
	_flames.refresh(_fire_shown)
	_noise(center, int(Rules.section("melee")["noise"]))
	_burn(cells, owner)
	_ambush(nappers)


## fresh: juuri syttynyt ruutu poltti jo, joten saman kierroksen lopussa se ei polta uudestaan.
## age: montako kierrosta palo on kestänyt. Lautalattia syttyy vain kerran ja jää hiiltyneenä paikalleen.
func _kindle(c: Vector3i, owner: Unit, turns: int, fresh: bool, age := 0) -> void:
	if grid.water.has(c):
		return
	var plank := _is_plank(c)
	if plank:
		_planks.erase(Vector2i(c.x, c.y))
		turns = maxi(turns, int(Rules.section("burning")["plank_turns"]))
	plank = plank or (fires.has(c) and fires[c]["plank"])
	if grid.crop.has(c):
		turns = maxi(turns, int(Rules.weapon("fire")["turns"]))
		_fell_crop(c, "burnt")
	if c.z == 0:
		_scorched[Vector2i(c.x, c.y)] = true
	_fire_near.clear()
	fires[c] = {"turns": turns, "owner": owner, "fresh": fresh, "plank": plank, "age": age}
	_flames.place(c, _fuel(c))


## Ruudun palavat esineet: este ja lattia.
func _fuel(c: Vector3i) -> Array:
	var kinds: Dictionary = Rules.section("burning")["spread"]
	return [grid.props.get(c), grid.floors.get(c)].filter(func(prop: Prop) -> bool: return prop != null and kinds.has(prop.material))


## Palamaton lautalattia maan tasalla.
func _is_plank(c: Vector3i) -> bool:
	return c.z == 0 and _planks.has(Vector2i(c.x, c.y))


## Tyhjä maa, johon tuli voi hypätä kerran.
func _is_bare(c: Vector3i) -> bool:
	return c.z == 0 and grid.standable(c) and not _scorched.has(Vector2i(c.x, c.y)) and not grid.props.has(c) and not grid.blocked.has(c)


func _can_catch(c: Vector3i) -> bool:
	return not fires.has(c) and (_is_plank(c) or grid.crop.has(c) or not _fuel(c).is_empty())


## Palavan ruudun naapurit: sivut, yläpuoli ja alapuoli.
static func _fire_reach(c: Vector3i) -> Array:
	return (Combat.ORTHOGONAL + [Vector3i(0, 0, 1), Grid.BELOW]).map(func(d: Vector3i) -> Vector3i: return c + d)


func _lit_by(c: Vector3i) -> Unit:
	return fires[c]["owner"] if is_instance_valid(fires[c]["owner"]) else null


## Vaurio ruuduissa oleville ja palaville esineille. slow: isonkin palon laskenta jaetaan usealle kuvalle.
func _burn(cells: Array, owner: Unit, slow := false) -> void:
	var data := Rules.weapon("fire")
	var started := Time.get_ticks_msec()
	_begin_batch()
	for c: Vector3i in cells:
		_blame(owner, "fire")
		if grid.units.has(c):
			_smoulder = slow
			_hurt(grid.units[c], Combat.roll(rng, data["damage"]))
			_smoulder = false
			_set_alight(grid.units.get(c), owner)
			if slow and grid.units.has(c):
				_scorch(grid.units[c])
		if _cow_at(c) != null:
			_hurt_cow(_cow_at(c), Combat.roll(rng, data["damage"]), c)
		for prop: Prop in _fuel(c):
			prop.scorch()
			_damage_prop(prop, Combat.roll(rng, data["damage"]) * int(data["material_multiplier"]), c, 2.0, true)
		if fires.has(c):
			_flames.place(c, _fuel(c))
		if slow and Time.get_ticks_msec() - started > 8:
			await get_tree().process_frame
			await _stay()
			started = Time.get_ticks_msec()
	_blame(owner, "fire")
	_settle()
	_end_batch()
	_prune_fires()
	_flames.refresh(_fire_shown)


## Kierroksen loppu: palavat ruudut polttavat, tuli leviää ja lähellä olevat huomaavat sen.
func _tick_fires() -> void:
	if fires.is_empty():
		return
	var lots: Array = []   # [sytyttäjä, ruudut]
	for c: Vector3i in fires:
		var fire: Dictionary = fires[c]
		fire["turns"] -= 1
		fire["age"] += 1
		if fire["fresh"]:
			fire["fresh"] = false
			continue
		var owner := _lit_by(c)
		var own := lots.filter(func(lot: Array) -> bool: return lot[0] == owner)
		if own.is_empty():
			lots.append([owner, [c]])
		else:
			own[0][1].append(c)
	for lot: Array in lots:
		await _burn(lot[1], lot[0] if is_instance_valid(lot[0]) else null, true)
		if state == State.OVER:
			return
	_spread()
	if state == State.OVER:
		return
	_rain_on_fires()
	_prune_fires()
	_flames.refresh(_fire_shown)
	_see_fire()


# --- Palava hahmo (kohta 145) ---

func _set_alight(unit: Unit, owner: Unit) -> void:
	if unit == null or not is_instance_valid(unit) or unit.hp <= 0 or unit.data.get("thing", false) or _rained_on(unit.cell):
		return
	if unit.burning <= 0:
		_say(unit, Lang.t("syttyi palamaan"))
		if _seen(unit):
			_effects.text(unit.position + Vector3(0, 0.9, 0), Lang.t("Syttyi!"), Color("ff9a4a"))
	unit.burning = int(Rules.section("burning")["person_turns"])
	unit.lit_by = owner
	_flames.wear(unit, true)


## Tuli voi tarttua hahmoon, joka on palavassa ruudussa tai sellaisen vieressä, kuten tyhjään maahan. true = heitto tehtiin.
func _singe(unit: Unit) -> bool:
	for c: Vector3i in [unit.cell] + _fire_reach(unit.cell):
		if fires.has(c):
			if rng.randf() < float(Rules.section("burning")["ground"]):
				_set_alight(unit, _lit_by(c))
			return true
	return false


## Kierroksen loppu, jona tuli poltti hahmoa. Toinen peräkkäinen jättää palovamman (kohta 147).
func _scorch(unit: Unit) -> void:
	_scorched_now[unit] = true
	unit.scorched += 1
	if unit.hp > 0 and unit.scorched >= int(Rules.section("burning")["scar_rounds"]) and not "palo" in unit.injuries \
			and not unit.data.get("thing", false) and _group() != "prologue":
		_give_injury(unit, "palo")


func _put_off(unit: Unit) -> void:
	unit.burning = 0
	unit.scorched = 0
	unit.lit_by = null
	_flames.wear(unit, false)


## Sade kastelee taivasalla olevan ruudun.
## Sade sammuttaa heti, kun palava hahmo tulee taivasalle.
func _rinse(unit: Unit) -> void:
	var wet := grid.water.has(unit.cell)
	if unit.burning > 0 and (wet or _rained_on(unit.cell)):
		_put_off(unit)
		_say(unit, Lang.t("sammui vedessä") if wet else Lang.t("sammui sateessa"), Lang.t("Sammui"), Color("9fd0ff"))


func _rained_on(c: Vector3i) -> bool:
	return _weather.has("wet") and not _roofed(c)


## Kierroksen loppu: palavat hahmot saavat vaurion ja voivat sytyttää ympäröivät ruudut.
## standing = tulessa seisoneet: he saivat jo tulen oman vaurion.
func _tick_burning(standing: Array) -> void:
	var rules := Rules.section("burning")
	var beside: Array = []   # tulen vieressä ennen kuin palavat hahmot sytyttävät lisää
	for unit: Unit in grid.units.values():
		if fires.has(unit.cell):
			_set_alight(unit, _lit_by(unit.cell))
		elif not unit in standing:
			beside.append(unit)
	beside = beside.filter(func(u: Unit) -> bool: return _fire_reach(u.cell).any(func(c: Vector3i) -> bool: return fires.has(c)))
	_begin_batch()
	for unit: Unit in grid.units.values():
		if not is_instance_valid(unit) or unit.burning <= 0 or unit.hp <= 0 or state == State.OVER:
			continue
		if _rained_on(unit.cell):
			_put_off(unit)
			continue
		var owner: Unit = unit.lit_by if is_instance_valid(unit.lit_by) else null
		_shed_sparks(unit.cell, owner)
		if unit in standing or unit.hp <= 0:
			continue
		unit.burning -= 1
		_blame(owner, "fire")
		_smoulder = true
		_say(unit, Lang.t("palaa"))
		_hurt(unit, Combat.roll(rng, rules["person_damage"]))
		_smoulder = false
		_scorch(unit)
		if unit.burning <= 0:
			_put_off(unit)
		await _beat(unit, 0.3)
	for unit: Variant in beside:
		if is_instance_valid(unit) and unit.hp > 0:
			_singe(unit)
	for unit: Unit in grid.units.values():
		if not _scorched_now.has(unit):
			unit.scorched = 0
	_end_batch()
	_flames.refresh(_fire_shown)


## Palavan hahmon ympärillä jokainen ruutu voi syttyä, myös tyhjä maa.
func _shed_sparks(from: Vector3i, owner: Unit) -> void:
	var rules := Rules.section("burning")
	var kegs := {}
	for d: Vector3i in Grid.DIRS:
		var c := from + d
		if fires.size() >= int(rules["max"]) or rng.randf() >= float(rules["person_spread"]):
			continue
		if fires.has(c) or _rained_on(c) or not (_can_catch(c) or _is_bare(c)):
			continue
		if _fuel(c).any(func(prop: Prop) -> bool: return prop.material == "ruuti"):
			kegs[c] = owner
		_kindle(c, owner, int(rules["person_fuel"]) if _fuel(c).is_empty() else 0, false)
	_blow_kegs(kegs)


## Kieriminen maassa sammuttaa liekit. Tulessa seisova ei voi sammuttaa itseään.
func try_douse() -> bool:
	if state != State.PLAYER or player.actions <= 0 or player.burning <= 0 or fires.has(player.cell):
		return false
	_note("sammuta")
	_begin_busy()
	await _roll_out(player)
	_finish_player_action()
	return true


func _roll_out(unit: Unit) -> void:
	unit.actions -= 1
	_put_off(unit)
	_effects.smoke(unit.position + Vector3(0, 0.4, 0), 8, 0.8)
	_say(unit, Lang.t("sammutti itsensä"), Lang.t("Sammui"), Color("9fd0ff"))
	var up := not unit.prone
	if up:
		unit.set_prone(true)
	await _pause(0.4)
	if up:
		unit.set_prone(false)


## Palava tekoälyhahmo menee pois tulesta ja sammuttaa itsensä, jos palo voisi tappaa hänet tai HP on alle puolet.
func _ai_douse(unit: Unit) -> void:
	if unit.burning <= 0 or unit.actions <= 0:
		return
	if fires.has(unit.cell):
		var path := _fire_exit(unit, unit.move_range * unit.actions, true)
		if path.is_empty():
			return
		await _move_unit(unit, path, mini(unit.actions, unit.action_cost(grid.flood(unit.cell, INF)["cost"].get(path[-1], 1.0))))
		_mind_fire(unit)
	if unit.hp <= 0 or state == State.OVER or unit.actions <= 0 or unit.burning <= 0 or fires.has(unit.cell):
		return
	var worst := unit.burning * int(Rules.section("burning")["person_damage"][1])
	if unit.hp <= worst or unit.hp * 2 < unit.max_hp:
		await _roll_out(unit)


## Sade ei sammuta tuoretta paloa. Vanha palo ei enää leviä, ja sen ruudut sammuvat yksi kerrallaan.
func _rain_on_fires() -> void:
	if fires.is_empty() or not _weather.has("wet"):
		return
	_put_out(func(c: Vector3i) -> bool: return _soaked(c) and rng.randf() < float(Rules.section("burning")["wet_out"]))
	if fires.is_empty():
		_hud.add_log(Lang.t("Sade sammutti tulen"))


func _roofed(c: Vector3i) -> bool:
	for z in range(c.z + 1, c.z + 6):
		if grid.floors.has(Vector3i(c.x, c.y, z)):
			return true
	return false


func _soaked(c: Vector3i) -> bool:
	return _weather.has("wet") and int(fires[c]["age"]) > int(Rules.section("burning")["wet_turns"]) \
			and not _roofed(c)   # katto suojaa sateelta


## Jokainen palava ruutu voi sytyttää yhden viereisen palavan: sivulla, yllä tai alla. Palava esine ja lautalattia sytyttävät myös maata.
func _spread() -> void:
	var rules := Rules.section("burning")
	var kegs := {}   # ruutitynnyri räjähtää heti syttyessään
	for c: Vector3i in fires.keys():
		if fires.size() >= int(rules["max"]):
			break
		if _soaked(c):
			continue
		if (fires[c]["plank"] or not _fuel(c).is_empty()) and rng.randf() < float(rules["ground"]):
			var bare: Array = _fire_reach(c).filter(_is_bare)
			if not bare.is_empty():
				_kindle(bare[rng.randi_range(0, bare.size() - 1)], _lit_by(c), int(Rules.weapon("fire")["turns"]), false, int(fires[c]["age"]))
		var near: Array = _fire_reach(c).filter(_can_catch)
		if near.is_empty():
			continue
		var next: Vector3i = near[rng.randi_range(0, near.size() - 1)]
		var chance := float(rules["plank"]) if _is_plank(next) else (float(Rules.section("nature")["crop"]["spread"]) if grid.crop.has(next) else 0.0)
		for prop: Prop in _fuel(next):
			chance = maxf(chance, float(rules["spread"][prop.material]))
			if prop.material == "ruuti":
				kegs[next] = _lit_by(c)
		if rng.randf() < chance:
			_kindle(next, _lit_by(c), 0, false, int(fires[c]["age"]))
		else:
			kegs.erase(next)
	_blow_kegs(kegs)


## Syttyneet ruutitynnyrit räjähtävät. kegs: ruutu -> sytyttäjä.
func _blow_kegs(kegs: Dictionary) -> void:
	for c: Vector3i in kegs:
		if state == State.OVER or not grid.props.has(c):
			continue
		_blame(kegs[c] if is_instance_valid(kegs[c]) else null, "fire")
		_damage_prop(grid.props[c], ceili(grid.props[c].hp) + 1000, c, 2.0)
		_settle()


## Palo loppuu, kun maa on palanut aikansa eikä ruudussa ole enää palavaa, tai kun ruutu romahti.
func _prune_fires() -> void:
	for bridge: Array in _map.get("bridges", []):
		if bridge[2] and not bridge in _broken and fires.keys().any(func(c: Vector3i) -> bool: return c.z == 0 and int(fires[c]["turns"]) <= 0 and bridge[0].has_point(Vector2i(c.x, c.y))):
			_break_bridge(bridge)
			if state == State.OVER:
				return
	_put_out(func(c: Vector3i) -> bool: return not grid.standable(c) or (int(fires[c]["turns"]) <= 0 and _fuel(c).is_empty()))


func _put_out(which: Callable, delay := 0.0) -> void:
	var gone: Array = fires.keys().filter(which)
	for c: Vector3i in gone:
		fires.erase(c)
	if gone.is_empty():
		return
	_fire_near.clear()
	if delay > 0.0:
		await get_tree().create_timer(delay, false).timeout
		await _stay()
	for c: Vector3i in gone:
		if not fires.has(c):
			_flames.drop(c)
	_flames.refresh(_fire_shown)


## Piilotetun katon tulta ei piirretä.
func _fire_shown(c: Vector3i) -> bool:
	return not grid.floors.has(c) or grid.floors[c].node.visible


## Tietämätön, jonka vieressä palaa, alkaa etsiä. Pelaajan paikkaa hän ei tiedä.
func _see_fire() -> void:
	for enemy in enemies:
		if enemy.hp <= 0 or enemy.alert or enemy.search > 0 or enemy.data.get("thing", false):
			continue
		for c: Vector3i in fires:
			var gap := (c - enemy.cell).abs()
			if maxi(gap.x, maxi(gap.y, gap.z)) <= 1:
				enemy.errand = {}
				enemy.search = int(Rules.section("alert")["search_turns"])
				enemy.search_at = c
				enemy.face(c)
				_say(enemy, Lang.t("näki tulen ja etsii sytyttäjää"), "?", Color("ffd040"))
				break


## Tekoälyhahmo ei kävele tuleen. Palavassa ruudussa seisova saa kulkea sen läpi pois. null = pelaajan vuoro, ei rajoituksia.
func _mind_fire(unit: Unit) -> void:
	var shy := unit != null and not fires.is_empty() and not fires.has(unit.cell)
	var next: Dictionary = fires if shy else {}
	if grid.hot.size() == next.size() and grid.hot.has_all(next.keys()):
		return
	grid.hot = next.duplicate()
	grid.forget_routes()   # näkyvyyteen tuli ei vaikuta


## "front": ruudut, joihin tuli voi seuraavaksi levitä. "zone": ruudut alle turvavälin päässä tulesta. Lasketaan, kun palo muuttuu.
func _fire_map() -> Dictionary:
	if not _fire_near.is_empty():
		return _fire_near
	var front := {}
	var zone := {}
	var wide := int(Rules.section("burning")["safe"]) - 1
	for c: Vector3i in fires:
		var fed: bool = fires[c]["plank"] or not _fuel(c).is_empty()
		for n: Vector3i in _fire_reach(c):
			if grid.in_bounds(n) and not fires.has(n) and (_can_catch(n) or (fed and _is_bare(n))):
				front[n] = true
		for x in range(-wide, wide + 1):
			for y in range(-wide, wide + 1):
				for z in range(-1, 2):
					zone[c + Vector3i(x, y, z)] = true
	_fire_near = {"front": front, "zone": zone}
	return _fire_near


func _nearest_fire(from: Vector3i) -> Vector3i:
	return fires.keys().reduce(func(a: Vector3i, b: Vector3i) -> Vector3i: return b if (b - from).length_squared() < (a - from).length_squared() else a)


## Lähin turvallinen ruutu: kaukana tulesta alueella, joka on niin iso, ettei se ole suljettu paikka. Taivasalla mieluummin kuin katon alla.
## trap = alue, jonka tuli on sulkemassa.
func _safe_from_fire(cost: Dictionary, trap := {}) -> Vector3i:
	if cost.size() < int(Rules.section("burning")["open"]):
		return NO_CELL
	var zone: Dictionary = _fire_map()["zone"]
	var best := [NO_CELL, NO_CELL]   # taivasalla, katon alla
	for c: Vector3i in cost:
		if zone.has(c) or trap.has(c):
			continue
		var kind := int(c.z > 0 or _roofed(c))
		if best[kind] == NO_CELL or cost[c] < cost[best[kind]]:
			best[kind] = c
	return best[0] if best[0] != NO_CELL else best[1]


## Reitti pois, jos tuli on katkaisemassa viimeisen tien turvaan (kohta 144). Saarrettu juoksee tulen läpi. Tyhjä = ei hätää tai ei tietä.
## step_off: väistyy myös ruudusta, joka voi syttyä seuraavaksi.
func _fire_exit(unit: Unit, budget: float, step_off := false) -> Array[Vector3i]:
	var none: Array[Vector3i] = []
	if fires.is_empty() or unit.data.get("thing", false) or (_nearest_fire(unit.cell) - unit.cell).length() > float(Rules.section("burning")["care"]):
		return none
	var front: Dictionary = _fire_map()["front"]
	var before := grid.hot
	grid.hot = fires.merged(front)
	var trap: Dictionary = {}
	var calm := false
	var steps: Array = [float(Rules.section("burning")["care"]) * 1.5, INF]   # yleensä turva löytyy läheltä, eikä koko kenttää tarvitse käydä läpi
	for wide: float in steps:
		trap = grid.flood(unit.cell, wide, true)["cost"]
		calm = _safe_from_fire(trap) != NO_CELL
		if calm:
			break
	var bad := grid.hot
	var path := none
	if not calm:
		for hot: Dictionary in [fires.duplicate(), {}]:
			grid.hot = hot
			var goal := NO_CELL
			for wide: float in steps:
				var cost: Dictionary = grid.flood(unit.cell, wide, true)["cost"]
				goal = _safe_from_fire(cost, trap)
				if goal != NO_CELL and (wide == INF or (goal.z == 0 and not _roofed(goal))):
					path = _leg_towards(unit, goal, budget, bad)
					break
			if goal != NO_CELL:
				break
	elif step_off and bad.has(unit.cell):
		grid.hot = fires.duplicate()
		var reach := grid.flood(unit.cell, budget)
		var best := unit.cell
		for c: Vector3i in reach["cost"]:
			if not bad.has(c) and (best == unit.cell or reach["cost"][c] < reach["cost"][best]):
				best = c
		path = Grid.path_to(reach, best)
	grid.hot = before
	return path


## Matkan alku kohti maalia. Vaaralliseen ruutuun pysähdytään vain, jos oma ruutukin on vaarassa.
func _leg_towards(unit: Unit, goal: Vector3i, budget: float, bad: Dictionary) -> Array[Vector3i]:
	var rest: Dictionary = grid.flood(goal, INF, true)["cost"]
	var reach := grid.flood(unit.cell, budget)
	var best := unit.cell
	for risky in [false, true]:
		for c: Vector3i in reach["cost"]:
			if (risky or not bad.has(c)) and rest.get(c, INF) < rest.get(best, INF):
				best = c
		if best != unit.cell or not bad.has(unit.cell):
			break
	return Grid.path_to(reach, best)


## Lähtee palavasta paikasta ennen kuin jää loukkuun. Palauttaa true, jos vuoro kului siihen.
func _leave_fire(unit: Unit) -> bool:
	var path := _fire_exit(unit, unit.move_range * unit.actions)
	if path.is_empty():
		return false
	if unit.prone and not _under_rock(unit):
		_stand_up(unit)
		path = _fire_exit(unit, unit.move_range * unit.actions)
	if path.is_empty():
		return false
	_say(unit, Lang.t("pakenee tulta"), Lang.t("Tuli!"), Color("ff9a4a"))
	if _in_sight(path[-1]):
		_rig.focus(Unit.cell_to_world(path[-1]))
	await _beat(unit, 0.4)
	var budget := unit.move_range
	var cost := 1
	while cost < unit.actions and not grid.flood(unit.cell, budget * cost)["cost"].has(path[-1]):
		cost += 1
	await _move_unit(unit, path, cost)
	_mind_fire(unit)
	return unit.actions <= 0 or unit.hp <= 0 or state == State.OVER


# --- Karkaaminen poispäin vastustajista (kohta 144) ---

## Vastustajat, joiden paikan hahmo tietää.
func _threats(unit: Unit) -> Array:
	var out: Array = []
	for foe: Unit in _foes(unit):
		if foe.hp <= 0:
			continue
		if unit.side == 1 and unit.known.has(foe):
			out.append(unit.known[foe]["cell"])
		elif _seen(foe) if unit.side == 0 else (_spies(unit, foe.cell) or (unit.alert and not _smart(unit, "memory"))):
			out.append(foe.cell)
	return out


## Tämän vuoron matka lähimpään ruutuun, josta pääsee pois (out), niin ettei matkalla käydä lähempänä ketään tunnettua vastustajaa.
## Jos sellaista reittiä ei ole, valitaan se, jolla vastustajat pysyvät kauimpana. Tyhjä = reitti veisi vastustajan viereen tai sitä ei ole.
func _escape(unit: Unit, out: Callable, moves := -1) -> Array[Vector3i]:
	var budget := unit.move_range * (unit.actions if moves < 0 else moves)
	var none: Array[Vector3i] = []
	var eyes := _threats(unit)
	var reach := grid.flood(unit.cell, INF)
	var near := EnemyAI._nearing(reach, unit.cell, eyes)
	var before := grid.hot
	if not eyes.is_empty():
		grid.hot = before.merged(EnemyAI.nearer(reach["cost"].keys(), unit.cell, eyes))
		var clear := grid.flood(unit.cell, INF)
		grid.hot = before
		var free := _best_exit(unit, clear, out, {})
		if free != unit.cell:
			return _within(clear, free, budget)
	var goal := _best_exit(unit, reach, out, near)
	if goal == unit.cell or near.get(goal, INF) <= 1.5:
		return none
	return _within(reach, goal, budget)


func _best_exit(unit: Unit, reach: Dictionary, out: Callable, near: Dictionary) -> Vector3i:
	var best := unit.cell
	for c: Vector3i in reach["cost"]:
		if c == unit.cell or not out.call(c):
			continue
		var gain: float = 0.0 if best == unit.cell else near.get(c, 99.0) - near.get(best, 99.0)
		if best == unit.cell or gain > 0.01 or (gain > -0.01 and reach["cost"][c] < reach["cost"][best]):
			best = c
	return best


static func _within(reach: Dictionary, goal: Vector3i, budget: float) -> Array[Vector3i]:
	return Grid.path_to(reach, goal).filter(func(c: Vector3i) -> bool: return reach["cost"][c] <= budget)


## Räjäyttää ansalangat, joiden viereen vihollinen astui.
func _check_wires(unit: Unit) -> bool:
	var stepped := false
	for tnt: Dictionary in tnt_list.duplicate():
		var owner: Unit = tnt["owner"] if is_instance_valid(tnt["owner"]) else null
		if not tnt["wire"] or (owner != null and owner.side == unit.side) or tnt["cell"].z != unit.cell.z or Combat.plan(tnt["cell"] - unit.cell).length() > 1.01:
			continue
		stepped = true
		tnt_list.erase(tnt)
		if _seen(unit):
			_rig.focus(unit.position)
		_float(unit, Vector3.ZERO, Lang.t("Ansa!"), Color("ffd040"))
		await _pause(0.3)
		tnt["node"].queue_free()
		explode(tnt["cell"], tnt["kind"], owner)
		await _pause(0.6)
		if state == State.OVER or unit.hp <= 0:
			break
	return stepped


## Heittokoukulla ylempään kerrokseen.
func _climb_rope(c: Vector3i) -> void:
	player.face(c)
	grid.units.erase(player.cell)
	grid.units[c] = player
	await player.climb_to(c)
	player.moved = true
	_rig.focus(player.position)
	_pick_up([c])


## Sytytyslanka palaa jokaisen vihollisvuoron lopussa.
func _tick_tnt() -> void:
	_mind_fire(null)
	for cloud: Dictionary in smokes.duplicate():
		cloud["turns"] -= 1
		if cloud["turns"] <= 0:
			smokes.erase(cloud)
			cloud["node"].queue_free()
	_update_smoke()
	_scorched_now.clear()
	var standing := grid.units.values().filter(func(u: Unit) -> bool: return fires.has(u.cell))
	await _tick_fires()
	if state != State.OVER and is_inside_tree():
		await _tick_burning(standing)
	if state == State.OVER or not is_inside_tree():
		return
	for tnt: Dictionary in tnt_list.duplicate():
		if tnt["wire"]:
			continue
		tnt["turns"] -= 1
		if tnt["turns"] <= 0:
			tnt_list.erase(tnt)
			_rig.focus(Unit.cell_to_world(tnt["cell"]))
			await _pause(0.5)
			tnt["node"].queue_free()
			var owner: Unit = tnt["owner"] if is_instance_valid(tnt["owner"]) else null
			if tnt["kind"] == "fire":
				for d: Vector3i in [Vector3i.ZERO, Vector3i(2, 0, 0), Vector3i(-2, 0, 0), Vector3i(0, 2, 0), Vector3i(0, -2, 0)]:
					if state != State.OVER and grid.in_bounds(tnt["cell"] + d):
						_ignite(tnt["cell"] + d, owner)
			else:
				explode(tnt["cell"], tnt["kind"], owner)
			if state == State.OVER:
				return
			await _pause(0.9)


## Silta romahtaa kokonaan räjähdyksestä, ja puusilta myös paloon (kohta 182).
func _break_bridge(bridge: Array) -> void:
	_broken.append(bridge)
	var r: Rect2i = bridge[0]
	var deep := _map.has("gorge")
	var flats: Array = []
	var falling: Array[Unit] = []
	for x in r.size.x:
		for y in r.size.y:
			var flat := r.position + Vector2i(x, y)
			var c := Vector3i(flat.x, flat.y, 0)
			flats.append(flat)
			_planks.erase(flat)
			_map["layers"][0][flat.y][flat.x] = "~"
			grid.water[c] = true
			if deep:
				_map["gorge"][flat] = true
				grid.blocked[c] = "Rotko"
			if grid.units.has(c):
				falling.append(grid.units[c])
			_effects.smoke(Unit.cell_to_world(c), 4, 1.0)
	_ground.change(flats, Ground.Kind.GORGE if deep else Ground.Kind.WATER)
	if not _scenery.bridges.is_empty():
		_scenery.bridges[_map["bridges"].find(bridge)].hide()
	_put_out(func(c: Vector3i) -> bool: return r.has_point(Vector2i(c.x, c.y)))
	grid.changed()
	_sounds.play("collapse", Unit.cell_to_world(Vector3i(r.get_center().x, r.get_center().y, 0)))
	_hud.add_log(Lang.t("Silta romahti!"))
	for unit in falling:
		unit.position = Unit.cell_to_world(unit.cell)
		if deep:
			# Rotkoon pudonnut kiipeää lähimmälle reunalle, jos selviää.
			_fall_damage(unit, int(Rules.section("missions")["gorge_levels"]), Lang.t("putosi kanjoniin"))
			if is_instance_valid(unit) and unit.hp > 0:
				var to := grid.nearest_free(unit.cell)
				grid.units.erase(unit.cell)
				unit.cell = to
				grid.units[to] = unit
				unit.position = Unit.cell_to_world(to)
	_cut_off = true
	_check_over()


## Katkesiko ainoa reitti perille?
func _stranded() -> bool:
	if not _group() in ["passage", "message", "fetch"] or _done:
		return false
	var goal := _start if _looted else _target
	var cost := grid.routes_to(player.cell)
	return not cost.has(goal) and not Combat.ORTHOGONAL.any(func(d: Vector3i) -> bool: return cost.has(goal + d))


func explode(center: Vector3i, id := "tnt", owner: Unit = null) -> void:
	var data: Dictionary = Rules.section("weapons")[id]
	var nappers := _nappers(owner)
	_noise(center, int(Rules.section("alert")["explosion"]))
	_startle(center, int(Rules.section("nature")["cow"]["blast"]))
	var lighter := owner if owner != null else (_culprit if id == "keg" and is_instance_valid(_culprit) else null)
	var blast := id if data.has("blast_diameter") else "tnt"
	var wide := float(Rules.weapon(blast)["blast_diameter"]) if id != "nail" else float(Rules.weapon("tnt")["blast_diameter"])
	_effects.explosion(Unit.cell_to_world(center) + Vector3(0, 0.4, 0), wide / float(Rules.weapon("tnt")["blast_diameter"]))
	_sounds.play("explosion", Unit.cell_to_world(center))
	_hud.add_log(Lang.f("%s räjähti", data["name"]))
	if center.z == 0 and id != "nail" and _train == null:
		_ground.crater(Vector2i(center.x, center.y), wide / 2.0)
	if id != "keg":
		_culprit = null   # tynnyristä vastaa se, joka sen räjäytti
	_blame(owner, id)
	# Suojat katsotaan ennen kuin räjähdys tuhoaa ne.
	var hits: Array = []
	var props: Array[Prop] = []
	for c in Combat.blast_cells(grid, center, blast):
		if grid.units.has(c):
			var damage := float(Combat.roll(rng, data["damage"]))
			if Combat.cover_for(grid, c, center) != null:
				damage *= float(data["behind_cover_multiplier"])
			hits.append([grid.units[c], roundi(damage)])
		if grid.props.has(c):
			props.append(grid.props[c])
		elif grid.doors.has(c):
			props.append(grid.doors[c])
		if grid.floors.has(c):
			props.append(grid.floors[c])
		if _cow_at(c) != null:
			_hurt_cow(_cow_at(c), Combat.roll(rng, data["damage"]), center)
		_fell_crop(c, "cut")
	for prop in props:
		_damage_prop(prop, Combat.roll(rng, data["damage"]) * int(data["material_multiplier"]), center, 8.0)
	var cells := Combat.blast_cells(grid, center, blast)
	var shaken: Array = _map.get("bridges", []).filter(func(one: Array) -> bool:
		return not one in _broken and cells.any(func(c: Vector3i) -> bool: return c.z == 0 and one[0].has_point(Vector2i(c.x, c.y))))
	_begin_batch()
	for hit: Array in hits:
		if is_instance_valid(hit[0]) and _seen(hit[0]):
			_hud.add_log(Lang.f("%s: räjähdys, %d vauriota", [hit[0].display_name, _lost(hit[0], hit[1], lighter)]))
		if not is_instance_valid(hit[0]) or hit[0].hp <= 0:
			continue
		_blame(owner, id)
		tally["own_tnt"] += int(hit[0] == player and id == "tnt" and owner == player)
		_hurt(hit[0], hit[1])
	for bridge: Array in shaken:
		_break_bridge(bridge)
	_ambush(nappers)
	_settle()
	_end_batch()
	for lamp: Dictionary in _scenery.lamps.duplicate():
		if state != State.OVER and lamp["cell"].z == center.z and Combat.plan(lamp["cell"] - center).length() <= float(Rules.weapon(blast)["blast_diameter"]) / 2.0:
			_break_lamp(lamp, owner)
	if state != State.OVER and data.has("fire_chance"):
		_scatter_fire(center, blast, float(data["fire_chance"]), lighter)


## Osa räjähtäneistä ruuduista syttyy. Räjähdys satutti jo, joten uusi tuli polttaa vasta seuraavalla kierroksella.
func _scatter_fire(center: Vector3i, blast: String, chance: float, owner: Unit) -> void:
	for c in Combat.blast_cells(grid, center, blast):
		if rng.randf() < chance:
			_kindle(c, owner if is_instance_valid(owner) else null, int(Rules.weapon("fire")["turns"]), true)
	_flames.refresh(_fire_shown)


# --- Syötteet ja näkymä ---

func _on_command(id: String) -> void:
	if _filming:
		_filming = false
		return
	if state != State.PLAYER:
		return
	_note("näppäin", id)
	match id:
		"swap":
			swap_hero()
		"return":
			if _done:
				_finish("win")
		"alt":
			var modes := _modes(weapon)
			if weapon in ["tnt", "nail"] and player.stat("fuse") > 0.0:
				_fuse = -1 if _fuse == 4 and player.stat("wire") > 0.0 else (_fuse + 1) % 5
			elif modes.size() > 1:
				mode = modes[(modes.find(mode) + 1) % modes.size()]
			_refresh_player_view()
		"watch":
			if player.stat("overwatch") > 0.0 and player.actions > 0:
				if not player.weapons.has(weapon) or player.ammo[weapon] <= 0:
					var loaded := player.weapons.filter(func(gun: String) -> bool: return player.ammo[gun] > 0)
					if loaded.is_empty():
						return
					weapon = loaded[0]
				mode = "" if mode == "watch" else "watch"
				player.hold(weapon)
				_refresh_player_view()
		"ap":
			player.ap_on = not player.ap_on and player.count("ap") > 0
			_refresh_player_view()
		"sneak":
			if player.stat("sneak") > 0.0 and (player.sneaking or _is_quiet()):
				player.set_sneaking(not player.sneaking)
				_refresh_player_view()
		"parry":
			player.parry_on = not player.parry_on
			_refresh_player_view()
		"heal":
			_on_command("bandage")
		"douse":
			try_douse()
		"kit":
			choose_injury()
		"prone":
			try_prone()
		"horse":
			try_whistle()
		"drag":
			if _dragged.is_empty() and _corpse_near().is_empty():
				try_push()
			else:
				try_drag()
		"act":
			act()
		"cancel":
			if not _hud.close_choice():
				weapon = ""
				_refresh_player_view()
		"reload":
			try_reload(_reload_target())
		"end":
			end_turn()
		_:
			if id == "knife" and player.knives.is_empty():
				id = "fists"
			elif id == "knife" and weapon == "knife" and player.knives.any(func(k: Dictionary) -> bool: return Rules.knife_id(k) != Rules.knife_id(player.knives[0])):
				player.knives.push_back(player.knives.pop_front())   # seuraava puukko käteen
				weapon = ""
			elif id == "tnt":
				id = _next_thrown()
			elif id == "bandage" and player.bandages <= 0:
				return
			elif id in TOOLS and id != "bandage" and (player.stat(id) <= 0.0 or (id == "duel" and player.duel_used)):
				return
			# Myös tyhjän aseen voi valita, esimerkiksi ladattavaksi.
			if player.actions > 0 or _can_use(id):
				weapon = "" if weapon == id else id
				mode = ""
				if weapon != "" and (not id in THROWN or player.count(id) > 0):
					player.hold("" if id == "fists" else id)
				_refresh_player_view()


## Heitettävät vuorotellen samasta paikasta. Viimeisen jälkeen valinta poistuu.
func _next_thrown() -> String:
	var own := THROWN.filter(func(id: String) -> bool: return id != "trap" and player.count(id) > 0)
	if own.is_empty():
		return "tnt"
	if not weapon in own:
		return own[0]
	var next := own.find(weapon) + 1
	return own[next] if next < own.size() else weapon


func _can_use(id: String) -> bool:
	if not id in TOOLS and not player.can_hold(id):
		return false
	if _free_shot(id, mode if id == weapon else "") != "":
		return true
	var data := Rules.weapon(id)
	if player.actions < (1 if mode == "watch" else int(data.get("actions", 1))):
		return false
	if id in THROWN:
		return player.count(id) > 0
	if id == "bandage":
		return player.bandages > 0
	if id in TOOLS:
		return player.stat(id) > 0.0 and not (id == "duel" and player.duel_used)
	if Rules.has_tag(id, "melee"):
		return player.shots_left > 0
	return player.ammo[id] > 0 and (mode == "watch" or player.shots_left > 0) and player.fired.get(id, 0) < int(data.get("max_shots", 99))

func _needs_reload(id: String) -> bool:
	return player.ammo.has(id) and player.can_reload(id)


## Lataa tähdättävän aseen, muuten sen jossa on vähiten jäljellä suhteessa kokoon.
func _reload_target() -> String:
	if _needs_reload(weapon):
		return weapon
	var best := ""
	var best_part := 1.0
	for id: String in player.weapons:
		var part := float(player.ammo[id]) / float(player.capacity(id))
		if part < best_part and player.can_reload(id):
			best = id
			best_part = part
	return best


func _update_status() -> void:
	_hud.show_status(player, player.turn_actions)


func _refresh_player_view() -> void:
	if not _dragged.is_empty() and not _beside(_dragged["cell"], player.cell):
		_dragged = {}   # työntö tai putoaminen vei pelaajan kauas
		_hud.add_log(Lang.t("Ote ruumiista irtosi"))
	_update_status()
	var reload_id := _reload_target()
	var modes := _modes(weapon)
	var alt_text := ""
	if weapon in ["tnt", "nail"] and player.stat("fuse") > 0.0:
		alt_text = Lang.f("[H] Viive: %s", ("satunnainen" if _fuse == 0 else ("lanka" if _fuse < 0 else str(_fuse))))
	elif modes.size() > 1:
		alt_text = Lang.f("[H] Tapa: %s", _mode_name())
	var any := player.actions > 0
	var here := _action_here()
	if here != "flee":
		_flee_asked = false
	_hud.show_action({"": "", "raise": Lang.f("[G] Nosta: %s, %d toimintoa", [_mate.display_name if _mate != null else "", int(Rules.section("partner")["raise_actions"])]), "loot": "[G] " + Lang.t(Rules.section("objectives")[_goal()].get("act", "")), "uncouple": Lang.f("[G] Irrota kytkin, %d toimintoa", int(Rules.section("train")["uncouple_actions"])), "flee": Lang.t("[G] Vahvista: pakene ilman palkkiota") if _flee_asked else Lang.t("[G] Pakene")}[here])
	var can_whistle := not mission.is_empty() and not _whistled and _train == null and not _cave
	var thrown := weapon if weapon in THROWN and weapon != "trap" else "tnt"
	var ammo := {"tnt": [player.count(thrown), maxi(player.count(thrown), 1)], "knife": [player.knives.size(), _knife_limit()], "trap": [player.count("trap"), _traps], "bandage": [player.bandages, maxi(player.bandages, 1)]}
	var usable := {"tnt": any, "knife": any, player.melee_weapon: any, "trap": any, "bandage": any and player.bandages > 0}
	for id: String in player.weapons:
		ammo[id] = [player.ammo[id], player.capacity(id), player.spare(id)]
		usable[id] = any or _can_use(id)
	_hud.show_guns(ammo, usable, "knife" if weapon == "fists" else ("tnt" if weapon in THROWN and weapon != "trap" else weapon))
	_hud.show_buttons({
		"end": Lang.f("[Space] Anna vuoro: %s", _mate.display_name) if _mate_waits() else Lang.t("[Space] Päätä vuoro"),
		"swap": Lang.f("[Z] %s, %d HP", [_mate.display_name, _mate.hp]) if _mate != null else "",
		"alt": alt_text,
		"ap": "" if player.count("ap") <= 0 else Lang.f("[L] Läpäisevät %d: %s", [player.count("ap"), Lang.t("päällä") if player.ap_on else "pois"]),
		"hook": "" if player.stat("hook") <= 0.0 else Lang.t("[K] Koukku"),
		"hands": "" if player.stat("hands") <= 0.0 else Lang.t("[Y] Kädet ylös!"),
		"duel": "" if player.stat("duel") <= 0.0 or player.duel_used else Lang.t("[J] Kaksintaistelu"),
		"watch": "" if player.stat("overwatch") <= 0.0 else Lang.t("[O] Vartio"),
		"horse": Lang.t("[M] Vihellä hevonen") if can_whistle else "",
		"drag": Lang.t("[U] Päästä irti") if not _dragged.is_empty() else (Lang.t("[U] Raahaa ruumis") if not _corpse_near().is_empty() else (Lang.t("[U] Työnnä vaunua") if _cart_near() != NO_CELL else "")),
		"parry": "" if player.stat("parry") <= 0.0 else Lang.f("[P] Torjunta %s", (Lang.t("päällä") if player.parry_on else "pois")),
		"douse": Lang.t("[B] Sammuta") if player.burning > 0 else "",
		"sneak": "" if player.stat("sneak") <= 0.0 else Lang.f("[V] Hiivi: %s", (Lang.t("päällä") if player.sneaking else "pois")),
		"kit": Lang.t("[7] Lääkärinlaukku") if player.kits > 0 else "",
		"prone": "" if not _can_lie() or (player.prone and _under_rock(player)) else (Lang.t("[X] Nouse") if player.prone else Lang.t("[X] Maihin")),
		"reload": Lang.f("[R] Lataa %s", (Rules.weapon(reload_id)["name"].to_lower() if reload_id != "" else "")),
	}, {
		"swap": _is_up(_mate), "ap": true, "hook": any, "hands": any, "duel": true, "alt": true, "watch": any, "parry": true, "horse": any, "drag": any or not _dragged.is_empty(),
		"act": true, "kit": _can_use_kit(), "prone": any, "douse": any and not fires.has(player.cell),
		"reload": reload_id != "" and (any or player.quick.get(reload_id, 0) > 0), "end": true, "return": _done, "sneak": player.sneaking or _is_quiet(),
	})

	var tiles := {}
	_veiled.clear()
	_find_reach()
	if weapon == "":
		for c: Vector3i in _reach["cost"]:
			if c != player.cell:
				tiles[c] = ONE_ACTION if _move_price(c) <= 1 else TWO_ACTIONS
		# Aukko alueessa paljastaisi piilossa olevan.
		var hidden: Array = enemies.filter(func(e: Unit) -> bool: return not _seen(e)).map(func(e: Unit) -> Vector3i: return e.cell)
		hidden += _cows.filter(func(cow: Cow) -> bool: return not _in_sight(cow.cell)).map(func(cow: Cow) -> Vector3i: return cow.cell)
		for at: Vector3i in hidden:
			var beside := Combat.ORTHOGONAL.map(func(d: Vector3i) -> Vector3i: return at + d).filter(func(c: Vector3i) -> bool: return _reach["cost"].has(c) and c != player.cell)
			if beside.size() > 1:
				beside.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return _reach["cost"][a] < _reach["cost"][b])
				tiles[at] = tiles[beside[0]]
				_veiled[at] = beside[0]
	_range_overlay.show_tiles(tiles)
	var danger := {}
	for enemy in enemies:
		if not enemy.watch.is_empty() and _seen(enemy):
			danger.merge(_watch_tiles(enemy.watch["weapon"], enemy.watch["aim"], enemy, Color(0.85, 0.15, 0.75, 0.75)))
	for c in _wire_cells():
		danger[c] = Color(1.0, 0.45, 0.1, 0.7)
	_danger_overlay.show_tiles(danger)
	_find_senses()
	_refresh_hover()


## Välilyönti pohjassa nopeuttaa vihollisen vuoroa. Nopeus palautuu heti, kun vuoro vaihtuu.
func _set_fast(on: bool) -> void:
	if on == _fast:
		return
	_fast = on
	if on:
		_normal_speed = Engine.time_scale
		Engine.time_scale = _normal_speed * float(Rules.section("turn")["fast_forward"])
	else:
		Engine.time_scale = _normal_speed


func _exit_tree() -> void:
	Unit.sunken = {}
	_set_fast(false)
	if _filming:
		_stop_film()


## Taistelumusiikki soi ensimmäisestä hälytyksestä siihen asti, kun kukaan ei enää jahtaa tai etsi pelaajaa.
func _update_song() -> void:
	var foes := [] if state == State.OVER else enemies.filter(func(e: Unit) -> bool: return e.hp > 0 and not e.bolting and not e.data.get("thing", false))
	if _song == "" and foes.any(func(e: Unit) -> bool: return e.alert):
		_song = Sounds.pick_song(_boss != null)
	_sounds.song(_song if foes.any(func(e: Unit) -> bool: return e.alert or e.search > 0) else "")


func _process(_delta: float) -> void:
	if _tint_old:
		_tint_crops()
	_set_fast(state == State.ENEMY and Input.is_physical_key_pressed(KEY_SPACE))
	# Joka ruudunpäivityksellä, koska kamera voi liikkua hiiren pysyessä paikallaan.
	_update_fog()
	if Engine.get_process_frames() % 6 == 0:
		_update_roofs()
		_shades.update(grid, _roof_state)
		_update_goal()
		_take_covers()
		_update_status()   # vihollisen vuorollakin: vauriot, vammat ja hoito näkyvät heti
		_update_song()
	var lamp_before := _on_lamp
	var c := _cell_under_mouse()
	var over := _enemy_under_mouse() if state == State.PLAYER and weapon == "" else null
	var gate := _door_under_mouse()
	if not _at_door(gate):
		gate = NO_CELL
	if c != _hover or over != _hover_unit or _on_lamp != lamp_before or gate != _hover_door:
		_hover = c
		_hover_door = gate
		_hover_unit = over
		var only: Unit = over if _senses.has(over) else null
		if only != _sense_of:
			_sense_of = only
			_draw_senses()
		_refresh_hover()
	elif _arc.visible:
		_arc.show_arc(player.muzzle(), Unit.cell_to_world(_hover), _arc.color())   # käsi voi vielä liikkua


## Hiipijälle ruudut, joissa hänen näkemänsä viholliset huomaisivat hänet nyt. Sama sääntö kuin oikeassa havaitsemisessa.
func _find_senses() -> void:
	_senses.clear()
	if player.sneaking:
		for enemy in enemies:
			if enemy.hp > 0 and not enemy.alert and _seen(enemy) and not enemy.data.get("thing", false):
				_senses[enemy] = _sensed_by(enemy)
	_sense_of = null
	_draw_senses()


func _sensed_by(enemy: Unit) -> Dictionary:
	var out := {}
	var reach := maxi(1, mini(EnemyAI.notice, maxi(EnemyAI.view, EnemyAI.lit_view)))
	for x in range(-reach, reach + 1):
		for y in range(-reach, reach + 1):
			for z in 4:
				var c := Vector3i(enemy.cell.x + x, enemy.cell.y + y, z)
				if grid.standable(c) and not grid.props.has(c) and (_notices(enemy, c, player) or Combat.can_strike(grid, enemy.cell, c)):
					out[c] = SENSE
	return out


## Hiiri vihollisen päällä näyttää vain hänen alueensa.
func _draw_senses() -> void:
	var tiles := {}
	for enemy: Unit in _senses:
		if _sense_of == null or _sense_of == enemy:
			tiles.merge(_senses[enemy])
	_sense_overlay.show_tiles(tiles)


## Näkyvät hahmot asettuvat suojaan lähintä nähtyä vastustajaa vasten (kohta 123). Vain ulkonäköä.
func _take_covers() -> void:
	if state == State.OVER:
		return
	for unit: Unit in enemies + friends + [player]:
		if unit.hp <= 0 or not unit.visible or unit.prone or unit.captive or unit.data.get("thing", false):
			continue
		var cover := _pose_cover(unit)
		if cover == null:
			unit.settle("")
		else:
			unit.settle("press" if cover.level == Prop.Level.FULL else "crouch", cover.cell - unit.cell)


func _pose_cover(unit: Unit) -> Prop:
	if unit.bolting or unit.aiming != null or (unit.side == 1 and not unit.alert):
		return null
	var nearest := NO_CELL
	for foe: Unit in _foes(unit):
		if foe.hp <= 0 or (unit.side == 0 and not _seen(foe)) or (unit.side == 1 and not unit.known.has(foe) and not _spies(unit, foe.cell)):
			continue
		var at := _aim_at(unit, foe)
		if nearest == NO_CELL or Combat.distance(unit.cell, at) < Combat.distance(unit.cell, nearest):
			nearest = at
	return null if nearest == NO_CELL else Combat.cover_for(grid, unit.cell, nearest)


## Tehtävä ja nuoli lähimpään kohteeseen, jotta isolla kentällä ei tarvitse etsiä sokkona.
func _update_goal() -> void:
	if state == State.OVER:
		return
	var goal: Dictionary = Rules.section("objectives")[_goal()]
	var text: String = goal.get("goal", Lang.f("Rosvoja jäljellä %d", enemies.size()))
	var target := NO_CELL
	var nearest := func(cells: Array) -> Vector3i:
		var best := NO_CELL
		for c: Vector3i in cells:
			if best == NO_CELL or Combat.plan(c - player.cell).length() < Combat.plan(best - player.cell).length():
				best = c
		return best
	match goal["group"]:
		"passage":
			target = _target
			if not _way_open():
				text = Lang.t("Räjäytä kivet luolan suulta")
		"fetch", "destroy", "rescue", "capture", "message":
			target = _target
			if goal["group"] == "destroy":
				var left := _marks.filter(func(c: Vector3i) -> bool: return grid.props.has(c))
				target = nearest.call(left)
				text += Lang.f(", jäljellä %d", left.size())
			elif goal["group"] == "capture" and target == NO_CELL and _wanted != null:
				target = _wanted.cell
			elif goal["group"] == "capture":
				text = Lang.t("Ota tyrmätty mukaan")
			elif _safe != NO_CELL and not (_safe_open or _has_code):
				text = Lang.t("Avaa kassakaappi: räjäytä se tai etsi koodi rosvoilta")
			if goal.has("deadline") and not _looted:
				text += Lang.f(", hirttoon %d vuoroa", maxi(0, int(goal["deadline"]) - turn_number + 1))
			if _looted:
				target = _start
				text = (Lang.f("Tuo %s lähtöpaikalle", goal["label"].to_lower())) if goal["group"] == "rescue" else (Lang.t("Palaa junan perään") if _train != null else Lang.t("Palaa lähtöpaikalle"))
		"prologue":
			target = _target
			var lesson: Dictionary = Rules.section("prologue")["steps"][_step]
			var way := Vector3(target.x - player.cell.x, 0, target.y - player.cell.y).rotated(Vector3.UP, -_rig.rotation.y)
			_hud.show_goal(Lang.f("%s, %d ruutua\n%s", [lesson["label"], Combat.distance(player.cell, target), lesson["text"]]), atan2(way.z, way.x))
			return
		"boss":
			target = _boss.cell if _boss != null else NO_CELL
			text = Lang.f("Tapa %s", (_boss.display_name if _boss != null else "pomo"))
		_:
			target = nearest.call(enemies.map(func(e: Unit) -> Vector3i: return e.cell))
			if not _waiting.is_empty():
				target = _entry
				text += Lang.f(", viholliset saapuvat %d vuoron päästä", maxi(1, int(Rules.section("nature")["ambush_turns"]) - turn_number + 1))
			elif goal["group"] == "ambush":
				text = Lang.f("Rosvoja jäljellä %d", enemies.size())
			if goal["group"] == "defend":
				text += Lang.f(", vuoroja jäljellä %d", maxi(0, int(Rules.section("missions")["defend_turns"]) - turn_number + 1))
	if _done:
		target = NO_CELL
		text = Lang.t("Tehtävä suoritettu") + (Lang.f("\nRosvoja jäljellä %d", enemies.size()) if not enemies.is_empty() else "")
	var quiet := "" if not _is_quiet() or (_done and not _foes_left()) else (Lang.t("\nSinua etsitään: ruumis löytyi") if enemies.any(func(e: Unit) -> bool: return e.search > 0) else Lang.t("\nKukaan ei ole huomannut sinua"))
	if _challenge != "":
		quiet = Lang.f("\nHaaste: %s%s", [Rules.section("challenges")[_challenge]["text"].to_lower(), Lang.t(" (epäonnistui)") if _challenge_lost else ""]) + quiet
	if _runner != null and _runner.hp > 0 and _bell_works():
		quiet += Lang.t("\nJoku juoksee soittamaan hälytyskelloa!")
	if _tunnel_due():
		quiet += Lang.f("\nTunneli tulee, kestää %d vuoroa", _tunnel_at(turn_number))
	if _tunnel > 0:
		quiet += Lang.f("\nTunnelissa vielä %s", (Lang.t("tämän vuoron") if _tunnel == 1 else Lang.f("%d vuoroa", _tunnel)))
	if _exit_from > turn_number:
		quiet += Lang.f("\nHevosesi ehtii junan perään %d vuoron päästä", (_exit_from - turn_number))
	if _horse_turn > 0:
		var left := _horse_turn - turn_number
		quiet += Lang.t("\nHevonen odottaa kentän reunalla") if _horse != null else Lang.f("\nHevonen saapuu %s", (Lang.t("ensi vuorolla") if left <= 1 else Lang.f("%d vuoron päästä", left)))
	if target == NO_CELL:
		_hud.show_goal(text + quiet)
		return
	var d := Vector3(target.x - player.cell.x, 0, target.y - player.cell.y).rotated(Vector3.UP, -_rig.rotation.y)
	# Väliaikainen oletus (kohta 149): piilossa olevasta näkyy vain suunta. rules.json: arrow_distance palauttaa matkan.
	var who: Unit = grid.units.get(target)
	if who != null and who.side == 1 and not _seen(who) and not Rules.section("alert")["arrow_distance"]:
		_hud.show_goal(text + quiet, atan2(d.z, d.x))
		return
	_hud.show_goal(Lang.f("%s, %d ruutua%s", [text, Combat.distance(player.cell, target), quiet]), atan2(d.z, d.x))


## Muistikirjan lukeminen omalla vuorolla. Ei maksa mitään.
func _open_book() -> void:
	if state != State.PLAYER or mission.is_empty() or not Campaign.active:
		return
	var book := Notebook.new(true)
	book.closed.connect(func() -> void:
		book.queue_free()
		_translate())   # kieli voi vaihtua kirjassa
	_hud.add_window(book)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = event.position
	if Pause.asked(event):
		if _hud.help_open():
			_hud.toggle_help()
		elif not _hud.close_choice():
			_open_menu()
		return
	if _filming:
		if event.is_pressed() and not event.is_echo():
			_filming = false
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if weapon == "" and _at_door(_door_under_mouse()):
				give(["door", _door_under_mouse()])
			elif weapon == "" and _is_up(_mate) and _cell_under_mouse() == _mate.cell:
				give(["do", "swap"])
			elif weapon == "":
				give(["move", _cell_under_mouse()])
			else:
				give(["attack", _cell_under_mouse()])
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			var enemy := _enemy_under_mouse()
			if enemy != null and state == State.PLAYER:
				show_info(enemy)
			else:
				if not _hud.close_choice():
					give(["do", "cancel"])
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F1:
			_hud.toggle_help()
			return
		if _hud.help_open():
			return
		match event.physical_keycode:
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_8:
				for slot: Array in _arsenal():
					if slot[0] == OS.get_keycode_string(event.physical_keycode):
						give(["do", slot[1]])
			KEY_Z: give(["do", "swap"])
			KEY_O: give(["do", "watch"])
			KEY_L: give(["do", "ap"])
			KEY_K: give(["do", "hook"])
			KEY_Y: give(["do", "hands"])
			KEY_J: give(["do", "duel"])
			KEY_P: give(["do", "parry"])
			KEY_B: give(["do", "douse"])
			KEY_7: give(["do", "kit"])
			KEY_V: give(["do", "sneak"])
			KEY_X: give(["do", "prone"])
			KEY_M: give(["do", "horse"])
			KEY_U: give(["do", "drag"])
			KEY_G: give(["do", "act"])
			KEY_C: _rig.focus(player.position)
			KEY_F2:
				Sounds.sounds = not Sounds.sounds
				_sounds.refresh()
				_hud.add_log(Lang.t("Äänet päällä") if Sounds.sounds else Lang.t("Äänet pois"))
			KEY_F10: _leave()
			KEY_H: give(["do", "alt"])
			KEY_R: give(["do", "reload"])
			KEY_TAB: _open_book()
			KEY_SPACE: give(["do", "end"])
			KEY_F:
				_roofs = (_roofs + 1) % 3
				_hud.add_log([Lang.t("Katot: piilossa hahmojen päältä"), Lang.t("Katot: näkyvissä"), Lang.t("Katot: piilossa")][_roofs])
			KEY_T when not _online():  # valaistuksen katselua varten
				_set_hour(hour + 3.0)
				if state == State.PLAYER:
					_show_player_turn()
			KEY_F5, KEY_N:
				if mission.is_empty() and _group() != "prologue" and state in [State.PLAYER, State.OVER]:
					restart(event.physical_keycode == KEY_N)


func _enemy_under_mouse() -> Unit:
	if _watchers.is_empty():
		_watchers = _look_out()
	var origin := _rig.camera.project_ray_origin(_mouse)
	var direction := _rig.camera.project_ray_normal(_mouse)
	var best: Unit = null
	var best_distance := INF
	for enemy in enemies:
		if not (enemy.side == 0 or enemy.revealed or _glimpsed(enemy.cell)):
			continue
		var point: Variant = AABB(enemy.position - Vector3(0.45, 0, 0.45), Vector3(0.9, 1.8, 0.9)).intersects_ray(origin, direction)
		if point != null and origin.distance_to(point) < best_distance:
			best = enemy
			best_distance = origin.distance_to(point)
	return best


## Vihollisen tiedot: HP, aseistus, perkit ja vammat.
func show_info(unit: Unit) -> void:
	var lines: Array[String] = [Lang.f("HP %d / %d", [unit.hp, unit.max_hp])]
	for id: String in unit.weapons:
		var data := Rules.weapon(id)
		lines.append(Lang.f("%s: vaurio %d-%d, panoksia %d / %d", [data["name"], _dealt(int(data["damage"][0]), unit), _dealt(int(data["damage"][1]), unit), unit.ammo[id], unit.capacity(id)]))
		if Rules.tier(id) > 0:
			lines.append("  " + Rules.mod_text(id))
	for part: Array in [[Lang.t("Perkit"), unit.perks, "perks"], [Lang.t("Vammat"), unit.injuries, "injuries"]]:
		var names := Rules.names(part[1], part[2])
		lines.append(Lang.f("%s: %s", [part[0], Lang.join(", ", names) if not names.is_empty() else Lang.t("ei ole")]))
	var items: Array[String] = []
	for item: Array in CARRIED.map(func(id: String) -> Array: return [Campaign.item_name(id).to_lower(), unit.count(id)]) + [["rintalevy", unit.plate], ["puukko", unit.knives.size()]]:
		if item[1] > 0:
			items.append(Lang.f("%s %d", item))
	if not items.is_empty():
		lines.append(Lang.t("Mukana: ") + Lang.join(", ", items))
	if unit.ambushed:
		lines.append(Lang.t("Yllätetty: ei hyökkää seuraavalla vuorollaan"))
	if unit.cowed > 0:
		lines.append(Lang.f("Lamautettu: %d osumiin", int(Rules.section("abilities")["suppress"])))
	lines.append(Lang.t("Taistelee puolellasi") if unit.side == 0 else Lang.t("On huomannut sinut") if unit.alert and not (unit.informed and unit.known.is_empty()) else Lang.t("Etsii sinua") if unit.alert else Lang.t("Etsii sinua") if unit.search > 0 else Lang.t("Ei tiedä sinusta, kiertää reittiä") if unit.errand.get("kind", "") == "lap" else Lang.t("Ei tiedä sinusta, liikkeellä") if _under_way(unit) else Lang.t("Ei tiedä sinusta"))
	_hud.show_choice(unit.display_name, Lang.join("\n", lines), [])


func _cell_under_mouse() -> Vector3i:
	var origin := _rig.camera.project_ray_origin(_mouse)
	var direction := _rig.camera.project_ray_normal(_mouse)
	_on_lamp = false
	var gate := _door_under_mouse()
	if gate != NO_CELL and grid.is_shut(gate):
		return gate
	if player.ammo.has(weapon) and mode != "watch":
		for lamp in _scenery.lamps:
			if AABB(lamp["at"] - Vector3.ONE * 0.28, Vector3.ONE * 0.56).intersects_ray(origin, direction) != null and _in_sight(lamp["cell"]) and _is_shown(lamp["cell"]):
				_on_lamp = true
				return lamp["cell"]
	if weapon != "" and not weapon in THROWN and weapon != "hook" and mode != "watch":
		# Tähdätessä valitaan se hahmo tai suoja, jonka päällä hiiri on.
		var best := NO_CELL
		var best_distance := INF
		var heights := {}
		for c: Vector3i in grid.props:
			if Combat.plan(c - player.cell).length() < 30.0 and _is_shown(c):
				heights[c] = grid.props[c].height()
		for enemy in enemies:
			if _seen(enemy):
				heights[enemy.cell] = 1.8
		for cow in _cows:
			if _in_sight(cow.cell):
				heights[cow.cell] = cow.height()
		if weapon == "bandage":   # hahmoa saa klikata mistä kohdasta tahansa
			for ours: Unit in [player] + friends:
				if ours.hp > 0:
					heights[ours.cell] = 1.8
		for c: Vector3i in heights:
			var box := AABB(Vector3(c.x + 0.05, c.z * Prop.LEVEL_HEIGHT, c.y + 0.05), Vector3(0.9, heights[c], 0.9))
			var point: Variant = box.intersects_ray(origin, direction)
			if point != null and origin.distance_to(point) < best_distance:
				best = c
				best_distance = origin.distance_to(point)
		if best != NO_CELL:
			return best
	for level: int in [3, 2, 1, 0]:
		var hit: Variant = Plane(Vector3.UP, level * Prop.LEVEL_HEIGHT).intersects_ray(origin, direction)
		if hit == null:
			continue
		var c := Vector3i(floori(hit.x), floori(hit.z), level)
		if grid.standable(c) and _is_shown(c):
			return c
	return NO_CELL


func _is_shown(c: Vector3i) -> bool:
	return c.z == 0 or not grid.floors.has(c) or grid.floors[c].node.visible


## Katto piilotetaan niiden hahmojen päältä, jotka ovat sisällä.
func _update_roofs() -> void:
	# Lasketaan uudelleen vain, kun jokin on muuttunut.
	var now := [grid.units.keys(), _roofs, grid.floors.size(), _film_cell]
	if now == _roof_state:
		return
	_roof_state = now
	var inside: Array[Vector3i] = []
	for c: Vector3i in grid.units.keys() + ([_film_cell] if _film_cell != NO_CELL else []):
		if grid.floors.has(c - Grid.BELOW) or grid.floors.has(c - Grid.BELOW * 2) or grid.floors.has(c - Grid.BELOW * 3):
			inside.append(c)
	for f: Vector3i in grid.floors:
		var show_it := _roofs != 2
		if _roofs == 0 and not grid.units.has(f):
			for c in inside:
				if c.z < f.z and not _holds_someone(f) and Combat.plan(c - f).length() < 2.6:
					show_it = false
		grid.floors[f].node.visible = show_it
		if grid.props.has(f):
			grid.props[f].node.visible = show_it
		if grid.doors.has(f):
			grid.doors[f].node.visible = show_it
	for overlay: TileOverlay in [_danger_overlay, _sense_overlay, _exit_overlay, _range_overlay, _path_overlay]:
		overlay.refresh()
	if not fires.is_empty():
		_flames.refresh(_fire_shown)


## Lattiaa, jolla joku seisoo, ei piiloteta ainakaan hänen ympäriltään.
func _holds_someone(f: Vector3i) -> bool:
	for c: Vector3i in grid.units:
		if c.z == f.z and Combat.plan(c - f).length() < 1.5:
			return true
	return false


func _refresh_hover() -> void:
	if state != State.PLAYER:
		return
	var path_tiles := {}
	var cursor := {}
	var hint := ""
	var cover_cell := NO_CELL
	_arc.hide()
	if weapon != "":
		var aim := _aim_info(_hover)
		if aim.has("color"):
			_arc.show_arc(player.muzzle(), Unit.cell_to_world(_hover), aim["color"])
		hint = aim["hint"]
		cursor = aim["tiles"]
	elif _hover_door != NO_CELL and grid.doors.has(_hover_door):
		cursor[_hover_door] = Color(1, 1, 1, 0.4)
		hint = Lang.t("Avaa ovi") if grid.is_shut(_hover_door) else Lang.t("Sulje ovi") if _can_shut(_hover_door) else Lang.t("Jokin on oviaukossa")
	elif _hover != NO_CELL and _hover != player.cell:
		if _reach["cost"].has(_hover):
			for c in Grid.path_to(_reach, _hover):
				path_tiles[c] = Color(1, 1, 1, 0.85)
			cursor[_hover] = Color(1, 1, 1, 0.4)
			cover_cell = _hover
			var distance: float = _reach["cost"][_hover]
			var cost := _move_price(_hover)
			hint = Lang.f("Matka %s ruutua, %d %s", [
				String.num(distance, 1), cost, "toiminto" if cost == 1 else "toimintoa"])
			var levels: int = _reach["jump"].get(_hover, 0)
			if levels > 0:
				var limits: Array = Rules.section("combat")["fall_damage"]
				cursor[_hover] = TARGET
				hint += Lang.f("\nHyppy %d kerrosta alas: %d-%d vauriota!", [levels, limits[0] * levels, limits[1] * levels])
		elif _veiled.has(_hover):
			cursor[_hover] = Color(1, 1, 1, 0.4)
			var price := _move_price(_veiled[_hover])
			hint = Lang.f("Matka %s ruutua, %d %s", [String.num(_reach["cost"][_veiled[_hover]] + 1.0, 1), price, "toiminto" if price == 1 else "toimintoa"])
		else:
			cursor[_hover] = Color(0.9, 0.15, 0.1, 0.4)
			if grid.units.has(_hover) and _seen(grid.units[_hover]) and (not grid.units[_hover].captive or _in_sight(_hover)):
				hint = Lang.t(grid.units[_hover].display_name) + ("" if grid.units[_hover].side == 0 else Lang.t(", oikea nappi: tiedot"))
			elif grid.props.has(_hover):
				hint = grid.props[_hover].display_name
			elif _cow_at(_hover) != null:
				hint = _cow_text(_cow_at(_hover)) if _in_sight(_hover) else Lang.t("Liian kaukana")
			elif grid.blocked.has(_hover):
				hint = grid.blocked[_hover]
			else:
				hint = Lang.t("Olet maassa. [X] nouse ylös") if player.prone and not _under_rock(player) else Lang.t("Liian kaukana")
	if weapon == "" and is_instance_valid(_hover_unit) and _hover_unit.hp > 0 and not _hover_unit.alert:
		var guard := _hover_unit
		hint = Lang.t(guard.display_name) + (Lang.t(", etsii sinua") if guard.search > 0 else Lang.t(", kiertää reittiä") if guard.errand.get("kind", "") == "lap" else Lang.t(", liikkeellä") if _under_way(guard) else Lang.t(", pysyy paikallaan")) + Lang.t(". Oikea nappi: tiedot")
		if guard.search <= 0 and guard.errand.get("kind", "") == "lap":
			path_tiles.merge(_route_tiles(guard), true)
	_path_overlay.show_tiles(path_tiles)
	_cursor_overlay.show_tiles(cursor)
	_show_cover_labels(cover_cell)
	_hud.show_hint(hint)


## Näyttää mitä suojaa ruutu antaa mihinkin suuntaan.
func _show_cover_labels(c: Vector3i) -> void:
	for i in 4:
		var direction := Combat.ORTHOGONAL[i]
		var prop: Prop = grid.props.get(c + direction) if c != NO_CELL else null
		_cover_labels[i].visible = prop != null
		if prop != null:
			var full := prop.level == Prop.Level.FULL
			_cover_labels[i].text = Lang.t("korkea" if full else "matala").to_upper()
			_cover_labels[i].modulate = Color("7fd0ff") if full else Color("ffe08a")
			_cover_labels[i].position = Unit.cell_to_world(c) + Vector3(direction.x, 0.9, direction.y) * Vector3(0.5, 1, 0.5)
