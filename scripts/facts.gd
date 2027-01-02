extends RefCounted
## Muistikirjan opas: kaikki pelin mekaniikat aiheittain (kohta 136). Luvut luetaan rules.jsonista.
## Uusi mekaniikka lisätään tänne samassa paketissa, jossa se tulee peliin.
## Pomot näkyvät vasta, kun ne on kohdattu (Campaign.meet).

const Lang := preload("res://scripts/lang.gd")
const Rules := preload("res://scripts/rules.gd")
const Campaign := preload("res://scripts/campaign.gd")
const Pals := preload("res://scripts/pals.gd")
const KEYS := "nappaimet"


## Aiheet järjestyksessä: [[tunnus, otsikko, [kappaleet]], ...]
static func all() -> Array:
	var out: Array = [
		["alku", Lang.t("Näin aloitat"), _start()],
		["vuoro", Lang.t("Vuoro"), _turn()],
		["liike", Lang.t("Liikkuminen"), _movement()],
		["osuma", Lang.t("Osuminen"), _hitting()],
		["suoja", Lang.t("Suojat"), _cover()],
		["paa", Lang.t("Pää ja kriittinen osuma"), _head()],
		["aseet", Lang.t("Aseet"), _guns()],
		["lahi", Lang.t("Lähitaistelu"), _melee()],
		["rajahde", Lang.t("Räjähteet ja tuli"), _bombs()],
		["romahdus", Lang.t("Romahtaminen"), _collapse()],
		["hiipiminen", Lang.t("Huomaaminen"), _alert()],
		["yo", Lang.t("Yö ja sää"), _night()],
		["viholliset", Lang.t("Viholliset"), _foes()],
		["terveys", Lang.t("Terveys ja vammat"), _health()],
		["tehtavat", Lang.t("Tehtävät"), _missions()],
		["kokemus", Lang.t("Kokemus ja perkit"), _experience()],
		["kaupunki", Lang.t("Kaupunki"), _town()],
		["valmistus", Lang.t("Valmistus ja tasot"), _crafting()],
		["toverit", Lang.t("Toverit"), _pals()],
		["maine", Lang.t("Maine"), _fame()],
		["jengit", Lang.t("Jengit ja pomot"), _gangs()],
		["erikois", Lang.t("Juna ja eliitit"), _special()],
		[KEYS, Lang.t("Näppäimet"), _keys()],
	]
	for id: String in Rules.section("bosses"):
		if "boss_" + id in Campaign.state.get("known", []):
			out.append(["boss_" + id, Lang.t(Rules.section("bosses")[id]["name"]), [Lang.t(Rules.section("bosses")[id]["text"])]])
	return out


static func _span(limits: Array) -> String:
	return "%d-%d" % [int(limits[0]), int(limits[1])]


static func _percent(part: float) -> int:
	return roundi(part * 100.0)


static func _start() -> Array:
	return [
		Lang.t("Hyväksy ilmoitustaululta enintään kolme tehtävää, lähde talleilta ja ratsasta niihin kartalla. Pääkallot kertovat vaikeuden: aloita yhdestä pääkallosta."),
		Lang.t("Tee tehtävä ja palaa kaupunkiin. Nuku saluunassa, osta tarvikkeita kaupasta ja valitse uudet perkit tästä kirjasta."),
		Lang.t("Taistelussa klikkaa sinistä ruutua, niin liikut. Valitse ase numeronäppäimellä ja klikkaa vihollista. Välilyönti päättää vuoron."),
		Lang.t("Mene suojaan ennen kuin päätät vuoron."),
		Lang.t("Yhden elämän pelissä kuolema on lopullinen, ja hahmo haudataan hautausmaalle. Muuten voit ladata tallennuksen."),
	]


static func _turn() -> Array:
	return [
		Lang.f("Sinulla on %d toimintoa vuorossa. Liikkuminen, laukaus, lyönti, lataus ja esineen käyttö maksavat yleensä yhden toiminnon.", int(Rules.section("turn")["actions_per_turn"])),
		Lang.t("Vuorosi jälkeen toimivat ensin toverit ja sitten viholliset."),
		Lang.t("Räjähteiden viive, savu ja tuli etenevät vuoro kerrallaan."),
		Lang.f("Jokainen vuoro vie %d minuuttia, joten pitkässä taistelussa voi tulla yö.", int(Rules.section("time")["minutes_per_turn"])),
	]


static func _movement() -> Array:
	var move := Rules.section("movement")
	return [
		Lang.f("Yhdellä toiminnolla liikut %d ruutua. Vino askel maksaa %s ruutua.", [int(Rules.unit("player")["move"]), str(move["diagonal_cost"])]),
		Lang.f("Kun yksikään vihollinen ei ole hälytetty, liikut %d kertaa niin pitkälle.", int(Rules.section("turn")["explore_pace"])),
		Lang.f("Tikkaat ja hyppy yhden kerroksen alas maksavat %d ruutua. Yhden kerroksen hyppy ei satuta.", int(move["drop_cost"])),
		Lang.f("Korkeampi hyppy tai putoaminen tekee %s vauriota kerrosta kohti.", _span(Rules.section("combat")["fall_damage"])),
		Lang.t("Puukot ja saaliit poimit kävelemällä niiden yli."),
	]


static func _hitting() -> Array:
	var c := Rules.section("combat")
	return [
		Lang.f("Peli heittää 20-sivuisen nopan ja lisää siihen %d. Osut, kun summa on vähintään %d. Avoimeen maaliin se on %d %%.", [int(c["base_bonus"]), int(c["hit_target"]), (21 - int(c["hit_target"]) + int(c["base_bonus"])) * 5]),
		Lang.t("Osumaprosentti näkyy ennen laukausta. Yksi piste heitossa on 5 prosenttiyksikköä."),
		Lang.f("Matala suoja %d, korkea suoja %d.", [int(c["half_cover"]), int(c["full_cover"])]),
		Lang.f("Kohde alempana %+d kerrosta kohti, ylempänä %d kerrosta kohti.", [int(c["height_bonus"]), int(c["height_penalty"])]),
		Lang.f("Ampuma-ase aivan vihollisen vieressä %d.", int(c["point_blank"])),
		Lang.t("Optimietäisyyden yli -1 joka ruudulta. Kiväärillä myös liian läheltä."),
		Lang.f("Yllätys %+d, kun kukaan ei ole vielä huomannut sinua.", int(Rules.section("alert")["surprise"])),
	]


static func _cover() -> Array:
	var c := Rules.section("combat")
	return [
		Lang.t("Mene esteen viereen niin, että este on sinun ja vihollisen välissä. Sivusta tai takaa tuleva laukaus ei välitä suojasta."),
		Lang.f("Matala este antaa matalan suojan (%d osumiin) ja korkea korkean (%d).", [int(c["half_cover"]), int(c["full_cover"])]),
		Lang.t("Suojan takaa voit itse ampua normaalisti. Suoja ei auta lyöntejä vastaan."),
		Lang.f("Joka toinen huti osuu suojaan (%d %%). Suojat hajoavat: laatikot ja aidat nopeasti, tukit hitaammin. Kivi ja metalli kestävät eniten.", _percent(c["miss_hits_cover_chance"])),
		Lang.t("Räjähteet rikkovat suojat tehokkaimmin."),
		Lang.f("Jos laukaus menee ohi eikä osu suojaan, se osuu %d %%:n todennäköisyydellä ensimmäiseen hahmoon tai esineeseen kohteen takana samalla linjalla. Myös viholliset voivat osua toisiinsa.", _percent(c["stray_chance"])),
		Lang.f("Suljettu ovi katkaisee näkölinjan ja on korkea suoja (%d HP). Avaa tai sulje viereinen ovi ilmaiseksi klikkaamalla sitä. Ovi avautuu myös, kun kävelet siitä läpi.", int(Rules.section("props")["o"]["hp"])),
	]


static func _head() -> Array:
	var c := Rules.section("combat")
	return [
		Lang.f("[H] vaihtaa tähtäyksen päähän. Osuma päähän tekee %dx vaurion.", int(Rules.weapon("revolver")["headshot_multiplier"])),
		Lang.f("Päälaukaus saa %d osumiin, ja siihen heitetään kaksi noppaa. Huonompi noppa jää voimaan.", int(c["headshot"])),
		Lang.f("Kriittinen osuma on satunnainen %dx vaurio. Ampuma-aseella se on mahdollinen vain, kun matka on enintään %s kertaa optimietäisyys.", [int(c["crit_multiplier"]), str(c["crit_range_factor"])]),
		Lang.t("Haulikolla ja norsupyssyllä ei voi tähdätä päähän."),
	]


static func _guns() -> Array:
	var out := [
		Lang.t("Mukaan mahtuu yhden käden ase (1k), kahden käden ase (2k) ja lähitaisteluase. Muut aseet jäävät varastoon."),
		Lang.t("Lataus maksaa yhden toiminnon. Loppuun ammuttu lipas pitää ladata [R]."),
		Lang.t("Haulikko ei heitä noppaa: se osuu kaikkiin vihollisiin kartion alueella. Korkea suoja pysäyttää koko vaurion ja matala suoja suurimman osan."),
		Lang.t("Jousi on äänetön, mutta ampuu vain kerran vuorossa. Norsupyssyn laukaus maksaa 2 toimintoa."),
		Lang.t("Panoksia on rajallisesti: mukaan mahtuu 10 lippaallista joka lajia, ja lisää saa asekaupasta. Haulikko ja sahattu haulikko käyttävät samoja."),
		Lang.t("Panokset voivat loppua myös viholliselta. Kaatuneelta saat vain ne, jotka ovat hänen lippaassaan."),
		Lang.t("Tulinuoli sytyttää kohteen ruudun ja myrkkynuoli myrkyttää kohteen. Valitse nuoli näppäimellä [H]."),
	]
	for id: String in Rules.section("weapons"):
		var gun := Rules.weapon(id)
		if gun.has("capacity") and gun.has("price"):
			out.append(Lang.f("%s: vaurio %s, etäisyys %d, lipas %d.", [Rules.title(id), _span(gun["damage"]), int(gun["optimal_range"]), int(gun["capacity"])]))
	return out


static func _melee() -> Array:
	var m := Rules.section("melee")
	var knife := Rules.weapon("knife")
	var out := [
		Lang.t("Lyödä voi viereiseen ruutuun. Suoja ei haittaa lyöntiä."),
		Lang.f("Osuminen riippuu kunnostasi: %d, kun HP:ta on enintään %d, %+d, kun HP:ta on %d, ja %+d, kun HP:ta on yli %d.", [int(m["by_hp"][0][1]), int(m["by_hp"][0][0]), int(m["by_hp"][3][1]), int(m["by_hp"][3][0]), int(m["above"]), int(m["by_hp"][-1][0])]),
		Lang.f("Puukon voi heittää [H] %d ruudun päähän, ja kriittisen osuman todennäköisyys on silloin %d %%. Puukko jää maahan. Poimi se kävelemällä yli. Voiton jälkeen omat puukot palaavat itsestään.", [int(knife["throw_range"]), _percent(knife["throw_crit"])]),
		Lang.f("Puukkoja mahtuu mukaan %d. Lähitaistelupaikalla on joko puukot tai yksi muu ase.", int(m["max_knives"])),
		Lang.f("Potku [H] työntää vihollista %d ruutua, myös alas reunalta. Kirveellä voit huitaista laajalle ja machetella lyödä kahdesti.", int(m["kick_push"])),
	]
	for id: String in ["knife", "machete", "axe", "pick", "fists"]:
		out.append(Lang.f("%s: vaurio %s.", [Rules.weapon(id)["name"], _span(Rules.weapon(id)["damage"])]))
	return out


static func _bombs() -> Array:
	var keg := Rules.weapon("keg")
	var out := []
	for id: String in ["tnt", "smoke", "fire", "nail"]:
		var item := Rules.weapon(id)
		out.append(Lang.f("%s: heitto %d ruutua, halkaisija %d%s%s.", [item["name"], int(item["throw_range"]) + int(Campaign.effects().get("throw", 0)), int(item["blast_diameter"]),
				Lang.f(", %d-%d vauriota%s", [int(item["damage"][0]), int(item["damage"][1]), Lang.t(" vuorossa") if item.has("turns") else ""]) if item.has("damage") else Lang.t(", estää näkemisen"),
				Lang.f(", kestää %d vuoroa", int(item["turns"])) if item.has("turns") else ""]))
	return out + [
		Lang.f("Dynamiitti, savupommit, polttopullot ja naulapommit käyttävät samoja paikkoja: mukaan mahtuu yhteensä %d, perkillä Isommat taskut %d. Loput ovat varastossa, muistikirjan sivulla Aseet.", [int(Rules.section("campaign")["throw_slot"]), int(Rules.section("campaign")["throw_slot"]) + 2]),
		Lang.f("Dynamiitti räjähtää %s vuoron kuluttua. Et tiedä tarkkaa hetkeä, joten mene kauas. Suojan takana vaurio puolittuu.", _span(Rules.weapon("tnt")["fuse_turns"])),
		Lang.t("Ansalanka räjähtää, kun vihollinen astuu siihen tai sen viereen."),
		Lang.f("Ruutitynnyri räjähtää, kun se hajoaa: halkaisija %d, %s vauriota, ja osa ruuduista syttyy palamaan.", [int(keg["blast_diameter"]), _span(keg["damage"])]),
		Lang.f("Polttopullon osuma tai tuleen jääminen sytyttää hahmon. Tulen läpi tai vierestä kulkeva syttyy %d %%:n todennäköisyydellä.", [_percent(Rules.section("burning")["ground"])]),
		Lang.f("Palava hahmo palaa vielä %d vuoroa tulesta poistuttuaan, %d-%d vauriota vuorossa, ja voi sytyttää ympäristönsä. Kaksi vuoroa peräkkäin jättää palovamman.", [int(Rules.section("burning")["person_turns"]), int(Rules.section("burning")["person_damage"][0]), int(Rules.section("burning")["person_damage"][1])]),
		Lang.t("Sammuta itsesi kierimällä maassa [B], 1 toiminto. Tulessa seisten se ei onnistu. Vesi ja sade sammuttavat heti."),
		Lang.t("Tuli leviää hitaasti puuta, heinää, kangasta ja lautalattioita pitkin. Se voi hypätä myös yhden maaruudun yli. Kivi ei pala."),
		Lang.t("Sade sammuttaa tulen vähitellen, mutta ei katon alta."),
		Lang.t("Viholliset ja toverit lähtevät palavasta paikasta ennen kuin jäävät loukkuun."),
	]


static func _collapse() -> Array:
	var c := Rules.section("combat")
	return [
		Lang.t("Katot, parvekkeet ja sillat lepäävät seinien ja tolppien varassa. Kun tuet tuhoutuvat, rakenne romahtaa."),
		Lang.f("Romahduksen alle jäävä saa %s vauriota. Päällä seisova putoaa ja saa %s vauriota kerrosta kohti.", [_span(c["debris_damage"]), _span(c["fall_damage"])]),
		Lang.t("Räjähteet, hakku ja norsupyssy kaatavat tukia nopeimmin."),
		Lang.f("Lehmällä on %d HP. Jos siihen osuu, koko lauma murtaa aidan ja ryntää poispäin ampujasta. Tielle jäävä saa %s vauriota. Laukaus ja räjähdys säikäyttävät lähellä olevat lehmät.", [int(Rules.section("props")["h"]["hp"]), _span(Rules.section("nature")["herd_damage"])]),
		Lang.t("Joissakin sivutehtävissä on 2-3 osaa. Vain viimeinen on varsinainen tehtävä, muut ovat matkaa sinne. HP ja tavarat säilyvät osasta toiseen. Osan jälkeen voit myös palata kaupunkiin."),
		Lang.t("Vedessä kahlaaminen vie yhden toiminnon ruutua kohti. Silta on nopeampi, ja järven keskellä on liian syvää. Vesi sammuttaa palavan hahmon."),
		Lang.t("Silta romahtaa räjähdyksestä, ja puusilta myös palaessaan. Jos ainoa reitti katkeaa, tehtävä epäonnistuu."),
		Lang.f("Korkean viljan läpi näkee vain %d ruutua, katolta sen yli. Vilja ei suojaa osumilta. Siinä kävely kuuluu %d ruudun päähän, hiipiminen ei. Tuli ja räjähdys hävittävät viljan.", [int(Rules.section("nature")["crop"]["see"]), int(Rules.section("nature")["crop"]["rustle"])]),
		Lang.t("Vesitornin voi kaataa rikkomalla sen. Vesi kaataa lähellä olevat maahan, vie heiltä yhden toiminnon ja sammuttaa tulet."),
	]


static func _alert() -> Array:
	var a := Rules.section("alert")
	return [
		Lang.f("Vihollinen huomaa sinut edestä %d ruudun päästä, takaa %d ruudun päästä ja yöllä %d ruudun päästä. Hälytetty tai etsivä vihollinen näkee joka suuntaan.", [int(a["sight"]), int(a["back_sight"]), int(a["night_sight"])]),
		Lang.t("Seinät ja korkeat suojat katkaisevat näkölinjan sinulta ja vihollisilta. Ikkunasta ja oviaukosta näkee läpi, ja kulman takaa voi kurkistaa. Liike pysähtyy, kun huomaat uuden vihollisen."),
		Lang.t("Jos vihollinen keskeyttää liikkeesi, saat kävellä loppumatkan ilman uutta toimintoa. Kävele se ennen muita tekoja."),
		Lang.f("Laukaus kuuluu %d ruutua, räjähdys %d ja lyönti %d.", [int(a["gunshot"]), int(a["explosion"]), int(Rules.section("melee")["noise"])]),
		Lang.f("Hälytys leviää %d ruudun päässä oleviin. Ruumis huomataan %d ruudun päästä, mutta voit raahata sen piiloon [U].", [int(a["spread"]), int(a["corpse_sight"])]),
		Lang.f("Kun kukaan ei ole huomannut sinua, saat %+d osumiin ja liikut pidemmälle.", int(a["surprise"])),
		Lang.t("Kun hyökkäät ennen kuin kukaan on huomannut sinua, yllätetyt viholliset eivät voi hyökätä ensimmäisellä vuorollaan. He juoksevat suojaan."),
		Lang.f("Oven avaaminen kuuluu %d ruudun päähän, hiipiessä %d.", [int(a["door"]), int(a["door_sneak"])]),
		Lang.t("Jos päätät vuorosi vihollisen viereen, hän huomaa sinut."),
		Lang.f("Perkillä Hiipijä voit hiipiä [V]. Liikut silloin ruudun vähemmän, mutta viholliset huomaavat sinut perkin joka tasolla ruutua lähempää, ja %d ruutua lähempää, kun kädessä on lähitaisteluase tai jousi.", int(Rules.section("abilities")["sneak_factor"])),
		Lang.t("Hiipiessä näet punaisella ruudut, joissa näkyvissä olevat viholliset huomaisivat sinut juuri nyt."),
		Lang.f("Vähintään %d pääkallon rosvoleirissä on hälytyskello. Kun joku huomaa sinut, hän voi juosta soittamaan sitä, ja silloin koko kenttä tietää sinusta. Voit pysäyttää juoksijan tai katkaista kellon narun.", int(a["bell_skulls"])),
	]


static func _night() -> Array:
	var a := Rules.section("alert")
	var out := [
		Lang.f("Klo %d-%d kaikki näkevät %d ruutua, mutta valaistuun ruutuun %d.", [int(a["night"][0]), int(a["night"][1]), int(a["night_sight"]), int(a["sight"])]),
		Lang.t("Lyhdyn voi ampua rikki. Silloin alue pimenee ja lyhdyn öljy syttyy palamaan."),
	]
	for id: String in Rules.section("weather"):
		if Rules.section("weather")[id] is Dictionary:
			out.append(Lang.f("%s: %s.", [Rules.section("weather")[id]["name"], Rules.section("weather")[id]["text"]]))
	return out


static func _foes() -> Array:
	return [
		Lang.t("Hiiren oikea nappi vihollisen päällä näyttää hänen aseensa, perkkinsä ja vammansa."),
		Lang.t("Rosvolla on revolveri ja haulikkorosvolla haulikko, joka on vaarallinen lähellä."),
		Lang.t("Vihollinen ampuu haulikolla korkean suojasi rikki, jos hän ei muuten osu sinuun."),
		Lang.t("Tarkka-ampujalla on poncho ja kivääri. Hän pysyy kaukana ja usein korkealla."),
		Lang.t("Dynamiittirosvolla on oranssi huivi. Hän heittää dynamiittia."),
		Lang.t("Puoskarilla on laukku. Hän parantaa muita rosvoja."),
		Lang.t("Norsunmetsästäjän ase on hidas, mutta sen osuma on tappava."),
		Lang.f("Vihollinen voi perääntyä, kun HP:ta on alle %d %%. Hän hoitaa haavansa ja palaa. Viimeiset %d vihollista eivät peräänny.", [_percent(Rules.section("ai")["retreat_below_hp"]), int(Rules.section("ai")["flight"]["least_foes"])]),
		Lang.t("Valkoista liinaa pitävä pakenee lopullisesti tai antautuu eikä enää hyökkää."),
	]


static func _health() -> Array:
	var injury := Rules.section("injury")
	var out := [
		Lang.f("Side parantaa %d HP ja maksaa toiminnon. Valitse side [6] ja klikkaa itseäsi tai vieressä olevaa toveria.", int(Rules.section("shop")["bandages"]["heal"])),
		Lang.f("Kahden hahmon pelissä vaihdat hahmoa napilla [Z] tai klikkaamalla toista hahmoa. Kun hahmon HP loppuu, hän jää maahan %d HP:lla ja vuotaa %d HP vuorossa. Nosto maksaa %d toimintoa ja %d sidettä tai lääkärinlaukun.", [int(Rules.section("partner")["downed_hp"]), Campaign.downed_bleed(), int(Rules.section("partner")["raise_actions"]), int(Rules.section("partner")["raise_bandages"])]),
		Lang.t("Kahden pelaajan pelissä [Space] antaa vuoron toiselle pelaajalle. Viholliset toimivat, kun molemmat ovat valmiita."),
		Lang.t("Verkkopelissä kumpikin ohjaa omaa hahmoaan. Kun toinen ratsastaa kartalla tai lähtee tehtävään, kaveri tulee mukaan. Tallennus on isännän koneella."),
		Lang.f("Saluunan huone antaa täydet HP:t. Heinissä nukkuminen on ilmaista ja antaa %d HP.", int(Rules.section("campaign")["rough_heal"])),
		Lang.f("Yksi vähintään %d vaurion osuma jättää vamman %d %%:n todennäköisyydellä.", [int(injury["threshold"]), _percent(injury["chance"])]),
		Lang.f("Vamma ei parane nukkumalla. Lääkäri parantaa sen hintaan %d $, ja lääkärinlaukulla voit hoitaa sen itse.", Campaign.doctor_price()),
		Lang.f("Vähintään %d vaurion osuma vartaloon vie raajan %d %%:n todennäköisyydellä, myös vihollisilta. Lääkäri tekee puisen raajan hintaan %d $. Ilman käsiä ei voi hyökätä.", [int(injury["limb_damage"]), _percent(injury["limb_chance"]), Campaign.limb_price()]),
		Lang.f("Levyhaarniskaa myydään joskus pimeässä kaupassa. Se vähentää %d kaikesta vauriosta ja hajoaa pysäytettyään %d. Korjaa se raudalla muistikirjan sivulla Valmistus.", [int(Rules.section("gear")["haarniska"]["effects"]["steel"]), int(Rules.section("supplies")["armour"])]),
	]
	for id: String in Rules.section("injuries"):
		out.append(Lang.f("%s: %s.", [Rules.section("injuries")[id]["name"], Rules.section("injuries")[id]["text"]]))
	return out


static func _missions() -> Array:
	var out := [
		Lang.t("Kun tavoite on tehty, voit kerätä saaliin ja painaa Palaa kaupunkiin. Jos vihollisia on vielä elossa, saat mukaan vain itse poimimasi saaliin."),
		Lang.f("Voit paeta [G] lähtöpaikalta tai vihellä hevosen [M] kerran taistelussa. Se saapuu %d vuorossa. Paetessa tehtävä epäonnistuu.", Campaign.horse_turns()),
		Lang.f("Joissakin tehtävissä on haaste. Sen täyttäminen antaa %d %% lisää palkkiota.", _percent(Rules.section("challenge")["bonus"])),
		Lang.t("Tehtävätyypit:"),
	]
	for id: String in Rules.section("objectives"):
		var goal: Dictionary = Rules.section("objectives")[id]
		if goal.get("special", false) or id == "boss":
			continue
		var text := Lang.t(goal["text"])
		out.append("- " + text + ".")
	return out


static func _experience() -> Array:
	var c := Rules.section("campaign")
	return [
		Lang.f("Onnistunut tehtävä antaa pääkallojen mukaan %s kokemusta. Uusi taso antaa yhden pisteen.", " / ".join(c["mission_xp"].map(func(n: float) -> String: return str(int(n))))),
		Lang.t("Pisteellä saat perkin puista Selviytyminen, Valmistus ja Sosiaalinen."),
		Lang.f("Tappopuun piste tulee joka %d. taposta.", int(c["kills_per_point"])),
		Lang.t("Perkin voi ottaa, kun siihen johtava perkki on otettu. Joissakin perkeissä on monta tasoa."),
		Lang.t("Valitse perkit tämän kirjan sivulta Perkit."),
	]


static func _town() -> Array:
	var days: Array = Rules.section("shop").values().map(func(item: Dictionary) -> int: return Campaign.travel_days(int(item["restock_days"])))
	return [
		Lang.t("Tallit: kartta, josta lähdet tehtäviin."),
		Lang.t("Kartalla aika kulkee koko ajan, ja [Space] pysäyttää sen. Tie on nopein, metsä ja vuoret hitaimmat, ja joen yli pääsee silloista ja kahlaamoista."),
		Lang.t("Haettu saalis tai pelastettu ihminen pitää viedä kaupunkiin ennen palkkiota. Rosvot voivat yrittää viedä sen matkalla."),
		Lang.f("Yksi taisteluvuoro kestää %d minuuttia. Uusia tehtäviä tulee %d päivän välein.", [int(Rules.section("missions")["turn_minutes"]), int(Rules.section("missions")["new_days"])]),
		Lang.t("Rosvot ajavat sinua takaa, mutta heikommat pakenevat. Ryhmät näkyvät vain läheltä, yöllä vielä lähempää. Kauppiailta saa tarvikkeita halvemmalla, ja seriffin miehet partioivat teillä."),
		Lang.f("Saluuna: huone yöksi (%d $) ja toverit. Nukkua voi kerran tehtävien välissä.", Campaign.rest_price()),
		Lang.t("Kauppa: räjähteet, savupommit, polttopullot, tarvikkeet ja varusteet."),
		Lang.t("Asekauppa ja aseseppä: osta, myy ja paranna aseita."),
		Lang.t("Lääkäri: parantaa vammat ja myy siteitä ja lääkärinlaukkuja."),
		Lang.t("Etsintäkuulutukset: vapaana olevat pomot ja heidän palkkionsa."),
		Lang.t("Farmi: tie kaupungin itäpäästä. Rakennettu huone auttaa koko seikkailun ajan."),
		Lang.t("Farmin huoneisiin tarvitaan lankkuja, nauloja, kiviä ja rautaa. Niitä saa tehtävistä ja kaupasta, ja ne viedään suoraan farmille."),
		Lang.t("Hautausmaa: kaatuneet hahmosi."),
		Lang.f("Asehyllyt vaihtuvat joka vuorokausi. Loppunut tarvike täydentyy %d-%d päivässä.", [days.min(), days.max()]),
		Lang.f("Myydessä saat %d %% hinnasta. Savupommista, polttopullosta ja lääkärinlaukusta saat vähemmän.", _percent(Rules.section("melee")["sell_part"])),
	]


static func _crafting() -> Array:
	var out := [
		Lang.t("Tarvikkeita saa kaatuneilta vihollisilta ja kaupasta. Valmista esineitä tämän kirjan sivulla Valmistus, kun olet kaupungissa."),
		Lang.t("Aseen taso I-III kertoo, montako parannusta aseessa on."),
		Lang.f("Vihollisen pudottama ase on rikki. Sitä voi käyttää vasta, kun aseseppä on korjannut sen hintaan %d %% aseen hinnasta. Rikkinäisestä saat myydessä %d %% hinnasta ja korjatusta lisäksi korjauksen hinnan.", [_percent(Rules.section("tiers")["repair_part"]), _percent(Rules.section("tiers")["broken_part"])]),
		Lang.f("Kaupoissa on tason II aseita vasta, kun olet voittanut vähintään %d pääkallon tehtävän. Tason III aseita on vain jenginjohtajilla ja joskus hahmosi tappajalla.", int(Rules.section("tiers")["shop_skulls"])),
		Lang.f("Aseseppä nostaa aseen tasolle I perkillä Asemuutokset ja tasolle II perkillä Mestariase. Yhden parannuksen voi arpoa uudelleen hintaan %d $.", Campaign.reroll_price()),
		Lang.t("Mitä voi valmistaa ja minkä perkin se vaatii:"),
	]
	for id: String in Rules.section("recipes"):
		var recipe: Dictionary = Rules.section("recipes")[id]
		var parts: Array = recipe["parts"].keys().map(func(part: String) -> String: return "%d %s" % [int(recipe["parts"][part]), Lang.t(Campaign.item_name(part)).to_lower()])
		out.append("- %s: %s (%s)" % [Lang.t(recipe["name"]), ", ".join(parts), Lang.t(Rules.section("perks")[recipe["perk"]]["name"])])
	return out


static func _pals() -> Array:
	return [
		Lang.t("Perkillä Toveri voit palkata saluunasta ihmisen, jonka olet pelastanut. Hän toimii itsenäisesti sinun vuorosi jälkeen."),
		Lang.f("Palkka maksetaan kerran: %d $ ja %d $ jokaisesta perkistä. Maine muuttaa hintaa.", [int(Rules.section("social")["pal_price"]), int(Rules.section("social")["pal_perk_price"])]),
		Lang.t("Pelastetut muuttavat kaupunkiin. Jos sinulla ei ole toveria, kartalla on aina ainakin yksi pelastustehtävä."),
		Lang.t("Toverit saavat kokemusta tehtävistä ja tappopuun pisteitä omista tapoistaan. Uudet perkit he valitsevat aseensa mukaan. Perkillä Koulutus valitset ne itse."),
		Lang.t("Kaupunkiin jäänyt toveri säilyttää perkkinsä ja palaa mukaan ilmaiseksi."),
		Lang.f("Toverit paranevat, kun nukut saluunan huoneessa, tai lääkärillä hintaan %d $.", Pals.treat_price()),
		Lang.t("Toverin kuolema on pysyvä."),
	]


static func _fame() -> Array:
	var fame := Rules.section("reputation")
	var level := Campaign.reputation()
	var trust := Campaign.trust()
	return [
		Lang.f("Maineesi: %s (%d). Toverien hinnat %+d %%, lääkärin hinnat %+d %%.", [level["name"], Campaign.number("reputation"), _percent(level["pals"]) - 100, _percent(level["doctor"]) - 100]),
		Lang.t("Luotettavuutesi: ei vielä tunneta.") if trust < 0.0 else Lang.f("Luotettavuutesi: %d %%. Tehtäviesi palkkiot %+d %%.", [_percent(trust), _percent(Campaign.trust_bonus())]),
		Lang.f("Maine kertoo, miten kohtelet muita: pakenevan säästäminen %+d, pakenevan tappaminen %d, liittolaisen tappaminen %d, pelastettu liittolainen %+d.", [int(fame["spare"]), int(fame["flee_kill"]), int(fame["ally_kill"]), int(fame["ally_saved"])]),
		Lang.t("Hyvä maine laskee hintoja. Huonolla maineella viholliset pakenevat herkemmin."),
		Lang.f("Luotettavuus on onnistuneiden tehtävien osuus. Se alkaa vaikuttaa palkkioihin %d tehtävän jälkeen.", int(Rules.section("trust")["needs"])),
	]


static func _gangs() -> Array:
	var n := Rules.section("nemesis")
	return [
		Lang.f("Kartalla on viisi jengiä. Tee jengin %d tehtävää, niin löydät leirin ja pääset sen johtajan luo. Peli on voitettu, kun kaikki viisi jenginjohtajaa ovat kuolleet.", Campaign.story_length()),
		Lang.t("Muut pomot ovat etsintäkuulutettuja. Heidän julisteensa ovat kaupungin taululla."),
		Lang.t("Vihollinen, joka tappaa hahmosi, vahvistuu pomoksi ja jää odottamaan myös seuraavaa hahmoasi. Löydät hänet kartalta."),
		Lang.t("Tappaja ottaa hahmosi aseet ja pitää ne. Jokaisesta uudesta taposta hän saa perkin ja vie uhrin lempiaseen varastoonsa. Jos uhrilla oli korkeamman tason ase, tappajan ase nousee samalle tasolle."),
		Lang.t("Kun tapat hänet, saat kaikki uhrien aseet ehjinä. Tappajan tekemät parannukset katoavat."),
		Lang.f("Pomon palkkio on %d $ ja vielä %d $ jokaisesta hänen tappamastaan hahmosta. Saat myös hänen aseensa.", [int(n["bounty"]), int(n["bounty_kill"])]),
		Lang.t("Haavoittunut etsintäkuulutettu pomo voi karata ja palata myöhemmin. Jenginjohtajat eivät karkaa."),
	]


static func _special() -> Array:
	var elite := Rules.section("elite")
	var train := Rules.section("train")
	return [
		Lang.t("Junassa kassakaappi on etupäässä, heti veturin takana. Reunan yli putoava jää pois kyydistä, myös sinä."),
		Lang.f("Tunneli kestää %s vuoroa. Katolla seisova putoaa junasta, maassa makaava ei. Tunnelissa näkee kuin yöllä.", _span(train["tunnel_turns"])),
		Lang.f("Vaunun kytkimen voi irrottaa [G]. Se maksaa %d toimintoa.", int(train["uncouple_actions"])),
		Lang.f("Eliittikentällä vihollisia on %d %% tavallisesta, mutta perkkejä on %d-kertaisesti ja hyökkäyksiä %d vuorossa. Palkkio +%d %%.", [_percent(elite["enemies"]), int(elite["perks"]), int(elite["attacks"]), _percent(elite["reward"])]),
	]


## Samat rivit kuin taistelun F1-ohjeessa.
static func _keys() -> Array:
	var out := []
	for part: Array in load("res://scripts/hud.gd").HELP:
		for group: Array in part:
			out.append("# " + Lang.t(group[0]))
			for row: Array in group[1]:
				if row.size() > 2 and not row[2]:
					continue   # vain harjoituskentällä
				out.append((Lang.t(row[0]) + ": " if row[0] != "" else "") + Lang.t(row[1]))
	return out
