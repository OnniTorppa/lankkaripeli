# Länkkäripeli

Vuoropohjainen taktiikkapeli PC:lle (combat kuten XCOM 2), voxel-grafiikka, tuhottava ympäristö. Yksinäisen pyssymiehen seikkailu.

## Työtapa
- Moottori: Godot 4.8 (vahvistettu), GDScript, gl_compatibility-renderöijä (käyttäjän koneessa Intel UHD).
- Etene vaiheittain, jokaisen vaiheen pitää olla pelattava. Pysähdy vaiheen jälkeen testausta varten.
- Pidä sääntöjen luvut yhdessä datatiedostossa, jotta niitä on helppo säätää.
- Jos `IDEAT.md` on olemassa, lue se ennen uutta vaihetta. Toteuta vain kohdan "Hyväksytyt" ideat, ja kerro käyttäjälle ristiriidoista tämän tiedoston kanssa.

## Vaiheet
1. Ruudukko, liikkuminen, vuorot, yksi vihollinen
2. Ampuminen, cover, aseet
3. Tuhottavat voxelit
4. Romahtaminen, putoaminen, korkeus
5. Satunnaiskentät (ensin bandit camp)
6. Kaupunki, kartta, tehtävät, kauppa, perkit

## Osuminen
- Osuu, kun d20 + 3 (perusbonus, vahvistettu) + muokkaimet >= 11.
- Half cover -5, full cover -10, headshot -2 ja disadvantage (valitaan erikseen, vahvistettu).
- Jokainen disadvantagen antava efekti lisää yhden d20:n heittoon, huonoin noppa jää voimaan (esim. headshot + rintavamma = 3 noppaa).
- Jokainen korkeuskerros kohdetta ylempänä +2, jokainen kerros ylöspäin ammuttaessa -1 (vahvistettu). Kerros = 2 ruutua.
- Korkealla seisominen kasvattaa aseen optimietäisyyttä +1 / kerros (vahvistettu). Haulikolla se kasvattaa myös kantamaa (oma oletus).
- Full coveriin ei tarkoituksella osu ilman sijoittumista, suojan tuhoamista tai perkkejä.
- Huti suojassa olevaan viholliseen: 50 % osuu suojaan.
- Pelaaja voi ampua suojaa suoraan.

## Suojat ja materiaalit
- HP: lankku 100, tukki 500, metalli 1500 (kassaholvit, vaatii TNT:tä tai koodin), kangas 10.
- Half = HP x 0,5, full = HP x 1. Kun HP nollautuu, suoja laskee yhden tason. Ylimääräinen vaurio jatkuu seuraavaan tasoon.
- Räjähdykset tekevät 10x vaurion kaikkeen coveriin ja materiaaliin.
- Gravitaatio: kaadettu puu antaa half coverin. Kun parvekkeen tuet tuhotaan, se romahtaa ja sillä olevat putoavat.

## Aseet (hahmolla 100 HP)
Standardicritti on 3x. Critti heitetään vain osumista eikä vaikuta osumiseen (vahvistettu; varmasti osuva critti kokeiltiin ja hylättiin). Se on mahdollinen vain, kun etäisyys on enintään 1,5 x aseen optimietäisyys (revolveri 9 ruutua, haulikko koko kantama).
- Revolveri: 6 laukausta, 25-40. Headshot 3x. Critti 10 %, stäkkää headshotin kanssa. Optimietäisyys 6 ruutua, sen yli -1 / ruutu.
- Haulikko: kaksipiippuinen, 40-60, molemmat piiput 80-110. 35 asteen kartio, 4 ruutua, monta kohdetta. Ei voi missata, ei headshotia. Critti 5 %, tuplana 10 %. Vaikuttaa kaikkeen kartiossa (vahvistettu): ensimmäinen esine linjalla ottaa täyden vaurion, takana olevat kuin olisivat sen suojassa (half päästää 25 %, full 0 %). Hahmot eivät suojaa toisiaan.
- TNT: heitto 5 ruutua, räjähdyksen halkaisija 3 ruutua, 80-140. Viive 1-4 vuoroa satunnaisesti, kunnes perkki antaa valita. Ei headshotia eikä crittiä. Jos kohde on suojan takana räjähdykseen nähden (suoja välissä), vaurio puolittuu (half ja full cover). Suoja lasketaan ennen kuin räjähdys tuhoaa sen.

## Vammat
60+ vauriota: 50 % vamma osumakohdan mukaan (päähän ei tule vammaa torso-osumasta ja päinvastoin, räjähdys voi tehdä minkä vain). "x2" = voi saada kahdesti. Parannus kylässä kalliilla.
- Käsi (x2): -2 hyökkäykseen
- Jalka: -1 liikettä (oma oletus, oli -2 kun perusliike oli 5)
- Vatsa: -30 max HP
- Rinta: disadvantage hyökkäyksiin
- Kämmen (x2): -25 % latausmäärä
- Kallo: -20 max HP, -1 hyökkäys, -20 % XP
- Silmä (x2): puolittaa aseiden optimietäisyyden, molemmat = 0

## Perkit (tarkennetaan myöhemmin)
- Tappopuu: aseiden käyttö, tarkkuus, slamfire
- XP-puu: max HP, liike, coverin käyttö
- Perkit lisäävät selviytyvyyttä. Panssarit suunnittelematta.

## Tekoäly
- Puolet: neutraalit, liittolaiset, pahikset (hyökkäävät pelaajan ja liittolaisten kimppuun).
- Tyypit: support (healerit), agro (perustaistelijat), sniper (korkeat paikat, pitkä range), boss (kestävä, puskee päälle, enemmän perkkejä ja parempia tavaroita).
- Kaikki hakevat coveria ja parasta osumapaikkaa.

## Pelilooppi
- Kaupunki: lepo, ostokset, tehtävät.
- Fast travel kartalla tehtäviin.
- Satunnaiskentät sijainnin mukaan (vuorilla lohkareita ja vähän puita, bandit campissa rakennuksia).
- Viholliset skaalautuvat tehtävän vaikeuden mukaan.
- Oletuksena ironman, lisäksi save anytime -tila.

## Demosta (avoimia, vahvista käyttäjältä)
Liike on 3 ruutua kaikilla hahmoilla (vahvistettu, aiemmin 5). Demon muut oletukset: 2 toimintoa vuorossa, 3 TNT:tä, viholliset eivät tähtää päähän.

## Tilanne
- Vaiheet 1-6 tehty. Testit: `tests/aja.ps1` (kaikki osat rinnakkain, alle minuutti).
- Vahvistettu: vino askel 1,5 ruutua, yhden esteen kulman saa oikaista.
- Omia oletuksia, vahvista käyttäjältä: pelaaja voi ampua 2 kertaa vuorossa ja rosvo kerran, lataus maksaa 1 toiminnon, varapanoksia on rajattomasti, kivi 1000 HP, rosvo huomaa TNT:n 50 % todennäköisyydellä, TNT:n viive lasketaan vihollisvuorojen lopussa, suoja auttaa 60 asteen sisällä.
- Vaihe 6: `main.tscn` = valikko, `town.tscn` = kaupunki, `battle.tscn` = taistelu. Seikkailun tila ja tallennus: `scripts/campaign.gd` (user://seikkailu.json). `Battle.mission` tyhjä = harjoitus.
- Kentät 60 x 54 ruutua (käyttäjä pyysi 5x, on 5,2x). Tyypit: bandit_camp, ghost_town, ranch, mine. Maastot: `scripts/biomes.gd`. Enintään 64 ruutua sivulla näkyvyyden avaimen takia.
- Suorituskyky: esteet jakavat mallit (prop.gd `_models`), maa piirretään varjostimella ja muuttuu voxeleiksi vain räjähdyksissä, etäisyydet ovat muistissa (`grid.routes_to`). Kutsu `grid.changed()`, kun esteet tai lattiat muuttuvat.
- Käyttäjän toiveet, toteutettu: asekuvat puolet pienempiä, tyhjän aseen voi valita.
- Omia oletuksia vaiheesta 6, vahvista käyttäjältä: viholliset eivät tiedä pelaajasta ennen kuin näkevät (12 ruutua) tai kuulevat laukauksen (14) tai räjähdyksen (22), hälytys leviää 7 ruutua, pelaaja liikkuu 2x kun kukaan ei ole huomannut, haavoittunut vihollinen palaa taisteluun 4 vuoron jälkeen, vammoja saavat myös viholliset, hinnat, palkkiot, perkit ja varusteet (rules.json).
- Perkkipuut: tappopuu ja selviytymispuu, 6 perkkiä kummassakin. Uuden perkin vaikutus lisätään rules.jsoniin ja luetaan `unit.stat("avain")`.
- Tehtävät: tapa kaikki, tapa pomo, tyhjennä kassakaappi (TNT tai koodi) ja palaa lähtöpaikalle.
- Puuttuu suunnitelmasta: neutraalit ja liittolaiset, healerit, pomon parempi saalis, tallennus kesken taistelun.
- Vahvistettu: 2 toimintoa vuorossa, iholla olevaan kohteeseen -2 (tarkkuutta käyttävät aseet), viholliset priorisoivat selviytymistä ja perääntyvät haavoittuneina (luvut rules.json kohdassa "ai").
- Ulkoasu (vahvistettu): villi länsi, ei neonia eikä juhlavaloja. Erosionista vain tapa, jolla hahmot, aseet ja rakennukset on koottu pienistä voxeleista. Omat mallit, ei kopioita. Este 12 voxelia / ruutu, hahmon voxeli 0,055.
- Valaistus seuraa kellonaikaa (rules.json "time"): päivä kirkas, ilta oranssi, yö tumma ja lyhdyt palavat. Vain ulkoasu.
- Kerrokset: ruutu on Vector3i(x, y, kerros). Kartan kerrokset on erotettu tyhjällä rivillä. H = tikkaat, K = tolppa, = on lattia. Näkyvyys lasketaan 3D:nä, lattia estää laukauksen.
- Tuet: lattia pysyy, jos sen alla on seinä, ikkuna tai tolppa, tai jos se on kahden kestävän kohdan välissä samalla suoralla (enintään 6 ruutua). Half-tasolle rikottu seinä ei kanna.
- Putoaminen 20-40 kerrottuna kerrosten määrällä. Yli yhden kerroksen hyppy satuttaa samoin, yhden kerroksen hyppy ei (vahvistettu). Satuttava hyppy päättää liikkeen, ja sitä tarjotaan vain ruutuihin, joihin ei pääse turvallisesti. Viholliset eivät tee sellaisia.
- Käyttöliittymä (vahvistettu): aseet näkyvät malleina ilman laatikoita, ammukset yksitellen. Hahmoilla on HP-palkit. Haulikko on selässä ja revolveri vyöllä, kun ne eivät ole kädessä.
- Kentät: `scripts/maps.gd`. Sama siemenluku antaa saman kentän. `Battle.map_kind` = tyyppi, "" = arvotaan, "test" = data/test_map.txt (vain testejä varten). Viholliset rules.json kohdassa "difficulty".
- Vaikeudella 1 on 2 rosvoa. Kolmella rosvolla botti voitti vain 3/14.
- Omia oletuksia vaiheesta 5: teltta on kangasta (10 HP) mutta antaa full coverin, kunnes se hajoaa. Nuotion ruutuun ei voi astua.
- Omia oletuksia vaiheesta 4, vahvista käyttäjältä: romahduksen alle jääminen 15-30, tikkaat ja hyppy alas 2 ruutua (hyppy ei satuta), tolppa 250 HP, TNT vaikuttaa vain omaan kerrokseensa, rosvo arvostaa korkeaa ampumapaikkaa.
- Ikkuna (kartalla I): half cover, siitä näkee ja voi ampua läpi, ei voi kävellä. Kartalla , = lautalattia.
- Oma oletus: haulikolla ammutaan oman viereisen puolikkaan suojan yli, ellei tähtää siihen tai heti sen taakse.
- Voxelit irtoavat samassa suhteessa kuin suojan HP laskee. Näkyvyys ja suoja lasketaan suojan tasosta, ei yksittäisistä rei'istä.
- Tavoite 60 fps käyttäjän Intel UHD:llä: ei MSAA:ta, valaistus kärjissä, yksi varjotaso. Mittaa: tests/fps.gd, fps_osat.gd, kesto.gd.
