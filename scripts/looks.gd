extends RefCounted
## Hahmojen ulkonäkö: vaihtoehdot, oletus, arvonta ja vaatteet mallia varten. Ei vaikuta sääntöihin.
## Ulkonäkö tallentuu henkilön tietoihin: person["look"] = {"hair": "lyhyt", "hair_color": "5a3a22", ..}.

const Rules := preload("res://scripts/rules.gd")

const WOMEN := 0.4                # naisten osuus vihollisista ja sivullisista
const DIRT := Color("4a4038")
const GANGS := {"gang_jack": Color("141216"), "gang_rautaleuka": Color("a8482a"), "gang_tex": Color("4a9a3a"), "gang_kalkkaro": Color("e8c030"), "gang_hopea": Color("f4f2ea")}
const BANDIT_SCARVES: Array[String] = ["8f2a22", "30486a", "2a5a58", "5a3458", "5a4632"]
## Tyypin tuntomerkit, jotka eivät koskaan vaihdu.
const MARKS := {
	"bandit": {"mask": true}, "shotgun_bandit": {"mask": true},
	"sniper": {"mask": true, "top": "poncho", "coat": Color("5d6340"), "vest": Color("3a3c30")},
	"dynamiter": {"mask": true, "scarf": Color("e8682a"), "vest": Color("9a2a20")},
	"hunter": {"hat_style": "lieri", "hat": Color("d8c69c"), "coat": Color("b8a478")},
	"medic": {"bag": true, "scarf": Color("c83a2a"), "vest": Color("e8e2d4")},
	"farmer": {"hat_style": "lieri", "hat": Color("e0c070")},
	"deputy": {"vest": Color("d8b040")},
}
const GOLD := Color("e0b840")
## Bossien koristeet: person["flair"]. Asun vaihe person["stage"]: 0 = bossi, 1, 2 ja 3 = merkittävä bossi (voxels.gd).
const FLAIRS: Array[String] = ["sulka", "panosvyot", "turkis", "kello", "silmalappu", "sarvet", "kannukset", "luukoru"]
const SHIRT := Color("eee2c8")
const SKINS: Array[String] = ["f0c9a4", "d9a077", "c08a60", "a06b44", "7a4c30", "523222"]
const HAIRS: Array[String] = ["1e1814", "5a3a22", "7a5a38", "7a3d1e", "d8b060", "8c8a86", "e8e4dc"]
const HATS: Array[String] = ["b08a56", "2c2622", "5a3c26", "8c8a84", "e0d4b8", "6a2f2a", "4a5a3a", "3a4656"]
const TOPS: Array[String] = ["7a5433", "8a4a3a", "2e2a28", "5a5e62", "4a5a3a", "34506a", "c0a878", "6a2c38"]
const VESTS: Array[String] = ["3f5a6a", "6a4030", "2e2a28", "8a2f2a", "4a5a3a", "a8803c", "d8ccb0", "5a3f62"]
const LEGS: Array[String] = ["4a5878", "2e3244", "5c5044", "3a2c24", "7a5c3a", "6a6c70", "b09a70", "5a2f2c"]
const SCARVES: Array[String] = ["b83a2a", "3f7a78", "d0a040", "2e2a28", "eee2c8", "3c5a9a", "4f7a3c", "7a3f7a"]

## Rivit luontiruudussa: [otsikko, valinta, värin avain, värit, pysyvä]
const ROWS: Array = [
	["Ihon väri", "", "skin", SKINS, true],
	["Kasvot", "face", "", [], true],
	["Keho", "build", "", [], true],
	["Hiukset", "hair", "hair_color", HAIRS, false],
	["Parta", "beard", "beard_color", HAIRS, false],
	["Päähine", "hat", "hat_color", HATS, false],
	["Yläosa", "top", "top_color", TOPS, false],
	["Liivi", "", "vest_color", VESTS, false],
	["Alaosa", "legs", "legs_color", LEGS, false],
	["Huivi", "scarf", "scarf_color", SCARVES, false],
]
const CHOICES := {
	"face": {"tavallinen": "tavallinen", "kulmat": "tuimat kulmat", "arpi": "arpi", "pisamat": "pisamat"},
	"build": {"thin": "hoikka", "medium": "keskikoko", "large": "suuri"},
	"beard": {"ei": "ei partaa", "sanki": "sänki", "viikset": "viikset", "pukki": "pukinparta", "taysi": "täysparta", "pitka": "pitkä parta"},
	"hat": {"lieri": "leveälierinen", "matala": "matala huopahattu", "knalli": "knalli", "huivi": "päähuivi", "ei": "ei päähinettä"},
	"top": {"takki": "pitkä takki", "nahka": "lyhyt nahkatakki", "liivi": "liivi ja paita", "poncho": "poncho"},
	"scarf": {"on": "kaulassa", "ei": "ei huivia"},
}
const HAIR_MEN := {"kalju": "kalju", "lyhyt": "lyhyt", "jakaus": "sivujakaus", "olka": "olkapituinen", "ponnari": "poninhäntä"}
const HAIR_WOMEN := {"lyhyt": "lyhyt", "olka": "olkapituinen", "pitka": "pitkä", "letti": "letti", "nuttura": "nuttura"}


## Valinnat tunnus -> nimi. Tyhjä, jos osiota ei ole tällä hahmolla.
static func options(key: String, woman: bool) -> Dictionary:
	match key:
		"hair": return HAIR_WOMEN if woman else HAIR_MEN
		"beard": return {} if woman else CHOICES["beard"]
		"legs": return {"farkut": "farkut", "nahka": "nahkahousut"}.merged({"hame": "pitkä hame"} if woman else {})
	return CHOICES.get(key, {})


static func standard(woman: bool) -> Dictionary:
	return {
		"skin": SKINS[1], "face": "tavallinen", "build": "medium",
		"hair": "pitka" if woman else "lyhyt", "hair_color": HAIRS[3] if woman else HAIRS[1],
		"beard": "ei" if woman else "viikset", "beard_color": HAIRS[1],
		"hat": "lieri", "hat_color": HATS[0], "top": "takki", "top_color": TOPS[1] if woman else TOPS[0], "vest_color": VESTS[0],
		"legs": "farkut", "legs_color": LEGS[0], "scarf": "on", "scarf_color": SCARVES[1] if woman else SCARVES[0],
	}


## Vain tunnetut arvot kelpaavat, muut korvataan oletuksella.
static func clean(look: Variant, woman: bool) -> Dictionary:
	var out := standard(woman)
	if not look is Dictionary:
		return out
	for row: Array in ROWS:
		if row[1] != "" and look.get(row[1]) is String and options(row[1], woman).has(look[row[1]]):
			out[row[1]] = look[row[1]]
		if row[2] != "" and look.get(row[2]) is String and look[row[2]] in row[3]:
			out[row[2]] = look[row[2]]
	return out


## Arpoo osiot. base säilyttää pysyvät osat, kun vain vaatteet saa vaihtaa.
static func roll(dice: RandomNumberGenerator, woman: bool, base: Dictionary = {}) -> Dictionary:
	var out := clean(base, woman)
	for row: Array in ROWS:
		if row[4] and not base.is_empty():
			continue
		var ids: Array = options(row[1], woman).keys()
		if not ids.is_empty():
			out[row[1]] = ids[dice.randi_range(0, ids.size() - 1)]
		if row[2] != "":
			out[row[2]] = row[3][dice.randi_range(0, row[3].size() - 1)]
	out["beard_color"] = out["hair_color"]
	return out


## Satunnainen ihminen: {"woman", "look"}.
static func stranger(dice: RandomNumberGenerator) -> Dictionary:
	var woman := dice.randf() < WOMEN
	return {"woman": woman, "look": roll(dice, woman)}


## Pukee bossin vaiheen asuun. Vanhat koristeet säilyvät. taken = muiden muistettujen ensimmäiset koristeet.
static func dress(person: Dictionary, dice: RandomNumberGenerator, stage: int, taken: Array = []) -> void:
	var flair: Array = person.get("flair", []).filter(func(id: String) -> bool: return id in FLAIRS)
	while flair.size() < mini(stage, 2) + 1:
		var free := FLAIRS.filter(func(id: String) -> bool: return not id in flair and (not flair.is_empty() or not id in taken))
		if free.is_empty():   # kaikki koristeet ovat jo jollakin
			free = FLAIRS.filter(func(id: String) -> bool: return not id in flair)
		flair.append(free[dice.randi_range(0, free.size() - 1)])
	person["flair"] = flair
	person["stage"] = stage

## Nimen perusteella aina sama ihminen.
static func known(full_name: String) -> Dictionary:
	var woman: bool = full_name.get_slice(" ", 0) in Rules.section("social")["women"]
	return {"woman": woman, "look": roll_seed(hash(full_name), woman)}


## Vihollisen tai sivullisen malli: oma ulkonäkö ja sen päällä tyypin tuntomerkit. Vihollisten vaatteet ovat tummia ja likaisia.
static func marked(id: String, person: Dictionary) -> Dictionary:
	if id in ["named", "nemesis"]:
		return _boss_look(person)
	var out := model(person)
	var mark: Dictionary = MARKS.get(id, {})
	var foe: bool = Rules.unit(id).get("side", "foe") == "foe"
	if GANGS.has(id):
		mark = {"mask": true, "scarf": GANGS[id], "vest": GANGS[id].darkened(0.15)}
	if foe:
		for key: String in ["coat", "vest", "trousers", "hat"]:
			out[key] = (out[key] as Color).lerp(DIRT, 0.3).darkened(0.22)
		out["shirt"] = Color("b8a890")
	if out["top"] == "poncho":   # vihollisista vain tarkka-ampujalla on poncho, eikä se saa peittää tuntomerkkinä olevaa liiviä
		if foe or mark.has("vest"):
			out["top"] = "takki"
	if out["hat_style"] == "ei" and mark.has("hat"):
		out["hat_style"] = "lieri"
	if out["top"] == "liivi" and mark.has("coat"):
		out["top"] = "nahka"   # takin väri on tuntomerkki
	if mark.has("mask") and not mark.has("scarf"):
		out["scarf"] = Color(BANDIT_SCARVES[hash(person) % BANDIT_SCARVES.size()])
	if mark.has("mask") or mark.has("scarf"):
		out["scarf_on"] = true
	return out.merged(mark, true)


## Bossi pitää kasvonsa ja vaatteensa, mutta ne ovat uudet ja koristellut. Huivi on kaulalla, joten kasvot näkyvät.
static func _boss_look(person: Dictionary) -> Dictionary:
	var out := model(person)
	var kind: String = person.get("kind", "")   # mitä hän oli ennen nousuaan
	var mark: Dictionary = MARKS.get(kind, {"vest": GANGS[kind].darkened(0.15)} if GANGS.has(kind) else {}).duplicate()
	for key: String in ["mask", "scarf", "top", "bag"]:
		mark.erase(key)
	out.merge(mark, true)
	for key: String in ["coat", "vest", "trousers", "hat"]:
		var c: Color = out[key]
		out[key] = Color.from_hsv(c.h, minf(1.0, c.s * 1.35), clampf(c.v * 0.85, 0.12, 0.75))
	var stage := int(person.get("stage", 0))
	var flair: Array = person.get("flair", [])
	if stage >= 2 or out["top"] == "poncho":
		out["top"] = "takki"
	if out["hat_style"] in ["ei", "huivi"] and (stage >= 3 or "sulka" in flair or "sarvet" in flair):
		out["hat_style"] = "lieri"
	return out.merged({"scarf": GOLD, "scarf_on": true, "stage": stage, "flair": flair, "skulls": int(person.get("skulls", 0))}, true)

static func roll_seed(number: int, woman: bool) -> Dictionary:
	var dice := RandomNumberGenerator.new()
	dice.seed = number
	return roll(dice, woman)


## Henkilö -> Voxels.person. Jos ulkonäköä ei ole tallennettu, hahmo näyttää samalta kuin ennen.
static func model(person: Dictionary) -> Dictionary:
	var woman: bool = person.get("woman", false)
	var look := clean(person.get("look"), woman)
	return {
		"woman": woman, "skin": Color(look["skin"]), "face": look["face"], "build": look["build"],
		"hair_style": look["hair"], "hair": Color(look["hair_color"]), "beard": look["beard"], "beard_color": Color(look["beard_color"]),
		"hat_style": look["hat"], "hat": Color(look["hat_color"]), "top": look["top"], "coat": Color(look["top_color"]),
		"vest": Color(look["vest_color"]), "shirt": SHIRT, "legs": look["legs"], "trousers": Color(look["legs_color"]),
		"scarf_on": look["scarf"] == "on", "scarf": Color(look["scarf_color"]),
	}
