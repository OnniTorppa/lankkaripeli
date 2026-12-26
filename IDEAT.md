# Ideat

Kehityssessio toteuttaa vain kohdan "Hyväksytyt" ideat. Kaikki alla olevat kuuluvat vaiheen 6 jatkoon. Merkintä "(oletus)" = ideointisession tarkennus, jota käyttäjä ei ole erikseen vahvistanut.

## Toteutuksen tila
Kehityssession ilmoituksen mukaan (26.12.2026).
- **Uusin tieto:** kohdat 1-38 on koodattu, lopputestit ovat vielä kesken. Alla olevat osakohtaiset merkinnät ovat vanhempia.
- **Osa 1 on pelissä, odottaa käyttäjän testausta:** kohdat 1, 2, 3, 4, 5, 6 (paitsi savupommi), 8 (paitsi loottiperkit), 11, 18, 19 ja kohdasta 25 XP, tasojen hinnat ja vihollisryhmien sijoittelu.
- **Osa 2 on pelissä, odottaa käyttäjän testausta:** kohdat 26, 27, 28 ja 31 sekä kohdasta 36 hautausmaa ja tilastot. Muistelu puuttuu.
  - Kehityssession oletukset: tier 0 -aseita saa aina kaupan asehyllyltä. Puukko poimitaan ilmaiseksi, kun ruudun läpi kulkee, ja kaatunut rosvo pudottaa puukkonsa. Norsupyssyn overwatch maksaa 1 toiminnon. Läpi meni osuu seuraavaan ilman uutta heittoa. Rosvo lyö puukolla, kun se kannattaa enemmän kuin laukaus. Harjoituksessa voi valita aseet ja kaikki tappopuun perkit.
  - Tekemättä: vihollisten perkit, vihollisen overwatch ja vihollisen norsupyssy.
  - Työn alla: nimi ja aseenkantolupa (37), testihahmo "Oma" (38) ja hautakirjoitukset (36). Sen jälkeen osat 3-6 ja bugien etsintä. Puukkojen parannukset (31) tarvitsevat tierit (29).
- **Osa 3:** vihollisten hp- ja hit-muokkaimien poisto (kohta 9) ja 1 pääkallon vihollisten vammat (kohta 25), yhdessä vihollisten perkkien kanssa.
- **Osa 4:** savupommi ja loottiperkit. Ne näkyvät puussa lukittuina.
- Kehityssession oletukset: varasto täydentyy vain voitetusta tehtävästä, ei paosta. Varastossa on myös 2 rautaa ja 1 alkoholi. Arpinen laskee myös ennen perkkiä parannetut vammat.

## Hyväksytyt

### 1. Vammaraja 40, todennäköisyys 35 %
- `injury.threshold` 60 -> 40, `injury.chance` 0,5 -> 0,35. Koskee kaikkia hahmoja kuten nytkin. Muuten vammasäännöt ennallaan.

### 2. Kaikki vanhat perkit poistetaan
- Käyttäjä: "unohda kaikki vanhat perkit". Kaikki 12 nykyistä perkkiä pois, myös tappopuusta. Älä käytä niitä uusien pohjana.
- Uusi tappopuu on kohdassa 28.
- Vanhat tallennukset: poista tuntemattomat perkit ja palauta niiden pisteet, koska `campaign.gd` hakee perkit tunnuksella ja kaatuisi puuttuvaan (oletus).

### 3. Selviytymispuun (Survival) runko
- XP-puita tulee kolme: Survival (tämä), Crafting ja Social. Niiden lisäksi on tappopuu.
- Alkuperkki: +20 max HP. Siitä kolme haaraa: HP (keskellä), käsityö (oikealla), suojautuminen (vasemmalla).
- Perkki vaatii haarassaan edeltävän perkin. Tämä korvaa nykyisen säännön (`can_learn`: taso n vaatii n - 1 perkkiä samasta puusta).

### 4. HP-haara
1. +20 max HP
2. +20 max HP (vaatii 1)
3. Max HP x1,25 (vaatii 2). Järjestys: (100 + perkit ja varusteet) x 1,25, sitten vammojen vähennykset (oletus). Ilman Arpista 200 HP.
- Sivuhaara perkistä 2: regeneraatio, 5 % max HP:sta oman vuoron alussa, mutta vain puoleen max HP:sta asti.
  - Sen jälkeen **Viimeinen hengähdys**: kerran taistelussa tappava osuma jättää 1 HP:n, mutta antaa varmasti vamman.
- Sivuhaara perkistä 1: **Arpinen**, jokainen parannettu vamma antaa pysyvästi +5 max HP, enintään +20. Lasketaan mukaan ennen x1,25:tä (oletus), joten kaikilla HP-perkeillä 225 HP.

### 5. Siteet ja kangas
- Kaupan side ja itse tehty side ovat sama esine: parantaa 35 HP, maksaa 1 toiminnon (kuten nyt).
- Itse tehty side vaatii 2 kangasta. Kaksi kangasta maksaa yhteensä noin puolet siteen hinnasta: side 25 $, kangas 6 $ kappale.
- Kauppiaan varasto: 2 sidettä ja 4 kangasta. Täydentyy vain tehtävän jälkeen, ei nukkumalla, koska ilmainen yö tallissa täyttäisi sen rajatta.

### 6. Suojautumishaara
1. **Suojassa** ollessasi vihollisten osumiin -1.
2. **Suojasta suojaan:** +1 ruutu liikettä, kun liike alkaa suojasta ja päättyy suojaan. Alkupään perkki.
3. **Maihinmeno:** maksaa 1 toiminnon. Maassa ei voi liikkua, nouseminen maksaa 1 toiminnon.
   - Suoja on yhtä tasoa parempi: avoin -> half, half -> full, full -> hyökkääjälle disadvantage (yksi d20 lisää).
   - Ei vaikuta viholliseen, joka on enintään 2 ruudun päässä, jos tavallinen suoja ei auta sitä vastaan.
   - Maasta ampuminen -2 osumiin. Ampuminen poistaa disadvantage-hyödyn seuraavaan omaan vuoroon asti.
4. **Suojan tuhoutuminen:** kun vihollinen tuhoaa pelaajan viereisen suojan, pelaaja saa 2 seuraavaksi vuorokseen +1 toiminnon ja +1 liikkeen.
   - Laukeaa vihollisten laukauksista ja vihollisten TNT:stä. Ei laukea pelaajan omista laukauksista tai TNT:stä.
   - Laukeaa, kun suojan taso laskee. Uusi laukeaminen aloittaa 2 vuoroa alusta eikä kasaannu (oletus).
   - Laukausten määrä vuorossa (`shots_per_turn` 2) ei kasva (oletus).
5. **Savupommi**, sivuhaara perkistä 2 (paikka oletus): avaa reseptin 1 kangas + 1 ruuti.
   - Räjähtää heti heitettäessä ja leviää samalla tavalla kuin TNT, mutta halkaisija on 5 ruutua (oletus: käyttäjä sanoi "viiteen ruutuun"; avoimella 21 ruutua, TNT 9).
   - Savu on harmitonta mutta estää näköyhteyden molempiin suuntiin, joten läpi ei voi ampua.
   - Heitto maksaa 1 toiminnon ja kantaa 5 ruutua kuten TNT (oletus).

### 7. Dynamiittirosvo (uusi vihollinen)
- 100 HP, enintään 3 dynamiittia taistelussa.
- Viive aikaisintaan 2 vuoroa, jotta pelaaja ehtii väistää: arvotaan 2-4 (oletus). Nykyisellä laskutavalla (viive vähenee vihollisvuorojen lopussa) 2 antaa pelaajalle yhden kokonaisen vuoron väistää.
- Muuten TNT:n nykyiset säännöt: heitto 5 ruutua, halkaisija 3, vaurio 80-140.
- Tekoälyn tarkoitus: ajaa liikkeelle pelaaja, joka makaa tai pysyy full coverissa.

### 8. Käsityöhaara
1. **Siteiden valmistus** (kohta 5).
2. Haara A: **+50 % loottia** ja sen yksi päivitys (kohta 25). Vaatii kentille kerättävää loottia (kangas, rauta, alkoholi), jota ei vielä ole.
3. Haara B: **Leikkaussarja**. Käyttö 2 toimintoa, parantaa yhden valitun vamman ja 20 % max HP:sta. Resepti: rautaa, side ja alkoholia.
4. Haaran B jatko, yksi perkki: siteet ja leikkaussarjat 1 tarvikkeen halvempia, ja parantavat esineet 25 % tehokkaampia (side 35 -> 44 HP, sarja 20 -> 25 % max HP:sta).

### 9. Tavallisten ihmisten HP on 100
- Koskee kaikkia tavallisia vihollisia, joten tarkka-ampuja 80 -> 100. Pomon HP: kohta 25.
- Vihollisten kovuus tulee vain asioista, jotka pelaajakin voi saavuttaa. Poista `difficulty`-kohdan "hp"- ja "hit"-muokkaimet.

### 10. Vihollisilla on satunnaisia perkkejä
- Uusi asetus pelin alussa: helppo, normaali tai vaikea. Se on eri asia kuin tehtävän pääkallot 1-5.
- Tavallinen vihollinen saa satunnaisesti perkkejä kummastakin puusta: helppo 0-2 + 0-2, normaali 1-4 + 1-4, vaikea 2-6 + 2-6 (selviytymispuu + tappopuu).
- Arvonta noudattaa perkkien esivaatimuksia. Vihollisten pitää hyötyä myös saamistaan perkeistä:
  - Pohjasääntö 1: valmistusperkki antaa viholliselle 50 % valmistettavista esineistä alaspäin pyöristettynä. Laskettu pelaajan enimmäismäärästä (oletus), esim. siteet 3 -> 1.
  - Pohjasääntö 2: palkolliset eivät voi ottaa Tuttavat-haaran perkkejä.
  - Tarkennukset ja perkkikohtaiset mukautukset: kohta 22.
- Vaikeustason XP-perkit arvotaan kaikista kolmesta XP-puusta yhteensä, ei jokaisesta erikseen.
- Tappopuu on kohdassa 28.
- Tehtävän pääkallot (kohta 18) rajaavat perkkien enimmäismäärän: raja koskee XP-perkkejä yhteensä ja tappoperkkejä yhteensä. Jos vaikeustason alaraja ylittää enimmäismäärän, käytä enimmäismäärää.

| Pääkallot | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| Helppo | 0 | 1 | 1 | 2 | 2 |
| Normaali | 0 | 1 | 2 | 3 | 4 |
| Vaikea | 2 | 3 | 4 | 5 | 6 |

### 11. Vihollisen tiedot oikealla napilla
- Oikea klikkaus viholliseen avaa tiedot: HP, perkit ja aseistus. Myös vammat (oletus).
- Oikea nappi peruu nyt valinnan (`battle.gd`, "cancel"). Muualla kuin vihollisen päällä se toimii ennallaan (oletus).

### 12. Rintalevy ja polttopullo kuuluvat Crafting-puuhun
- **Rintalevy:** 2 rautaa. Taistelun ensimmäinen vartalo-osuma tekee puolet vauriosta eikä anna vammaa, sitten levy hajoaa.
- **Polttopullo:** kangas ja alkoholi. Vaatii tulijärjestelmän, jonka luvut ovat kohdassa 23.
- Puu on kohdassa 23.

### 13. Savun kesto
- Savupommin (kohta 6) savu kestää 2 vuoroa.

### 14. Kotitekoisen TNT:n viive (Crafting-puu)
- Reseptin lisäksi perkki antaa pelaajan säätää viiveen itse. Valinta tehdään samalla tavalla kuin revolverin vartalo/pää-valinta.
- Viiveeseen tulee sattumaa: valittu arvo -1, 0 tai +1, yhtä todennäköisesti. Vähintään 1 (oletus).

### 15. Tuttavat-haara (Social-puu)
Korvaa ideointisession aiemman haaran.
1. **Toveri:** kaupungista voi palkata yhden toverin taistelemaan pelaajan puolella. Hän on kuin tavallinen vihollinen (100 HP, satunnaiset perkit), ja jokainen on uniikki. Perkit pysyvät niin kauan kuin hän elää. Varusteena on vain revolveri.
2. **Toinen ase:** toverille voi valita normaalin aseen, jota hän saa käyttää. Merkitse aseet normaaleiksi tai erikoisaseiksi, koska erikoisaseet (kohta 21) eivät kelpaa tähän.
3. **Koulutus:** kerran toveria kohti pelaaja saa muokata tämän perkit mielensä mukaan. Muutos on pysyvä. Perkkien määrä ei muutu (oletus).
4. **Seriffi:** pelaaja julistaa itsensä seriffiksi, saa palkata toisen toverin, ja toverien hinta puolittuu.

### 16. Legenda (Social-puun Pelottelu-haara)
- Vihollisella on -2 osumiin pelaajaa vastaan, kunnes juuri kyseinen vihollinen osuu pelaajaan. Lasketaan jokaiselle viholliselle erikseen.

### 17. Tarina ja seikkailun kulku
- Pelaaja selviytyy ja kostaa viidelle gangsterille, jotka polttivat hänen farminsa ja tappoivat hänen kultakalansa.
- Jokainen gangsteri johtaa omaa jengiään, ja jengit ovat jakautuneet maailmankartalle. Kaikki pomot ovat yhtä pahoja.
- Pomon leirin löytäminen vaatii useita tehtäviä. Sen jälkeen pelaaja pääsee jengin ja pomon kimppuun.
- Tavoite: nopein läpipeluu on noin 45 tehtävää + 5 pomotaistelua (käyttäjän esimerkkiluku).
- XP:tä saa vain suoritetuista tehtävistä. Muista tappeluista saa vain loottia ja tappoja, joten `kill_xp` -> 0 eikä paosta saa XP:tä.
- Nopeimmassa läpipeluussa XP-puista aukeaa 30-40 %. Lisää XP:tä saa sivutehtävistä.

### 18. Vaikeus pääkalloina 1-5
- Jokaisella tehtävällä on 1-5 pääkalloa. Vihollisia on 1 x - 2 x pääkallojen määrä (esim. 3 kalloa = 3-6). Korvaa `difficulty`-kohdan vihollislistat ja voittojen mukaan nousevan vaikeuden.
- XP määräytyy pääkallojen mukaan, vain suoritetusta tehtävästä.
- Pomotaistelu on aina 5 pääkalloa. Tarinatehtävien vaikeus nousee tasaisesti, mitä lähemmäs pomoa päästään, ja vain pomotaistelu on 5 pääkalloa.
- Viiden pomon tehtäväsarjat etenevät rinnakkain, ja pelaaja voi vaihtaa sarjaa milloin tahansa. Ihannetilanteessa pelaaja kehittyy usean sarjan ja sivutehtävien kautta ja päihittää lopuksi pomot peräkkäin haluamassaan järjestyksessä.
- Pelaaja arvioi itse, milloin on valmis. Pomot eivät vahvistu voitettujen pomojen mukaan.

### 19. Tappopuun pisteet tulevat tapoista
- 1 piste 12 taposta. XP-puiden pisteet tulevat XP:stä. Pisteet ovat erilliset.

### 20. Tehtävätyypit
Nykyisten (tapa kaikki, pomo, kassakaappi) lisäksi:
- Vankien pelastus, vankkureiden ryöstö, tarvikkeiden hävittäminen, kohteen kaappaus, aarteen etsintä, auttaminen faktioiden taistelussa (farmarit vastaan rosvot, sheriffi vastaan pankkirosvot), pankkiryöstö, arvokkaan tiedon varastaminen, viestin turvallinen kuljetus, talon poltto, hevosen ryöstö, kärryn suojelu, pankin suojelu, henkilön suojelu.
- Ryhmittely toteutusta varten (oletus): hae ja palaa / tuhoa / puolusta / saata tai kuljeta / faktiotaistelu. Tee ensin "hae ja palaa", koska kassakaappitehtävä toimii jo niin.

### 21. Aseiden parannukset ja pomojen erikoisaseet
- Aseilla voi olla parannuksia, joiden arvot arvotaan jokaiselle aseelle erikseen (esim. yhdellä +10 % vauriota, toisella +20 %).
- Käyttäjän nimeämät: lisää vauriota, tarkkuutta, etäisyyttä ja luoteja. Koko lista vaihteluväleineen on kohdassa 30.
- Pomoilla on omat erikoisaseensa.
- Toverille (kohta 15) voi antaa vain normaalin aseen, eli aseen ilman parannuksia (oletus).

### 22. Perkkien mukautukset vihollisille
Koskee myös tovereita. Toimivat sellaisinaan: kaikki +HP-perkit, regeneraatio, Viimeinen hengähdys, Suojassa, Suojasta suojaan, Suojan tuhoutuminen (laukeaa pelaajan tuhoamasta suojasta), Asemuutokset, Mestariase, Vahvistettu levy, Heittokoukku, Kaksintaistelu ja Legenda.

Pohjasääntöjen tarkennukset:
- Pohjasääntö 1: vähintään 1 esine. Muuten leikkaussarja ja rintalevy (enintään 1) pyöristyisivät nollaan.
- Pohjasääntö 2 koskee myös tavallisia vihollisia, koska pääkallot määräävät vihollisten määrän. Pomon toverit ovat hänen jenginsä.
- Pohjasääntö 3: perkkiä ei arvota, jos vihollisen ase ei voi käyttää sitä (esim. Täyteisluoti vaatii haulikon).
- Pohjasääntö 4: käyttämättä jääneet esineet voi kerätä kaatuneelta viholliselta.

Esineet pohjasäännöllä 1 (pelaajan enimmäismäärä -> vihollinen): siteet 3 -> 1, leikkaussarja 1 -> 1, savupommi 2 -> 1, TNT 5 -> 2, polttopullo 2 -> 1, naulapommi 2 -> 1, läpäisevät luodit 6 -> 3, täyteisluodit 4 -> 2, rintalevy 1 -> 1.

Survival:
- **Arpinen:** vihollisella on valmiiksi 1-4 arpea, +5 max HP kustakin.
- **+50 % loottia:** pohjasäännön 1 osuus nousee 50 %:sta 75 %:iin (siteet 3 -> 2, TNT 5 -> 3, läpäisevät 6 -> 4).
- **Halvemmat ja 25 % tehokkaammat:** tehokkuus toimii sellaisenaan, alennuksen tilalla +1 side.
- **Maihinmeno:** toimii, mutta enintään 2 vuoroa peräkkäin, ettei taistelu jumiudu full coverissa makaavaan rosvoon.
- **Savupommi:** vihollinen heittää sen perääntyessään.

Crafting:
- **Työpaja:** vihollinen aloittaa yhdellä satunnaisella valmistetulla esineellä.
- **Kotitekoinen TNT ja naulapommi:** vihollinen valitsee aina viiveen 3, joka on sattuman kanssa 2-4. Pelaaja ehtii aina väistää.
- **Ansalanka:** 1 valmiiksi viritetty lanka ryhmän lähellä. Pelaaja huomaa sen 4 ruudun päästä, ja liike pysähtyy silloin.
- **Isommat taskut:** +1 lasketaan ennen puolitusta (siteet 4 -> 2).

Social:
- **Maine:** hälytys leviää hänestä 10 ruutua, normaalisti 7.
- **Tinkijä:** aloittaa yhdellä kaupasta ostetulla siteellä.
- **Kanta-asiakas:** kaupasta ostettuja siteitä on kaksi.
- **Pimeä kauppa:** aseessa on yksi satunnainen parannus, ja aseen voi kerätä.
- **Palkkionmetsästäjä:** +1 osumiin pelaajaa vastaan, koska pelaajasta on luvattu palkkio.
- **Paha maine:** hänen ryhmänsä perääntyy vasta 30 %:n HP:ssä, normaalisti 45 %.
- **Kädet ylös!:** kerran taistelussa alle 30 % HP:n pelaaja tai toveri 6 ruudun sisällä menettää 1 toiminnon seuraavalta vuoroltaan. Ei pakota antautumaan.

### 23. Crafting-puu (13 perkkiä)
- Perkit ja rakenne ovat käyttäjän hyväksymiä. Tarkat luvut, joita käyttäjä ei ole itse antanut, ovat ideointisession oletuksia, joten pidä ne rules.jsonissa helposti säädettävinä.
Periaate: Survivalin käsityöhaara parantaa, Crafting tekee aseita ja varusteita.
- Alku: **Työpaja**, kaatuneiden vihollisten aseista saa rautaa.
- **Räjähteet:** Kotitekoinen TNT (2 ruutia + 1 kangas, viive kohdasta 14) -> Polttopullo -> Naulapommi (TNT + rauta, halkaisija 5, 50-80 vauriota, ei 10x vauriota materiaaleihin). Sivuhaara TNT:stä: Ansalanka (TNT räjähtää, kun joku astuu lankaan).
- **Aseseppä:** Asemuutokset (oman aseen voi nostaa tier I:ksi, kohta 29, ja haulikon voi sahata Sahatuksi haulikoksi, joka vapauttaa kahden käden paikan, kohta 26) -> Läpäisevät luodit (rauta + ruuti, 6 kpl, half cover -5 -> -2) -> Täyteisluoti (haulikko ampuu yhden kohteen, 8 ruutua, 60-80, heitetään osuminen). Sivuhaara asemuutoksista: Mestariase (oman aseen voi nostaa tier II:ksi, kohta 29). Käyttäjä vaihtoi täyteisluodin ja mestariaseen paikat.
- **Varusteet:** Rintalevy -> Vahvistettu levy (kestää kaksi osumaa). Sivuhaarat: Heittokoukku (1 toiminto, nousu ylempään kerrokseen 3 ruudun päästä), Isommat taskut (+1 jokaisen tarvikkeen enimmäismäärään).
- Polttopullon tuli: halkaisija 3, 15-25 vauriota vuorossa, 2 vuoroa, polttaa myös puisia suojia.

### 24. Social-puu (13 perkkiä)
- Perkit ja rakenne ovat käyttäjän hyväksymiä. Tarkat luvut, joita käyttäjä ei ole itse antanut, ovat ideointisession oletuksia, joten pidä ne rules.jsonissa helposti säädettävinä.
- Alku: **Maine**, tehtävien palkkiot +10 %.
- **Kaupankäynti:** Tinkijä (hinnat -20 %) -> Kanta-asiakas (varasto kaksinkertainen) -> Pimeä kauppa (harvinaisia varusteita). Sivuhaara: Palkkionmetsästäjä (pomotehtävien palkkio +50 %).
- **Pelottelu:** Paha maine (viholliset perääntyvät 55 %:n HP:ssä, nyt 45 %) -> Kädet ylös! (1 toiminto, enintään 6 ruudun päässä oleva alle 30 % HP:n vihollinen antautuu: lasketaan tapoksi ja antaa 15 $) -> Kaksintaistelu (kerran taistelussa: valittu vihollinen ja pelaaja menettävät suojan hyödyt toisiaan vastaan 1 vuoroksi). Sivuhaara: Legenda (kohta 16).
- **Tuttavat:** kohta 15.

### 25. Luvut ja säännöt XP-puille ja seikkailulle
- **XP:** 40 pääkalloa kohti (nykyinen `mission_xp`). Taso n maksaa 150 + 30 x n XP. Nopein läpipeluu (145 pääkalloa) antaa 5800 XP eli 14 perkkiä 43:sta (33 %), ja noin 18 tappopuun pistettä.
- **Pomon tehtäväsarja:** 1, 1, 2, 2, 3, 3, 4, 4, 4 ja pomo 5 pääkalloa (oletus).
- **Toveri:** 200 $ + 25 $ perkiltä, kertamaksu (seriffinä puolet). Tarjolla 3 ehdokasta, jotka vaihtuvat tehtävän jälkeen. Perkit arvotaan aina normaalin luvuilla (1-4 + 1-4). Kuolema on pysyvä. Toveri saa vammoja ja hoitoa kuten pelaaja (oletus).
- **Toveria ohjaa tekoäly**, ei pelaaja (käyttäjän päätös tasapainon vuoksi).
  - Oletuksia: käyttää vihollisten tekoälyä, mutta seuraa pelaajaa, kun vihollisia ei näy. Ei aloita taistelua ennen kuin pelaaja on huomattu tai ampunut. Väistää aina näkemänsä TNT:n. Ei ammu haulikolla, jos pelaaja on kartiossa, eikä heitä räjähteitä, jos pelaaja on räjähdysalueella.
- **Materiaalit:** ruuti 10 $, rauta 15 $, alkoholi 20 $, kangas 6 $.
- **Leikkaussarja:** 2 rautaa + 1 side + 1 alkoholi.
- **Mukana enintään:** 3 sidettä, 1 leikkaussarja, 2 savupommia. Valmistus vain kaupungissa.
- **Loottiperkki:** yksi päivitys, eli kaksi perkkiä: +50 % ja päivitettynä +100 % (oletus). Survivalissa on siksi 17 perkkiä ja XP-puissa yhteensä 43. Vihollisella päivitys nostaa esineiden osuuden 75 %:sta 100 %:iin (oletus).
- **Dynamiittirosvo:** 2 pääkallosta alkaen. 2-3 pääkallossa enintään yksi, 4-5 pääkallossa enintään kaksi. Kaksi on 4 pääkallossa epätodennäköistä ja 5 pääkallossa todennäköisempää.

| Pääkallot | ei yhtään | yksi | kaksi |
|---|---|---|---|
| 2 | 70 % | 30 % | - |
| 3 | 60 % | 40 % | - |
| 4 | 45 % | 40 % | 15 % |
| 5 | 25 % | 40 % | 35 % |

  - Todennäköisyydet ovat oletuksia. Dynamiittirosvo korvaa tavallisen vihollisen, ei tule lisäksi.
  - Ase on revolveri. Ei heitä, jos toinen rosvo on räjähdysalueella (oletus).
- **Pomo:** 180 HP -> 100 HP ja kaikki HP-haaran perkit paitsi Arpinen (= 200 HP, regeneraatio ja Viimeinen hengähdys).
- **1 pääkallon tehtävät:** jokaisella vihollisella on yksi satunnainen vamma.
- **Sijoittelu:** viholliset ovat 2-3 hengen ryhmissä. Ryhmien väli on yli 7 ruutua, koska hälytys leviää 7 ruutua.

### 26. Uudet aseet (käyttäjän luvut)
- **Lähitaistelun osuma riippuu nykyisestä HP:stä**, joka kuvaa hahmon fyysistä suorituskykyä. Kantama 1 ruutu.

| HP | 0-25 | 26-45 | 46-70 | 71-100 | 101-125 | yli 125 |
|---|---|---|---|---|---|---|
| Heittoon | -5 | -2 | +2 | +5 | +7 | +10 |

- Lähitaisteluun ei lasketa perusbonusta +3. Osumat ilman muita muokkaimia: 25 / 40 / 60 / 75 / 85 / 100 %. Yli 125 HP on siis varma osuma, mutta hakun ja macheten vähennykset vaikuttavat silti.
- Suoja ei auta lähitaistelussa, mutta seinän läpi ei voi lyödä. Iholla olevan kohteen -2 ei koske lähitaistelua (oletus).
- Lähitaistelun ääni kuuluu 3 ruutua (laukaus 14).
- **Puukko:** kaikkien hahmojen vakioase. 20-35, critti 10 %. Erikoisuus: heitto, joka noudattaa lähitaistelun osumasääntöä ja nostaa critin 10 %:sta 40 %:iin. Heiton kantama on 4 ruutua, ja suoja vaikuttaa siihen normaalisti. Heitetty puukko on poissa, kunnes sen poimii. Mukana enintään 3, Isommat taskut -perkillä 5.
  - Pelaaja aloittaa yhdellä puukolla. Jokainen puukko on oma yksilönsä, jolla on oma tier ja omat parannukset (kohta 29), joten mukana voi olla erilaisia puukkoja eri tilanteisiin. Tallenna puukot listana, ei lukumääränä.
  - Pelaaja valitsee, mikä puukko on kädessä. Vaihto ei maksa toimintoa (oletus).
- **Nyrkit:** käytössä, kun puukot on heitetty. 10-15, critti 10 %. Erikoisuus: potku, normaali vaurio ja kohde siirtyy 2 ruutua taaksepäin, myös alas reunalta. Potku on aina käytettävissä, vaikka puukko olisi kädessä.
- **Hakku:** 45-60, critti 5 %, aina -2 osumiin. Erikoisuus: 5x vaurio rakennuksiin, mutta ei tehoa metalliin.
- **Kirves:** 40-55, critti 10 %. Erikoisuus: isku kolmeen vierekkäiseen ruutuun, ei voi critata.
- **Machete:** 35-45, critti 10 %. Erikoisuus: kaksi iskua yhdellä toiminnolla, kumpikin -7 osumiin.
- **Jousi:** samat luvut kuin revolverilla, mutta optimietäisyys 1 pienempi (5) eikä nuolista kuulu ääntä. Enintään 1 laukaus vuorossa.
- **Kivääri** pelaajalle: 40-55, optimietäisyys 4-8 ruutua. Lipas 4. Alle 4 ruudun päässä -1 / ruutu kuten yli 8 ruudun päässä. Pelissä on jo vihollisten kivääri (30-45, optimi 11, lipas 5), joka korvataan tällä.
- **Pistooli:** 15-30, critti 10 %, +2 osumiin (myös päälaukauksiin), lipas 11. Ampuu aina yhden laukauksen kerrallaan. Aseen tarkoitus on tarkka päähän ampuminen ja iso lipas.
- **Sahattu haulikko:** vaurio 5 pienempi kuin haulikolla (35-55, molemmat piiput 75-105), kartio 90 astetta, kantama 3 ruutua. Muuten kuin haulikko.
- **Norsupyssy:** kuin käsimörssäri. 80-120, lipas 1, optimietäisyys 8. Ampuminen maksaa 2 toimintoa, lataus 1. Vain 1 laukaus vuorossa, eikä mikään perkki voi muuttaa sitä. Käyttää samoja perkkejä kuin kivääri.
  - Ei crittiä eikä headshotia. 3x vaurio suojiin ja rakennuksiin, ei metalliin.
  - Vihollisella vain pomolla tai 4-5 pääkallossa. Vihollinen tähtää näkyvästi yhden vuoron ennen laukausta, koska osuma tappaa 100 HP:n hahmon 51 %:ssa tapauksista.

### 27. Aseluokat ja mukana kannettavat aseet
- Hahmolla on yksi yhden käden ampuma-ase, yksi kahden käden ampuma-ase ja yksi lähitaisteluase. Puukot ovat aina mukana niiden lisäksi (oletus).

| Ase | Luokka | Perkkiperhe |
|---|---|---|
| Revolveri | yhden käden | pistoolit |
| Pistooli | yhden käden | pistoolit |
| Sahattu haulikko | yhden käden | haulikot |
| Haulikko | kahden käden | haulikot |
| Kivääri | kahden käden | kiväärit |
| Norsupyssy | kahden käden | kiväärit |
| Jousi | kahden käden | kiväärit |
| Puukko, nyrkit | lähitaistelu, aina mukana | lähitaistelu |
| Machete, kirves, hakku | lähitaistelu | lähitaistelu |

- TNT, savupommi, polttopullo ja naulapommi ovat heitettäviä eivätkä vie asepaikkaa.

### 28. Tappopuu
Viisi osiota: yleinen asetaito ja neljä haaraa perkkiperheiden mukaan (kohta 27). Jokainen taso maksaa yhden pisteen. Monitasoisesta perkistä voi jatkaa eteenpäin ensimmäisen tason jälkeen.

**Yleinen asetaito**
1. +1 osumiin, 3 tasoa.
   - Sivuhaara: **Overwatch**. Maksaa 1 toiminnon ja päättää vuoron. Sulkee 60 asteen alueen, jonka pituus on aseen optimietäisyys. Alueelle tulevaa tai sen sisällä liikkuvaa vihollista ammutaan, jokaista enintään kerran kierroksessa, kunnes lipas on tyhjä. Laukaukset -2 osumiin ja vain vartaloon. Jousi ja norsupyssy ampuvat vain kerran. Vihollisen overwatch-alue näkyy pelaajalle.
2. +5 % vauriota, 3 tasoa.
3. Haarautuu neljään aseperkkiin, jotka ovat haarojen ensimmäiset perkit.

**Pistoolihaara (yhden käden aseet, myös sahattu haulikko)**
1. **Kaksi asetta:** toinen yhden käden ase. Pelaaja valitsee, ampuvatko aseet yhtä aikaa vai erikseen. Yhtä aikaa: yksi toiminto, kumpikin -4 osumiin (oletus). Myös päälaukaukset ovat sallittuja yhtä aikaa ammuttaessa. Kaksipiippuiset ampuvat aina erikseen, joten toinen antaa niille vain kaksinkertaiset panokset.
2. +5 % crittiin, 3 tasoa.
3. +1 osumiin vain päälaukauksissa, 5 tasoa.
4. **Seuraava!:** tapon jälkeen yksi ilmainen tavallinen laukaus yhden käden aseella, kerran vuorossa.
5. Kaksi vaihtoehtoa:
   - **Fanhammer**, vain revolveri: kolme laukausta yhdellä toiminnolla, optimietäisyys puolittuu ylöspäin pyöristettynä (6 -> 3), osumiin 0 / -2 / -4. Vain vartaloon, ei päälaukauksia. Ei muita käyttörajoja, koska tarkkuusvähennys riittää tasapainoksi (käyttäjän päätös). Käyttää yhtä revolveria kerrallaan (oletus).
   - **Pistoolin päälaukaus**, vain pistooli: 5x vaurio päähän, normaalisti 3x.

**Haulikkohaara**
1. Kantama +1, ja suojat pysäyttävät vähemmän: half 75 % -> 50 %, full 100 % -> 75 %.
2. +5 % vauriota, 3 tasoa.
3. **Työntö:** osuma enintään 2 ruudun päästä siirtää kohdetta 1 ruudun, toisella tasolla 2 ruutua. Voi pudottaa reunalta.
4. **Slamfire:** haulikon laukauksen jälkeen seuraava haulikon laukaus ei maksa toimintoa, kerran vuorossa.
5. **Järkytys** (haulikko: molempien piippujen osuma vie kohteelta 1 toiminnon) tai **Juoksuammunta** (sahattu haulikko: liike ja yksi laukaus samalla toiminnolla, kerran vuorossa).

**Kiväärihaara**
1. +2 optimietäisyyttä. Kerran vuorossa tähdätyssä laukauksessa ei ole disadvantagea, vain -2.
2. +1 optimietäisyyttä, 2 tasoa.
3. Kivääri tekee 10 % enemmän vauriota, ja sen osumat antavat vamman 75 %:n todennäköisyydellä (normaalisti 35 %, vammaraja 40 pätee yhä). Sama koskee vihollisia.
4. **Vakaa käsi:** +1 osumiin, jos ei ole liikkunut tässä vuorossa, 3 tasoa.
5. **Läpi meni:** luoti jatkaa kohteen läpi seuraavaan samalla linjalla puolella vauriolla.
6. Yksi kolmesta: **Väijyjä** (kivääri: overwatch ilman -2:ta, ja osuma pysäyttää kohteen liikkeen), **Sirpalekuula** (norsupyssy: viereiset ruudut saavat 50 % vauriosta) tai **Hiljainen kuolema** (jousi: 2x vaurio kohteeseen, joka ei ole huomannut ampujaa).

**Lähitaisteluhaara**
1. **Parry:** molemmat heittävät. Jos torjujan tulos on korkeampi, isku torjutaan ja hän saa ilmaisen kostoiskun. Jos hyökkääjän tulos on korkeampi, hän osuu ja tekee +10 vauriota. Tasatulos torjuu ilman kostoa. Kostoisku heitetään normaalisti, eikä sitä voi torjua. Pelaaja voi kytkeä parryn pois.
2. +1 osumiin lähitaistelussa, 3 tasoa.
3. +5 % crittiin lähitaistelussa, 3 tasoa.
4. **Rynnäkkö:** +2 ruutua liikettä, kun liike päättyy vihollisen viereen.
5. Yksi kolmesta: **Puukkosade** (kaksi puukon heittoa yhdellä toiminnolla), **Murskaus** (kirves ja hakku: vamma 75 %) tai **Verenvuoto** (machete: 5 vauriota vuorossa 3 vuoroa).

Vihollisille ei arvota perkkejä, jotka koskevat vain päälaukauksia, koska ne eivät tähtää päähän (oletus).

### 29. Asetierit ja kaupan aseet
- Aseen tier määrää kehitysslottien määrän. Yhdessä slotissa on yksi parannus.

| Tier | Slotteja | Hinta | Mistä |
|---|---|---|---|
| 0 (normaali) | 0 | x1 | kauppa, viholliset |
| I | 1 | x2 | kauppa satunnaisesti |
| II | 2 | x3 | kauppa satunnaisesti |
| III | 3 | ei myynnissä | vain pomoilla |

- Kaupan sisältö arvotaan uudelleen jokaisen tehtävän jälkeen.
- Toveri (kohta 15) voi käyttää vain tier 0 -asetta.
- Slotit ovat valmiiksi täytettyjä: ase tulee arvottujen parannusten kanssa.
- **Asekauppa** on erillinen kauppa kaupungissa. Siinä on 3 satunnaista ampuma-asetta ja 3 satunnaista lähitaisteluasetta. Myös puukot kuuluvat arvontaan. Lisäksi tier 0 -puukkoja voi ostaa aina (oletus: ei vie arvottua paikkaa).
- **Rerollaus:** asekaupassa voi arpoa aseen yhden bonuksen uudelleen hintaan 75 $. Sekä parannus että sen arvo arvotaan kaikista kyseiselle aseelle mahdollisista parannuksista. Pelaaja valitsee vain, mikä slotti arvotaan (oletus). Sama parannus voi olla aseessa vain kerran (oletus).
- **Tierin nosto:** oman aseen tieriä voi nostaa asekaupassa yhden kerrallaan. Hinta on puolet siitä, mitä uuden tierin samanlainen ase maksaisi (esim. kivääri 0 -> I 200 $, I -> II 300 $). Vaatii Crafting-puun perkin: Asemuutokset tier I:een, Mestariase tier II:een. Vanhat parannukset säilyvät, ja uuteen slottiin arvotaan parannus (oletus). Tier III:een ei voi nostaa.
- Parannusten lista, hinnat ja todennäköisyydet: kohta 30. Puukot: kohta 31.

### 30. Aseiden parannuslista ja hinnat
Arvo arvotaan väliltä tasaisesti jokaiselle aseelle. Aseessa voi olla sama parannus vain kerran, ja vain sille sopivia parannuksia arvotaan.

| Parannus | Vaihteluväli | Sopii aseisiin |
|---|---|---|
| Kova lataus / Teroitettu | +10-25 % vauriota | kaikki |
| Tarkka | +1-2 osumiin | kaikki paitsi haulikot |
| Pitkä piippu | +1-3 optimietäisyyteen (haulikko +1, myös kantama) | ampuma-aseet paitsi sahattu haulikko |
| Iso lipas | revolveri ja kivääri +1-2, pistooli +2-4 | revolveri, kivääri, pistooli |
| Herkkä | +3-8 % crittiin | kaikki paitsi norsupyssy |
| Suojanmurtaja | +50-150 % vauriota suojiin ja rakennuksiin | kaikki paitsi puukko |
| Teräsluodit | half coverin haitta 1-2 pienempi | ampuma-aseet paitsi haulikot |
| Julma | vamman todennäköisyys +10-25 prosenttiyksikköä | kaikki paitsi puukko |
| Nopea lataus | 1-3 ilmaista latausta taistelussa | ampuma-aseet paitsi jousi |
| Leveä suu | kartio +5-15 astetta | haulikot |
| Tasapainoinen | erikoisiskun tai aseen oma osumavähennys 1-3 pienempi | machete, hakku |

Säännöt:
- Prosenttilisät lasketaan yhteen perkkien kanssa, ei kerrota keskenään (esim. perkit +15 % ja ase +25 % = +40 %).
- Pomon tier III -aseessa on lisäksi oma erikoisominaisuus.
- Vihollisella on tier I -ase: 1 pääkallo 0 %, 2 5 %, 3 10 %, 4 15 %, 5 20 %. Kaatuneen aseen voi kerätä.
- Asekaupan jokaisen aseen tier arvotaan: 0 70 %, I 25 %, II 5 %. Aarretehtävästä saa aina tier II -aseen.
- Tier 0 -hinnat: revolveri 100 $, haulikko 150 $, puukko 40 $, machete 60 $, kirves 80 $, hakku 80 $, jousi 100 $, sahattu haulikko 120 $, pistooli 150 $, kivääri 200 $, norsupyssy 300 $. Myydessä saa kolmasosan.
- Poista kaupan Tähtäinkiikari ja Hiottu piippu, koska parannukset tekevät saman.

### 31. Puukkojen parannukset ja katoaminen
- Puukkoihin ei arvota Julmaa eikä Suojanmurtajaa. Tilalla on kolme vain puukoille sopivaa parannusta:
  - **Heittopuukko:** heiton kantama +1-3 ruutua.
  - **Koukkuterä:** osuma vähentää kohteen liikettä 1 ruudun, 1-2 vuoroa.
  - **Salamurhaaja:** +25-75 % vauriota kohteeseen, joka ei ole huomannut pelaajaa.
- Voitetun tehtävän jälkeen heitetyt puukot palautuvat itsestään. Paetessa kentälle jääneet puukot katoavat pysyvästi.
- Kaatuneen vihollisen puukon voi poimia, jos paikka on vapaa, mutta tier 0 -puukkoa ei voi myydä.

### 32. Viisi pomoa ja heidän aseensa
Jokaisella tier III -ase (3 parannusta) ja oma erikoisominaisuus. Ase jää pelaajalle, kun pomo kuolee. Kaikilla 200 HP (kohta 25).
- **Musta Jack**, revolveri Viimeinen sana: rullan viimeinen luoti tekee 2x vaurion. Kaksintaistelija, käyttää Fanhammeria. Pelaaja näkee, montako luotia rullassa on.
- **Rautaleuka**, haulikko Kirkonkello: osuma työntää kohdetta 1 ruudun, myös alas reunalta. Puskee päälle, rintalevy.
- **Yksisilmä-Tex**, kivääri Pitkä varjo: laukaus kuuluu vain 7 ruutua, normaalisti 14. Korkealla, overwatch.
- **Kalkkaro**, machete Myrkkyhammas: osuma myrkyttää, 10 vauriota vuorossa 3 vuoroa. Savupommit ja väijytys.
- **Hopeahammas**, pistooli Hopealuoti: half cover ei haittaa osumista. Johtaja, dynamiittirosvoja ryhmässä.
- Pelin nykyisessä nimilistassa on kuusi pomoa (`campaign.gd`, BOSSES). Veljes Moran jää pois, ja nämä viisi esiintyvät vain omien tehtäväsarjojensa lopussa, eivät satunnaisissa pomotehtävissä (oletus).

### 33. Näköetäisyys ja sumu
Nyt pelaaja näkee kaikki viholliset koko kentältä, ja vain vihollisten huomaamisella on raja (`alert.sight` 12).
- Kaikilla hahmoilla on enimmäisnäköetäisyys. Sen takana oleva alue on sumussa. Sumun läpi näkyvät talojen ja muotojen ääriviivat, mutta eivät viholliset (oletus).
- Näköetäisyys on 12 ruutua, sama kuin vihollisilla nyt (oletus). Myös toveri paljastaa alueen omalta näköetäisyydeltään (oletus).
- Kivääri, jonka optimietäisyys on suurempi kuin näköetäisyys, kasvattaa näköetäisyyden optimietäisyyteen. Perkeillä ja parannuksella enintään 8 + 2 + 2 + 3 = 15, ja korkeus lisää +1 / kerros.
- Jos vihollisen tarkka-ampuja ampuu sumusta kuuloetäisyydellä (laukaus 14 ruutua), hänen paikkansa paljastuu vuoroksi. Paljastunutta voi ampua (oletus).
- Yksisilmä-Tex (kohta 32) on hiljennetyn kiväärinsä ansiosta metsästäjä: laukaus kuuluu vain 7 ruutua, joten sumusta ammuttu laukaus ei paljasta häntä.
  - Hänen optimietäisyytensä on aina 15, joten hän näkee pelaajan sumusta (oletus).
  - Hän ampuu kerran vuorossa ja vaihtaa sitten paikkaa.
  - Kiikarin välähdys näkyy sumussa vuoroa ennen laukausta. Se kertoo suunnan, ei tarkkaa ruutua.
- Toteutus osassa 3 vihollisten kanssa (oletus). Sumu kannattaa tehdä varjostimella etäisyydestä, jotta 60 fps säilyy Intel UHD:llä.

### 34. Yksisilmä-Texin tukikohta
- Tex pitää leiriään korkealla puiden latvoissa. Puiden huipulla on tasanteita, jotka on yhdistetty riippusilloilla, 1-2 siltaa tasannetta kohti.
- Korkeus kasvattaa hänen etäisyyttään nykyisen säännön mukaan (+1 optimietäisyyttä kerrosta kohti), ja näköetäisyys kasvaa sen mukana (kohta 33).
- Oletuksia:
  - 6 tasannetta 3 kerroksen korkeudella. Texin optimi- ja näköetäisyys on siellä 18 ruutua ja korkeusetu +6 osumiin.
  - Laukauksen jälkeen Tex siirtyy yhden tasanteen verran siltaa pitkin (kohdan 33 paikanvaihto).
  - Tasannetta kannattelee puu (tukki, 500 HP). Kun puu tuhoutuu, tasanne romahtaa ja sillä olevat putoavat: 20-40 x 3 = 60-120 vauriota.
  - Riippusilta: köydet ovat kangasta (10 HP) ja lankut puuta. Kun köydet katkaistaan, silta ja sillä olevat putoavat.
  - Kahdella tasanteella on tikkaat. Heittokoukulla pääsee ylös mistä tahansa kerros kerrallaan.
  - Jos taistelu on testatessa liian vaikea, laske tasanteet 2 kerrokseen (etäisyys 17, putoaminen 40-80).

### 35. Muiden pomojen tukikohdat
- Musta Jack: aavekaupungin pääkatu, kaksintaistelu keskellä katua, jengi ikkunoissa.
- Rautaleuka: kaivos, jossa on kapeita siltoja ja kuiluja, joihin työntää.
- Kalkkaro: savuinen rotko, jossa näköetäisyys on 6 ruutua sekä pelaajalla että vihollisilla.
- Hopeahammas: linnake, jossa on muurit, kassaholvi ja ruutivarasto.
- Jokainen tukikohta on oma kenttätyyppinsä ja esiintyy vain kyseisen pomon taistelussa (oletus).

### 36. Hautausmaa
- Pelissä on hautausmaa, jossa ovat kaikki pelaajan kuolleet hahmot. Hahmo tallentuu sinne itsestään kuollessaan: perkit, statsit ja kuolinhetken varusteet.
- **Hautakivessä** näkyvät tapot, lempiase, selvityt päivät, ansaittu raha ja muuta hauskaa nippelitietoa.
  - Ehdotettu nippelitieto (oletus): kuka tappoi ja millä aseella, voitetut tehtävät ja pomot, osumatarkkuus, päälaukaukset, kovin yksittäinen osuma, pisin osuma, saadut vammat, menetetyt toverit, paossa kadonneet puukot ja omaan TNT:hen osumiset. Lempiase = eniten tappoja.
- **Muistelu:** kuolleella hahmolla voi pelata omia seikkailuja. Pelaaja valitsee maaston, vaikeuden (pääkallot) ja tavoitteen. Hahmon statsit eivät muutu, joten XP:tä, rahaa, loottia tai uusia vammoja ei tallenneta.
- Kuolleella hahmolla voi myös haastaa pomotaistelut. Kaikki viisi pomoa ovat haastettavissa heti, myös ne, joita ei ole kohdannut seikkailussa (käyttäjä testaa ja korjaa pomotaisteluita).
- Hautakivessä on kuolintavan mukainen hautakirjoitus, esim. "Luuli sytytyslankaa pidemmäksi".
- Seikkailun voittaneet hahmot saavat paikan "Eläkkeellä"-kuistilla, ja heilläkin voi muistella.
- Pelaaja voi katsoa kuolleen hahmon perkkipuut eli vanhan buildinsa.
- Oletuksia:
  - Tallennus omaan tiedostoon (esim. `user://hautausmaa.json`), ennen kuin ironman poistaa seikkailun tallennuksen (`campaign.gd`, `finish`).
  - Muistelu alkaa täysillä HP:illa ja ilman vammoja. Kulutustavarat palautuvat kuolinhetken määrään joka kerta. Muistelussa kuoleminen ei vaikuta hautaan.
  - Tallennus kestää sääntömuutokset: tuntemattomat perkit ja varusteet ohitetaan.
  - Muussa kuin ironman-tilassa pelaaja valitsee kuollessaan, lataako hän tallennuksen vai hautaako hahmon.
- HUOM: tilastojen keräys (tapot aseittain, ansaittu raha, osumat jne.) kannattaa lisätä heti seuraavassa osassa, jotta nyt pelattavista hahmoista kertyy tietoa.

### 37. Hahmon nimi ja aseenkantolupa
- Seikkailun alussa pelaaja allekirjoittaa hahmonsa aseenkantoluvan. Siinä on etunimi, sukunimi ja sukupuoli (mies tai nainen).
- Yksi täytetty nimikenttä riittää. Nimi hautakivessä:

| Täytetty | Hautakivessä |
|---|---|
| etunimi ja sukunimi | Bob Virtanen |
| vain etunimi | Bob |
| vain sukunimi, mies | Mr. Virtanen |
| vain sukunimi, nainen | Mrs. Virtanen |

- Oletuksia: jos molemmat kentät ovat tyhjiä, lupaa ei voi allekirjoittaa. Tyhjät välilyönnit poistetaan, enintään 20 merkkiä kenttää kohti, å, ä ja ö toimivat. Sukupuoli vaikuttaa puhutteluun ja hahmon ulkoasuun, ei statseihin. Sama nimi näkyy taistelussa ja kaupungissa "Pyssymiehen" tilalla.
- Vanha tallennus ilman nimeä: lupa allekirjoitetaan, kun seikkailua jatketaan (oletus).

### 38. Harjoitustilan testihahmot ja pomot
- Harjoitustilassa voi valita minkä tahansa viidestä pomotaistelusta ja testihahmon. Tarkoitus on tasapainon ja bugien testaaminen.
- Testihahmot (luvut oletuksia):
  - **Aloittelija:** ei perkkejä, aloitusvarusteet.
  - **Keskivaihe:** 7 XP-perkkiä, 9 tappopuun pistettä, tier I -aseet.
  - **Loppupeli:** 14 XP-perkkiä, 18 tappopuun pistettä, tier II -aseet.
  - **Oma:** pelaaja valitsee itse perkit, aseet, tierit, parannukset ja tarvikkeet ilman pistekattoa.
- Harjoituksesta ei saa mitään pysyvää, eivätkä testihahmot päädy hautausmaalle.
- "Oma" kannattaa tehdä heti osassa 2, jotta tappopuun ja uudet aseet voi testata. Pomot lisätään valikkoon sitä mukaa kuin ne valmistuvat (oletus).
- Testihahmot voi piilottaa julkaisuversiosta yhdellä asetuksella (oletus).

## Harkinnassa

### AAMULISTA
Kaikki avoimet ideat yhdessä paikassa. Käyttäjä käy listan läpi aamulla, mitään tästä ei toteuteta ennen sitä. Tarkemmat kuvaukset ovat taulukon alla numeroittain.
Suositus: *** = ottaisin heti, ** = hyvä, * = myöhemmin. Työ: S = pieni, M = keskikokoinen, L = suuri.

| Nro | Idea | Mitä se antaa | Työ | Suositus |
|---|---|---|---|---|
| 25 | Loivempi alku tarinasarjoihin | botti: 1 -> 2 pääkalloa on jyrkin hyppy | S | *** |
| 14 | Äänet | pelissä ei ole vielä yhtään ääntä | M | *** |
| 15 | Liikkeen peruminen | hutiklikkaus ei tapa ironmanissa | S | *** |
| 16 | Prologi: farmin palo | opettaa pelin ja käynnistää koston | M | *** |
| 1 | Tappajasi jää henkiin | kosto edellisen hahmon puolesta | M | *** |
| 2 | Tehtävät heikentävät pomoa | syy tehdä sivutehtäviä | M | *** |
| 9 | Hevosen vihellys | keino paeta, alun kuolemat vähenevät | S | *** |
| 13 | Vihollisten huudahdukset | luonnetta ja reilu varoitus | S | *** |
| 17 | Hälytyskello leirissä | hiipimiselle selvä tavoite | S | *** |
| 26 | Jengeillä oma tyyli | jokainen pomosarja tuntuu erilaiselta | S | *** |
| 10 | Farmin jälleenrakennus | käyttöä ylimääräiselle rahalle | L | ** |
| 27 | Puoskari (uusi vihollinen) | kohde, joka pitää valita ensin | S | ** |
| 28 | Vartiokierrokset | hiipimisen voi suunnitella | M | ** |
| 18 | Ruumiit huomataan | hiipiminen syvenee | M | ** |
| 19 | Etsintäkuulutukset | pomosarjojen eteneminen näkyy | S | ** |
| 20 | Kaupunki muistaa teot | pelastetut ihmiset näkyvät kaupungissa | M | ** |
| 21 | Viimeisen laukauksen kamera | voitto tuntuu voitolta | S | ** |
| 22 | Kaivosvaunut liikkuvat | liikkuva suoja ja ase | M | ** |
| 23 | Näppäinohje ja nopeutus | pikanäppäimiä on jo yli 20 | S | ** |
| 3 | Vaikeustaso tuntuvammaksi | helppo ja vaikea eroavat enemmän | S | ** |
| 12 | Vapaaehtoiset haasteet | vaihtelua samoihin kenttiin | S | ** |
| 6 | Sanomalehti | hauska palaute tehtävästä | S | ** |
| 5 | Ympäristö aseena | lamput, vesitorni, karja | M | ** |
| 4 | Sää | hiekkamyrsky ja sade | M | ** |
| - | Yö: näköetäisyys 8 | kellonajasta taktiikkaa | S | ** |
| - | Musta Jack: Fanhammer kerran vuorossa | ei yhden vuoron kuolemaa avoimella | S | ** |
| - | Hirttäjäiset, räjäytystehtävä, Väijytys | lisää tehtävätyyppejä | M | ** |
| - | Raukeava aseenkantolupa | leima hautakiveen | S | ** |
| 24 | Päivän haaste | sama kenttä kaikille, vertailu kaverin kanssa | S | * |
| 7 | Jengit reagoivat | väijytys, jos hyökkää yhteen jengiin liikaa | M | * |
| 8 | Aloituksen suoja | viholliset hajallaan kahdessa ekassa | S | * |
| 11 | Silmien väliin 5 -> 3 tasoa | vain, jos pistooli on liian vahva | S | * |
| - | Junaryöstö | oma, erilainen kenttä | L | * |

### Botin voittoprosentit ja idea 25
Kehityssession mittaus pelin omalla botilla. Botti on selvästi ihmistä huonompi, käyttää vain tier 0 -revolveria ja -haulikkoa, ja pelejä on vähän (3-18 kohtaa kohti). Luvut ovat suuntaa antavia.

| Hahmo | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| Aloittelija, 0 perkkiä | 6/17 | 1/16 | 0/18 | 0/12 | 0/11 |
| Keskivaihe, 16 perkkiä | 12/14 | 1/9 | 1/9 | 0/10 | 0/11 |
| Loppuvaihe, 32 perkkiä | 10/12 | 6/10 | 4/10 | 0/8 | 0/3 |

- Perkit auttavat selvästi. Hyppy 1 -> 2 pääkalloa on jyrkin, koska vihollisten määrä kaksinkertaistuu (1-2 -> 2-4) ja samalla tulevat perkit, dynamiittirosvo ja tier I -aseet.
- Ideointisession oma malli antoi loppuvaiheelle paljon paremmat luvut (4 pääkalloa 97 %). Malli ei sisällä liikettä, sivustoja eikä dynamiittia, joten se on todennäköisesti liian toiveikas. Totuus selviää vasta ihmisen pelaamisesta.

**25. Loivempi alku tarinasarjoihin.**
- Pomosarja 1, 1, 2, 2, 3, 3, 4, 4, 4 -> 1, 1, 1, 2, 2, 3, 3, 4, 4. Pomo pysyy 5 pääkallossa ja tehtävien määrä samana. XP 5800 -> 5200 eli 14 -> 13 perkkiä (30 % puista), yhä tavoitteessa 30-40 %.
- Dynamiittirosvo vasta 3 pääkallosta alkaen (nyt 2 pääkallossa 30 %).
- Vihollisten määrä pysyy käyttäjän säännössä 1x-2x.
### Yön ideat, kolmas erä
**14. Äänet.** Koodissa ei ole yhtään äänitoistoa. Järjestys: laukaukset aseittain, osuma ja huti, räjähdys ja romahdus, askeleet, lataus, vuoron vaihtuminen, lopuksi tuuli ja musiikki.
- Ääni voi kertoa sääntöjä: sumusta kuuluva laukaus tulee oikeasta suunnasta, ja Texin vaimennettu kivääri kuulostaa erilaiselta.
- Äänet voi tuottaa koodilla tai hankkia vapaalla lisenssillä. Tiedostojen lataaminen vaatii käyttäjän luvan.

**15. Liikkeen peruminen.** Viimeisen liikkeen voi perua, jos sen aikana ei paljastunut mitään uutta: kukaan ei huomannut pelaajaa, sumusta ei löytynyt vihollista, puukkoa ei poimittu eikä kukaan ampunut.
- Laukauksia tai heittoja ei voi perua, joten sillä ei voi huijata.

**16. Prologi: farmin palo.** Ensimmäinen seikkailu alkaa yöllä farmilta. Pelaaja oppii liikkeen, suojan, ampumisen ja TNT:n noin viidessä minuutissa. Viisi siluettia ratsastaa pois, ja farmi palaa.
- Prologissa ei voi kuolla, ja sen voi ohittaa seuraavilla hahmoilla. Aseenkantolupa allekirjoitetaan sen jälkeen.
- Kultakala näkyy vain tässä, koska se on alkumotiivi.

**17. Hälytyskello leirissä.** Leirin keskellä on kello. Kun viholliset huomaavat pelaajan, yksi juoksee soittamaan sitä, ja koko kenttä hälyttyy.
- Pelaaja voi ampua juoksijan tai rikkoa kellon etukäteen (metalli, joten TNT) tai katkaista sen narun (kangas, 10 HP).
- Vain 3+ pääkallon leireissä, ettei alku vaikeudu.

**18. Ruumiit huomataan.** Vihollinen, joka näkee ruumiin 6 ruudun päästä, hälyttyy ja etsii 3 vuoroa kuolinpaikan ympäriltä, mutta ei tiedä pelaajan paikkaa. Ruumiin voi raahata: 1 toiminto, liike puolittuu.
- Tekee jousesta, puukosta ja Salamurhaajasta oman pelityylin. Heikkous: ruumiit pitää jättää kentälle, nyt hahmot hajoavat voxeleiksi. Kevyempi versio: paikalle jää hattu, joka huomataan.

**19. Etsintäkuulutukset.** Kaupungin seinällä on viisi julistetta. Julisteessa näkyvät pomon kuva, palkkio ja sarjan eteneminen (esim. 4/9). Voiton jälkeen juliste yliviivataan.

**20. Kaupunki muistaa teot.** Pelastettu vanki tulee baarimikoksi ja antaa kerran ilmaisen yön, suojeltu pankki antaa 10 % korkoa kerran (enintään 100 $), pelastettu henkilö tervehtii nimeltä. Hautausmaalle ilmestyy kukkia haudoille, joiden hahmo auttoi monia.

**21. Viimeisen laukauksen kamera.** Kentän viimeinen tappo näytetään hidastettuna läheltä, enintään 2 sekuntia, ohitettavissa klikkaamalla. Romahdukset ja räjähdykset näyttävät silloin parhaalta.

**22. Kaivosvaunut liikkuvat.** Kaivosvaunua (metalli, half cover) voi työntää kiskoilla: 1 toiminto, 4 ruutua. Vaunun takana voi edetä suojassa. Tielle jäänyt saa 20-40 vauriota ja siirtyy sivuun. TNT:n voi laittaa kyytiin.
- Sopii Rautaleuan kaivokseen.

**23. Näppäinohje ja nopeutus.** F1 näyttää kaikki näppäimet yhdellä ruudulla. Välilyönnin pitäminen pohjassa vihollisen vuorolla nopeuttaa sen 3-kertaiseksi.

**24. Päivän haaste.** Päivämäärä antaa siemenluvun, joten kaikilla on samana päivänä sama hahmo, kenttä ja vihollisjoukko. Tulos on yksi rivi tekstiä, jonka voi kopioida kaverille. Ei vaadi palvelinta.
### Yön ideat, neljäs erä: viholliset
**26. Jengeillä oma tyyli.** Nyt kaikissa tehtävissä on samoja rosvoja samoilla todennäköisyyksillä. Pomosarjassa jengi muistuttaisi pomoaan, joten pelaaja oppii pomon tempun ennen lopputaistelua.

| Jengi | Tavallista enemmän | Huivi |
|---|---|---|
| Musta Jack | revolverit, pistoolihaaran perkit | musta |
| Rautaleuka | haulikot, kirveet, rintalevyt | ruosteenpunainen |
| Yksisilmä-Tex | kiväärit ja jouset, korkeat paikat | vihreä |
| Kalkkaro | puukot, machetet, savupommit | keltainen |
| Hopeahammas | pistoolit, dynamiittirosvot | valkoinen |

- Noin puolet vihollisista on jengin tyyppiä, muut arvotaan kuten nyt. Määrä, HP ja perkkien enimmäismäärä eivät muutu, joten vaikeus pysyy pääkallojen mukaisena.
- Dynamiittirosvojen rajat (kohta 25) pätevät myös Hopeahampaan jengiin.

**27. Puoskari.** Alkuperäisen suunnitelman parantaja, joka puuttuu vielä. 100 HP, revolveri, 2 sidettä. Hoitaa viereistä toveria 35 HP yhdellä toiminnolla, vaikka tämä olisi tulilinjalla. Tunnistaa valkoisesta laukusta.
- Kaksi sidettä on 70 HP eli noin kaksi revolveriosumaa lisää kestoa koko ryhmälle. Se on tuntuva mutta ei ylivoimainen. Enintään yksi, 3 pääkallosta alkaen, ja korvaa tavallisen rosvon.
- Reiluus (kohta 9): pelaaja saa saman kyvyn, eli viereisen toverin voi hoitaa siteellä.

**28. Vartiokierrokset.** Tietämätön rosvo liikkuu nyt satunnaisesti 3 ruudun säteellä, joten hiipiminen on osin arpapeliä. Tilalle osalle vartijoista kiinteä 6-10 ruudun kierros, jonka suunta näkyy, kun hiiri on vartijan päällä.
- Yksi vartija ryhmää kohti kiertää, muut istuvat nuotiolla. Pelaaja voi odottaa oikeaa hetkeä, kuten puukon tai jousen käyttöä varten.
- Toimii yhdessä ideoiden 17 (hälytyskello) ja 18 (ruumiit) kanssa. Nämä kolme kannattaa tehdä samassa osassa.
### Yön ideat 26.-27.12.2026
Ideointisession ehdotuksia, käyttäjä ei ole nähnyt näitä. Tärkeysjärjestyksessä.

**1. Tappajasi jää henkiin.** Vihollinen, joka tappoi hahmon, saa nimen ja kantaa hänen parasta asettaan seuraavassa seikkailussa.
- Esiintyy yhdessä satunnaisessa 2-4 pääkallon tehtävässä, joka merkitään karttaan ("Bob Virtasen tappaja").
- 100 HP kuten muilla, mutta yksi tappoperkki yli pääkallorajan. Voitto palauttaa aseen, enintään tier II. Yksi tappaja kerrallaan.
- Heikkous: hyvä ase aikaisin voi helpottaa alkua liikaa. Siksi vähintään 2 pääkalloa.

**2. Tehtävät heikentävät pomoa.** Jokaisessa pomosarjassa on 2-3 vapaaehtoista valmistelua, jotka vaikuttavat pomotaisteluun.
- Tarvikkeiden hävittäminen: jengillä ei ole dynamiittia. Hevosten ryöstö: 2 vihollista vähemmän. Tiedon varastaminen: pomon tukikohdan kartta näkyy ilman sumua ensimmäiset 3 vuoroa. Vangin pelastus: vanki avaa takaportin eli toisen aloituspaikan.
- Pomot eivät vahvistu, pelaaja vain valmistautuu. Antaa sivutehtäville syyn.

**3. Vaikeustaso tuntuvammaksi.** Karkeassa simulaatiossa helpon ja vaikean ero on enimmillään noin 15 prosenttiyksikköä, koska suuri osa satunnaisista perkeistä ei auta vihollista taistelussa.
- Vaikealla vihollinen arpoo jokaisen perkin kahdesti ja pitää aseelleen sopivamman. Helpolla arvonta on täysin satunnainen. Ei uusia bonuksia, joita pelaaja ei voisi saada.

**4. Sää.** Käyttää sumua (kohta 33). Hiekkamyrsky: näköetäisyys 6, laukaus kuuluu 7. Sade: tuli sammuu heti, askeleet eivät kuulu ja huomaamisetäisyys on 9. Säätila näkyy ennen tehtävää.

**5. Ympäristö aseena.** Lampun ampuminen sytyttää alla olevan ruudun (kohdan 23 tuli). Vesitornin tuhoaminen kaataa 5 ruudun alueella olevat, ja he menettävät 1 toiminnon. Karja-aidan rikkominen laukauksella päästää lauman juoksemaan suoraa linjaa.

**6. Sanomalehti.** Tehtävän jälkeen kaupungissa on lehti, jonka otsikko syntyy tilastoista, esim. "BOB VIRTANEN RÄJÄYTTI SALUUNAN - ITSENSÄ MUKANA". Halpa toteuttaa, koska hautausmaa kerää samat tilastot. Lehdet jäävät hautakiven taakse luettaviksi.

**7. Jengit reagoivat.** Kun pelaaja on tehnyt saman pomon sarjasta 5 tehtävää, jengi väijyttää hänet kerran matkalla toiseen tehtävään (3 pääkalloa, saa paeta ilman haittaa). Ohjaa vaihtelemaan sarjoja.

**8. Aloituksen suoja.** Kymmenen ensimmäistä 1 pääkallon tehtävää ovat ironmanissa karkein kohta. Pelaajan ensimmäisissä kahdessa tehtävässä on vain yksi vihollinen kerrallaan hälytettynä (ryhmät hajallaan), jotta säännöt ehtii oppia.
### Yön ideat, toinen erä (simulaatioiden pohjalta)
Käyttäjä ei ole nähnyt näitä. Luvut ovat karkeasta mallista (ei liikettä eikä TNT:tä), joten vahvista ne pelin botilla tai pelaamalla.

**9. Pako helpommaksi.** Kuolemat kasautuvat 1-2 pääkallon tehtäviin. Eri vaihtoehdoista onnistunut pako auttoi eniten: jos puolet tappioista muuttuu paoksi, 15 ensimmäisestä tehtävästä selviää 70 % hahmoista (nyt 50 %, kun vihollisten teho mallissa on 0,4). Yksi vihollinen viidessä ensimmäisessä tehtävässä nosti vain 56 %:iin.
- Ehdotus: **hevosen vihellys**, kerran tehtävässä, 1 toiminto. Hevonen saapuu 2 vuoron päästä lähimpään kentän reunaan, ja siitä voi paeta. Pako ei anna palkkiota, ja maahan jääneet puukot katoavat (kohta 31).

**10. Farmin jälleenrakennus.** Mallissa läpäisseille jäi 4000-6000 $ käyttämättä (malli osti vain yhden aseen tierit, joten todellinen luku on pienempi).
- Pelaaja rakentaa poltettua farmia: Sänky 400 $ (lepo ilmaiseksi), Paja 800 $ (rerollaus 75 -> 50 $), Talli 800 $ (vihellyksen hevonen tulee 1 vuorossa), Lääkärin huone 1200 $ (vamman hoito 150 -> 100 $), Talo 2000 $ (ei hyötyä, avaa hienomman Eläkkeellä-kuistin).
- Sopii tarinaan: kosto ja kodin rakentaminen etenevät rinnakkain. Heikkous: vaatii oman näkymän.

**11. Pistoolihaaran hienosäätö.** Täysillä perkeillä yhden vuoron todennäköisyys tappaa 100 HP:n vihollinen half coverista 6 ruudusta:

| Hyökkäys | Nyt (Silmien väliin 5 tasoa) | 3 tasoa |
|---|---|---|
| Pistooli päähän 5x | 83 % | 69 % |
| Revolveri päähän 3x | 62 % | 48 % |
| Fanhammer, 3 ruutua / 6 ruutua | 69 % / 24 % | sama |
| Kivääri päähän, paikallaan | 74 % | - |

- Fanhammer on lähellä tasoissa, joten sitä ei tarvitse muuttaa. Avoimella pistooli tappaa käytännössä aina (100 %).
- Ehdotus: pelaa ensin. Jos pistooli on liian vahva, Silmien väliin 5 -> 3 tasoa. 5x vaurio säilyy.

**12. Vapaaehtoiset haasteet.** Tehtävässä voi olla yksi lisähaaste, josta saa +50 % rahaa (ei XP:tä): "Ei räjähteitä", "Kukaan ei saa hälyttää", "Vain lähitaistelua", "Enintään 10 vuoroa". Tekee samoista tehtävätyypeistä erilaisia ilman uusia kenttiä.

**13. Vihollisten huudahdukset.** Rosvo huutaa, mitä aikoo: "Lataan!", "Dynamiittia!", "Kierrän sivulta!", "Bill on kuollut!". Antaa luonnetta ja reilua tietoa tekoälyn aikeista. Halpa, koska teksti näkyy hahmon yllä. Sumussa huuto paljastaa suunnan.
### Pomojen tasapaino (karkea laskelma)
Pomo yksin ilman jengiä, loppupelin hahmo 200 HP. Käyttäjä ei ole nähnyt tätä.
- **Musta Jack on ylivoimaisesti vaarallisin:** kaksi Fanhammeria vuorossa tekee avoimella keskimäärin 179 ja half coveria vastaan 114 vauriota. Ehdotus: Jack käyttää Fanhammeria kerran vuorossa, ja toinen toiminto menee liikkeeseen tai lataukseen. Pelaajan Fanhammer ei muutu.
### Raukeava lupa
- Hautakiven klikkaus näyttää hahmon aseenkantoluvan, jossa on punainen leima "RAUENNUT".

### Yö ja sumu
- Ehdotus: yöllä näköetäisyys on 8 ruutua, mutta lyhtyjen valaisemat ruudut näkyvät kauempaa. Koskee myös vihollisia. Lampun rikkominen pimentää alueen.

### Lisää tehtävätyyppejä
- Hirttäjäiset: pelasta tuomittu ennen kuin määrätty vuoro tulee.
- Junaryöstö: kenttä on pysähtynyt juna, vaunusta toiseen tai kattoa pitkin.
- Sillan tai kaivoksen räjäytys: tuhoa merkityt tuet, jolloin rakenne romahtaa.
- Väijytys: pelaaja sijoittuu ja asettaa TNT:t ennen kuin viholliset saapuvat.

## Hylätyt

- Pomojen toinen vaihe (vetäytyminen ja tukikohdan muuttuminen puolessa HP:ssa): käyttäjä pitää pomot ennallaan.
- Pomon haastaminen vasta seikkailussa kohtaamisen jälkeen: käyttäjän pitää nähdä pomotaistelut testausta varten.
- Puukkosarja, jonka parannus koskee kaikkia puukkoja: jokainen puukko on oma yksilönsä.
- Parannuksen vaihtaminen pelaajan valitsemaksi: 75 $:lla arvotaan sekä parannus että arvo.
- Fanhammerin raja kerran vuorossa: tarkkuusvähennys riittää.
- Pistoolin kaksoislaukaus: pistoolin tarkoitus on ampua tarkasti päähän, yksi laukaus kerrallaan.
- Vihollisen kiväärille pienempi vammaprosentti (50 %): vihollisilla on sama 75 % kuin pelaajalla.
- Norsupyssyn puolitettu suojan haitta: käyttäjä pitää aseen kohdan 26 luvuilla, eli suoja vaikuttaa siihen normaalisti.
- Farmilta varastetut esineet ja kultakalan malja: kultakala on vain alkumotiivi, eikä vaikuta muuhun peliin.
- Pomojen vahvistuminen voitettujen mukaan ja seikkailun lyhentäminen 30 taisteluun: pelaajan on tarkoitus kehittyä sivutehtävillä ja arvioida itse, milloin on valmis.
- Hattu kepissä (houkutuslintu): käyttäjästä outo.
- Vihje, Huomaamaton, Palkka-ampuja ja Vapautettu vanki: käyttäjä korvasi ne omalla Tuttavat-haarallaan.
- Kaada pöytä -perkki: pöydän loihtiminen tyhjästä ei ole intuitiivista. Tilalle savupommi.
- Neljä +20 max HP -perkkiä ja 2x max HP: 400 HP kestäisi noin 10 revolveriosumaa. Korvattu kohdalla 4.
- Rajaton 5 % regeneraatio: 400 HP:lla 20 HP vuorossa, enemmän kuin yksi rosvo tekee half coveriin.
- Itse tehty side 40 HP: siteet ovat sama esine, 35 HP.
- Kaikki vanhat perkit, myös Kevyen jalan säilyttäminen: käyttäjä suunnittelee omat perkkinsä.
