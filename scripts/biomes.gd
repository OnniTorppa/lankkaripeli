extends RefCounted
## Maastot: värit, kasvit ja koristeet. scatter = esteet, joita kylvetään kentälle (merkki toistuu yleisyyden mukaan).

const ALL := {
	"aavikko": {
		"name": "Aavikko", "low": Color("b98a5a"), "high": Color("cfa673"), "line": Color("a87548"),
		"strata": [Color("b8683f"), Color("9a4f30"), Color("cf8a58"), Color("a85c38")],
		"scatter": "CCCRRUvvT", "tufts": ["dry", "dry", "pebble", "bone"], "cactus": true, "sun": Color.WHITE,
	},
	"preeria": {
		"name": "Preeria", "low": Color("93934c"), "high": Color("b5ab62"), "line": Color("7f7f40"),
		"strata": [Color("8a8f4a"), Color("7a7a40"), Color("9c9a58"), Color("86703f")],
		"scatter": "TTTvvvRU", "tufts": ["grass", "grass", "grass", "flower", "pebble"], "cactus": false, "sun": Color("fff6dc"),
	},
	"vuoristo": {
		"name": "Vuoristo", "low": Color("7f7a70"), "high": Color("a09a8c"), "line": Color("6b665e"),
		"strata": [Color("77706a"), Color("625c58"), Color("8d867c"), Color("6f6860")],
		"scatter": "JJJRRRRv", "tufts": ["snow", "pebble", "pebble", "grass"], "cactus": false, "sun": Color("e8f0ff"),
	},
	"punakallio": {
		"name": "Punakalliot", "low": Color("a5603c"), "high": Color("c27d50"), "line": Color("8c4c2e"),
		"strata": [Color("96432a"), Color("b25a38"), Color("7f3622"), Color("c4714a")],
		"scatter": "RRRUUCv", "tufts": ["pebble", "pebble", "dry", "bone"], "cactus": true, "sun": Color("ffe8d8"),
	},
	"metsa": {
		"name": "Metsä", "low": Color("5d6b3a"), "high": Color("7c8448"), "line": Color("4f5a30"),
		"strata": [Color("5f6b3c"), Color("4d5a34"), Color("6d7444"), Color("5a5238")],
		"scatter": "TTTJJJvvR", "tufts": ["grass", "grass", "grass", "flower", "pebble"], "cactus": false, "sun": Color("f2f6dc"),
	},
}
const OPEN: Array = ["aavikko", "preeria", "vuoristo", "punakallio"]   # näistä arvotaan. Metsä on vain metsäleirissä


static func of(id: String) -> Dictionary:
	return ALL.get(id, ALL["aavikko"])
