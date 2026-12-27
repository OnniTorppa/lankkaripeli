extends RefCounted
## Pelaajan ulkonäkö: vaihtoehdot, oletus, arvonta ja vaatteet mallia varten. Ei vaikuta sääntöihin.
## Ulkonäkö tallentuu henkilön tietoihin: person["look"] = {"hair": "lyhyt", "hair_color": "5a3a22", ..}.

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
