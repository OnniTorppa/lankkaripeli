extends Node3D
## Yksi hahmo taistelukentällä: tila, aseet ja animaatiot.

signal stepped
@warning_ignore("unused_signal")
signal _never   # ei tule koskaan, katso draw
static var sunken: Dictionary = {}   # kentän vesiruudut
var _roamed := 0.0             # kävelty matka edellisestä pysähdyksestä

const WADE_DEPTH := 0.38      # näin syvällä vedessä seistään
const Lang := preload("res://scripts/lang.gd")
const Rules := preload("res://scripts/rules.gd")
const Prop := preload("res://scripts/prop.gd")
const Voxels := preload("res://scripts/voxels.gd")
const Hurt := preload("res://scripts/hurt.gd")
const Settings := preload("res://scripts/settings.gd")

# Animaatioiden kestot sekunteina, eivät vaikuta sääntöihin.
const STEP_TIME := 0.24   # per ruutu
const CLIMB_TIME := 1.1   # per kerros
const HOP_TIME := 0.32
const FALL_TIME := 0.22   # per kerros

# Käsivarret. Paikat ovat voxeleina hahmon keskeltä, hahmo katsoo suuntaan -Z.
const SHOULDER := Vector3(4, 20, 0)
const UPPER := 5.0
const FORE := 5.5
const HANG := Vector3(5.0, 10.2, 0)
## Suoja-asennot: jalkojen kulmat, vartalon lasku ja ase piippu pystyssä, ettei se mene suojan läpi.
const POSES := {
	"crouch": {"legs": Vector2(1.45, -0.1), "knees": Vector2(-1.45, -1.45), "drop": -0.29, "gun": {"at": Vector3(4, 13, -7), "turn": Vector3(84, 0, 0)}},
	"press": {"legs": Vector2(0.0, 0.45), "knees": Vector2(0.0, -0.6), "drop": 0.0, "gun": {"at": Vector3(4, 13, -7), "turn": Vector3(70, 0, 0)}},
}
const POSE_TIME := 0.3
const RISE_TIME := 0.12
const TOUCH := 8.7                        # suojan pinta voxeleina ruudun keskeltä, pieni rako jää
const SEAT := -0.42                       # istuvan hahmon korkeus
## Aseen paikka kädessä: ote, ja mihin kohtaan asetta vasen käsi tarttuu.
const HELD := {
	"revolver": {"at": Vector3(4, 18.5, -6)},
	"shotgun": {"at": Vector3(4, 17, -2.5), "left": Vector3(0, -0.5, -4.5)},
	"rifle": {"at": Vector3(4, 17, -2.5), "left": Vector3(0, -0.5, -5.5)},
	"elephant": {"at": Vector3(4, 17, -2.5), "left": Vector3(0, -0.5, -5.5)},
	"bow": {"at": Vector3(3, 18.5, -8), "left": Vector3(-1, 0.5, 4)},
	"axe": {"at": Vector3(4, 14.5, -4), "turn": Vector3(35, 0, 0)},
	"pick": {"at": Vector3(4, 14.5, -4), "turn": Vector3(35, 0, 0)},
	"machete": {"at": Vector3(4.5, 14.5, -5), "turn": Vector3(30, 0, 0)},
	"knife": {"at": Vector3(4.5, 15, -5.5), "turn": Vector3(12, 0, 0)},
	"tnt": {"at": Vector3(4.5, 17, -4)},
}
## Aseen paikka säilössä: revolveri kotelossa, haulikko selässä, dynamiitti vyöllä.
const STORED := {
	"revolver": {"at": Vector3(4.0, 12.5, 3.1), "turn": Vector3(-90, 0, 0)},
	"shotgun": {"at": Vector3(3.5, 21, 4.6), "turn": Vector3(-90, 0, -30)},
	"rifle": {"at": Vector3(3.5, 21, 4.6), "turn": Vector3(-90, 0, -30)},
	"knife": {"at": Vector3(-4.2, 12.5, -1.5), "turn": Vector3(-90, 0, 0)},
	"bow": {"at": Vector3(2.5, 15, 3.8), "turn": Vector3(-90, 0, 60), "roll": 90.0},
	"melee": {"at": Vector3(-3.5, 21, 4.5), "turn": Vector3(-90, 0, 30), "roll": 90.0},   # lappeellaan selkää vasten, pitkän aseen päällä kauempana
	"tnt": {"at": Vector3(-3.6, 9.5, 3.6), "turn": Vector3.ZERO},
}
const TIPS := {"shotgun": Vector3(0.5, 2, -18), "rifle": Vector3(0, 2, -21), "elephant": Vector3(1, 3, -18), "bow": Vector3(0, 1, -2),
	"pistol": Vector3(0, 3, -9), "sawnoff": Vector3(0.5, 2, -9), "tnt": Vector3.ZERO}
const BAR_SIZE := Vector2i(100, 14)
static var _gun_meshes: Dictionary = {}   # samanlaiset aseet jakavat mallin

var cell: Vector3i
var display_name: String
var move_range: float
var max_hp: int
var hp: int
var actions := 0
var shots_left := 0
var weapons: Array = []
var ammo: Dictionary = {}  # aseen tunnus -> panokset
var tnt := 0
var bandages := 0
static var foe_rules: Dictionary = {}   # vaikeustason muutos vihollisille: {"hit": -2, "damage": 0.75} (kohta 135)
var effects: Dictionary = {}   # perkit, varusteet tai vaikeustaso: {"hit": 1, ...}
var scars: Array = []          # parannetut vammat, näkyvät arpina
var armour := 0                # levyhaarniskan jäljellä oleva kestävyys
var _parts: Dictionary = {}
var _torso: MeshInstance3D
var _marked := ""             # mitkä vammat mallissa jo näkyvät
var _limp := Vector2.ONE       # askeleen pituus: vasen, oikea jalka
var _low := 0.0                # ilman jalkoja vartalo on alempana
var injuries: Array = []       # vammojen tunnukset
var alert := false             # onko vihollinen huomannut pelaajan
var home: Vector3i
var post := Vector3i(-1, -1, -1)   # tehtävän kohde, jota hän vartioi
var data: Dictionary
var looks := Vector3i(0, -1, 0)   # katseen suunta: tietämätön vihollinen näkee taakseen huonosti
var idle_turns := 0       # vihollisen peräkkäiset vuorot ilman laukausta
var retreat_shown := false
var cloth_asked := false  # onko jo arvottu, luovuttaako hän
var flight := 0           # perääntyminen: 0 = ei, 1 = matkalla pois, 2 = turvassa
var flights := 0          # montako kertaa on perääntynyt
var flight_turns := 0     # vuorot turvassa tai umpikujassa
var flight_eyes: Dictionary = {}   # vastustaja -> ruutu, jossa hän näki tämän viimeksi
var flight_hp := 1 << 30  # HP edellisen perääntymisen lopussa: uudelleen vasta uusien vammojen jälkeen
var bolting := false      # pakenee lopullisesti valkoinen liina kädessä eikä enää hyökkää
var perks: Array = []          # perkkien tunnukset, näytetään tiedoissa
var kits := 0                  # lääkärinlaukut
var healed := 0                # taistelussa parannetut vammat
var turn_actions := 0          # toiminnot vuoron alussa
var prone := false
var downed := false            # maassa toisen hahmon avun varassa (kohta 187)
var hero := false              # pelaajan oma hahmo, myös kun toinen on vuorossa
var slain := 0                 # toverin tapot tässä taistelussa
var rationed := false          # vihollisen panosten määrä on arvottu
var ambushed := false          # yllätettiin: ei hyökkää seuraavalla vuorollaan (kohta 171)
var cowed := 0                 # Lamauttava tuli: omia vuoroja, joilla osuminen on huonompi (kohta 172)
var exposed := false           # ampui maasta tällä kierroksella
var rally_turns := 0           # Suojan tuhoutuminen: jäljellä olevat vuorot
var last_breath_used := false
var melee_weapon := ""         # kirves, hakku, machete tai ""
var knives: Array = []         # jokainen puukko erikseen: {"tier": 0, "mods": []}
var parry_on := true
var watch: Dictionary = {}     # overwatch: {"weapon", "aim", "seen"}
var moved := false             # liikkunut tällä vuorolla
var aim_used := false          # tarkka tähtäys käytetty tällä vuorolla
var fired: Dictionary = {}     # laukaukset aseittain tällä vuorolla
var stunned := 0               # montako toimintoa seuraava vuoro menettää
var fallen := false            # putosi korkealta: seuraava vuoro jää väliin
var shown_until := 0           # pudonneen paikka näkyy sumun läpi tämän vuoron loppuun
var side := 1                  # 0 = pelaaja ja toverit, 1 = viholliset
var revealed := false          # ampui sumusta, joten paikka näkyy vuoron ajan
var aiming: Node3D             # norsupyssy tähtää vuoron ennen laukausta
var aim_line: Node3D
var prone_turns := 0           # vihollisen peräkkäiset vuorot maassa
var rounds: Dictionary = {}    # panokset lippaiden ulkopuolella: {"revolver": 24, ...}
var items: Dictionary = {}     # muut tarvikkeet: {"smoke": 1, "ap": 6, ...}
var plate := 0                 # rintalevyn jäljellä olevat osumat
var ap_on := false             # läpäisevät luodit käytössä
var quick: Dictionary = {}     # ilmaiset lataukset aseittain
var slowed := 0                # koukkuterä: vuoroja, joina liike on 1 pienempi
var bleed := 0                 # verenvuotovuoroja jäljellä
var wound := 0                 # avohaavan vuotovuoroja jäljellä
var burning := 0               # kierroksia, jotka hahmo vielä palaa tulesta poistuttuaan (kohta 145)
var lit_by: Node3D             # kuka sytytti
var scorched := 0              # peräkkäisiä kierroksen loppuja, joina tuli on polttanut (kohta 147)
var dazed := false             # aivotärähdys: seuraavalla vuorolla vain 1 toiminto
var poison := 0                # myrkytysvuoroja jäljellä
var retreat_at := float(Rules.section("ai")["retreat_below_hp"])
var duel: Node3D              # kaksintaistelun vastustaja
var duel_used := false
var hands_used := false
var scored: Dictionary = {}    # hahmot, joihin tämä on osunut (Legenda)
var pal: Dictionary = {}       # toverin tallennettavat tiedot
var unit_id := ""
var person: Dictionary = {}   # {"woman", "look"}, pomoilla ja esineillä tyhjä
var captive := false           # vanki, jota ei ole vielä vapautettu
var route: Array = []          # vartijan kiertämä lenkki
var route_at := 0
var knocked := false            # kaatui, nousee seuraavan vuoronsa alussa
var errand: Dictionary = {}    # arki: {"kind", "spot", "look", "prop", ...}, tyhjä = ei asiaa (kohta 131)
var idle := 0                  # vuoroja, jotka seisoo ennen seuraavaa asiaa
var last_errand := ""
var sneaking := false          # Hiipijä päällä, vain pelaajalla
var _move_bonus := 0.0
var march := false             # väijytykseen kävelevä kulkee tuplavauhtia
var known: Dictionary = {}     # vihollisen muisti: vastustaja -> {"cell", "news"}, viimeksi nähty tai kuultu paikka
var informed := false          # onko muistissa ollut mitään. Heti alussa herätetty tietää lähtöpaikat.
var hunt := 0                  # vuoroja, jotka on etsinyt kadonnutta
var hunt_goal: Vector3i
var search := 0                # vuoroja, jotka etsii ruumiin löydyttyä
var search_at: Vector3i

var _girth := Vector2.ZERO     # kehon tyyppi: leveys sivulle ja syvyys taakse verrattuna tavalliseen
var _hang := HANG              # vapaan käden paikka
var hand_right := HANG:
	set(value):
		hand_right = value
		_bend(_arms[0], SHOULDER + Vector3(_girth.x, 0, 0), value)
var hand_left := _mirror(HANG):
	set(value):
		hand_left = value
		_bend(_arms[1], _mirror(SHOULDER + Vector3(_girth.x, 0, 0)), value)

var pose := ""                # "crouch" tai "press", kun hahmo on asettunut suojaan. Vain ulkonäköä.
var _pose_way := Vector3i.ZERO
var _pose_wait := 0            # aikaisintaan tällöin takaisin suojaan (ms)
var _on_move := false
var _posing: Tween
var _turning: Tween
var _stance := Node3D.new()    # asennon siirto ja kääntö, muu liike on mallissa
var _model := Node3D.new()
var _left: Node3D
var _right: Node3D
var _knees: Array[Node3D] = []
var _leg_meshes: Array = []   # [suora jalka, reisi (voxelit, kunnes tarvitaan), siirto]
var _arms: Array = [[], []]   # [olkavarsi, kyynärvarsi] oikealle ja vasemmalle
var _pieces: Array = []       # [malli, voxelit, siirto], hajoamista varten
var _guns: Dictionary = {}    # aseen tunnus -> malli
var _second := ""             # vasemman käden ase kahdella aseella ampuessa
var slammed := false          # vihollinen on käyttänyt Slamfiren tässä vuorossa
var _held := ""
var _holster: Node3D          # vasemman lonkan kotelo, kun yhden käden aseita on kaksi
var _swap: Tween
var _label := Label3D.new()
var _bar := Sprite3D.new()
var _shown_hp := 0.0          # palkin vaalea osa seuraa HP:tä viiveellä


const SKULL: Array[String] = [" ##### ", "#######", "#..#..#", "#..#..#", "###.###", " ##### ", " #.#.# "]


func setup(id: String, start: Vector3i, parts: Dictionary, color: Color) -> void:
	data = Rules.unit(id)
	unit_id = id
	side = 0 if id == "player" else 1
	display_name = data["name"]
	move_range = data["move"]
	max_hp = int(data["hp"])
	hp = max_hp
	_shown_hp = hp
	weapons = data["weapons"]
	tnt = int(data["tnt"])
	bandages = int(data.get("bandages", 0))
	for weapon: String in weapons:
		fill(weapon)
	_full_rounds()
	cell = start
	home = start
	position = cell_to_world(start)
	add_child(_stance)
	_stance.add_child(_model)
	_girth = parts.get("girth", Vector2.ZERO)
	_hang = HANG + Vector3(_girth.x, 0, 0)
	_parts = parts
	add_to_group("people")
	_torso = _add_piece(parts.get("body", {}), Voxels.CENTERED)
	_left = _add_leg(parts.get("left", {}))
	_right = _add_leg(parts.get("right", {}))
	for arm: Array in _arms:
		for piece: String in ["arm_upper", "arm_fore"]:
			arm.append(_add_piece(parts.get(piece, {}), Vector3.ZERO))
	for i in int(data.get("knives", 0)):
		knives.append({"tier": 0, "mods": []})
	_add_guns(parts.get("guns", {}))
	hand_right = _hang
	hand_left = _mirror(_hang)
	_add_marker(color)


## Vaihtaa aseet ennen taistelua. new_weapons: ampuma-aseiden tunnukset.
## Puukot ja lyömäase ovat samassa paikassa, joten lyömäaseen kanssa puukkoja ei ole mukana.
func arm(new_weapons: Array, new_melee: String, new_knives: Array, models: Dictionary) -> void:
	for id: String in _guns:
		_pieces = _pieces.filter(func(piece: Array) -> bool: return piece[0] != _guns[id])
		_guns[id].free()
	_guns.clear()
	_held = ""
	weapons = new_weapons
	melee_weapon = "" if new_melee != "" and Rules.base(new_melee) == "knife" else new_melee
	knives = new_knives if melee_weapon == "" else []
	ammo.clear()
	quick.clear()
	for id: String in weapons:
		fill(id)
		quick[id] = Rules.mods(id).get("reload", 0)
	_full_rounds()
	_add_guns(models)


## Lippaiden lisäksi niin paljon panoksia kuin mukaan mahtuu.
func _full_rounds() -> void:
	rounds.clear()
	for id: String in weapons:
		rounds[Rules.weapon(id)["rounds"]] = int(Rules.section("rounds")[Rules.weapon(id)["rounds"]]["max"])
	for id: String in weapons:
		rounds[Rules.weapon(id)["rounds"]] -= ammo[id]


func _add_guns(models: Dictionary) -> void:
	if models.is_empty():
		return
	if _holster != null:
		_pieces = _pieces.filter(func(piece: Array) -> bool: return piece[0] != _holster)
		_holster.free()
		_holster = null
	if weapons.filter(func(w: String) -> bool: return Rules.weapon(w)["class"] == "one").size() > 1:   # toinen kotelo vasemmalle
		var leather := {}
		Voxels.box(leather, Vector3i(0, 7, 5), Vector3i(1, 6, 2), Voxels.LEATHER)
		_holster = _add_piece(leather, Voxels.CENTERED + Vector3(2 - _girth.x, 0, 0))
	for id: String in weapons + ([melee_weapon] if melee_weapon != "" else []) + ["knife", "tnt"]:
		if (id == "tnt" and tnt <= 0 and int(data["tnt"]) <= 0) or (id == "knife" and int(data.get("knives", 0)) <= 0 and knives.is_empty()):
			continue
		_guns[id] = _add_gun(Rules.base(id), models[Rules.base(id)])
		_put(id, _stored(id))
	show_tnt()
	show_knife()


func _add_gun(kind: String, voxels: Dictionary) -> Node3D:
	var offset := Vector3(-0.5, -0.5, -0.5)
	if not _gun_meshes.has(kind):
		var built := Voxels.build(voxels, Voxels.PERSON_SIZE, offset, false)
		_gun_meshes[kind] = built.mesh
		built.free()
	var node := MeshInstance3D.new()
	node.mesh = _gun_meshes[kind]
	if kind in ["knife", "tnt"]:
		# Pienet esineet eivät erotu kaukaa, joten niitä ei piirretä sinne.
		node.visibility_range_end = 22.0
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_model.add_child(node)
	_pieces.append([node, voxels, offset])
	return node


## Valkoinen liina kepin päässä.
func wave_cloth() -> void:
	bolting = true
	var cloth := {}
	for y in 17:
		cloth[Vector3i(0, y, 0)] = Color("6e4a2a")
	for x in range(1, 10):
		for y in range(9 - int(x > 7), 17 - int(x > 5)):
			var color := Color("f4f0e6") if (x + y) % 5 > 0 else Color("d8d2c4")
			cloth[Vector3i(x, y, 0)] = color       # kaksi laskosta: liina näkyy joka suunnasta
			cloth[Vector3i(0, y, x)] = color
	_add_piece(cloth, Vector3.ZERO).position = Vector3(0.36, 0.8, -0.1)


func show_knife() -> void:
	if _guns.has("knife"):
		_guns["knife"].visible = not knives.is_empty()


## Lähitaisteluase, jolla torjutaan ja lyödään takaisin.
func best_melee() -> String:
	return melee_weapon if melee_weapon != "" else ("knife" if not knives.is_empty() else "fists")


## Asettaa perkit, varusteet ja vammat ennen taistelua. HP ja panokset täyteen.
func equip(new_effects: Dictionary, new_injuries: Array) -> void:
	effects = new_effects
	injuries = new_injuries
	refresh_stats()
	hp = max_hp
	for weapon: String in weapons:
		fill(weapon)
	open_wounds(injuries)
	drop_useless()
	_draw_bar(hp)


## Vammat, jotka vaikuttavat taistelun alussa tai heti saatuina.
func open_wounds(fresh: Array) -> void:
	for id: String in fresh:
		var does: Dictionary = Rules.section("injuries")[id]["effects"]
		if does.has("wound"):
			wound = int(Rules.section("injury")["wound_turns"])
		if does.has("daze"):
			dazed = true


## Siteen teho tähän hahmoon. Hoitajan perkki parantaa, oma kylkivamma puolittaa.
func bandage_heal(healer: Node3D) -> int:
	return roundi(int(Rules.section("shop")["bandages"]["heal"]) * (1.0 + healer.stat("heal_bonus")) * Rules.mending(injuries))


## Kuinka kaukaa hahmo kuulee äänen, joka kantaa näin kauas.
func hears(reach: int) -> int:
	return [reach, reach / 2, -1][clampi(int(stat("deaf")), 0, 2)]


func refresh_stats() -> void:
	_refresh_move()
	max_hp = Rules.max_hp(int(data["hp"]), effects, injuries)
	hp = mini(hp, max_hp)
	show_hurt()


# --- Raajat ---

func arms() -> int:
	return 2 - Rules.missing(injuries, "arm")


## Kahden käden ase vaatii molemmat kädet. Ilman käsiä ei voi hyökätä.
func can_hold(id: String) -> bool:
	return arms() > (1 if Rules.weapon(id).get("class", "") == "two" else 0)


## Tekoäly ei yritä ampua aseella, jota se ei voi enää pitää kädessä.
func drop_useless() -> void:
	if unit_id == "player" or arms() == 2:
		return
	for id: String in weapons:
		if not can_hold(id):
			ammo[id] = 0
	if arms() == 0:
		tnt = 0
		for id: String in ["smoke", "fire", "nail"]:
			items.erase(id)
		shots_left = 0


## Vammat, arvet ja puiset raajat malliin. Puuttuva raaja näkyy aina, muut asetuksen mukaan.
func show_hurt() -> void:
	if _parts.is_empty() or not _parts.has("arm_fore") or _torso == null:
		return
	var on := Settings.wounds()
	var key := "%s %s %s" % [injuries, scars, on]
	if key == _marked or (_marked == "" and injuries.is_empty() and scars.is_empty()):
		return
	_marked = key
	var seen: Array = injuries if on else injuries.filter(func(id: String) -> bool: return Rules.section("injuries")[id].get("only", "") == "limb")
	var old: Array = scars if on else []
	var skin: Color = _parts["arm_fore"].get(Vector3i(0, -6, 0), Color("d9a077"))
	_reshape(_torso, Hurt.body(_parts["body"], seen, old, skin))
	var arms_gone := Rules.stumps(injuries, "arm")
	for i in 2:
		var side: Array = _arms[1 - i]   # vasen menee ensin, jotta ase pysyy oikeassa kädessä
		var state: String = arms_gone[i] if i < arms_gone.size() else ""
		var made := Hurt.arm(_parts["arm_upper"], _parts["arm_fore"], state, i - arms_gone.size(), seen, old, skin)
		_reshape(side[0], made[0])
		_reshape(side[1], made[1])
		side[1].visible = not made[1].is_empty()
	var legs_gone := Rules.stumps(injuries, "leg")
	_limp = Vector2.ONE
	for i in 2:
		var state: String = legs_gone[i] if i < legs_gone.size() else ""
		var hurt := "jalka" in injuries and i == legs_gone.size()
		if state != "" or hurt:
			_limp[i] = 0.35
		_reshape_leg(i, Hurt.leg(_parts["left" if i == 0 else "right"], state, hurt and on))
	_low = -6.0 * Voxels.PERSON_SIZE if Rules.missing(injuries, "leg") == 2 else 0.0
	_model.position.y = _low
	if _held != "" and not can_hold(_held):
		hold("")


func _reshape(node: MeshInstance3D, voxels: Dictionary) -> void:
	for piece: Array in _pieces:
		if piece[0] == node:
			piece[1] = voxels
			node.mesh = Voxels.build_mesh(voxels, Voxels.PERSON_SIZE, piece[2], [], false) if not voxels.is_empty() else null


func _reshape_leg(i: int, voxels: Dictionary) -> void:
	var knee := Voxels.HIP / 2
	var thigh := {}
	var shin := {}
	for v: Vector3i in voxels:
		(shin if v.y < knee else thigh)[v] = voxels[v]
	var leg: MeshInstance3D = [_left, _right][i]
	var bent: bool = leg.mesh != _leg_meshes[i][0]
	_reshape(leg, voxels)
	_leg_meshes[i][0] = leg.mesh
	_leg_meshes[i][1] = thigh
	_knees[i].mesh = Voxels.build_mesh(shin, Voxels.PERSON_SIZE, Voxels.CENTERED - Vector3(0, knee, 0), [], false) if not shin.is_empty() else null
	if bent:
		_bend_knees(true)


func _refresh_move() -> void:
	move_range = maxf(1.0, float(data["move"]) + stat("move") + _move_bonus - float(sneaking)) if Rules.missing(injuries, "leg") < 2 else 1.0


func set_sneaking(on: bool) -> void:
	sneaking = on
	_refresh_move()


## Montako ruutua lähempää hiipijä huomataan. Lyömäase tai jousi kädessä tuplaa.
func stealth() -> int:
	if not sneaking:
		return 0
	return int(stat("sneak")) * (int(Rules.section("abilities")["sneak_factor"]) if is_quiet_weapon("fists" if _held == "" else _held) else 1)


static func is_quiet_weapon(id: String) -> bool:
	return Rules.has_tag(id, "melee") or Rules.has_tag(id, "bow")


## Tarvikkeiden määrä. TNT, siteet ja leikkaussarjat ovat omia muuttujiaan.
func count(id: String) -> int:
	return int(get(id)) if id in ["tnt", "bandages", "kits"] else int(items.get(id, 0))


func add_item(id: String, amount: int) -> void:
	if id in ["tnt", "bandages", "kits"]:
		set(id, maxi(0, count(id) + amount))
		show_tnt()
	else:
		items[id] = maxi(0, count(id) + amount)


## Kädessä olevan puukon tunnus parannuksineen, muut aseet sellaisinaan.
func full_id(id: String) -> String:
	return Rules.knife_id(knives[0]) if id == "knife" and not knives.is_empty() else id


func has_ap(id: String) -> bool:
	return ap_on and count("ap") > 0 and weapons.has(id) and not Rules.has_tag(id, "shotgun")


## Kohteen suojautuminen osumalaskentaan (combat.gd).
## Puolustus juuri tätä ampujaa vastaan: kaksintaistelu, Legenda ja palkkio.
func defence_from(shooter: Node3D) -> Dictionary:
	var out := defence()
	if duel != null and duel == shooter:
		out = {"guard": 0, "prone": false, "hidden": false, "open": true}
	var rules := Rules.section("social")
	if stat("legend") > 0.0 and not shooter.scored.has(self):
		out["legend"] = int(rules["legend"])
	if unit_id == "player" and "palkkion" in shooter.perks:
		out["bounty"] = int(rules["bounty"])
	return out


func defence() -> Dictionary:
	return {"guard": int(stat("guard")), "prone": prone, "hidden": prone and not exposed}


## Perkkien, varusteiden ja vammojen vaikutus yhteensä.
func stat(key: String) -> float:
	var total := float(effects.get(key, 0.0))
	for id: String in injuries:
		total += float(Rules.section("injuries")[id]["effects"].get(key, 0.0))
	return total


## Hyökkääjän ominaisuudet osumalaskentaan (combat.gd). Aseen tunnisteet lisäävät omat perkkinsä,
## esim. "shotgun_damage" koskee kaikkia haulikoita. extra: tekniikan vähennys osumiin.
func stats(weapon: String, mode := "", extra := 0) -> Dictionary:
	weapon = full_id(weapon)
	var out := {"weapon": weapon, "mode": mode, "extra": extra, "hp": hp, "lying": prone,
			"disadvantage": int(stat("disadvantage")), "eyes": int(stat("eyes")), "spread": stat("shotgun_spread")}
	for key: String in ["hit", "range", "head", "head_multiplier", "crit", "damage", "injury"]:
		var total := stat(key)
		for tag: String in Rules.weapon(weapon)["tags"]:
			total += stat(tag + "_" + key)
		if key == "hit" and moved and not Rules.has_tag(weapon, "shotgun"):
			total += stat("winded")
		out[key] = total if key in ["crit", "damage", "injury"] else int(total)
	if side == 1:
		out["hit"] += int(foe_rules.get("hit", 0))
	out["far"] = stat("far")
	if cowed > 0:
		out["cowed"] = int(Rules.section("abilities")["suppress"])
	var tuned := Rules.mods(weapon)
	for key: String in ["damage", "injury"]:
		out[key] += tuned.get(key, 0) / 100.0
	if tuned.has("last") and ammo.get(weapon, 0) == 1:
		out["damage"] = (1.0 + out["damage"]) * float(Rules.section("unique")["last_factor"]) - 1.0
	out["steel"] = (99 if tuned.has("silver") else 0) + tuned.get("steel", 0) + (int(Rules.section("abilities")["ap_steel"]) if has_ap(weapon) else 0)
	if Rules.has_tag(weapon, "rifle"):
		out["steady"] = 0 if moved else int(stat("steady"))
		out["aim"] = stat("rifle_aim") > 0.0 and not aim_used
	return out


func capacity(weapon: String) -> int:
	return int(Rules.weapon(weapon)["capacity"])


func show_tnt() -> void:
	if _guns.has("tnt"):
		_guns["tnt"].visible = tnt > 0


func hide_marker() -> void:
	_label.hide()
	_bar.hide()


func heal(amount: int) -> void:
	hp = mini(max_hp, hp + amount)
	_draw_bar(hp)


func _add_piece(voxels: Dictionary, offset: Vector3) -> MeshInstance3D:
	var node := Voxels.build(voxels, Voxels.PERSON_SIZE, offset, false)
	_model.add_child(node)
	_pieces.append([node, voxels, offset])
	return node


func _add_leg(voxels: Dictionary) -> MeshInstance3D:
	var knee := Voxels.HIP / 2
	var thigh := {}
	var shin := {}
	for v: Vector3i in voxels:
		(shin if v.y < knee else thigh)[v] = voxels[v]
	var offset := Voxels.CENTERED - Vector3(0, Voxels.HIP, 0)
	var leg := _add_piece(voxels, offset)
	leg.position.y = Voxels.HIP * Voxels.PERSON_SIZE
	# Suora jalka on yksi kappale, joten polvi ei maksa piirtoaikaa ennen kuin se taipuu.
	var low := Voxels.build(shin, Voxels.PERSON_SIZE, Voxels.CENTERED - Vector3(0, knee, 0), false)
	low.position.y = -(Voxels.HIP - knee) * Voxels.PERSON_SIZE
	low.visible = false
	leg.add_child(low)
	_knees.append(low)
	_leg_meshes.append([leg.mesh, thigh, offset])
	return leg


## Vaihtaa suoran jalan reideksi ja sääreksi tai takaisin.
func _bend_knees(on: bool) -> void:
	for i in 2:
		var leg: MeshInstance3D = [_left, _right][i]
		var parts: Array = _leg_meshes[i]
		if on and parts[1] is Dictionary:
			parts[1] = Voxels.build_mesh(parts[1], Voxels.PERSON_SIZE, parts[2], [], false)
		leg.mesh = parts[1] if on else parts[0]
		_knees[i].visible = on


# --- Kädet ja aseet ---

static func _mirror(p: Vector3) -> Vector3:
	return Vector3(-p.x, p.y, p.z)


static func _turn_of(place: Dictionary) -> Quaternion:
	var t: Vector3 = place.get("turn", Vector3.ZERO)
	return Quaternion(Basis(Vector3.BACK, deg_to_rad(t.z)) * Basis(Vector3.RIGHT, deg_to_rad(t.x)) * Basis(Vector3.BACK, deg_to_rad(place.get("roll", 0.0))))


func _put(gun: String, place: Dictionary) -> void:
	_guns[gun].position = place["at"] * Voxels.PERSON_SIZE
	_guns[gun].quaternion = _turn_of(place)


## Taivuttaa käsivarren niin, että kämmen on kohdassa hand.
func _bend(arm: Array, shoulder: Vector3, hand: Vector3) -> void:
	if arm.is_empty():
		return
	var to := hand - shoulder
	var length := clampf(to.length(), 1.0, UPPER + FORE - 0.05)
	var way := to.normalized() if to.length() > 0.01 else Vector3.DOWN
	# Kyynärpää osoittaa alas ja taakse, selkään kurkottaessa ylös ja ulos.
	var pole := Vector3(signf(shoulder.x) * 0.5, -1.0, 0.6)
	if hand.z > 2.0 and hand.y > 17.0:
		pole = Vector3(signf(shoulder.x), 0.8, -0.3)
	var side := (pole - way * pole.dot(way)).normalized()
	var c := clampf((UPPER * UPPER + length * length - FORE * FORE) / (2.0 * UPPER * length), -1.0, 1.0)
	var elbow := shoulder + (way * c + side * sqrt(1.0 - c * c)) * UPPER
	_aim_piece(arm[0], shoulder, elbow)
	_aim_piece(arm[1], elbow, shoulder + way * length)


## Kääntää kappaleen niin, että sen alaspäin osoittava pää on kohti pistettä to.
func _aim_piece(node: Node3D, from: Vector3, to: Vector3) -> void:
	var y := (from - to).normalized()
	var z := Vector3.RIGHT.cross(y)
	z = z.normalized() if z.length() > 0.01 else Vector3.BACK
	node.transform = Transform3D(Basis(y.cross(z), y, z), from * Voxels.PERSON_SIZE)


## Missä ase on, kun se ei ole kädessä. Toinen yhden käden ase on vasemmalla lonkalla.
func _stored(id: String) -> Dictionary:
	var place := _stored_normal(id).duplicate()
	var at: Vector3 = place["at"]
	var hip: bool = Rules.weapon(id)["class"] == "one"
	if Rules.base(id) in ["knife", "tnt"] or hip:
		at.x += signf(at.x) * _girth.x   # lonkalla
	if at.z > 2.0 and not hip:
		at.z += _girth.y                 # selässä
	if id == melee_weapon and weapons.any(func(w: String) -> bool: return Rules.weapon(w)["class"] == "two"):
		at.z += 1.1
	place["at"] = at
	return place


func _stored_normal(id: String) -> Dictionary:
	var kind := Rules.base(id)
	if STORED.has(kind) and kind != "revolver":
		return STORED[kind]
	match Rules.weapon(kind)["class"]:
		"two": return STORED["shotgun"]
		"melee": return STORED["melee"]
	var place: Dictionary = STORED["revolver"].duplicate()
	var ones := weapons.filter(func(w: String) -> bool: return Rules.weapon(w)["class"] == "one")
	if ones.find(id) == 1:
		place["at"] = _mirror(place["at"])
	return place


func _held_place(id: String) -> Dictionary:
	var kind := Rules.base(id)
	var place: Dictionary = HELD.get(kind, HELD["revolver"])
	if pose != "" and not prone:
		return _posed_place(kind, place)
	if not prone:
		if _girth.x != 0.0:
			place = place.duplicate()
			place["at"] += Vector3(_girth.x, 0, 0)
		return place
	# Maassa hahmon yläpuoli on kallistettu eteen, joten ase osoittaa päälaen suuntaan.
	var low := {"at": Vector3(4.5, 24 if place.has("left") else 28.5, -1), "turn": Vector3(90, 0, 0)}
	if place.has("left"):
		low["left"] = Vector3(0, 4.5, -0.5)
	if kind == "bow":
		low["roll"] = 90.0   # vaakaan, ettei jousi uppoa maahan
	return low


## Vie nykyisen aseen säilöön ja ottaa uuden käteen. Tyhjä tunnus = kädet vapaiksi.
func hold(id: String) -> void:
	if id != "" and _guns.has(id) and not can_hold(id):
		id = ""   # ase jää selkään tai koteloon
	if (id == _held and _second == "") or (id != "" and not _guns.has(id)):
		return
	if _swap != null:
		_swap.kill()
	var before := _held
	_held = id
	_second = ""
	_swap = create_tween().set_trans(Tween.TRANS_SINE)
	if before != "" and before != id:
		_move_hand("hand_right", _stored(before)["at"], 0.2, false)
		_move_hand("hand_left", _mirror(_hang), 0.2, true)
		for gun: String in _guns:
			if gun != id:
				_move_gun(gun, _stored(gun), 0.2)
	if id == "":
		_move_hand("hand_right", _hang, 0.12, false)
		return
	if before != id:
		_move_hand("hand_right", _stored(id)["at"], 0.16, false)
	else:
		_swap.tween_interval(0.01)
		for gun: String in _guns:
			if gun != id:
				_move_gun(gun, _stored(gun), 0.2)
	_grip(id)


## Toinen ase vasempaan käteen.
func hold_second(id: String) -> void:
	if not _guns.has(id) or not _guns.has(_held):
		return
	await draw(_held)
	_second = id
	var place := _held_place(id)
	_swap = create_tween().set_trans(Tween.TRANS_SINE)
	_move_hand("hand_left", _stored(id)["at"], 0.16, false)
	_move_hand("hand_left", _mirror(place["at"]), 0.24, false)
	_move_gun(id, {"at": _mirror(place["at"]), "turn": place.get("turn", Vector3.ZERO)}, 0.24)
	await _swap.finished


func _grip(id: String, time := 0.24) -> void:
	var place := _held_place(id)
	_move_hand("hand_right", place["at"], time, false)
	_move_gun(id, place, time)
	_move_hand("hand_left", place["at"] + place["left"] if place.has("left") else _mirror(_hang), time, true)


## Lyönti: ase nousee olalle ja tulee alas eteen. Nyrkeillä vain käsi liikkuu.
func swing() -> void:
	var gun: Node3D = _guns.get(_held)
	if _swap != null:
		_swap.kill()
	_swap = create_tween().set_trans(Tween.TRANS_SINE)
	for pose: Array in [[Vector3(5, 24, 0), 80.0, 0.16], [Vector3(2, 15, -9), -35.0, 0.1]]:
		_move_hand("hand_right", pose[0], pose[2], false)
		if gun != null:
			_move_gun(_held, {"at": pose[0], "turn": Vector3(pose[1], 0, 0)}, pose[2])
	await _swap.finished
	_swap = create_tween().set_trans(Tween.TRANS_SINE)
	if gun != null:
		_grip(_held)
	else:
		_move_hand("hand_right", _hang, 0.2, false)


func kick() -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_right, "rotation:x", 1.5, 0.14)
	tween.tween_property(_right, "rotation:x", 0.0, 0.2)
	await create_tween().tween_interval(0.14).finished


## Köydellä ylös: ensin suoraan ylös, sitten reunan yli.
func climb_to(c: Vector3i) -> void:
	_rise()
	cell = c
	var to := cell_to_world(c)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "position", Vector3(position.x, to.y + 0.3, position.z), 0.5)
	tween.tween_property(self, "position", to, 0.3)
	await tween.finished


## Työnnetty hahmo liukuu ruutuun.
func slide_to(c: Vector3i) -> void:
	cell = c
	create_tween().tween_property(self, "position", cell_to_world(c), 0.12)

# --- Maihinmeno ---

## Kaatuu kyljelleen pidellen haavaansa, tai nousee takaisin.
func set_downed(value: bool, left: int) -> void:
	downed = value
	hp = left
	actions = 0
	watch = {}
	wound = 0
	bleed = 0
	poison = 0
	hold("")
	set_prone(value)
	create_tween().tween_property(self, "rotation:z", PI / 2.4 if value else 0.0, 0.35)
	_draw_bar(hp)


func set_prone(value: bool) -> void:
	if prone == value:
		return
	_rise()
	prone = value
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_method(_lean, 0.0 if value else 1.0, 1.0 if value else 0.0, 0.3)
	if _guns.has(_held):
		if _swap != null:
			_swap.kill()
		_swap = create_tween().set_trans(Tween.TRANS_SINE)
		_grip(_held)


# --- Suojaan asettuminen (kohta 123) ---

func _posed_place(kind: String, place: Dictionary) -> Dictionary:
	var up: Dictionary = POSES[pose]["gun"].duplicate()
	up["at"] += Vector3(_girth.x, 0, 0)
	if kind == "bow":
		up["at"] += Vector3(2, 4, 2)   # polven yläpuolelle
	elif place.has("left"):
		up["left"] = Vector3(-1, 4.0, 0.5)
	if kind in ["tnt", "bow"]:
		up["turn"] = Vector3.ZERO
	elif kind in ["axe", "pick"]:
		up["roll"] = 90.0   # terä sivulle
	return up


## Asettuu suojaan. way = suunta suojaan. Matalan takana kyykkyyn, korkeaa vasten selkä edellä. Tyhjä asento = seisomaan.
func settle(kind: String, way := Vector3i.ZERO) -> void:
	if (kind == pose and (kind == "" or way == _pose_way)) or _on_move or prone or Time.get_ticks_msec() < _pose_wait or (_swap != null and _swap.is_valid() and _swap.is_running()):
		return
	if kind == "":
		_rise()
		return
	pose = kind
	_pose_way = way
	_bend_knees(true)
	var rules: Dictionary = POSES[kind]
	var to := way if kind == "crouch" else -way
	var turn := wrapf(atan2(-to.x, -to.y) - _model.rotation.y - _stance.rotation.y, -PI, PI)
	# Malli siirtyy kiinni suojaan, mutta mikään sen osa ei mene suojan sisään.
	var side := -1.0 if kind == "crouch" else 1.0
	var shift := clampf(TOUCH - _extent(side), -5.0, 6.0) * Voxels.PERSON_SIZE
	var at := Vector3(way.x, 0, way.y) * shift + Vector3(0, rules["drop"], 0)
	_pose_to(at, _stance.rotation.y + turn, rules["legs"], rules["knees"], POSE_TIME)
	_regrip(POSE_TIME)


## Kuinka kauas malli ulottuu suojan puolelle asennossaan, voxeleina.
func _extent(side: float) -> float:
	var out := 0.0
	var legs: Vector2 = POSES[pose]["legs"]
	var knees: Vector2 = POSES[pose]["knees"]
	for node: MeshInstance3D in _pieces.map(func(piece: Array) -> Node3D: return piece[0]) + _knees:
		if not (node.visible or node in _knees) or node.mesh == null or _arms.any(func(arm: Array) -> bool: return node in arm):
			continue
		var at := node.transform
		if node == _left or node == _right:
			at.basis = Basis(Vector3.RIGHT, legs.x if node == _left else legs.y)
		elif node in _knees:
			var first := node == _knees[0]
			at.basis = Basis(Vector3.RIGHT, knees.x if first else knees.y)
			at = Transform3D(Basis(Vector3.RIGHT, legs.x if first else legs.y), (_left if first else _right).position) * at
		for id: String in _guns:
			if _guns[id] == node:
				var place := _held_place(id) if id == _held else _stored(id)
				at = Transform3D(Basis(_turn_of(place)), place["at"] * Voxels.PERSON_SIZE)
		var box := at * node.get_aabb()
		out = maxf(out, (box.end.z if side > 0.0 else -box.position.z) / Voxels.PERSON_SIZE)
	return out


func _pose_to(at: Vector3, turn: float, legs: Vector2, knees: Vector2, time: float) -> void:
	if _posing != null:
		_posing.kill()
	_posing = create_tween().set_trans(Tween.TRANS_SINE).set_parallel()
	_posing.tween_property(_stance, "position", at, time)
	_posing.tween_property(_stance, "rotation:y", turn, time)
	_posing.tween_property(_knees[0], "rotation:x", knees.x, time)
	_posing.tween_property(_knees[1], "rotation:x", knees.y, time)
	if not _on_move:
		_posing.tween_property(_left, "rotation:x", legs.x, time)
		_posing.tween_property(_right, "rotation:x", legs.y, time)


func _regrip(time: float) -> void:
	if not _guns.has(_held):
		return
	if _swap != null:
		_swap.kill()
	_swap = create_tween().set_trans(Tween.TRANS_SINE)
	_grip(_held, time)


## Nousee suojasta ampumaan, lyömään tai liikkeelle.
func _rise(at_once := false) -> void:
	_pose_wait = Time.get_ticks_msec() + int(700.0 / Engine.time_scale)
	if pose == "":
		return
	pose = ""
	_stance.rotation.y = wrapf(_stance.rotation.y, -PI, PI)
	if at_once or not is_inside_tree():
		if _posing != null:
			_posing.kill()
		_stance.transform = Transform3D.IDENTITY
		for knee in _knees:
			knee.rotation.x = 0.0
		_bend_knees(false)
		_stride(0.0)
	else:
		_pose_to(Vector3.ZERO, 0.0, Vector2.ZERO, Vector2.ZERO, RISE_TIME)
		_posing.chain().tween_callback(_bend_knees.bind(false))
	if is_inside_tree():
		_regrip(RISE_TIME)


## 0 = seisoo, 1 = makaa vatsallaan ruudun keskellä.
func _lean(t: float) -> void:
	_model.rotation.x = -PI / 2.0 * t
	_model.position = Vector3(0, 0.22, 0.8).rotated(Vector3.UP, _model.rotation.y) * t


## Korkeus, johon laukaukset näyttävät osuvan.
func aim_height(head := false) -> float:
	return 0.3 if prone else (1.4 if head else 0.9)


## Kuten hold, mutta odottaa kunnes ase on kädessä.
func draw(id: String) -> void:
	hold(id)
	while is_inside_tree() and _swap != null and _swap.is_valid() and _swap.is_running():
		await get_tree().process_frame
	if not is_inside_tree():
		await _never   # taistelusta poistuttiin: teko jää kesken


func held() -> String:
	return _held


func _move_hand(hand: String, to: Vector3, time: float, together: bool) -> void:
	(_swap.parallel() if together else _swap).tween_property(self, hand, to, time)


func _move_gun(gun: String, place: Dictionary, time: float) -> void:
	_swap.parallel().tween_property(_guns[gun], "position", place["at"] * Voxels.PERSON_SIZE, time)
	_swap.parallel().tween_property(_guns[gun], "quaternion", _turn_of(place), time)


## Dynamiitti lähti kädestä. Uusi nippu on vyöllä, jos niitä on jäljellä.
func release_tnt() -> void:
	if not _guns.has("tnt"):
		return
	_held = ""
	_put("tnt", _stored("tnt"))
	_guns["tnt"].visible = tnt > 0
	hold(weapons[0] if not weapons.is_empty() else "")


## Puukko lähti kädestä.
func release_knife() -> void:
	_held = ""
	if _guns.has("knife"):
		_put("knife", _stored("knife"))
	show_knife()


## Piipun suu maailmassa.
func muzzle() -> Vector3:
	if not _guns.has(_held):
		return global_position + Vector3(0, 1.0, 0)
	return _guns[_held].global_transform * (TIPS.get(Rules.base(_held), Vector3(0, 3, -8)) * Voxels.PERSON_SIZE)


## Aseen potku laukauksen jälkeen.
func recoil() -> void:
	var tween := _model.create_tween()
	var rest := -PI / 2.0 if prone else 0.0
	tween.tween_property(_model, "rotation:x", rest + 0.14, 0.05)
	tween.tween_property(_model, "rotation:x", rest, 0.18)


# --- Nimi ja HP-palkki ---

## Näkyvät myös seinien läpi, jotta hahmo ei katoa rakennuksen taakse.
func _add_marker(color: Color) -> void:
	_label.modulate = color
	_label.font_size = 34
	_label.outline_size = 12
	_label.pixel_size = 0.006
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.outline_modulate = Color("20140c")
	_label.position.y = 2.45
	add_child(_label)
	_bar.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bar.no_depth_test = true
	_bar.pixel_size = 0.0095
	_bar.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_bar.position.y = 2.22
	_bar.render_priority = 1
	add_child(_bar)
	_draw_bar(hp)


## Kallo nimen yläpuolelle jokaisesta uhrista.
func show_victims(count: int) -> void:
	if count <= 0 or DisplayServer.get_name() == "headless":
		return
	var shown := mini(count, 8)
	var image := Image.create(shown * 9, 9, false, Image.FORMAT_RGBA8)
	for i in shown:
		for y in SKULL.size():
			for x in SKULL[y].length():
				if SKULL[y][x] != " ":
					image.set_pixel(i * 9 + x, y, Color("f2ecda") if SKULL[y][x] == "#" else Color("20140c"))
	var sprite := Sprite3D.new()
	sprite.texture = ImageTexture.create_from_image(image)
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.no_depth_test = true
	sprite.pixel_size = 0.026
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.offset = Vector2(0, 11)
	sprite.render_priority = 1
	_label.add_child(sprite)


static func hp_color(part: float) -> Color:
	return Color("7dbb4a") if part > 0.6 else (Color("e0a83a") if part > 0.3 else Color("d8432e"))


## Palkin jakoviivat ovat 25 HP:n välein.
func _draw_bar(shown: float) -> void:
	_shown_hp = shown
	_label.text = Lang.f("%s  %d", [display_name, hp])
	if side == 1 and not weapons.is_empty() and Rules.mods(weapons[0]).has("last"):
		_label.text += Lang.f("   luoteja %d", ammo.get(weapons[0], 0))   # viimeinen luoti on vaarallisin
	if DisplayServer.get_name() == "headless":
		return
	var image := Image.create(BAR_SIZE.x, BAR_SIZE.y, false, Image.FORMAT_RGBA8)
	image.fill(Color("20140c"))
	var inner := BAR_SIZE - Vector2i(4, 4)
	var part := float(hp) / max_hp
	image.fill_rect(Rect2i(Vector2i(2, 2), inner), Color("4a382a"))
	image.fill_rect(Rect2i(2, 2, roundi(inner.x * clampf(shown / max_hp, 0.0, 1.0)), inner.y), Color("fff0d0"))
	image.fill_rect(Rect2i(2, 2, ceili(inner.x * part), inner.y), hp_color(part))
	image.fill_rect(Rect2i(2, 2, ceili(inner.x * part), 3), hp_color(part).lightened(0.3))
	if max_hp <= 400:
		for mark in range(25, max_hp, 25):
			image.fill_rect(Rect2i(2 + inner.x * mark / max_hp, 2, 1, inner.y), Color("20140c"))
	_bar.texture = ImageTexture.create_from_image(image)


# --- Tila ---

static func cell_to_world(c: Vector3i) -> Vector3:
	return Vector3(c.x + 0.5, c.z * Prop.LEVEL_HEIGHT - (WADE_DEPTH if sunken.has(c) else 0.0), c.y + 0.5)


## Palauttaa vuoron alussa parantuneet HP:t.
func start_turn(rest := true) -> int:
	actions = int(Rules.section("turn")["actions_per_turn"])
	shots_left = int(data["shots_per_turn"]) if arms() > 0 else 0
	exposed = false
	moved = false
	aim_used = false
	slammed = false
	fired.clear()
	_move_bonus = (1.0 if rally_turns > 0 else 0.0) - float(slowed > 0)
	_refresh_move()
	slowed = maxi(0, slowed - 1)
	if rally_turns > 0:
		actions += 1
		rally_turns -= 1
	actions = maxi(0, actions - stunned)
	stunned = 0
	if dazed:
		dazed = false
		actions = mini(actions, 1)
	if knocked:
		knocked = false
		set_prone(false)
	turn_actions = actions
	var limit := floori(max_hp * float(Rules.section("abilities")["regen_limit"]))
	var gain := clampi(roundi(max_hp * stat("regen")), 0, maxi(0, limit - hp)) if rest else 0
	if gain > 0:
		heal(gain)
	return gain


## Yksi lataus taistelussa. Kämmenvamma vähentää kerralla ladattavia panoksia, ei lippaan kokoa (kohta 125).
## Panoksia lippaan ulkopuolella.
func spare(weapon: String) -> int:
	return int(rounds.get(Rules.weapon(weapon).get("rounds", ""), 0))


func can_reload(weapon: String) -> bool:
	return ammo.get(weapon, 0) < capacity(weapon) and spare(weapon) > 0 and can_hold(weapon)


## Tavallinen panos jäi käyttämättä, kun ammuttiin erikoispanos.
func give_back(weapon: String) -> void:
	rounds[Rules.weapon(weapon)["rounds"]] = spare(weapon) + 1


## Omat panokset taisteluun: lippaat täyttyvät ensin.
func set_rounds(all: Dictionary) -> void:
	rounds.clear()
	for kind: String in all:
		rounds[kind] = int(all[kind])
	for id: String in weapons:
		ammo[id] = mini(capacity(id), spare(id))
		rounds[Rules.weapon(id)["rounds"]] = spare(id) - ammo[id]


## Kaikki panokset lajeittain, myös lippaissa olevat.
func all_rounds() -> Dictionary:
	var out := rounds.duplicate()
	for id: String in weapons:
		var kind: String = Rules.weapon(id)["rounds"]
		out[kind] = out.get(kind, 0) + ammo[id]
	return out


func reload(weapon: String) -> void:
	var amount := maxi(1, ceili(capacity(weapon) * (1.0 + stat("reload_part")) - 0.001))
	amount = mini(mini(amount, spare(weapon)), capacity(weapon) - ammo.get(weapon, 0))
	ammo[weapon] = ammo.get(weapon, 0) + amount
	rounds[Rules.weapon(weapon)["rounds"]] = spare(weapon) - amount


## Lipas täyteen ennen taistelua.
func fill(weapon: String) -> void:
	ammo[weapon] = capacity(weapon)


func show_ammo() -> void:
	_draw_bar(_shown_hp)


func take_damage(amount: int) -> void:
	hp = maxi(0, hp - amount)
	_draw_bar(_shown_hp)
	if is_inside_tree():
		var tween := create_tween()
		tween.tween_interval(0.35)
		tween.tween_method(_draw_bar, _shown_hp, float(hp), 0.4)


## Montako toimintoa annetun pituinen liike maksaa.
func action_cost(distance: float, pace := 1.0) -> int:
	return ceili(distance / (move_range * pace))


func face(target: Vector3i) -> void:
	var d := target - cell
	_rise()
	if d.x != 0 or d.y != 0:
		looks = Vector3i(d.x, d.y, 0)
		if _turning != null:
			_turning.kill()
		_model.rotation.y = atan2(-d.x, -d.y)
		if prone:
			_lean(1.0)


## Paikallaan seisova kääntyy rauhassa katsomaan muualle.
func turn_to(way: Vector3i) -> void:
	var from := _model.rotation.y
	face(cell + way)
	if prone or not is_visible_in_tree():
		return
	var to := _model.rotation.y
	_model.rotation.y = from
	_turning = create_tween().set_trans(Tween.TRANS_SINE)
	_turning.tween_property(_model, "rotation:y", from + wrapf(to - from, -PI, PI), 0.35)


## Onko ruutu selän takana.
func is_behind(c: Vector3i) -> bool:
	return looks.x * (c.x - cell.x) + looks.y * (c.y - cell.y) < 0


# --- Liikkuminen ---

## ladders: tikkaiden alapää -> yläpää. hung: alapää -> ruutu, jossa tikkaat riippuvat.
## Näkymättömissä kuljettu matka kerralla, ilman odotusta.
func warp(path: Array[Vector3i]) -> void:
	moved = true
	stepped.emit()
	_rise(true)
	if path.size() > 1:
		cell = path[-2]   # katse jää viimeisen askeleen suuntaan
	face(path[-1])
	cell = path[-1]
	position = cell_to_world(cell)


func walk(path: Array[Vector3i], ladders: Dictionary = {}, hung: Dictionary = {}) -> void:
	moved = true
	_on_move = true
	for next in path:
		var from := cell
		if next.z > from.z:
			await _climb(from, next, true, hung.get(from, from))
		elif next.z < from.z and ladders.get(next) == from:
			await _climb(next, from, false, hung.get(next, next))
		elif next.z < from.z:
			await _jump(next)
		else:
			var time := STEP_TIME * (cell_to_world(next) - cell_to_world(from)).length()
			stepped.emit()
			face(next)
			cell = next
			var tween := create_tween()
			tween.tween_property(self, "position", cell_to_world(next), time)
			tween.parallel().tween_method(_stride, 0.0, 1.0, time)
			await tween.finished
	_on_move = false


## Vapaa kävely kaupungissa: askel mihin suuntaan tahansa.
func roam(by: Vector3, delta: float) -> void:
	if by.length() < 0.0001:
		return
	position += by
	cell = Vector3i(floori(position.x), floori(position.z), cell.z)
	_model.rotation.y = lerp_angle(_model.rotation.y, atan2(-by.x, -by.z), 1.0 - exp(-14.0 * delta))
	var before := _roamed
	_roamed += by.length()
	if floori(before) != floori(_roamed):
		stepped.emit()
	_stride(fposmod(_roamed, 1.0))


## Istuu kuistin reunalla jalat suorina.
func sit() -> void:
	_model.position.y = SEAT
	_left.rotation.x = 1.45
	_right.rotation.x = 1.45


func stand_up() -> void:
	_roamed = 0.0
	_stride(0.0)


func stand() -> void:
	if _roamed != 0.0:
		_roamed = 0.0
		_stride(0.0)


func _stride(t: float) -> void:
	_model.position.y = _low + sin(t * PI) * 0.06 * (1.0 if _limp == Vector2.ONE else 1.6)
	var swing := sin(t * TAU)
	_left.rotation.x = swing * 0.6 * _limp.x
	_right.rotation.x = -swing * 0.6 * _limp.y
	if _held == "" or not _held_place(_held).has("left"):
		hand_left = _mirror(_hang) + Vector3(0, absf(swing), swing * 3.0)


## Tikkaat kiivetään pystysuoraan ruudun keskellä kasvot seinään päin,
## ja katon reunan yli astutaan vasta sen yläpuolella. Alas tullaan samaa reittiä.
func _climb(foot: Vector3i, top: Vector3i, up: bool, side: Vector3i) -> void:
	var gun := _held
	var levels := top.z - foot.z
	cell = foot
	await draw("")
	cell = side
	face(top)
	cell = foot
	var bottom := cell_to_world(side)
	var ledge := Vector3(bottom.x, cell_to_world(top).y, bottom.z)
	if up:
		if side != foot:
			await _hop(position, bottom)
		await _climb_to(bottom, ledge, levels)
		await _hop(ledge, cell_to_world(top))
	else:
		await _hop(cell_to_world(top), ledge)
		await _climb_to(ledge, bottom, levels)
		if side != foot:
			await _hop(bottom, cell_to_world(foot))
	cell = top if up else foot
	_left.rotation.x = 0.0
	_right.rotation.x = 0.0
	hand_right = _hang
	hand_left = _mirror(_hang)
	hold(gun)


func _climb_to(from: Vector3, to: Vector3, levels: int) -> void:
	var tween := create_tween()
	var pose := func(t: float) -> void:
		position = from.lerp(to, t)
		var reach := sin(t * levels * TAU * 2.0)
		hand_right = Vector3(2.5, 22.5 + 3.5 * reach, -5.5)
		hand_left = Vector3(-2.5, 22.5 - 3.5 * reach, -5.5)
		_right.rotation.x = 0.35 - 0.35 * reach
		_left.rotation.x = 0.35 + 0.35 * reach
	tween.tween_method(pose, 0.0, 1.0, CLIMB_TIME * levels)
	await tween.finished


## Matala kaari reunan yli.
func _hop(from: Vector3, to: Vector3) -> void:
	var tween := create_tween()
	var pose := func(t: float) -> void:
		position = from.lerp(to, t) + Vector3(0, sin(t * PI) * 0.4, 0)
		var bend := sin(t * PI)
		_left.rotation.x = bend * 0.9
		_right.rotation.x = bend * 0.4
		hand_right = _hang.lerp(Vector3(6, 19, -4), bend)
		hand_left = _mirror(hand_right)
	tween.tween_method(pose, 0.0, 1.0, HOP_TIME)
	await tween.finished


## Hyppy: ensin reunan yli tyhjän ruudun päälle ja vasta sitten suoraan alas.
func _jump(to: Vector3i) -> void:
	var gun := _held
	var levels := cell.z - to.z
	await draw("")
	face(to)
	var end := cell_to_world(to)
	await _hop(position, Vector3(end.x, position.y, end.z))
	cell = to
	hand_right = Vector3(7, 24, -1)
	hand_left = _mirror(hand_right)
	var tween := create_tween()
	tween.tween_property(self, "position", end, FALL_TIME * levels).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(_model, "scale", Vector3(1.08, 0.72, 1.08), 0.06)
	tween.tween_property(_model, "scale", Vector3.ONE, 0.14)
	await tween.finished
	hand_right = _hang
	hand_left = _mirror(_hang)
	hold(gun)


func fall_to(c: Vector3i) -> void:
	_rise()
	var levels := maxi(1, cell.z - c.z)
	cell = c
	var tween := create_tween()
	tween.tween_property(self, "position", cell_to_world(c), FALL_TIME * 1.5 * levels).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


## Hahmo hajoaa voxeleiksi. Palauttaa ne muodossa [[maailman paikka, väri], ...].
func shatter() -> Array:
	var out: Array = []
	for piece: Array in _pieces:
		for v: Vector3i in piece[1]:
			var local: Vector3 = (Vector3(v) + piece[2] + Vector3.ONE * 0.5) * Voxels.PERSON_SIZE
			out.append([piece[0].global_transform * local, piece[1][v]])
	hide()
	return out
