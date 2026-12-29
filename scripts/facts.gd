extends RefCounted
## Muistikirjan tietosivu: aihe näkyy vasta, kun pelaaja on kohdannut asian (Campaign.meet). Luvut luetaan rules.jsonista.

const Lang := preload("res://scripts/lang.gd")
const Rules := preload("res://scripts/rules.gd")
const Campaign := preload("res://scripts/campaign.gd")
const Pals := preload("res://scripts/pals.gd")


## Kohdatut aiheet: [[otsikko, teksti], ...]
static func all() -> Array:
	var met: Array = Campaign.state.get("known", [])
	var alert := Rules.section("alert")
	var fire := Rules.weapon("fire")
	var out: Array = []
	if "yo" in met:
		out.append([Lang.t("Yö ja lyhdyt"), Lang.f("Klo %d-%d kaikki näkevät %d ruutua, mutta valaistuun ruutuun %d. Lyhdyn voi ampua rikki: alue pimenee, ja palava öljy tekee %d-%d vauriota vuorossa.", [
				int(alert["night"][0]), int(alert["night"][1]), int(alert["night_sight"]), int(alert["sight"]), int(fire["damage"][0]), int(fire["damage"][1])])])
	var skies: Array = Rules.section("weather").keys().filter(func(id: String) -> bool: return "saa_" + id in met)
	if not skies.is_empty():
		out.append([Lang.t("Sää"), Lang.join(" ", skies.map(func(id: String) -> String: return Lang.f("%s: %s.", [Rules.section("weather")[id]["name"], Rules.section("weather")[id]["text"]])))])
	if "eliitti" in met:
		var elite := Rules.section("elite")
		out.append([Lang.t("Eliittikentät"), Lang.f("Vihollisia on %d %% tavallisesta, mutta perkkejä on %d-kertaisesti ja hyökkäyksiä %d vuorossa. Palkkio +%d %%.", [
				roundi(elite["enemies"] * 100.0), int(elite["perks"]), int(elite["attacks"]), roundi(elite["reward"] * 100.0)])])
	if "juna" in met:
		out.append([Lang.t("Juna"), Lang.t("Kassakaappi on viimeisessä vaunussa veturin takana. Reunan yli putoava jää pois kyydistä, myös sinä.")])
	if "tunneli" in met:
		var tunnel: Array = Rules.section("train")["tunnel_turns"]
		out.append([Lang.t("Tunneli"), Lang.f("Kestää %d-%d vuoroa. Katolla seisova putoaa junasta, maassa makaava ei. Tunnelissa näkee kuin yöllä.", [int(tunnel[0]), int(tunnel[1])])])
	if "vammat" in met:
		var injury := Rules.section("injury")
		out.append([Lang.t("Vammat"), Lang.f("Yksi vähintään %d vaurion osuma jättää vamman %d %%:n todennäköisyydellä. Lääkäri parantaa sen hintaan %d $.", [int(injury["threshold"]), roundi(injury["chance"] * 100.0), Campaign.doctor_price()])])
	if Pals.limit() > 0 or "toverit" in met:
		out.append([Lang.t("Toverit"), Lang.f("Toverin kuolema on pysyvä. Palkka maksetaan kerran, ja ehdokkaat vaihtuvat tehtävän jälkeen. Toverit paranevat, kun nukut saluunan huoneessa, tai lääkärillä hintaan %d $.", Pals.treat_price())])
	var fame := Rules.section("reputation")
	if "liina" in met:
		out.append([Lang.t("Valkoinen liina"), Lang.f("Liinan kanssa pakeneva ei enää hyökkää. Reputaatio %+d, jos hän pääsee karkuun tai antautuu, ja %d, jos tapat hänet. Muut haavoittuneet palaavat taisteluun.", [int(fame["spare"]), int(fame["flee_kill"])])])
	if "maine" in met:
		var level := Campaign.reputation()
		var prices := ""
		for part: Array in [["toverien", "pals"], [Lang.t("lääkärin"), "doctor"]]:
			var change := roundi(level[part[1]] * 100.0) - 100
			prices += "" if change == 0 else Lang.f("%s hinnat %+d %%, ", [part[0], change])
		out.append([Lang.t("Reputaatio"), Lang.f("%s: %shaavoittunut vihollinen pakenee lopullisesti %d %%:n todennäköisyydellä.", [level["name"], prices, roundi(level["flee"] * 100.0)])])
	if Campaign.trust() >= 0.0:
		out.append([Lang.t("Luotettavuus"), Lang.f("Tehtäviesi palkkiot %+d %%.", roundi(Campaign.trust_bonus() * 100.0))])
	var throws: Array[String] = []
	for id: String in ["tnt", "smoke", "fire"]:
		if id in met or Campaign.number(id) > 0:
			var item := Rules.weapon(id)
			throws.append(Lang.f("%s: heitto %d ruutua, halkaisija %d%s%s.", [item["name"], int(item["throw_range"]) + int(Campaign.effects().get("throw", 0)), int(item["blast_diameter"]),
					Lang.f(", %d-%d vauriota%s", [int(item["damage"][0]), int(item["damage"][1]), Lang.t(" vuorossa") if item.has("turns") else ""]) if item.has("damage") else Lang.t(", estää näkemisen"),
					Lang.f(", kestää %d vuoroa", int(item["turns"])) if item.has("turns") else ""]))
	if not throws.is_empty():
		out.append([Lang.t("Heitettävät"), Lang.join(" ", throws)])
	if "vartijat" in met:
		out.append([Lang.t("Vartijat ja hälytys"), Lang.f("Vartija huomaa sinut edestä %d ruudun päästä, kuulee laukauksen %d ja räjähdyksen %d ruudun päästä. Hälytys leviää %d ruutua, ja ruumis huomataan %d ruudun päästä. Ruumista raahatessa liike on puolet.", [
				int(alert["sight"]), int(alert["gunshot"]), int(alert["explosion"]), int(alert["spread"]), int(alert["corpse_sight"])])])
	var arms: Dictionary = Campaign.state["arms"]
	if not Campaign.state["stash"].is_empty() or arms["two"] != "" or arms["melee"] != "":
		out.append([Lang.t("Aseiden paikat"), Lang.f("Mukaan mahtuu yhden käden ase, kahden käden ase ja lähitaisteluase%s. Lähitaistelupaikalla on joko puukot tai yksi muu ase.", (
				Lang.t(" sekä toinen yhden käden ase") if Campaign.effects().has("dual") else ""))])
	if "farmi" in met:
		out.append([Lang.t("Farmi"), Lang.t("Farmille pääsee kaupungin itäpään tienviitalta. Rakennettu huone auttaa koko loppuseikkailun ajan.")])
	for id: String in Rules.section("bosses"):
		if "boss_" + id in met:
			out.append([Rules.section("bosses")[id]["name"], Rules.section("bosses")[id]["text"]])
	return out