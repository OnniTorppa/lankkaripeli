# Ideat

Kehityssessio toteuttaa vain kohdan "Hyväksytyt" ideat. Kaikki alla olevat kuuluvat vaiheen 6 jatkoon. Merkintä "(oletus)" = ideointisession tarkennus, jota käyttäjä ei ole erikseen vahvistanut.

## Toteutuksen tila
Kehityssession ilmoituksen mukaan (26.12.2026).
- **Kohta 67** hyväksyttiin 27.12.2026 ja on kehityssession mukaan koodattu. Koko testisarja ajetaan ennen julkaisua.
- **Vihollisen Mestariase (kohta 29)** toimii kehityssession testin mukaan. Jos vihollisella on myös Kaksi asetta, toinen ase on kopio parannetusta aseesta (toteutuksen valinta, ei käyttäjän päätös). Saaliiksi jää yksi ase.
- **Kohdat 39-66** hyväksyttiin 26.12.2026, ja käyttäjä pyysi aloittamaan ne. Kaikki tehdään kerralla ilman taukoja käyttäjän testausta varten, ja testaajasessio testaa valmiit osat. Ideointisession ehdottama järjestys:
  - Osa A, pieni ja kiireellisin: 46 TNT:n tähtäys, 39 loivempi alku, 40 hevosen vihellys, 50 F1 ja nopeutus, 55 vihollisten perkit
  - Osa B, viholliset ja hiipiminen: 47 puoskari, 45 jengien tyylit, 48 vartiokierrokset, 49 ruumiit, 44 hälytyskello, 42 nemesis
  - Osa C, kentät ja tehtävät: 57 yö, 60 sää, 59 ympäristö aseena, 54 kaivosvaunut, 56 haasteet, 58 uudet tehtävätyypit
  - Osa D, tarina ja kaupunki: 41 prologi, 51 farmi, 52 kaupunki muistaa teot, 62 jengit reagoivat, 53 viimeisen laukauksen kamera
  - Osa E, suurimmat ja erilliset: 43 äänet, 61 päivän haaste, 63 junaryöstö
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
- `injury.threshold` 60 -> 40, `injury.chance` 0,5 -> 0,35. Käyttäjä vahvisti 35 % uudelleen 27.12.2026. Koskee kaikkia hahmoja kuten nytkin. Muuten vammasäännöt ennallaan.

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
- Tavallinen vihollinen saa satunnaisesti perkkejä kummastakin puusta: helppo 0-2 + 0-2, normaali 1-5 + 1-5 (käyttäjä nosti 27.12.2026, vanha 1-4), vaikea 2-6 + 2-6 (selviytymispuu + tappopuu).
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
| Normaali | 1 | 2 | 3 | 4 | 5 |
| Vaikea | 2 | 3 | 4 | 5 | 6 |

- Normaalin raja nousi 27.12.2026 (vanha 0, 1, 2, 3, 4). Testaajan kritiikki: Helppo ja Normaali olivat yhden pääkallon tehtävissä samat. Käyttäjä valitsi suunnaksi vaikeamman pelin, koska pelaajat ovat taitavia. Tarkat luvut ovat oletus.
- Käyttäjän tavoite 27.12.2026: tavallisella vihollisella on 5 pääkallossa keskimäärin 6 perkkiä ja nimetyllä 8,5. Siksi arvonta on 1-5 ja viiden pääkallon raja 5. Normaalin keskiarvot pääkalloittain: tavallinen 2 / 3,6 / 4,8 / 5,6 / 6, nimetty 3 pääkallosta alkaen 5,9 / 7,3 / 8,5.
- Helppo ja Vaikea eivät muutu. Yhden pääkallon vihollisilla on edelleen yksi vamma.
- Päivän haaste käyttää Normaalia ja 3 pääkalloa, joten sekin vaikeutuu.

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
- **XP:** 40 pääkalloa kohti (nykyinen `mission_xp`). Taso n maksaa 150 + 30 x n XP. Nopein läpipeluu (130 pääkalloa, kohta 39) antaa 5200 XP eli 13 perkkiä 43:sta (30 %).
- **Pomon tehtäväsarja:** 1, 1, 1, 2, 2, 3, 3, 4, 4 ja pomo 5 pääkalloa (muutettu kohdassa 39).
- **Toveri:** 200 $ + 25 $ perkiltä, kertamaksu (seriffinä puolet). Tarjolla 3 ehdokasta, jotka vaihtuvat tehtävän jälkeen. Perkit arvotaan aina normaalin luvuilla (1-4 + 1-4). Kuolema on pysyvä. Toveri saa vammoja ja hoitoa kuten pelaaja (oletus).
- **Toveria ohjaa tekoäly**, ei pelaaja (käyttäjän päätös tasapainon vuoksi).
  - Oletuksia: käyttää vihollisten tekoälyä, mutta seuraa pelaajaa, kun vihollisia ei näy. Ei aloita taistelua ennen kuin pelaaja on huomattu tai ampunut. Väistää aina näkemänsä TNT:n. Ei ammu haulikolla, jos pelaaja on kartiossa, eikä heitä räjähteitä, jos pelaaja on räjähdysalueella.
- **Materiaalit:** ruuti 10 $, rauta 15 $, alkoholi 20 $, kangas 6 $.
- **Leikkaussarja:** 2 rautaa + 1 side + 1 alkoholi.
- **Mukana enintään:** 3 sidettä, 1 leikkaussarja, 2 savupommia. Valmistus vain kaupungissa.
- **Loottiperkki:** yksi päivitys, eli kaksi perkkiä: +50 % ja päivitettynä +100 % (oletus). Survivalissa on siksi 17 perkkiä ja XP-puissa yhteensä 43. Vihollisella päivitys nostaa esineiden osuuden 75 %:sta 100 %:iin (oletus).
- **Dynamiittirosvo:** 3 pääkallosta alkaen (muutettu kohdassa 39). 3 pääkallossa enintään yksi, 4-5 pääkallossa enintään kaksi. Kaksi on 4 pääkallossa epätodennäköistä ja 5 pääkallossa todennäköisempää.

| Pääkallot | ei yhtään | yksi | kaksi |
|---|---|---|---|
| 2 | 100 % | - | - |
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
- **Puukko:** vakioase, ellei lähitaistelupaikalla ole muuta (kohta 71). 20-35, critti 10 %. Erikoisuus: heitto, joka noudattaa lähitaistelun osumasääntöä ja nostaa critin 10 %:sta 40 %:iin. Heiton kantama on 4 ruutua, ja suoja vaikuttaa siihen normaalisti. Heitetty puukko on poissa, kunnes sen poimii. Mukana enintään 3, Isommat taskut -perkillä 5.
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
- Hahmolla on yksi yhden käden ampuma-ase, yksi kahden käden ampuma-ase ja yksi lähitaistelupaikka: joko puukot tai yksi machete, kirves tai hakku (muutettu kohdassa 71).

| Ase | Luokka | Perkkiperhe |
|---|---|---|
| Revolveri | yhden käden | pistoolit |
| Pistooli | yhden käden | pistoolit |
| Sahattu haulikko | yhden käden | haulikot |
| Haulikko | kahden käden | haulikot |
| Kivääri | kahden käden | kiväärit |
| Norsupyssy | kahden käden | kiväärit |
| Jousi | kahden käden | kiväärit |
| Puukot | lähitaistelu | lähitaistelu |
| Nyrkit | aina käytössä, kun puukkoa ei ole | lähitaistelu |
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
- **Vihollisen aseperkit** (käyttäjän päätös 27.12.2026): Mestariase antaa viholliselle tier II -aseen. Asemuutokset antaa tier I -aseen. Parannukset arvotaan normaalisti. Aseen voi kerätä kaatuneelta kuten muutkin. Tämä on ainoa tapa, jolla tavallinen vihollinen saa tier II -aseen (nemesis on eri asia, kohta 42).
- Asekaupan jokaisen aseen tier arvotaan: 0 88 %, I 10 %, II 2 % (muutettu 30.12.2026, tarkemmin kohta 137). Aarretehtävän palkinto: kohta 132.
- Tier 0 -hinnat (VANHAT, uudet kohdassa 139, vihollisten aseiden myynti kohdassa 140): revolveri 100 $, haulikko 150 $, puukko 40 $, machete 60 $, kirves 80 $, hakku 80 $, jousi 100 $, sahattu haulikko 120 $, pistooli 150 $, kivääri 200 $, norsupyssy 300 $. Myydessä saa puolet (kohta 110).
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

### 39. Loivempi alku tarinasarjoihin
- Pomosarjan pääkallot: 1, 1, 1, 2, 2, 3, 3, 4, 4 ja pomo 5 (ennen 1, 1, 2, 2, 3, 3, 4, 4, 4, 5). Tehtäviä on yhtä monta.
- Dynamiittirosvoja tulee vasta 3 pääkallosta alkaen. 2 pääkallon todennäköisyys on 0.
- Vihollisten määrä pysyy säännössä 1x-2x pääkallot.

### 40. Hevosen vihellys
- Kerran tehtävässä, 1 toiminto. Hevonen saapuu 2 vuoron päästä lähimpään kentän reunaan, ja siitä voi paeta.
- Pako ei anna palkkiota, ja maahan jääneet puukot katoavat (kohta 31).

### 41. Prologi: farmin palo
- Ensimmäinen seikkailu alkaa yöllä farmilta. Pelaaja oppii liikkeen, suojan, ampumisen ja TNT:n noin viidessä minuutissa. Viisi siluettia ratsastaa pois, ja farmi palaa.
- Prologissa ei voi kuolla, ja sen voi ohittaa seuraavilla hahmoilla. Aseenkantolupa (kohta 37) ja hahmon luonti (kohta 74) tehdään ennen prologia (käyttäjän päätös 27.12.2026).
- Kultakala näkyy vain tässä.

### 42. Nemesis: tappajasi jää henkiin
**Kohta 79 korvaa tästä HP:n, perkit ja säännön yhdestä nemesiksestä.** Muut säännöt pätevät.
- Vihollinen, joka tappoi hahmon, saa nimen ja kantaa hahmon parasta asetta (enintään tier III, kohta 137) seuraavassa seikkailussa.
- Hän ilmestyy samalla pääkallotasolla, jolla hahmo kuoli. (Muutettu 1.1.2027: aina vähintään 3 pääkalloa, kohta 165.) Tehtävä merkitään karttaan, esim. "Bob Virtasen tappaja".
- Hän käyttää pomon tekoälyä.
- Jos hän karkaa kentältä, hänet voi kohdata uudestaan toisessa kentässä.
- 100 HP, yksi tappoperkki yli pääkallorajan. Voitto palauttaa aseen. Yksi nemesis kerrallaan.
- **Laukaukset:** 1-2 pääkallossa yksi laukaus vuorossa, 3 pääkallosta alkaen kaksi kuten pomoilla.
- **Karkaaminen:** alle 30 % HP:lla hän yrittää kentän reunalle, ja pelaaja voi ampua häntä matkalla.
- **Kasvaminen:** jokainen karkaaminen antaa yhden perkin lisää, enintään 3.
- **Ei nemesistä,** jos hahmo kuoli omaan TNT:hen tai putoamiseen, tai jos tappaja oli yksi viidestä pomosta.

### 43. Äänet
- Järjestys: laukaukset aseittain, osuma ja huti, räjähdys ja romahdus, askeleet, lataus, vuoron vaihtuminen, lopuksi tuuli ja musiikki.
- Sumusta kuuluva laukaus tulee oikeasta suunnasta, ja Texin vaimennettu kivääri kuulostaa erilaiselta.
- Äänet tuotetaan koodilla tai hankitaan vapaalla lisenssillä. Tiedostojen lataaminen vaatii käyttäjän luvan.

### 44. Hälytyskello leirissä
- Vain leireissä, joissa on vähintään 3 pääkalloa. Leirin keskellä on kello. Kun viholliset huomaavat pelaajan, yksi juoksee soittamaan sitä, ja koko kenttä hälyttyy.
- Pelaaja voi ampua juoksijan, rikkoa kellon etukäteen (metalli) tai katkaista sen narun (kangas, 10 HP).

### 45. Jengeillä oma tyyli
- Pomosarjan tehtävissä noin puolet vihollisista on jengin tyyppiä, muut arvotaan kuten ennen. Määrä, HP ja perkkirajat eivät muutu.

| Jengi | Tavallista enemmän | Huivi |
|---|---|---|
| Musta Jack | revolverit, pistoolihaaran perkit | musta |
| Rautaleuka | haulikot, kirveet, rintalevyt | ruosteenpunainen |
| Yksisilmä-Tex | kiväärit ja jouset, korkeat paikat | vihreä |
| Kalkkaro | puukot, machetet, savupommit | keltainen |
| Hopeahammas | pistoolit, dynamiittirosvot | valkoinen |

- Dynamiittirosvojen rajat pätevät myös Hopeahampaan jengiin.
### 46. TNT:n tähtäys selvemmäksi
- Kun TNT on valittu, räjähdysalue on vihreä, jos kohde on heittoetäisyydellä, ja punainen, jos ei ole.
- Kädestä kohteeseen piirretään heittokaari, joka vaihtaa väriä samalla tavalla.
- Oletuksia: punainen on "ei onnistu" -väri, sama esitys koskee myös muita heitettäviä (savu, palopullo, naulapommi), ja oma ruutu räjähdysalueella näkyy silti erillisenä varoituksena.
### 47. Puoskari (uusi vihollinen)
- 100 HP, revolveri, 2 sidettä, valkoinen laukku. Hoitaa viereistä toveria 35 HP yhdellä toiminnolla.
- Sama harvinaisuus kuin dynamiittirosvolla: 3 pääkallosta alkaen, enintään yksi 3 pääkallossa ja enintään kaksi 4-5 pääkallossa. Todennäköisyydet ovat samat kuin dynamiittirosvon taulukossa (kohta 25), mutta arvonta on oma. Korvaa tavallisen vihollisen, ei tule lisäksi.
- Pelaaja saa saman kyvyn: viereisen toverin voi hoitaa siteellä.

### 48. Vartiokierrokset
- Yksi tietämätön vartija ryhmää kohti kiertää kiinteää 6-10 ruudun reittiä, muut pysyvät paikallaan. Suunta näkyy, kun hiiri on vartijan päällä.

### 49. Ruumiit huomataan
- Ruumis jää kentälle. Vihollinen, joka näkee sen 6 ruudun päästä, hälyttyy ja etsii 3 vuoroa kuolinpaikan ympäriltä, mutta ei tiedä pelaajan paikkaa.
- Ruumiin voi raahata: 1 toiminto, liike puolittuu.

### 50. Näppäinohje F1 ja nopeutus
- F1 näyttää kaikki näppäimet yhdellä ruudulla, ja uusi painallus piilottaa ohjeen (tarkennus käyttäjän huomiosta, oletus). Nyt F1 ei tee mitään, ja kulman kiinteästä ohjeesta puuttuu suurin osa näppäimistä.
- Välilyönti pohjassa vihollisen vuorolla nopeuttaa sen 3-kertaiseksi. Välilyönti päättää myös pelaajan vuoron, joten vihollisen vuorolla alkanut painallus ei saa päättää seuraavaa vuoroa.

### 51. Farmin jälleenrakennus
- Sänky 400 $ (lepo ilmaiseksi), Paja 800 $ (rerollaus 75 -> 50 $), Talli 800 $ (kohdan 40 hevonen tulee 1 vuorossa), Lääkärin huone 1200 $ (vamman hoito 150 -> 100 $), Talo 2000 $ (ei hyötyä, avaa hienomman Eläkkeellä-kuistin).

### 52. Kaupunki muistaa teot
- Pelastettu vanki tulee baarimikoksi ja antaa kerran ilmaisen yön, suojeltu pankki antaa 10 % korkoa kerran (enintään 100 $), pelastettu henkilö tervehtii nimeltä. Hautausmaalle ilmestyy kukkia haudoille, joiden hahmo auttoi monia.

### 53. Viimeisen laukauksen kamera
- Kentän viimeinen tappo näytetään hidastettuna läheltä, enintään 2 sekuntia, ohitettavissa klikkaamalla.

### 54. Kaivosvaunut liikkuvat
- Kaivosvaunua (metalli, half cover) voi työntää kiskoilla: 1 toiminto, 4 ruutua. Tielle jäänyt saa 20-40 vauriota ja siirtyy sivuun. TNT:n voi laittaa kyytiin. Sopii Rautaleuan kaivokseen.

### 55. Vihollisten perkit sopivat aseeseen
- Käyttäjän sääntö: jokaisen vihollisen perkin pitää tukea häntä jollain tavalla, esim. haulikkorosvo ei saa pistooliperkkejä. Koskee myös XP-puiden perkkejä.
- Vihollisten aseperkit ja aseiden parannukset arvotaan edelleen satunnaisesti, mutta vain niistä, jotka vaikuttavat vihollisen omiin hyökkäyksiin. Koskee kaikkia vaikeustasoja.
- Koodin tila: revolverit, haulikot ja kiväärit toimivat jo näin (`foes.gd` usable). Puute: lähitaistelun perkit Parry, Varma isku ja Terävä terä voi saada myös ampuja. Ne kuuluvat vain viholliselle, joka taistelee lähitaisteluaseella.
### 56. Vapaaehtoiset haasteet
- Tehtävässä voi olla yksi lisähaaste, josta saa +50 % rahaa (ei XP:tä): "Ei räjähteitä", "Kukaan ei saa hälyttää", "Vain lähitaistelua" tai "Enintään 10 vuoroa".

### 57. Yö
- Yöllä näköetäisyys on 8 ruutua (päivällä 12), mutta lyhtyjen valaisemat ruudut näkyvät kauempaa. Koskee myös vihollisia. Lampun rikkominen pimentää alueen.

### 58. Uudet tehtävätyypit
- **Hirttäjäiset:** pelasta tuomittu ennen kuin määrätty vuoro tulee.
- **Räjäytystehtävä:** tuhoa sillan tai kaivoksen merkityt tuet, jolloin rakenne romahtaa.
- **Väijytys:** pelaaja sijoittuu ja asettaa TNT:t ennen kuin viholliset saapuvat.

### 59. Ympäristö aseena
- Lampun ampuminen sytyttää alla olevan ruudun (kohdan 23 tuli).
- Vesitornin tuhoaminen kaataa 5 ruudun alueella olevat, ja he menettävät 1 toiminnon.
- Karja-aidan rikkominen laukauksella päästää lauman juoksemaan suoraa linjaa.

### 60. Sää
- Hiekkamyrsky: näköetäisyys 6, laukaus kuuluu 7 ruutua. Sade: tuli sammuu heti, askeleet eivät kuulu ja huomaamisetäisyys on 9. Säätila näkyy ennen tehtävää.
- Yöllä ja säällä yhtä aikaa voimassa on pienin näköetäisyys (oletus).

### 61. Päivän haaste
- Oma pelimuoto päävalikossa. Päivämäärä antaa siemenluvun, joten kaikilla on samana päivänä sama valmis hahmo, aseet, kenttä ja viholliset. Ei vaikuta omaan seikkailuun.
- Tulos on yksi rivi tekstiä, jonka voi kopioida kaverille. Ei vaadi palvelinta.

### 62. Jengit reagoivat
- Kun pelaaja on tehnyt saman pomon sarjasta 5 tehtävää, jengi väijyttää hänet kerran matkalla toiseen tehtävään (3 pääkalloa). Pelaaja voi paeta ilman haittaa. Voitosta saa loottia.

### 63. Junaryöstö liikkuvassa junassa
- Kenttä on liikkuva juna. Vaunusta toiseen pääsee sisällä tai kattoa pitkin. Tavoite on viimeisen vaunun kassakaappi.
- **Jos pelaaja putoaa junasta,** tehtävä epäonnistuu ja hän pakenee automaattisesti. Hahmo jää henkiin.
- **Jos vihollinen putoaa junasta,** hänet lasketaan karanneeksi, ei tapetuksi. Pudonnut nemesis voi tulla vastaan myöhemmin (kohta 42).
- Oletuksia: karanneesta ei saa tappopistettä eikä loottia. Katon läpi vaunuun putoaminen on tavallinen putoaminen, ei junasta putoaminen. Pudonnut toveri palaa kaupunkiin tehtävän jälkeen.
- Toteutusvinkki: juna voi pysyä ruudukossa paikallaan, kun maisema ja raiteet liikkuvat ohi. Silloin liikkumisen, suojien ja näkyvyyden säännöt eivät muutu.
- **Vaunun irrotus:** vaunujen välisen kytkimen voi tuhota (metalli, TNT) tai irrottaa viereisestä ruudusta 2 toiminnolla. Irronneen vaunun viholliset lasketaan karanneiksi. Kassakaapin vaunua ei voi irrottaa.
- **Tunneli:** varoitus näkyy 1 vuoroa ennen. Katolla seisova putoaa junasta, matalana oleva ei. Kesto, pimeys ja ääni: kohta 86.
- **Reunan reiluus:** ennen ampumista näkyy, jos osuma voi työntää junasta. Työntävät potku, Työntö-perkki ja Rautaleuan haulikko.

### 64. Kauppojen nimet kaupungissa
- Rakennusten nimet eivät näy automaattisesti. Kun hiiri on rakennuksen kohdalla, nimi ilmestyy sen yläpuolelle pelkkänä tekstinä ilman laatikkoa.
- Seuraus: nimilaatikko on nyt myös painike, jolla kauppaan mennään. Siksi koko rakennusta pitää voida klikata.
- Oletuksia: hiiren osoitin muuttuu kädeksi, tekstillä on ohut tumma reuna luettavuuden vuoksi, eikä nimi näy, kun kaupan ikkuna on auki. Koskee kaikkia viittä paikkaa (saluuna, kauppa, asekauppa, lääkäri, tallit).
- Seikkailun ensimmäisellä kaupunkikäynnillä kaikki nimet näkyvät 3 sekuntia ja häipyvät sitten. Sen jälkeen nimi näkyy vain hiirellä.

### 65. Kuvat kauppojen listoissa
- Kauppojen listoissa on kuva jokaisesta aseesta ja varusteesta.
- Kuva piirretään pelin omasta voxel-mallista samalla tavalla kuin taistelun asekuvat (`hud.gd`), jolloin kaikki näyttää samalta eikä kuvatiedostoja tarvita.
- Aseiden, puukon, TNT:n ja pommien mallit ovat jo pelissä. Uusi malli tarvitaan 14 esineelle: side, kangas, ruuti, rauta, alkoholi, leikkaussarja, läpäisevät luodit, täyteisluodit, rintalevy, nahkaliivi, ratsastussaappaat, duellistin hansikkaat, teräsvuorattu liivi ja onnenkolikko.
- Oletuksia: samat kuvat myös Aseet- ja Valmistus-ikkunoissa. Kuvat ovat tummalla taustalla ilman laatikkoa.

### 66. Aloitusvarusteet
- Uuden seikkailun hahmolla on aseina vain tier 0 -revolveri ja yksi tier 0 -puukko. Ei haulikkoa eikä TNT:tä (ennen haulikko ja 3 TNT:tä).
- Oletuksia: 1 side ja 60 $ säilyvät, koska ne eivät ole aseita. Prologissa (kohta 41) saa TNT:n lainaksi opettelua varten, mutta se ei jää varusteisiin. Harjoitustila ja vanhat tallennukset eivät muutu.
- Kahden käden aseen paikka on alussa tyhjä.

### 67. Liittolaisen tappaminen
- Jokainen farmari tai apulaissheriffi, jonka pelaaja itse tappaa, vähentää tehtävän palkkiota 25 % alkuperäisestä. Neljä tai useampi vie koko palkkion, mutta palkkio ei mene alle nollan.
- Vihollisten tappamat liittolaiset eivät vähennä palkkiota.
- Liittolaisen tappamisesta ei saa tappopisteitä, loottia, rahaa eikä XP:tä (näin jo pelissä).
- Oletuksia: vähennys lasketaan ennen haasteen +50 % lisää. XP ei vähene. Pelaajan TNT:n, tulen ja romahduksen tapot lasketaan pelaajan tekemiksi. Peli kertoo vähennyksestä heti ja loppuyhteenvedossa. Palkattuun toveriin sääntö ei vaikuta, koska hänen menettämisensä on jo rangaistus.


### 68. Hyökkäysraja, Pimeä kauppa ja laukaus sumusta
Käyttäjä hyväksyi nämä tulkinnat 27.12.2026.
- **Hyökkäysraja:** pelaaja voi hyökätä 2 kertaa vuorossa ja tavallinen vihollinen kerran. Raja laskee hyökkäyksiä, ei luoteja: Fanhammer, macheten kaksoislyönti ja kahden aseen yhteislaukaus ovat yksi hyökkäys. Perkkien Seuraava! ja Slamfire ilmaiset laukaukset eivät kuluta rajaa. Juoksu-ammunta säästää toiminnon mutta kuluttaa rajaa.
  - Oletus: laukaukset ja lyönnit kuluttavat rajaa, heitettävät räjähteet ja savu eivät.
- **Pimeä kauppa:** pelin nykyinen versio jää: takahuoneessa on harvinaisia varusteita ja aina yksi tier II -ase. Asekaupan todennäköisyydet (70/25/5) eivät muutu.
- **Laukaus sumusta:** tavallinen vihollinen ei näe eikä ammu kauempaa kuin 14 ruudusta, koska laukaus kuuluu sinne asti. Vain Tex voi ampua täysin piilosta. Ei koske pelaajaa.
  - Oletus: hiekkamyrskyssä laukaus kuuluu vain 7 ruutua, joten silloin raja on 7.

### 69. Tapot, puukot ja muistelu
Käyttäjä hyväksyi nämä tulkinnat 27.12.2026. Kaikki toimivat koodin mukaan jo näin.
- **Faktiotaistelut ja toverit:** vain pelaajan omat tapot kerryttävät tappopisteitä. Liittolaisten ja tovereiden tapot eivät.
- **Puukot:** kun tehtävä onnistuu, omat heitetyt puukot palautuvat aina, vaikka vihollisia olisi elossa. Paossa ja epäonnistuneessa tehtävässä ne jäävät kentälle.
- **Muistelu:** jos haudan hahmolla on perkki, jota pelissä ei enää ole, se ohitetaan. Sen pistettä ei palauteta.

### 70. Ironman: kesken jätetty taistelu on pako
- Jos pelaaja poistuu taistelusta tai peli sulkeutuu kesken tehtävän, ironmanissa se lasketaan paoksi. Ennen tehtävä alkoi alusta, joten kuoleman pystyi välttämään.
- Hahmo palaa kaupunkiin 1 HP:lla ja yhdellä satunnaisella vammalla, ilman palkkiota, XP:tä, tappoja ja loottia. Hän ei kuole, koska peli voi sulkeutua myös sähkökatkoon.
- F10 kysyy ironmanissa ensin vahvistuksen ja kertoo seurauksen. Tavallisessa tilassa mikään ei muutu.
- Oletuksia: koskee myös jengin väijytystä (kohta 62), koska sen haitaton pako tehdään kentän reunalta. Ei koske prologia, harjoitusta, päivän haastetta eikä muistelua. Kaupungissa peli kertoo, mitä tapahtui.

### 71. Asenäppäimet ja lähitaistelupaikka
Käyttäjän päätös 27.12.2026.

| Näppäin | Ase |
|---|---|
| 1 | yhden käden ase |
| 2 | toinen yhden käden ase (Kaksi asetta) |
| 3 | kahden käden ase, esim. haulikko |
| 4 | lähitaistelu: puukot, machete, kirves tai hakku |
| 5 | TNT ja muut heitettävät (oletus) |
| 6 | side (oletus) |
| 7 | leikkaussarja (oletus) |

- Oletus: näppäimet eivät siirry, vaikka paikka olisi tyhjä. Z, B ja V jäävät pois asenäppäimistä.
- **Puukot ovat lähitaisteluase.** Hahmolla ei voi olla yhtä aikaa puukkoja ja machetea, kirvestä tai hakkua. Heittopuukkoja voi siis käyttää vain, jos puukot on valittu lähitaistelupaikalle. Mukaan mahtuu yhä 3 puukkoa, Isommat taskut -perkillä 5.
- Oletuksia:
  - Vaihto tehdään kaupungissa Aseet-ikkunassa. Käyttämättömät puukot jäävät varastoon parannuksineen.
  - Sama sääntö koskee vihollisia, pomoja ja tovereita (pohjasääntö reiluudesta). Kalkkarolla on vain machete.
  - Kaatuneen puukon voi poimia myös macheten kanssa, mutta se menee varastoon eikä sitä voi käyttää samassa taistelussa.
  - Potku on aina käytettävissä, myös macheten, kirveen ja hakun kanssa.
  - Vanha tallennus, jossa on molemmat: machete, kirves tai hakku jää paikalle ja puukot siirtyvät varastoon.
- **Macheten malli** näyttää litteältä, kun se on selässä. Terän pitää näyttää kolmiulotteiselta samalla tavalla kuin muiden aseiden. Sama tarkistetaan kirveestä ja hakusta.

### 72. Ase ja moodi pysyvät valittuina
- Ampumisen tai lyömisen jälkeen sama ase ja sen moodi (esim. pää, 2 piippua, Fanhammer) pysyvät valittuina. Ennen valinta nollautui jokaisen toiminnon jälkeen.
- Valinta pysyy vain oman vuoron ajan. Uusi vuoro alkaa puhtaalta pöydältä: ase ja moodi nollautuvat (käyttäjän vahvistus 27.12.2026). Tarkoitus on, että saman laukauksen voi tehdä vuorossa kahdesti ilman uusia valintoja.
- Oletuksia:
  - Jos moodi ei enää onnistu (esim. 2 piippua, mutta vain yksi panos), se vaihtuu tavalliseen. Kun viimeinen puukko on heitetty, valituksi tulevat nyrkit.
  - Tyhjä ase pysyy valittuna, jotta sen voi ladata heti [R]:llä.
  - Esc tai aseen oma näppäin palauttaa liikkumiseen.
  - TNT ja muut heitettävät poistuvat valinnasta heiton jälkeen, ettei toista heitä vahingossa.

### 73. Koko näytön tila
- Pelin voi vaihtaa koko näytölle ja takaisin ikkunaan (käyttäjän pyyntö 27.12.2026).
- Oletuksia:
  - F11 vaihtaa tilaa kaikissa näkymissä: valikossa, kaupungissa, taistelussa ja hautausmaalla. Myös kesken vihollisen vuoron.
  - Päävalikossa on valinta "Koko näyttö", ja F11 lisätään F1-ohjeeseen.
  - Peli muistaa valinnan. Ensimmäisellä kerralla se avautuu ikkunaan kuten nyt.
  - Reunaton koko näyttö, jotta toiseen ohjelmaan voi vaihtaa sujuvasti.

### 74. Hahmon luonti
Käyttäjän pyyntö 27.12.2026: aseenkantoluvan (kohta 37) jälkeen avautuu ruutu, jossa muokataan luvassa valittua mies- tai naishahmoa. Hahmo näkyy isona, ja muutokset näkyvät heti. Ulkonäkö ei vaikuta mihinkään lukuun, osumiin eikä suojaan.

Järjestys (käyttäjän päätös 27.12.2026): vaikeus ja tallennustapa, aseenkantolupa, hahmon luonti, prologi (tai sen ohitus) ja kaupunki. Prologi pelataan omalla hahmolla. Prologin loppuikkunan nappi on "Lähde kostamaan" (käyttäjä hyväksyi). Oletus: jos prologin keskeyttää, nimi ja ulkonäkö säilyvät eikä niitä tarvitse tehdä uudelleen.

Osiot ovat käyttäjän, vaihtoehdot oletuksia:

| Osio | Vaihtoehdot |
|---|---|
| Hiustyyli, mies | kalju, lyhyt, sivujakaus, olkapituinen, poninhäntä |
| Hiustyyli, nainen | lyhyt, olkapituinen, pitkä (nykyinen), letti, nuttura |
| Hiusten väri | musta, tummanruskea, ruskea, punainen, vaalea, harmaa, valkoinen |
| Ihon väri | 6 sävyä vaaleasta tummaan |
| Kasvot | 4: tavallinen, tuimat kulmat, arpi, pisamat |
| Kehon tyyppi | thin, medium (nykyinen), large |
| Parta, mies | ei partaa, sänki, viikset (nykyinen), pukinparta, täysparta, pitkä parta |
| Parran väri | samat kuin hiuksissa, oletuksena sama väri kuin hiuksilla |
| Päähine | leveälierinen (nykyinen), matala huopahattu, knalli, huivi, ei päähinettä |
| Yläosa | pitkä takki (nykyinen), lyhyt nahkatakki, pelkkä liivi ja paita, poncho |
| Alaosa | farkut (nykyiset), nahkahousut, naiselle myös pitkä hame |
| Huivi kaulassa | on tai ei |
| Vaatteiden värit | 8 väriä erikseen päähineelle, yläosalle, liiville, housuille ja huiville |

- Oletuksia:
  - Napit "Arvo hahmo" ja "Palauta", ja hahmoa voi pyörittää hiirellä. Valmiin hahmon saa hyväksyä heti muuttamatta mitään.
  - Kaikki vaatteet ovat ilmaisia ja valittavissa alusta asti, molemmille sukupuolille hametta lukuun ottamatta.
  - Hiukset, parran ja vaatteet voi vaihtaa myöhemmin ilmaiseksi kaupungin Hahmo-ikkunassa. Kasvot, iho ja kehon tyyppi ovat pysyviä.
  - Ulkonäkö tallentuu seikkailuun ja hautaan, joten hautausmaan muistelussa hahmo näyttää samalta kuin eläessään.
  - Toverit ja päivän haasteen hahmo saavat ulkonäkönsä arvalla samoista vaihtoehdoista. Vihollisten ulkonäkö: kohta 78.
  - Vanha tallennus saa nykyisen ulkonäön, ja sen hahmoa voi muokata kerran kokonaan kaupungissa.
  - Aseiden paikat selässä ja lonkalla siirtyvät kehon tyypin mukaan, etteivät ne leiju tai uppoa takkiin.

### 75. Eliittikentät
- Eliittikenttä on tavallinen tehtävä samoilla säännöillä, mutta sen pääkallot ovat verisiä (kartalla ja tehtävän tiedoissa).
- Vihollisten määrä puolitetaan ja pyöristetään aina ylöspäin, esim. 9 -> 5 (käyttäjän päätös).
- Perkkien määrä tuplataan: ensin arvonta ja pääkalloraja kuten kohdassa 10, sitten kerrotaan kahdella. Koskee XP- ja tappoperkkejä erikseen. Jos sopivat perkit loppuvat, vihollinen saa ne, jotka sopivat.
- Eliittivihollinen hyökkää kahdesti vuorossa. Tavallisella vihollisella raja on yksi.
- Eliittitehtävän rahapalkkio on +50 %. XP ei muutu.
- Eliitin tappo on yksi tappo kuten muutkin. Tappolaskuri laskee sieluja (käyttäjän päätös).
- Oletukset:
  - Eliittivihollisella on vähintään 1 XP-perkki ja 1 tappoperkki, jotta Helpon yhden pääkallon eliitti ei jää ilman perkkejä.
  - Yhden pääkallon eliiteillä ei ole valmista vammaa.
  - Noin joka viides tehtävä on eliitti. Pomotaistelut, nemesistehtävä, prologi ja päivän haaste eivät ole eliittejä.
  - Liittolaisten määrä ei puolitu faktiotaisteluissa.
  - Vihollisten määrä näkyy tehtävän tiedoissa puolitettuna.

Perustelu: ilman toista hyökkäystä eliittikenttä olisi tavallista helpompi. Näillä säännöillä se on yhtä vaikea tai hieman vaikeampi. Ideointisession yksinkertainen malli (Normaali, voitto-% ilman liikettä, sivustoja ja räjähteitä, vain vertailuun):

| Hahmo | Kenttä | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|---|
| Keskivaihe | tavallinen | 98 | 50 | 10 | 2 | 0 |
| Keskivaihe | eliitti | 98 | 50 | 11 | 4 | 0 |
| Loppuvaihe | tavallinen | 100 | 98 | 77 | 42 | 21 |
| Loppuvaihe | eliitti | 100 | 98 | 68 | 33 | 15 |

### 76. Nimetyt viholliset
- Vähintään 3 pääkallon kentillä voi olla yksi nimetty vihollinen, joka käyttää pomon tekoälyä. Enintään yksi kentässä. Koskee tavallisia ja eliittikenttiä.
- Sama pohja kuin nemesiksellä (kohta 42): satunnainen nimi, **150 HP** (käyttäjän päätös), kaksi laukausta vuorossa. Karkaa alle 30 % HP:lla ja voi tulla vastaan toisessa kentässä.
- Oletukset:
  - XP-perkkejä on vähintään 2, ja ensimmäiset kaksi ovat aina Sitkeä ja sen jatko (+20 ja +20 max HP), joten hänellä on vähintään 190 HP. Käyttäjä pyysi vähintään kaksi HP-perkkiä.
  - Tappoperkkejä on pääkallorajan verran, ja 30 %:n todennäköisyydellä yksi enemmän. Näin keskiarvo on 5 pääkallossa 8,5.
  - Todennäköisyys 3 pääkallossa 15 %, 4:ssä 25 %, 5:ssä 35 %.
  - Hän korvaa yhden tavallisen vihollisen, joten määrä ei kasva.
  - Eliittikentässä hänenkin perkkinsä tuplataan.
  - Ei esiinny pomotaisteluissa eikä nemesistehtävässä, joten nimettyjä on aina enintään yksi.
  - Karannut nimetty muistetaan perkkeineen, ja hän on seuraava, joka tulee vastaan. Muistissa on yksi kerrallaan. Nemesis tallennetaan erikseen.
  - Kaatunut nimetty pudottaa aina aseensa.

### 77. Toverien terveys
- Palkatun toverin HP ja vammat säilyvät kentästä toiseen. Vaurio ei parane itsestään. (Koodissa jo 27.12.2026.)
- Kun pelaaja yöpyy saluunassa, myös toverit yöpyvät ja saavat täydet HP:t. Ei lisämaksua. (Koodissa jo.)
- **Uusi:** lääkäri parantaa toverin HP:t maksua vastaan. Päivä ei vaihdu, joten kartan tehtävät pysyvät.
- Oletukset:
  - Hinta on 15 $ toverilta, täydet HP:t. Tinkijä-alennus koskee sitäkin. Huone yöksi maksaa 20 $ ja parantaa kaikki, joten lääkäri ei saa olla kalliimpi.
  - Toverien vammat hoidetaan samassa lääkärin ikkunassa (150 $ kuten pelaajalla). Nyt nappi on vain saluunan toverilistassa. Se saa jäädä sinnekin.
  - Yö tallissa antaa toverillekin +25 HP kuten pelaajalle. Nyt toveri ei saa siitä mitään.
  - Kaupungissa näkyy toverin HP, ja peli varoittaa ennen tehtävää, jos hänellä on alle puolet HP:sta.

### 78. Vihollisten ulkonäkö vaihtelee
- Vihollisissa on miehiä ja naisia, ja jokaisella on oma ulkonäkönsä: vaatteet, värit, hiukset, iho, kasvot ja keho. Käyttäjän pyyntö 27.12.2026.
- Käytetään hahmon luonnin osia (kohta 74, looks.gd). Ulkonäkö ei vaikuta taisteluun.
- Oletukset:
  - Noin 40 % vihollisista on naisia, sama osuus kuin tovereissa.
  - Samassa kentässä ei ole kahta samannäköistä. Ulkonäkö arvotaan kentän siemenluvusta, joten uusi yritys näyttää samat viholliset.
  - Viholliset käyttävät tummempia ja likaisempia värejä kuin toverit, ja rosvoilla on huivi kasvoilla. Liittolaisilla ei ole koskaan huivia kasvoilla.
  - Nimetty vihollinen ja nemesis säilyttävät ulkonäkönsä, sukupuolensa ja nimensä, kun heidät kohtaa uudestaan. Naisille arvotaan naisen nimi.
  - Myös farmarit, apulaissheriffit, vangit ja muut sivulliset vaihtelevat.
  - Viisi pomoa eivät muutu.
- Jokaisella tyypillä on yksi tuntomerkki, joka ei koskaan vaihdu:

| Vihollinen | Pysyvä tuntomerkki |
|---|---|
| Rosvo ja haulikkorosvo | huivi kasvoilla, ase kädessä |
| Tarkka-ampuja | oliivinvihreä poncho |
| Dynamiittirosvo | oranssi huivi ja punainen liivi |
| Norsunmetsästäjä | vaalea leveälierinen hattu ja vaalea takki |
| Puoskari | valkoinen laukku ja punainen huivi |
| Jengin jäsen | jengin värinen huivi ja liivi |
| Nimetty vihollinen ja nemesis | oma komeampi asu (kohta 79) ja kultainen huivi |
| Farmari / apulaissheriffi | olkihattu / keltainen liivi |

### 79. Bossiketju: vihollinen kasvaa tappamalla sinut
Käyttäjän päätös 27.12.2026. Ketju: **vihollinen -> bossi -> bossi+1 -> bossi+2 -> merkittävä bossi**.

- Kun tavallinen vihollinen tappaa pelaajan hahmon, hänestä tulee nimetty bossi (kohta 76). Hän ottaa hahmon aseet ja käyttää niitä (kohta 141 korvaa aiemmat säännöt aseen vaihtumisesta).
- Kun nimetty bossi tappaa hahmon, hän säilyttää nimensä, ulkonäkönsä ja perkkinsä ja saa yhden uuden perkin. Näillä perkeillä ei ole ylärajaa.
- Kun hän on tappanut hahmon **kolmesti bossina**, hänestä tulee merkittävä bossi, ja kartalle avautuu hänen oma tehtävähaaransa. Se toimii kuten viiden tarinapomon haarat, mutta siinä on 5 tehtävää, ja viides on taistelu häntä vastaan.
- **Myös ladattu kuolema kasvattaa tappajaa** (käyttäjän päätös): "Lataa tallennus" ei pyyhi tappoa pois. Tappaja poistuu siitä kentästä, tilalle tulee tavallinen vihollinen, ja tappaja ilmestyy kartalle omana tehtävänään.
  - Oletus: hän saa kopion hahmon aseesta. Ladatun tallennuksen hahmo pitää omansa, koska aseen menetys tekisi uudesta yrityksestä vaikeamman.
  - Oletus: kopio on samaa tasoa, enintään tier III, kohta 137, ja sen saa hänen kuollessaan. Siksi bossi pudottaa ladatuista kuolemista enintään yhden aseen, ettei kuolemalla voi monistaa aseita.
  - Oletus: tappo tallennetaan heti kuoleman hetkellä, joten pelin sulkeminen ei auta.
  - Oletus: jos tappaja on muistettu bossi omassa tehtävässään, hän pysyy siinä uutta perkkiä vahvempana. Tehtävä on vapaaehtoinen, joten pelaaja ei jää jumiin. Sama pätee merkittävän bossin viidenteen tehtävään.
  - Oletus: ei koske prologia, harjoitusta, päivän haastetta eikä hautausmaan muisteluja. Viisi tarinapomoa eivät kasva.
- **Kartalla näkyvät vain viimeisin nemesis ja merkittävän bossin haara, aluksi sen ensimmäinen tehtävä** (käyttäjän päätös). Haarasta näkyy yksi tehtävä kerrallaan kuten tarinapomoilla, ja seuraava avautuu, kun edellinen on voitettu. Viimeisin nemesis on se, joka tappoi pelaajan viimeksi. Muut bossit tulevat vastaan sattumalta 3-5 pääkallon kentissä (kohta 76) tai tehtävätyypissä "Tapa pomo".
  - Oletus: "Tapa pomo" on uusi sivutehtävä, 3-5 pääkalloa. Kohde on joku elossa oleva bossi, joka ei ole kartalla (kohta 81). Kohteen nimi näkyy vasta kentässä.
  - Sattumalta tuleva nimetty on aina joku elossa olevista bosseista (kohta 81). Kentässä on enintään yksi nimetty.
- Oletukset:
  - Tavallisena tehty ensimmäinen tappo nostaa bossiksi eikä kuulu kolmeen. Tavallinen vihollinen tarvitsee siis yhteensä neljä tappoa.
  - Uusi perkki arvotaan sopivista XP- ja tappoperkeistä. Jos sopivia ei enää ole, hän saa +10 max HP.
  - Karkaaminen antaa edelleen yhden perkin, enintään 3 kertaa. Vain tapoista tulevilla perkeillä ei ole rajaa.
  - Haaran pääkallot ovat 1, 2, 3, 4 ja 5. Neljäs tehtävä on leirin sijainnin varastaminen kuten muissakin haaroissa.
  - Haara ei ole pakollinen pelin voittamiseen. Kun hahmo kuolee, haaran eteneminen alkaa alusta.
  - Bossien määrällä ei ole ylärajaa, eikä kukaan unohdu (käyttäjän päätös). Uusiutuminen pysähtyy kolmeen (kohta 81), joten määrä kasvaa yli sen vain, kun joku tappaa pelaajan. Merkittäviä bosseja on yksi kerrallaan: muut kolme tappoa saaneet odottavat vuoroaan tasolla +2.
  - Kun bossi kuolee, hän on lopullisesti poissa ja pudottaa kaikki uhriensa aseet, jotka hänellä on (enintään tier III, kohta 137).
  - 1-2 pääkallon tehtävässä hän hyökkää kerran vuorossa kuten ennen (kohta 42).

**Bossien ulkonäkö** (käyttäjän päätös): vihollisen oma ulkonäkö tallennetaan, ja hän saa siitä komeamman asun. Kasvot, iho, hiukset, parta, keho ja sukupuoli pysyvät aina samoina, joten pelaaja tunnistaa tappajansa.

Oletukset asun kasvamisesta. Jokainen vaihe säilyttää edelliset koristeet:

| Vaihe | Asu |
|---|---|
| Bossi | omat vaatteet uusina ja syvemmissä väreissä, kultainen huivi, hopeasolki ja yksi koriste |
| Bossi+1 | toinen koriste ja kirjailtu liivi |
| Bossi+2 | kolmas koriste ja koristeltu pitkä takki |
| Merkittävä bossi | takissa punainen vuori ja kultaiset reunat, hattu kultanauhalla |

- Bossin huivi on kaulalla eikä kasvoilla, joten kasvot näkyvät aina (käyttäjän päätös). Tavallisilla rosvoilla huivi pysyy kasvoilla.
- Koristeet arvotaan: sulka hatussa, kaksi panosvyötä ristissä, turkiskaulus, kellon ketju, silmälappu, karjansarvet hatussa, hopeakannukset, luukaulakoru. Uusi bossi saa ensin koristeen, jota muilla elossa olevilla ei ole. Jos kaikki kahdeksan ovat käytössä, sama saa toistua.
- Kaikki sopivat 1800-luvun länteen: ei hehkuvia osia eikä koneita.
- Satunnaisesti tuleva nimetty saa arvotun ulkonäön ja bossin asun.
- Jokaisesta tapetusta hahmosta hän saa yhden kallon vyölleen ja nimensä viereen.

### 80. Etsintäkuulutustaulu ja palkkiot
Käyttäjän päätös 27.12.2026.

- Kaupungissa on ilmoitustaulu, jossa on lappu jokaisesta sillä hetkellä etsintäkuulutetusta bossista.
- Lapussa on bossin kuva (mugshot), nimi, palkkio ja hänen rikoksensa.
- Jokainen tapettu pelaajan hahmo nostaa bossin palkkiota ja lisää rikoksen listaan.
- Kuva päivittyy aina, kun bossin ulkonäkö muuttuu (kohta 79).
- Oletukset:
  - Palkkio on 100 $ + 100 $ jokaisesta tapetusta hahmosta. **Ei kattoa** (käyttäjän päätös: bossi saa joka taposta perkin ja vahvistuu liian nopeasti farmattavaksi). Se maksetaan tehtävän oman palkkion lisäksi, kun pelaajan puoli tappaa bossin missä tahansa kentässä.

| Tapettuja hahmoja | 0 (karannut) | 1 | 2 | 3 | 4 | 10 |
|---|---|---|---|---|---|---|
| Palkkio | 100 $ | 200 $ | 300 $ | 400 $ | 500 $ | 1100 $ |

  - Taulussa ovat kaikki elossa olevat bossit, myös tason 0 bossit (kohta 81), ja ne viisi tarinapomoa, jotka ovat vielä elossa. Suurin palkkio on ensimmäisenä.
  - Tarinapomon palkkio on hänen nykyinen tehtäväpalkkionsa, joten siitä ei tule lisää rahaa. Rikoksena on farmin poltto ja kultakalan murha.
  - Tapetuista hahmoista kirjataan vain nimi, esim. "Murhasi Bob Virtasen". Asetta ja paikkaa ei näytetä (käyttäjän päätös 29.12.2026). Jokaisella on lisäksi yksi arvottu pikkurikos, esim. karjavarkaus tai korttihuijaus. Listassa näkyy enintään 5, uusimmat ensin.
  - Kuva on pelin oma malli edestä, päästä hartioihin, seepian värisenä. Kasvot näkyvät, koska huivi on kaulalla.
  - Lapun nappi "Näytä kartalla" on vain niillä, joilla on tehtävä kartalla: viimeisin nemesis, merkittävä bossi ja tarinapomot. Muiden lapussa lukee "Olinpaikka tuntematon".
  - Kun bossi kuolee, lapussa on leima KUOLLUT seuraavaan tehtävään asti, ja sitten lappu poistuu.
  - Taulu on saluunan seinällä kadun puolella, ja nimi näkyy hiirellä kuten kaupoilla (kohta 64).

**Lappu ja kirja tehdään voxeleista** (käyttäjän päätös 27.12.2026): paperi, naula, sivut, kehykset, kuvat, otsikko, nimi, palkkio ja KUOLLUT-leima. Lapussa on lisäksi pintaa ja grafiikkaa: taitokset, tahrat, luodinreiät, tähti ja revolverit. **Reunoissa on vain kevyttä kulumaa, ei repaleita** (käyttäjän päätös).
- Oletus: rikokset ja nappien tekstit ovat tavallista fonttia, jotta ne pystyy lukemaan.
- Mallikuvat (käyttäjä: "muuten hyvä", reunat siistittiin sen jälkeen): `../mallikuvat/etsintakuulutus_lappu.png` ja `etsintakuulutus_kirja.png`. Kuvien koodi on tiedostossa `etsintakuulutus_voxelit.gd.txt`.

**Zoomaus** (käyttäjän päätös): kun etsintäkuulutusta klikkaa, se zoomaantuu isoksi ruudulle. Koskee taulun lappuja ja kirjan bosseja.
- Oletukset: taulussa lapuista näkyy vain kuva, nimi ja palkkio, ja rikokset ja "Näytä kartalla" ovat zoomatussa lapussa. Zoomaus sulkeutuu Esc-näppäimellä tai klikkaamalla lapun viereen. Kirjasta zoomattu bossi on mustavalkoinen valkoisella sivulla.

**Etsintäkuulutuskirja** (käyttäjän päätös 27.12.2026): kun bosseja on liikaa taululle, lappujen tilalla on tauluun naulattu avoin kirja, johon kaikki bossit on listattu. Kirjan sivut ovat valkoiset ja kuvat mustavalkoiset. **Kirjassa bossit ovat aakkosjärjestyksessä.** Käyttäjä hyväksyi kirjan taiton.
- Oletukset:
  - Taululle mahtuu 10 lappua. Kirja tulee, kun etsintäkuulutettuja on 11 tai enemmän, tarinapomot mukaan lukien. Kun määrä laskee kymmeneen, laput palaavat.
  - Aukeamalla on 4 bossia, 2 kummallakin sivulla. Tiedot ja napit ovat samat kuin lapuissa. Aakkoset menevät sukunimen mukaan, ja nimi on muodossa "Harju, Amos". Tarinapomot ovat koko nimensä mukaan, esim. Kalkkaro ja Musta Jack. Sivua käännetään nuolista, nuolinäppäimillä tai rullalla.
  - Iso rautanaula menee kirjan keskeltä läpi. Naula ei saa peittää kuvaa eikä tekstiä.
  - Kuolleen bossin päälle tulee punainen leima KUOLLUT, joka on kirjan ainoa väri.
  - Kirja näkyy myös kaupungin mallissa taulun paikalla.
  - Kun kirja ilmestyy ensimmäisen kerran, kaupungissa on ilmoitus: "Sheriffiltä loppuivat naulat."

### 81. Bossit uusiutuvat
Käyttäjän päätös 27.12.2026.

- Seikkailun alussa maailmassa on kolme tason 0 bossia (käyttäjä muutti viidestä, jotta kirja ei tule liian nopeasti, kohta 80). Taso 0 = nimetty bossi (kohta 76), joka ei ole vielä kasvanut (kohta 79).
- Jos tason 0 bosseja on alle kolme, uusia ilmestyy yksi joka kuudes vuorokausi (käyttäjä muutti kolmesta), kunnes heitä on taas kolme.
- Oletukset:
  - Vain tason 0 bossit lasketaan kolmeen. Kun bossi kasvaa tasolle +1, hänen paikkansa vapautuu. Tarinapomoja ei lasketa.
  - Kuuden vuorokauden laskuri alkaa, kun määrä laskee alle kolmen, ja alkaa alusta jokaisen uuden bossin jälkeen. Sekä tehtävä että yöpyminen vievät yhden vuorokauden kuten nyt.
  - Uudesta bossista ilmestyy heti lappu tauluun ja lyhyt ilmoitus kaupunkiin, esim. "Uusi etsintäkuulutus: Silas Korpi, 100 $".
  - Bossille arvotaan valmiiksi nimi, ulkonäkö, ase ja perkkien järjestys. Kentässä käytössä on pääkallojen mukainen määrä (kohdat 10 ja 76) ja lisäksi tapoista ja karkaamisista saadut perkit. Sama bossi sopii siis 3-5 pääkallon kenttiin.
  - Uudessa seikkailussa hahmojen tappajat säilyvät, ja tason 0 bosseja täydennetään heti kolmeen.
  - Vanha tallennus saa kolme bossia, kun se avataan.

### 82. Vikaraporttinappi
- Yksi näppäin tallentaa pelin tilanteen, kun pelaaja näkee jotain outoa. Testaaja toistaa vian sen avulla (käyttäjä hyväksyi 27.12.2026).
- Oletuksia:
  - Näppäin on F8, ja se toimii taistelussa, kaupungissa, kartalla, valikoissa ja vihollisten vuorolla. Se ei kuluta mitään eikä muuta pelin tilaa tai arvontoja.
  - Kuva otetaan ennen kuin mitään ikkunaa näytetään. Sen jälkeen voi kirjoittaa lyhyen kuvauksen tai jättää sen tyhjäksi. Enter tallentaa, Esc peruu.
  - Raportti on oma kansionsa `user://viat/<aika>/`: kuva, kuvaus, pelin versio, kentän siemen ja tyyppi, tehtävän tai harjoituksen valinnat, seikkailun tallennus, vuoro, kaikkien hahmojen paikka, HP, toiminnot, aseet, luodit, perkit ja vammat sekä taistelun viimeiset 30 tapahtumaa ja virheilmoitusta.
  - Vain omalle koneelle, mitään ei lähetetä verkkoon. Lopuksi peli näyttää "Vika tallennettu" ja kansion sijainnin.
  - Näppäin mainitaan ohjeissa ja valikossa. Raportit eivät poistu itsestään.

### 83. Ostoskärry ja kassakone
- Kaupassa tavarat kerätään ensin ostoskärryyn. Pelaaja näkee, mitä on ostamassa, ja maksaa kaiken kerralla (käyttäjän idea 27.12.2026).
- Ostosta kuuluu kassakoneen kilahdus (käyttäjä).
- Oletuksia:
  - Kärry on kaupan listan vieressä: tavaran kuva, nimi, määrä ja hinta, alla yhteensä ja "Rahaa jää". Tavaran klikkaus lisää yhden, kärryn miinusnappi poistaa yhden. "Maksa" ostaa kaiken, "Tyhjennä" tyhjentää.
  - Koskee kauppaa, asekauppaa ja takahuonetta. Jokaisella on oma kärry.
  - Kärryyn ei voi lisätä enempää kuin rahat, varasto ja kantoraja sallivat. Kielletty nappi kertoo syyn: "Ei rahaa", "Loppu" tai "Täynnä". Varasto ja rahat muuttuvat vasta maksettaessa.
  - Aseen näkee kärryssä tieriineen ja parannuksineen. Sama yksilöllinen ase voi olla kärryssä vain kerran.
  - Ikkunan sulkeminen tyhjentää kärryn. Sitä ei tallenneta.
  - Lääkäri, saluuna, asesepän työt ja myynti toimivat yhdellä klikkauksella kuten nyt, koska niissä ei kerätä tavaroita. Kilahdus kuuluu aina, kun rahaa vaihtaa omistajaa, mutta vain kerran maksua kohti.
  - Kilahdus tehdään samalla tavalla kuin pelin muut äänet ja noudattaa ääniasetusta.

### 84. Vapaa kamera ja kävely kaupungissa
- Pelaaja kääntää kuvakulmaa kaupungissa vapaasti ja kävelee siellä vapaasti (käyttäjän idea 27.12.2026).
- Oletuksia:
  - **Kamera** seuraa hahmoa. Hiiren oikea nappi pohjassa kääntää sitä portaattomasti ympäri ja ylös-alas (15-70 astetta), Q ja E kääntävät 45 astetta kuten taistelussa ja rulla zoomaa. Kamera ei mene maan eikä rakennusten sisään.
  - **Kävely:** WASD ja nuolet liikuttavat hahmoa kuvakulman mukaan, myös vinosti ja ilman ruudukkoa. Shift juoksee. Maan klikkaus kävelee siihen. Seinien, esineiden ja kaupungin reunan läpi ei pääse.
  - **Kauppoihin:** oven lähellä näkyy paikan nimi ja "F: avaa". Rakennuksen klikkaus kävelee ovelle ja avaa paikan kuten nyt, joten nopea tapa säilyy.
  - Hahmon peittävä rakennus muuttuu läpikuultavaksi. Avoin ikkuna pysäyttää kävelyn ja kameran.
  - Kauppojen nimet (kohta 64), taulu ja alareunan napit toimivat kuten ennen kaikista kuvakulmista.
  - Rakennusten takaseinät ja kaupungin reunat pitää tarkistaa, koska kamera on tähän asti näyttänyt ne vain edestä.
  - Päävalikon taustakaupunki ei muutu.

### 85. Aseenkantolupa on paperi
- Seikkailun alussa täytettävä aseenkantolupa (kohta 37) näyttää oikealta paperilta, ei tavalliselta ikkunalta (käyttäjän idea 27.12.2026).
- Oletuksia:
  - Sama voxelipaperi kuin etsintäkuulutuksissa (kohta 80), mutta siistimpi: suorat reunat, yksi taitos, koristekehys ja sheriffin tähti. Pienet tekstit ovat tavallista fonttia, jotta ne on helppo lukea.
  - Otsikko "Aseenkantolupa", "Pölylaakson sheriffi myöntää tämän luvan kantaa asetta", rivit etunimelle ja sukunimelle sekä ruudut Mies ja Nainen. Nimet kirjoitetaan suoraan paperin viivoille.
  - Alareunassa on allekirjoitusviiva, johon hahmon nimi piirtyy käsialalla kirjoittaessa. "Allekirjoita" lyö paperiin punaisen leiman "Hyväksytty" ja jatkaa hahmon luontiin noin sekunnin päästä. Klikkaus ohittaa odotuksen.
  - Käsialafontissa pitää olla å, ä ja ö, ja sen lisenssin pitää sallia jakelu pelin mukana. Muuten käytetään pelin omaa fonttia kursiivina.
  - Nimen säännöt, Enter ja Takaisin-nappi toimivat kuten ennen. Sama paperi näkyy, kun vanhan tallennuksen hahmo allekirjoittaa luvan.

### 86. Pidemmät ja pimeät tunnelit
- Tarkentaa kohtaa 63. Käyttäjän päätökset 27.12.2026: tunnelin ääni on ärsyttävä ja vaihdetaan, tunneli kestää useamman kierroksen, ja se toimii keinotekoisena yönä.
- **Ääni** (oletus: tarkoittaa junan pillin vihellystä varoitusvuorolla): vihellys pois. Tilalle hiljainen, matala kumina, joka voimistuu tunneliin tultaessa. Tunnelissa junan ääni on vaimea ja kumiseva. Ei kimeitä eikä äkillisiä ääniä.
- **Kesto** (oletus): 2-3 kierrosta, arvotaan kentän siemenestä. Varoitus näkyy vuoroa ennen ja kertoo keston: "Tunneli tulee, kestää 3 vuoroa". Tunnelissa näkyy, montako vuoroa on jäljellä. Seuraava varoitus tulee aikaisintaan 4 vuoroa tunnelin päättymisen jälkeen.
- **Pimeys:** samat säännöt kuin yöllä (kohta 57): näkö 8 ruutua molemmilla puolilla, valaistut ruudut näkyvät kauempaa ja lyhdyt syttyvät. Lyhdyn rikkominen pimentää. Jos on jo yö, näkö ei lyhene lisää. Näkö palautuu heti, kun juna tulee ulos.
  - Vaunuissa pitää olla lyhtyjä, jotta valolla on merkitystä (oletus: 1-2 vaunua kohti). Kellonaika ja oikean yön muut säännöt eivät muutu.
- **Katto** (oletuksia): tunneliin tultaessa katolla seisova putoaa junasta ja matalana oleva ei, kuten ennen. Koko tunnelin ajan katolla ei voi nousta seisomaan eikä sinne voi kiivetä. Matalana voi ampua ja laskeutua viereisiä tikkaita alas, mutta ei muuten liikkua. Vihollisia koskevat samat säännöt.
- Maisema on koko tunnelin ajan tummaa kalliota, eikä yksi kaari vain pyyhkäise ohi.

### 87. Kävelyalue piiloon piilotetuista kerroksista
- Kun ylempi kerros on piilotettu, sen kävelyalueen ruutuja ei näytetä, koska ne peittävät näkyvyyttä (käyttäjän päätös 27.12.2026).
- Oletuksia: koskee sekä F-näppäimellä piilotettuja kattoja että hahmon päältä itsestään piilotettuja ruutuja. Sama koskee reittiä, vartiointialueita ja lankojen varoituksia piilotetussa kerroksessa. Alue palaa heti, kun kerros näytetään. Säännöt eivät muutu, vain piirto. Piilotettuun ruutuun ei voi vahingossa kävellä klikkaamalla.
- Vihje: `battle.gd` täyttää `_range_overlay`-ruudut katsomatta `_is_shown(c)`-tulosta. Alue pitää piirtää uudelleen myös, kun kattojen tila vaihtuu.

### 88. Vähemmän ohjeita, valikoima vaihtuu joka vuorokausi
- Pelaaja saa itse tutkia ja päätellä. Turhat ohjetekstit poistetaan, eikä uusia lisätä (käyttäjän linjaus 27.12.2026). Osa tiedoista siirtyy muistikirjan tietosivulle (kohta 92).

**Muutettavat ja säilyvät tekstit (käyttäjän valinnat 27.12.2026):**

| Paikka | Teksti |
|---|---|
| Saluunan nimi | "Saluuna" |
| Tallien nimi | "Tallit" |
| Saluunan huone | "Täydet HP:t. Päivä vaihtuu." |
| Heinissä tallissa | "Parantaa HP:ta. Päivä vaihtuu." |
| Asekauppa | "Hylly vaihtuu joka vuorokausi." |
| Kauppa ja pimeä kauppa | "Varasto vaihtuu joka vuorokausi." (sanamuoto oletus) |
| Lääkäri, ei vammoja | "Olet terve." |
| Aseseppä | perkkien selitys säilyy ennallaan |
| Farmi | "Rosvot polttivat farmin. Voit rakentaa sen uudelleen." Ehdotus, ei päätehtävä: farmi on vapaaehtoinen. |
| Eliittikenttä | vain nimi ja veriset pääkallot, kartalla ja taistelun alussa |

**Pois kokonaan näkymistä:**
- Toverit-ikkunan selitys (kertamaksu, ehdokkaiden vaihtuminen, paraneminen) ja haavoittuneen toverin varoituksen selitys. Varoitus itse, nimi ja HP jäävät.
- Aseet-ikkunan "Mukaan mahtuu...", hahmon luonnin "Ulkonäkö ei vaikuta peliin...", kartan "Valitse tehtävä. Uudet tehtävät..." ja pomojen taktiikkavihjeet kartalla.
- Junan "varo reunoja" ja "Kassakaappi on veturin takana", vartijan reitin selitys ja "Raahaat ruumista, liike on puolet".
- Yön teksti kokonaan. Tilalle aurinkokompassi (kohta 93).

**Lyhenevät:** tunneli: "Tunneli!" ja kesto. Vaanija: "Rosvo!". Lyhty: "Ammu lyhty". Savupommi ja polttopullo: vain "Heitä savupommi" ja "Heitä polttopullo". Uusi taso: "Uusi taso!".

- Säilyvät: osumaprosentit, vauriot ja hinnat, perkkien ja tavaroiden kuvaukset, näppäimet, ironman-varoitus, "olet vaara-alueella" ja prologin opastus.
- **Asekaupan hylly** vaihtuu joka vuorokausi, ei voitetusta tehtävästä (käyttäjä). Oletus: kaupan varasto ja pimeä kauppa samoin, koska niissä on sama teksti ja yöpymistä rajoitetaan (kohta 94).
- Oletus: vuorokausi vaihtuu yöpymisestä ja jokaisesta tehtävästä kuten nyt, myös paosta. Todennäköisyydet eivät muutu: hyllyssä on ainakin yksi tier II -ase 26 %:n todennäköisyydellä.

### 89. Farmi ja hautausmaa ovat paikkoja
- Farmille lähdetään kaupungin kadun päästä, ja hautausmaa on kaupungin takana (käyttäjän idea 27.12.2026). Liittyy kohtaan 84.
- Oletuksia:
  - Alareunan Farmi- ja Hautausmaa-napit poistuvat. Päävalikon mahdollinen reitti hautausmaalle säilyy.
  - **Farmi:** itäisen kadun päässä on tienviitta. Kun hahmo kävelee sinne, avautuu farmi, jossa voi kävellä. Pohjana prologin farmikartta. Rakentamattomat huoneet ovat hiiltyneitä raunioita, ja rakennettu huone näkyy oikeasti paikallaan. Rakentaminen tapahtuu huoneen kohdalla.
  - **Hautausmaa:** saluunan ja kaupan välistä lähtee polku talojen taakse portille. Portista avautuu nykyinen hautausmaa. Kaupunkia laajennetaan pohjoiseen sen verran, että portti ja muutama kivi näkyvät.
  - Tienviitan ja portin klikkaus kävelee sinne kuten kauppoihin. Takaisin pääsee samaa tietä.
  - Käynti ei vie vuorokautta. Farmin sänky toimii farmilla, ja saluunan valinta "Oma sänky farmilla" poistuu.
  - Tehdään kohdan 84 jälkeen, koska vapaa kävely tarvitaan ensin.

### 90. Muistikirja nappien tilalle
- Kaupungin alareunan laatikkonapit poistuvat. Perkit, aseet, valmistus, hahmo sekä tallennus ja lopetus löytyvät yhdestä muistikirjasta, jota pelaaja kantaa (käyttäjän idea 27.12.2026). Farmi ja hautausmaa ovat paikkoja (kohta 89).
- Oletuksia:
  - Kirja avautuu Tab-näppäimellä tai klikkaamalla ruudun alakulmassa olevaa pientä kirjaa. Kirjassa ei ole laatikkoa eikä nimeä. Tab ja Esc sulkevat.
  - Nahkakantinen voxelikirja samalla tyylillä kuin etsintäkuulutuskirja (kohta 80). Sivun reunassa on kirjanmerkit: Hahmo, Perkit, Aseet, Valmistus, Tiedot (kohta 92). Viimeisellä sivulla ovat asetukset, ja "Tallenna ja lopeta" on oma kirjanmerkkinsä (kohta 107). Pienet tekstit tavallista fonttia.
  - Kirja aukeaa sivulta, jolla viimeksi oltiin. Uusi valittava perkki näkyy kirjan välistä pilkottavana kirjanmerkkinä, ei tekstinä.
  - Kirja toimii kaupungissa ja farmilla. Taistelussa sitä voi vain lukea (hahmo ja perkit) omalla vuorolla ilman hintaa.
  - Kun farmia ja hautausmaata (89) ei vielä ole, niiden linkit ovat kirjan viimeisellä sivulla, jotta mikään ei jää tavoittamattomiin.

### 91. Perkkipuut näyttävät puilta
- Perkkipuut kasvavat alhaalta ylöspäin ja näyttävät oikeilta puilta. Jokainen puu on erilainen, ja tappopuu on kuollut puu (käyttäjän idea 27.12.2026).
- Oletuksia:
  - Ensimmäinen perkki on rungon tyvessä, haarat ovat oksia ja perkit oksien haaroissa. Perkkien järjestys, hinnat ja vaatimukset eivät muutu, vain piirto: `perk_tree.gd` kääntää rivit ylösalaisin.
  - **Survival: vanha tammi.** Paksu runko, koska keskellä on HP-haara.
  - **Crafting: mänty.** Rungossa on kirves ja oksilla köysiä ja työkaluja.
  - **Social: kukkiva poppeli,** jonka oksilla on lyhtyjä.
  - **Tappopuu: kuollut puu.** Paljaat, mustuneet oksat, luodinreikiä ja varis ylimmällä oksalla.
  - Opittu perkki näkyy puussa: elävissä puissa oksaan kasvaa lehtiä ja kukkia, kuolleessa puussa oksa alkaa hehkua hiilloksena. Avoin perkki on silmu tai kipinä, lukittu on paljas oksa. Lukittu, avoin ja opittu pitää erottaa myös muodosta, ei vain väristä.
  - Perkin nimi näkyy aina, kuvaus klikkaamalla. Tasot (esim. 2/3) näkyvät lehtien tai hiillosten määränä ja numerona.
  - Tappopuussa on 30 perkkiä 8 rivissä, joten sitä voi vierittää tai zoomata, jos nimet eivät muuten mahdu luettavina. Näkymä alkaa juuresta.
  - Samat puut näkyvät hautausmaalla, harjoituksessa ja toverin koulutuksessa.

### 92. Tietosivu muistikirjassa
- Muistikirjassa (kohta 90) on oma tietosivu, josta pelaaja voi halutessaan lukea asioita, joita peli ei enää selitä ruudulla (käyttäjän idea 27.12.2026).
- Oletuksia:
  - Kirjanmerkki "Tiedot". Aiheet: yö ja lyhdyt, sää, eliittikentät, juna ja tunneli, vammat, toverit, heitettävät, vartijat ja hälytys, aseiden paikat, farmi. Jokaisessa on 1-3 lausetta ja luvut, joita ruudulta poistui, esim. savu 2 vuoroa ja vamma 40 vauriosta.
  - Aihe ilmestyy kirjaan vasta, kun pelaaja on kohdannut asian. Näin tutkiminen palkitsee eikä sivu paljasta asioita etukäteen. Uudesta merkinnästä ei tule ilmoitusta.
  - Poikkeus: tieto toverin pysyvästä kuolemasta näkyy heti, kun toverin voi palkata.
  - Pomoista kirjataan vihje vasta, kun häntä vastaan on taisteltu kerran.
  - Luvut luetaan `rules.json`-tiedostosta, jotta ne eivät vanhene. Sivua voi lukea myös taistelussa. F1 näyttää yhä vain näppäimet.

### 93. Aurinkokompassi
- Ruudulla on kompassi, joka näyttää vuorokauden ajan päivän ja yön kuvilla. Se korvaa yön ohjetekstin (käyttäjän idea 27.12.2026).
- Oletuksia: pyöreä kellotaulu taistelun yläreunassa, ylhäällä sininen taivas ja aurinko, alhaalla tähdet ja kuu. Osoitin liikkuu kellonajan mukaan, ja yön osuus (klo 21-5) on tummempi. Kompassi korvaa myös vuorotekstin kellonajan ja sanan "yö". Tunnelissa taulu on musta, kunnes juna tulee ulos (kohta 86). Näkyy taistelussa ja kaupungissa.

### 94. Yöpyminen kerran tehtävää kohti
- Pelaaja voi nukkua vain kerran tehtävien välissä. Sitten hänen pitää tehdä tehtävä ennen seuraavaa yötä (käyttäjän päätös 27.12.2026). Näin kauppojen valikoimaa ei voi vaihtaa nukkumalla loputtomasti.
- Oletuksia:
  - Koskee huonetta, tallia ja farmin sänkyä yhdessä. Uusi hahmo voi nukkua kerran ennen ensimmäistä tehtävää.
  - Jokainen päättynyt tehtävä antaa uuden yön, myös pako, jotta heikko hahmo ei jää jumiin. Jengin väijytys matkalla ei anna, koska se ei vie päivää.
  - Kun yö on käytetty, nappi on himmeä ja siinä lukee "Et ole väsynyt". Tieto tallentuu seikkailuun.
  - Korvaa vanhan oletuksen, että tallissa voi nukkua ilmaiseksi rajatta.
- Tallin yö parantaa yhä 25 HP (käyttäjän päätös 27.12.2026).
- Saluunan huone maksaa 40 $, ennen 20 $ (käyttäjän päätös 27.12.2026). `rules.json`: `rest_price`. Tinkijä laskee sen 32 dollariin. Ilmainen yö ja farmin sänky toimivat kuten ennen.

### 95. Reputaatio
- Muistikirjassa (kohta 90) on mittari hahmon luonteesta. Siihen vaikuttaa, tappaako hän pakenevia vihollisia ja liittolaisiaan vai säästääkö hän heidät. Molemmissa suunnissa on pieni etu ja pieni haitta. Pahan miehen palkolliset haluavat enemmän palkkaa, mutta viholliset karkaavat ja antautuvat helpommin (käyttäjän idea 27.12.2026).
- Kaikki luvut ovat oletuksia. Asteikko -100...100, alussa 0:

| Teko | Muutos |
|---|---|
| Tappaa pakenevan vihollisen | -5 |
| Päästää pakenevan karkuun tai ottaa antautuneen vastaan | +5 |
| Tappaa liittolaisen (farmari, apulaissheriffi, suojeltava tai toveri) | -20 |
| Liittolainen selviää tehtävästä hengissä, enintään +5 tehtävää kohti | +2 |

| Maine | Arvo | Toverien hinta | Lääkärin hinnat | Vihollisen lopullinen pako |
|---|---|---|---|---|
| Pahamaineinen | -60 tai alle | +50 % | ei muutu | 35 % |
| Pelätty | -59...-20 | +25 % | ei muutu | 25 % |
| Tuntematon | -19...19 | ei muutu | ei muutu | 15 % |
| Kunnioitettu | 20...59 | -10 % | -10 % | 10 % |
| Sankari | 60 tai yli | -20 % | -20 % | 5 % |

- **Pakeneva vihollinen (uusi sääntö):** kun tavallinen vihollinen ensimmäisen kerran perääntyy haavoittuneena, arvotaan taulukon mukaan, pakeneeko hän lopullisesti. Muut toimivat kuten nyt ja palaavat taisteluun.
  - Pakenevalla on valkoinen liina. Hän ei hyökkää, vaan juoksee lähimmälle kentän reunalle ja poistuu. Jos hän ei pääse ulos tai pelaaja on enintään 6 ruudun päässä ja hänen HP:nsa on alle 30 %, hän antautuu.
  - Tehtävä laskee hänet pois pelistä, joten "tapa kaikki" ei pakota tappamaan häntä. Karanneesta ei saa tappoa eikä loottia. Antautumisesta saa saman kuin Kädet ylös! -perkistä: tapon ja 15 $.
  - Vain liinallisen tappaminen vähentää reputaatiota. Tavallisen haavoittuneen saa ampua vapaasti, koska hän palaa taisteluun.
  - Eivät koske bosseja, nimettyjä, nemesistä eikä kaappauksen kohdetta. Heidän karkaamisensa sääntö ei muutu.
- Junassa pakeneva antautuu aina. Vahinkokin lasketaan, esim. räjähdys tai romahdus, jos sen aiheutti pelaaja. Toverin tekemää tappoa ei lasketa.
- Kohdan 67 palkkion vähennys (-25 % liittolaista kohti) säilyy.
- Perkit Maine ja Paha maine toimivat kuten ennen ja lasketaan mukaan. Mittarin nimi on "Reputaatio", jottei se sekoitu Maine-perkkiin.
- Kirjassa näkyy viivamittari ja nimi, esim. "Pelätty". Vaikutukset kirjataan tietosivulle (kohta 92) vasta, kun ne on kohdattu.
- Arvio: pelissä tapetaan noin 200 vihollista. Jos noin 60 % ehtii perääntyä ennen kuolemaansa, pakenevia tulee noin 18, joten täysin johdonmukainen pelaaja pääsee ääripäähän (18 x 5 = 90) vasta pelin lopussa.

### 96. Luotettavuus
- Muistikirjassa on toinen mittari: onnistuneiden tehtävien osuus kaikista tehtävistä. Hyvä luotettavuus nostaa palkkioita ja huono laskee niitä (käyttäjän idea 27.12.2026).
- Oletuksia:

| Onnistuneita | Palkkio |
|---|---|
| 90 % tai yli | +15 % |
| 75-89 % | +5 % |
| 50-74 % | ei muutu |
| 30-49 % | -10 % |
| alle 30 % | -15 % |

  - Suhde lasketaan koko pelin tehtävistä (käyttäjän päätös 27.12.2026).
  - Vaikuttaa vasta, kun tehtäviä on takana vähintään 5. Sitä ennen kirjassa lukee "Ei vielä tunneta".
  - Epäonnistuminen on pako, menetetty tavoite tai ironmanissa kesken jätetty taistelu. Tiellä tapahtuva väijytys, päivän haaste, harjoitus ja muistelu eivät laske.
  - Lisä lasketaan yhteen Maine-perkin (+10 %) kanssa, ei kerrota. Kartalla näkyy lopullinen palkkio. Bossin etsintäkuulutuspalkkio ei muutu.
  - Vanha tallennus: vain voitot tunnetaan, joten laskuri alkaa nollasta.

### 97. Katolta näkee reunan yli
- Katon reunalta pitää nähdä ja voida ampua alas ilman, että vihollisen täytyy tulla kauemmas (käyttäjän pyyntö ja kuva 27.12.2026: hotellin katto, kyltti reunalla, vihollinen kadulla).
- Mitattu syy: oma katto katkaisee näköviivan, kun hahmo on yhden ruudun päässä reunasta. Kyltin takana hahmo on aina vähintään siinä, koska kyltti vie reunaruudun. Osuus maan ruuduista, jotka näkyvät katolta reunan suuntaan (24 aavekaupunkia, kopio versiosta HEAD):

| Paikka | 2-4 ruutua | 5-8 ruutua | 9-12 ruutua |
|---|---|---|---|
| 1. kerros, reunaruutu | 99 % | 97 % | 86 % |
| 1. kerros, ruutu reunasta | 61 % | 87 % | 85 % |
| 2. kerros, reunaruutu | 99 % | 99 % | 93 % |
| 2. kerros, ruutu reunasta | 7 % | 68 % | 95 % |

- Korjaus (oletus): kun hahmon ja reunan välissä on enintään yksi ruutu kohteen suuntaan, oma katto ei katkaise viivaa. Viiva lasketaan kuin hahmo kurkistaisi reunalta. Kokeessa tämä poisti kaikki oman katon estot ruudun päässä reunasta 2-8 ruudun matkoilla.
  - Kurkistus toimii myös kyltin ja muun puolisuojan yli, mutta ei täyden suojan läpi. Kaksi ruutua tai kauempana reunasta oleva ei näe jyrkästi alas, kuten nyt.
  - Toimii molempiin suuntiin: kadulta näkee reunalla olevan ja häntä voi ampua. Suoja ja etäisyys lasketaan hahmon oikeasta ruudusta, joten kyltti antaa yhä half coverin.
  - Alempi katto, seinä ja savu estävät kuten ennen. Sama sääntö koskee vihollisia, overwatchia ja haulikkoa.
- Vihje: `combat.gd`, `_floor_between` ja `_peek_cells`. Testitapaus: 2. kerros, kyltti reunaruudussa, hahmo sen takana, kohde kadulla 5 ruudun päässä.
- Jos kohde on näköetäisyydellä mutta este katkaisee viivan, viestin pitää olla "Katto on tiellä" tai "Este on tiellä", ei "Sumussa, et näe sinne" (oletus).

### 98. Haudat ilman laatikoita
- Hautojen päällä ei ole nimilaatikoita eikä nappeja. Kun hiiri on haudan kohdalla, hahmon nimi ilmestyy sen yläpuolelle pelkkänä tekstinä kuten kaupoilla (kohta 64). Haudan klikkaus avaa hahmon tiedot (käyttäjän päätös 27.12.2026).
- Oletuksia:
  - Vain nimi näkyy, koko pituudessaan. Taso ja tapot ovat tiedoissa. Osoitin muuttuu kädeksi, ja kivi vaalenee hieman.
  - Klikattava alue on koko hauta (kivi ja kumpu), koska takarivin kivet ovat pieniä ruudulla.
  - Kuistin eläkeläiset toimivat samoin: nimi hiirellä, tiedot klikkaamalla. "Eläkkeellä"-nappi jää vain, jos heitä on enemmän kuin kuistille mahtuu (5).
  - Yläkulman ohje "Klikkaa kiveä." poistuu, haudattujen määrä jää.
  - Tietoikkunan napit (Muistele, perkit, Sulje) säilyvät. Nimi ei näy, kun ikkuna on auki.
  - Kun hautausmaasta tulee käveltävä paikka (kohta 89), sama toimii siellä.

### 99. Vaikea on selvästi vaikeampi
- Vaikealla vihollisilla on kaikissa tehtävissä, myös yhden pääkallon tehtävissä, noin 4 perkkiä enemmän kuin Normaalilla (ennen 2). Käyttäjä 27.12.2026: "pelaajat jotka valitsivat vaikean saavat mitä haluavat".
- `rules.json`, `settings.hard`: `perks` [3, 7] (ennen [2, 6]), `cap` [3, 4, 5, 6, 7] (ennen [2, 3, 4, 5, 6]), teksti "Vihollisilla on enintään 7 + 7 perkkiä, myös helpoissa tehtävissä." Helppo ja Normaali eivät muutu.

| Pääkalloja | Normaali | Vaikea ennen | Vaikea |
|---|---|---|---|
| 1 | 2 | 4 | 6 |
| 2 | 3,6 | 5,6 | 7,6 |
| 3 | 4,8 | 6,8 | 8,8 |
| 4 | 5,6 | 7,6 | 9,6 |
| 5 | 6 | 8 | 10 |

- Kohdan 76 nimettyjen ja uusien bossien perkkilaskenta seuraa samaa asetusta kuten ennen. Eliittikentässä määrä tuplataan kuten ennen, joten viiden pääkallon eliitillä on noin 20 perkkiä. Jos sopivia perkkejä ei ole tarpeeksi, vihollinen saa ne, mitä löytyy.
- Tausta: reilu botti voitti yhden pääkallon taisteluista Normaalilla 30 % (227) ja vanhalla Vaikealla 32 % (141), eli eroa ei näkynyt.

### 100. Enemmän vihollisia kolmesta pääkallosta alkaen
- Kentät tuntuivat tyhjiltä kokoonsa nähden, joten vihollisia on 3, 4 ja 5 pääkallon tehtävissä kaksi enemmän (käyttäjä 27.12.2026: "3 pääkallosta asti vähintään +2 lisää"). Korvaa niiden osalta vanhan säännön pääkallot x 1-2.

| Pääkalloja | Ennen | Nyt | Keskiarvo |
|---|---|---|---|
| 1 | 1-2 | 1-2 | 1,5 |
| 2 | 2-4 | 2-4 | 3 |
| 3 | 3-6 | 5-8 | 4,5 -> 6,5 |
| 4 | 4-8 | 6-10 | 6 -> 8 |
| 5 | 5-10 | 7-12 | 7,5 -> 9,5 |

- `rules.json`, `difficulty`: `enemies` [5, 8], [6, 10], [7, 12]. Koskee kaikkia vaikeustasoja ja myös pomokenttiä.
- Eliittikentässä määrä puolitetaan ylöspäin kuten ennen: 3-4, 3-5 ja 4-6.
- Tarkka-ampujien, puoskarien, dynamiittirosvojen ja norsunmetsästäjien enimmäismäärät eivät muutu (oletus), eli lisää tulee tavallisia rosvoja.
- Tarkistettava: kentän luonti onnistuu enimmäismäärillä kaikissa kenttätyypeissä (myös juna ja pomojen tukikohdat), ryhmät eivät ala pelaajan vierestä, ja vihollisvuoron kesto ja fps pysyvät kohtuullisina 12 vihollisella.
- Tappopisteitä kertyy hieman nopeammin, koska tapettavia on enemmän.

### 101. Punainen raksi ikkunoiden kulmassa
- Kaikissa avattavissa ikkunoissa, kuten kaupoissa, muistikirjassa ja etsintäkuulutuksissa, on oikeassa yläkulmassa punainen raksi, josta ikkunan saa kiinni (käyttäjän pyyntö 27.12.2026).
- Oletuksia:
  - Koskee kaupungin, farmin ja hautausmaan ikkunoita, ostoskärryä, muistikirjaa, etsintäkuulutustaulua, kirjaa ja suurennettua lappua sekä kartan ja harjoituksen ikkunoita. Sama ulkoasu ja paikka kaikissa: pikselityylinen punainen X ilman laatikkoa, vähintään 40 x 40 pikselin klikkausalue, vaalenee hiirellä.
  - Raksi sulkee koko ikkunan. Suurennetusta lapusta palataan tauluun tai kirjaan. Esc toimii kuten ennen.
  - "Takaisin" jää vain alasivuille, joilta palataan edelliseen ikkunaan (esim. takahuone -> kauppa). Muualta "Sulje" ja "Takaisin" poistuvat, koska raksi tekee saman.
  - Ei raksia ikkunoihin, joissa pitää valita jotain: aseenkantolupa, hahmon luonti, taistelun lopputulos ja kuolema.
- Vihje: useimmat ikkunat tehdään `Ui.panel`-funktiolla (`ui.gd`).

### 102. Vihollisia ei nimetä sukupuolen mukaan
- Peli ei enää kutsu ketään erikseen naiseksi (käyttäjän pyyntö 27.12.2026). Syy: `battle.gd` 371-372 vaihtaa jengiläisen nimen, esim. "Texin mies" -> "Texin nainen".
- Kaikki jengien viholliset ovat "jengiläisiä": Jackin, Rautaleuan, Texin, Kalkkaron ja Hopeahampaan jengiläinen (oletus). Nimen vaihtava koodi poistuu.
- Ulkonäkö, naisvihollisten osuus ja nimettyjen etunimet eivät muutu. Aseenkantoluvan valinta Mies / Nainen jää, koska pelaaja tekee sen itse.

### 103. Asekaupan hinnat ja aseen kädet
- Aseen hinta näkyy asekaupassa aina, myös kun rahat eivät riitä (käyttäjän pyyntö 27.12.2026).
- Kaupassa kerrotaan, onko ase yhden vai kahden käden: **1k** tai **2k** suomeksi ja **1h** tai **2h** englanniksi (käyttäjän pyyntö, suomen lyhenne muutettu 29.12.2026: k = käsi).
- Oletuksia:
  - Hinta on omassa kohdassaan rivillä, kullanvärisenä kun rahat riittävät ja punaisena kun eivät riitä. Napissa lukee silloin "Ei varaa", ja se on harmaa. Muutkin syyt (kärryssä, liikaa puukkoja) näkyvät napissa hinnan peittymättä.
  - Koskee kaikkia ostoikkunoita: asekauppa, kauppa, pimeä kauppa, lääkäri, aseseppä, toverit ja farmin huoneet.
  - Rahat, joista kärryn sisältö on vähennetty, ratkaisevat, onko varaa.
  - 1h/2h on heti nimen perässä. 1h: revolveri, pistooli ja sahattu haulikko. 2h: haulikko, kivääri, norsupyssy ja jousi (`class` "one"/"two"). Lähitaisteluaseissa ei merkintää, koska ne ovat oma aseryhmänsä eivätkä vie kumpaakaan paikkaa.
  - Sama merkintä näkyy muistikirjan Aseet-sivulla, asesepällä ja harjoituksen asevalinnassa.

### 104. Ostettu ase tyhjään paikkaan
- Kun pelaaja saa aseen ja sen asepaikka on tyhjä, ase tulee heti käyttöön eikä jää varastoon (käyttäjän pyyntö 27.12.2026, esimerkkinä kaupasta ostettu 2h-ase).
- Oletuksia: koskee paikkoja 1h, toinen 1h (kun perkki sallii kaksi), 2h ja lähitaistelu, sekä ostoa että löydettyä tai pomolta saatua asetta. Jos paikassa on jo ase, uusi menee varastoon kuten ennen. Lähitaistelupaikka lasketaan täydeksi, jos pelaajalla on puukkoja. Kaupan ilmoitus kertoo "Otit käyttöön: Kivääri".
- Vihje: `campaign.gd`, `buy_weapon` tekee tämän nyt vain lähitaisteluaseille.

### 105. Väijytyksen kohde keskelle kenttää
- Paikka, johon rosvot menevät, on kentän keskellä, jotta pelaaja ehtii ansoittaa sen ennen heidän saapumistaan (käyttäjän pyyntö 27.12.2026).
- Oletuksia: enintään 8 ruutua kentän keskipisteestä. Pelaaja aloittaa enintään 12 askeleen päässä kohteesta. Rosvot tulevat yhä kentän reunalta, vähintään 18 ruudun päästä pelaajan alusta, ja heidän reittinsä kulkee kohteeseen. Kohteen ympärillä on vähintään 2 suojapaikkaa pelaajalle.
- Vihje: `battle.gd`, `_send_away` käyttää nyt kohteena ensimmäisen vihollisen arvottua paikkaa.

### 106. Valmiit ansalangat väijytykseen
- Väijytyksessä pelaaja saa lainaksi valmiita ansalankoja omana esineenään, ei TNT:tä. Kuka tahansa osaa virittää ne ilman perkkiä (käyttäjän päätös 27.12.2026).
- Määrä: 1 pääkallo 2, 2-3 pääkalloa 3, 4-5 pääkalloa 4.
- Esineen nimi on "Ansalanka", ja sillä on oma kuva ja määrä asepalkissa. Se räjähtää heti, kun vihollinen astuu ruutuun tai sen viereen. Vaurio ja alue ovat samat kuin TNT:llä.
- Omat TNT:t heitetään normaalisti viiveellä myös väijytyksessä. Ansaksi ne saa vain Ansalanka-perkillä, kuten muissakin tehtävissä.
- Lainatut langat voi virittää myös rosvojen saavuttua. Käyttämättömät palautetaan tehtävän jälkeen, eivätkä omat TNT:t vähene niiden takia.
- Oletus: eliittikentässä määrä on sama kuin tavallisessa. Tehtävän tekstin luku tulee samasta taulukosta.
- Vihje: `battle.gd` 3072 pakottaa nyt TNT:n ansaksi odotuksen aikana, ja `rules.json` `ambush.tnt` antaa 2 TNT:tä. Molemmat korvataan.

### 107. Tallenna ja lopeta omana kirjanmerkkinä
- Muistikirjassa "Tallenna ja lopeta" on oma kirjanmerkkinsä eikä Asetukset-sivulla (käyttäjän päätös 27.12.2026). Korvaa kohdan 90 viimeisen sivun jaon. Asetukset-sivulle jäävät vain asetukset.
- Oletuksia:
  - Merkki on alimpana, muista hieman erillään ja punainen. Tekstinä "Lopeta", jotta se mahtuu merkkiin.
  - Merkki avaa sivun, jossa on nappi "Tallenna ja lopeta" ja tieto päivästä ja kaupungista. Pelkkä merkin klikkaus ei lopeta peliä, jotta vahinkoklikkaus ei haittaa.
  - Taistelussa merkki ei näy, koska kirja on silloin vain luettava ja taistelusta poistutaan F10:llä.
  - Kun kirja avataan uudestaan, se ei aukea Lopeta-sivulta vaan edelliseltä muulta sivulta.
- Vihje: `notebook.gd`, `MARKS` ja rivi 347.

### 108. Aurinkohehku muistikirjaan uudesta tasosta (kokeilu)
- Kun pelaaja nousee tason, muistikirjan ympärille tulee auringon kaltainen korostus (käyttäjän pyyntö 27.12.2026, kokeilu: käyttäjä arvioi pelissä, jääkö se).
- Oletuksia:
  - Näkyy ruudun kulman kirjakuvakkeen takana kaupungissa ja farmilla, kun tehtävästä palataan uudella tasolla. Pysyy, kunnes kirja avataan. Tila tallennetaan, joten korostus säilyy lopetuksen yli.
  - Kirjan sisällä sama aurinko on Perkit-merkin takana, kunnes Perkit-sivu avataan.
  - Ulkoasu: lämmin kullankeltainen pikseliaurinko, 12 sädettä, jotka kiertävät hitaasti (noin 20 s kierros) ja sykkivät kevyesti. Ei neonia eikä välkettä. Säteet eivät peitä kuvaketta eivätkä estä klikkausta.
  - Nykyinen pilkottava kirjanmerkki (kohta 90) jää: se kertoo käyttämättömistä pisteistä, aurinko vain uudesta tasosta.
  - Ei tekstiä eikä ääntä.
- **Tappopisteestä tulee oma korostus:** tummanpunainen laskeva aurinko, joka sopii kuolleeseen tappopuuhun (käyttäjä hyväksyi 27.12.2026).
  - Oletuksia: puolikas aurinko kirjan alareunan takana, säteet vain ylöspäin, hidas syke ilman kiertoa. Pysyy, kunnes kirja avataan, ja kirjan sisällä se on tappopuun välilehden takana, kunnes puu avataan.
  - Jos uusi taso ja tappopiste tulevat samalla kertaa, molemmat näkyvät: kultainen ylhäällä ja punainen alhaalla.
- Vihje: `town.gd` 357 (`_icon.ribbon`), `Notebook.Icon`, `campaign.gd` 1016 (`out["levels"]`).

### 109. Ostoskärry omana ikkunana
- Tavarat menevät erilliseen ostoskärryyn, joka pitää hyväksyä ennen kuin mitään ostetaan, samaan tapaan kuin Steamissa. Tämä suojaa vahinkoklikkauksilta. Kärryssä näkyvät ostosten yhteishinta ja oma raha (käyttäjän pyyntö 27.12.2026). Korvaa kohdan 83 kärrysarakkeen kaupan vieressä, muut 83:n säännöt pysyvät.
- Oletuksia:
  - Kaupan ikkunassa on vain tavarat ja yläkulmassa kärryn kuva, tavaroiden määrä ja yhteishinta, esim. "3 tavaraa, 240 $". Klikkaus avaa kärryn.
  - Kärryssä joka rivillä kuva, nimi, 1h/2h, määrä, tavaran hinta ja miinusnappi. Alla "Yhteensä", "Omat rahat" ja "Jää ostosten jälkeen".
  - Napit "Hyväksy ostos" ja "Jatka ostoksia". Raksi ja Esc palaavat kauppaan, eivätkä tyhjennä kärryä. "Hyväksy ostos" ei ole samassa kohdassa ruutua kuin nappi, josta kärry avattiin, jotta tuplaklikkaus ei osta.
  - Kun kaupasta lähtee, kärry tyhjenee kuten ennen.
- **Asekaupassa on samanlainen kärry** (käyttäjän pyyntö 27.12.2026). Se koskee hyllyn aseita ja puukkoja.
  - Oletus: myös asesepän puolen työt ja aseiden myynti menevät samaan kärryyn, jotta harvinaista asetta ei voi myydä vahingossa. Rivit: "Osta: Kivääri 200 $", "Nosta tasoa: Revolveri 100 $", "Arvo uudelleen: Vaurio 75 $" ja "Myy: Haulikko +75 $". Myynti näkyy vihreänä ja vähentää yhteishintaa.
  - Sama ase voi olla kärryssä vain yhdellä rivillä. Kärryssä olevaa myytävää asetta ei poisteta ennen hyväksyntää. Arvonnat tehdään vasta hyväksyttäessä.
  - Rahojen riittävyys lasketaan koko kärrystä, joten vanhan aseen myynnillä voi maksaa uuden.
  - Uusi ase menee tyhjään asepaikkaan vasta hyväksyttäessä (kohta 104).
- Sama kärry on myös tavallisessa kaupassa ja takahuoneessa. Jokaisella kaupalla on oma kärrynsä.
- Tulkinta: "oma hinta" = pelaajan omat rahat. Myös jokaisen tavaran hinta näkyy.

### 110. Kaupat ostavat pelaajalta
- Kauppa ja asekauppa ostavat pelaajan tavaroita 50 %:lla normaalista hinnasta. Myydyn tavaran takaisinosto maksaa täyden hinnan (käyttäjän päätös 27.12.2026). Asekaupassa myynti on jo, mutta siitä saa nyt kolmasosan: `melee.sell_part` 0,3333 -> 0,5.
- Oletuksia:
  - Kauppa ostaa tavarat, joilla on kaupassa hinta: TNT 20 $, side 12 $, kangas 3 $, ruuti 5 $, rauta 7 $, alkoholi 10 $ ja varusteet (nahkaliivi 90 $, saappaat 110 $). Puolikkaat pyöristetään alas. Takahuone ostaa harvinaiset varusteet.
  - Itse tehtyjä erikoistavaroita, joilla ei ole hintaa (leikkaussarja, savupommi, polttopullo, naulapommi, luodit, rintalevy), ei voi myydä. Myöskään lainattuja ansalankoja ei voi myydä.
  - Asekauppa ostaa varastossa olevat aseet ja puukot, tier mukana hinnassa. Vihollisilta poimittuja tier 0 -puukkoja ei voi myydä, kuten ennen.
  - Normaali hinta = hinta ilman alennuksia. Tinkijä ei muuta myyntihintaa. Takaisinosto on tavallinen osto, joten Tinkijän -20 % koskee sitä.
  - Myyty ase tai varuste näkyy kaupassa samana yksilönä parannuksineen, kunnes varasto vaihtuu seuraavana vuorokautena. Myydyt tarvikkeet lisätään kaupan varastoon.
  - Myynti menee samaan ostoskärryyn (kohta 109): rivi "Myy" vihreänä, ja summa vähentää yhteishintaa.
- Tarkistettu laskemalla: osto ja myynti samalla tavaralla tuottaa aina tappiota (Tinkijälläkin osto 80 %, myynti 50 %). Aseen tason nosto ja myynti samoin. Kotitekoinen TNT: osat vähintään 21 $, myynti 20 $.
- Pieni poikkeus: Taitavat kädet -perkillä side syntyy yhdestä kankaasta (6 $, Tinkijällä 5 $) ja myydään 12 dollarilla. Varasto rajaa voiton noin 24 dollariin, Tinkijällä ja Kanta-asiakkaalla noin 56 dollariin vuorokaudessa. Sallitaan, koska se vaatii monta perkkiä.

### 111. Viholliset oppivat testaajan botilta
- Testaajan hyvän botin (`testaaja/pelaaja300.gd`) toimivat käytökset otetaan vihollisten tekoälyyn sopivin osin (käyttäjän päätös 27.12.2026). Käytösten valinta on oletus. **Jako on käyttäjän päätös 27.12.2026:** Normaalilla ja Vaikealla kaikki viholliset saavat kaikki seitsemän käytöstä, Helpolla vain käytökset 1 ja 2.
- Kaikilla tasoilla:
  1. **Muisti.** Vihollinen toimii viimeksi nähdyn tai kuullun paikan mukaan. Nyt hälytetty vihollinen tietää pelaajan tarkan paikan seinienkin läpi. Toisen vihollisen havainto leviää samalla matkalla kuin hälytys. Tyhjään paikkaan tultuaan hän etsii lähiseudulta kuten ruumiin löytänyt.
  2. **Järkevä perääntyminen.** Haavoittunut perääntyy vain, jos pääsee tällä vuorolla suojaan tai pois näkyvistä. Muuten hän sitoo haavansa, menee maihin tai ampuu. Valkoisen liinan pakenijat (kohta 95) toimivat kuten ennen.
- Normaalilla ja Vaikealla lisäksi, kaikilla vihollisilla:
  3. **Varovainen eteneminen.** Kun pelaajaa ei näy, vihollinen etenee suojasta suojaan ja päättää liikkeensä suojaan, jos sellainen on matkalla. Ei koske päälle ryntääviä (`rush`).
  4. **Lataus ajoissa.** Lataa vajaan aseen, kun ketään ei näy, ja menee tyhjän aseen kanssa ensin suojaan, jos sinne pääsee yhdellä toiminnolla.
  5. **Viimeistely.** Valitsee kohteen ja aseen odotetun vaurion ja tappomahdollisuuden mukaan, ei pelkän osumaprosentin. Haavoittunut pelaaja tai toveri on siis houkuttelevampi kohde.
  6. **Ammu ja siirry.** Voi ampua ensin ja siirtyä toisella toiminnolla suojaan. Nyt laukaus päättää vuoron kaikilla paitsi tarkka-ampujilla. Laukausten määrä ei muutu.
  7. **Koko vaara.** Arvioi ruudun vaaran kaikkien näkemiensä vastustajien mukaan, myös toverien ja heidän overwatchinsa. Nyt vain kohteen mukaan.
- Ei oteta: hevosen vihellys, tehtävien valinta, ostokset ja muu, mikä koskee vain pelaajaa.
- Viholliset eivät saa tietoa, jota ne eivät näe tai kuule, eivätkä parempia lukuja. Tovereilla on kaikki seitsemän käytöstä joka tasolla (oletus).
- **Vaikean tasapaino:** Vaikea on tarkoituksella "hellscape" vain rohkeimmille, joten sen tasapainoa ei tarvitse varoa (käyttäjä 27.12.2026). Tasapaino säädetään Normaalin mukaan.
- Luvut ja käytösten jako tiedostoon `rules.json` kohtaan "ai", jotta jokaisen voi kytkeä pois erikseen.
- Järjestys: testaajan 300 pelin vaikeustasovertailu ajetaan vasta versiolla, jossa ovat kohdat 111 ja 112, ei vanhalla versiolla (käyttäjän päätös 27.12.2026).

### 112. Vaikealla enemmän vihollisia
- Vaikealla tehtävissä on enemmän vihollisia kuin Normaalilla (käyttäjän päätös 27.12.2026). Helppo ja Normaali pysyvät kohdan 100 määrissä.
- Oletus: jokainen pääkallo tuo yhden vihollisen lisää.

| Pääkalloja | Normaali | Vaikea |
|---|---|---|
| 1 | 1-2 | 2-3 |
| 2 | 2-4 | 4-6 |
| 3 | 5-8 | 8-11 |
| 4 | 6-10 | 10-14 |
| 5 | 7-12 | 12-17 |

- Oletuksia:
  - Luvut tiedostoon `rules.json`, esim. `settings.hard.extra_foes` [1,2,3,4,5], joka lisätään sekä ala- että ylärajaan.
  - Eliittikentässä määrä puolitetaan lisäyksen jälkeen ja pyöristetään ylöspäin.
  - Koskee myös pomotaisteluja ja junaa. Jos kenttään ei mahdu, loput jätetään pois. Ei koske prologia, päivän haastetta eikä harjoitusta.
  - Palkkio ei muutu. Lisävihollisista saa tappoja ja loottia kuten muistakin.
  - Vihollisten vuoron kesto ja ruudunpäivitys mitataan 17 vihollisella. Vihollisen vuoro, jota pelaaja ei näe, kulkee ilman taukoja.

### 113. Kieleksi voi valita englannin
- Pelin kielen voi vaihtaa suomen ja englannin välillä (käyttäjän pyyntö 28.12.2026).
- Laajuus laskettuna versiosta 20: noin 920 tekstiä koodissa ja 430 `rules.json`-tiedostossa, yhteensä noin 4 500 sanaa. Noin 260 tekstissä on muuttuvia osia (%s, %d).
- Oletuksia:
  - Valinta "Kieli: Suomi / English" on päävalikossa ja muistikirjan Asetukset-sivulla. Se tallentuu asetuksiin ja vaihtuu heti ilman uudelleenkäynnistystä, taistelussa viimeistään seuraavasta tekstistä. Oletuskieli on suomi.
  - Koko peli käännetään: valikot, kaupat, perkit, tehtävät, tietosivu, taisteluloki, vihjeet, hautakivet, etsintäkuulutukset, aseenkantolupa ja vikaraportti.
  - Suomi on lähdekieli. Käännökset ovat yhdessä tiedostossa `data/en.json` (suomenkielinen teksti -> englanti). Puuttuva käännös näkyy suomeksi eikä kaada peliä.
  - Muuttuvien osien järjestys voi olla englannissa eri, joten ne nimetään ({name}, {count}) niissä teksteissä, joissa järjestys vaihtuu. Yksikkö ja monikko (1 turn / 2 turns) huomioidaan.
  - Tallennuksiin kirjoitetaan tunnukset, ei käännettyjä tekstejä, joten sama seikkailu toimii kummallakin kielellä. Vanhat tallennukset aukeavat.
  - Pelaajan itse kirjoittama nimi ei muutu. Bossien ja hahmojen nimet pysyvät samoina, mutta lempinimet ja paikannimet käännetään.
  - Sävy on villi länsi, mutta selkeä: HP, XP, half cover, full cover, headshot, Overwatch ja TNT sellaisinaan.
- Testit: uusi testi kaatuu, jos tekstiltä puuttuu käännös tai muuttuvat osat eivät täsmää. Kuvakaappaukset englanniksi kaikista ikkunoista, koska tekstien pituus muuttuu. Testit ja botti ajetaan yhä suomeksi.
- **Aikataulu (käyttäjän päätös 28.12.2026):**
  - Nyt tehdään yksi versio, jossa koko peli on käännetty ja englannin voi valita.
  - Sitä seuraavissa versioissa kielivalinta on pois päältä, kunnes käyttäjä sanoo toisin. Peli on silloin aina suomeksi, vaikka asetuksiin olisi tallentunut englanti.
  - Tehdyt käännökset säilytetään, jotta työtä ei tarvitse tehdä uudelleen. Uusia tekstejä ei käännetä sillä välin.
  - Kun käyttäjä pyytää englannin takaisin, käännetään vain uudet ja muuttuneet tekstit.
  - **Käyttäjä pyysi englannin takaisin viimeisimpään versioon 29.12.2026.** Kytkin päälle ja puuttuvat tekstit käännetään. Kieli jää päälle myös seuraaviin versioihin (käyttäjä vahvisti 29.12.2026), ja uudet tekstit käännetään samalla, kun ne lisätään.
- Oletuksia aikatauluun: valinta piilotetaan yhdellä kytkimellä (`rules.json`, esim. `languages`). Puuttuvien käännösten testi kaataa testisarjan vain, kun kytkin on päällä, muuten se vain listaa puuttuvat. Koodin uudet tekstit kirjoitetaan silti käännettävään muotoon. Englanninkielinen paketti jää GitHubiin omalla tunnuksellaan.
- Järjestys: seuraava versio version 21 jälkeen.

### 114. Putoaminen vie vuoron
- Vähintään 2 kerrosta pudonnut hahmo menettää seuraavan vuoronsa. Koskee kaikkia: pelaajaa, tovereita, vihollisia ja pomoja (käyttäjä hyväksyi 28.12.2026).
- Pudonnut vihollinen näkyy sumun läpi pelaajan seuraavan vuoron loppuun.
- Oletuksia:
  - Vuoro menetetään vain kerran putoamista kohti, eikä uusi putoaminen saman menetyksen aikana pidennä sitä.
  - Vapaaehtoinen hyppy ei vie vuoroa, vaikka se satuttaisi. Junasta putoaminen noudattaa junan omaa sääntöä.
  - Käytetään pelin nykyistä tainnutusta, jos se sopii. Muuten sama vaikutus omana tilanaan.
  - Ei uutta selittävää tekstiä, vain lokirivi kuten muissakin tapahtumissa.
- Syy: Texin pudottaminen on oikea keino, mutta 7 putoamisesta vain 1 johti voittoon.
- Kohdan 34 varasuunnitelmaa (tasanteet 2 kerrokseen) ei käytetä: etäisyys laskisi vain 18 -> 17, mutta putoamisen vaurio 60-120 -> 40-80.
- Mitattu 28.12.2026 (Normaali, Tex, 80 bottitaistelua): voitot 1 -> 2, eli ero mahtuu sattumaan. Tex putosi kummassakin versiossa 7 kertaa.

### 115. Nopeat jalat ja Heittokäsi
Kaksi uutta alkupään perkkiä selviytymispuuhun (käyttäjän pyyntö 28.12.2026). Nopeissa jaloissa on 2 tasoa (käyttäjä laski kolmesta 28.12.2026) ja Heittokädessä 3, 1 perkkipiste / taso.

| Perkki | Vaikutus / taso | Ylimmällä tasolla | Vaatii | Paikka puussa (`at`) |
|---|---|---|---|---|
| **Nopeat jalat** | +1 ruutu liikettä toimintoa kohti | 3 -> 5 ruutua | Sitkeä | [2, 1], Suojassa-perkin ja Karaistuneen välissä |
| **Heittokäsi** | +1 ruutu kaikkien heitettävien kantamaan | TNT 5 -> 8, puukko 4 -> 7 | Sitkeä | [4, 1], Karaistuneen ja Siteiden valmistuksen välissä |

- Paikat ovat ideointisession valitsemia: molemmat aukeavat heti ensimmäisen perkin jälkeen, ja ruudut ovat vapaina. Kummastakaan ei jatku haaraa.
- Heittokäsi koskee kaikkea heitettävää: TNT, savupommi, polttopullo, naulapommi, ansalanka ja puukko. Puukon oma Heittopuukko-parannus lasketaan päälle. Heittokoukku ei muutu, koska sillä kiivetään (oletus).
- Nopeat jalat lasketaan yhteen saappaiden (+0,5), Suojasta suojaan- ja Rynnäkkö-perkkien sekä jalkavamman (-1) kanssa (oletus).
- Viholliset voivat saada molemmat: Nopeat jalat kuka tahansa, Heittokäsi vain se, jolla on heitettävää (oletus).
- Seurattavaa testeissä: onko 5 ruudun liike liian vahva. Varasuunnitelma on +0,5 / taso (enintään 4 ruutua).
- Mitattu 28.12.2026 (Normaali, sama määrä perkkejä, 13 hahmoa toistuu, joten suuntaa antava):
  - Nopeat jalat, 2 tasoa, viisi pomoa, 150 taistelua: voitot 65 -> 82 (43 % -> 55 %), kuolemat 54 -> 41. Yhdistelmää Suojasta suojaan- ja Rynnäkkö-perkkien kanssa ei mitattu.
  - Heittokäsi, 3 tasoa, Tex, 80 taistelua: Tex putosi 4 -> 13 taistelussa, voitot 0 -> 1.
  - Ideointisession suositus: pidetään molemmat ennallaan. Varasuunnitelma käyttöön vain, jos yhdistelmä osoittautuu liian vahvaksi.

### 116. Nimiä monesta maasta
Satunnaisilla bosseilla ja muilla hahmoilla on nimiä eri maista (käyttäjän pyyntö 29.12.2026). Nimilistat ja osuudet ovat ideointisession valitsemia.

| Tausta | Osuus | Miehet | Naiset | Sukunimet |
|---|---|---|---|---|
| Amerikka ja Englanti | 25 % | Jesse, Wyatt, Silas, Amos, Ezra, Virgil, Caleb, Harvey | Clara, Josie, Hattie, Ruth, Mabel, Pearl, Abigail, Dorothy | Harper, Dalton, Boone, Hawkins, Whitfield, Crane, Mercer, Holloway |
| Suomi | 15 % | Elmeri, Tuomas, Kalle, Oskari, Väinö, Urho | Aino, Elma, Venla, Helmi, Lempi, Saima | Kivijoki, Salonen, Rautio, Lehto, Hakala, Niskanen |
| Irlanti ja Skotlanti | 10 % | Declan, Seamus, Finn, Angus, Rory, Callum | Maeve, Bridget, Fiona, Nora, Siobhan, Isla | McCoy, Quinn, O'Rourke, Gallagher, MacLeod, Brennan |
| Meksiko | 10 % | Mateo, Joaquín, Esteban, Ramón, Ignacio, Diego | Lupita, Consuelo, Carmen, Ximena, Dolores, Rosario | Vargas, Mendoza, Salazar, Ibarra, Cortés, Montoya |
| Saksa | 8 % | Otto, Klaus, Heinrich, Dieter, Ulrich, Konrad | Greta, Liesel, Hilde, Ingeborg, Frieda, Ursula | Vogel, Krause, Steiner, Brandt, Hoffmann, Richter |
| Ranska | 8 % | Étienne, Lucien, Marcel, Gaston, Rémy, Bastien | Colette, Margot, Odette, Élise, Solange, Vivienne | Dubois, Lefèvre, Moreau, Girard, Beaumont, Rousseau |
| Italia | 7 % | Enzo, Salvatore, Luca, Vittorio, Matteo, Carlo | Lucia, Bianca, Rosalia, Francesca, Giulia, Ornella | Moretti, Ricci, Bellini, Santoro, Falcone, Romano |
| Ruotsi ja Norja | 7 % | Sven, Leif, Gunnar, Torsten, Haakon, Anders | Astrid, Sigrid, Solveig, Freja, Ingrid, Liv | Lindqvist, Berglund, Halvorsen, Nygård, Dahl, Ekström |
| Kiina | 5 % | Wei, Jun, Bao, Feng, Longwei, Guang | Mei, Lan, Xiu, Ying, Hua, Lian | Chen, Wong, Zhao, Liang, Huang, Tang |
| Puola ja Venäjä | 5 % | Kazimierz, Boris, Dmitri, Stanisław, Igor, Tadeusz | Zofia, Irina, Katya, Halina, Olga, Jadwiga | Nowak, Kowalski, Zieliński, Volkov, Orlov, Morozov |

- Ensin arvotaan tausta, sitten etu- ja sukunimi samasta taustasta. Mahdollisia nimiä on 776 (nyt 180).
- Koskee satunnaisia bosseja ja nimettyjä vihollisia sekä palkattavia tovereita ja muita arvottuja hahmoja (oletus). Viiden tarinabossin nimet eivät muutu.
- Nimet ovat samat suomeksi ja englanniksi, eikä niitä käännetä.
- Tausta näkyy vain nimessä. Se ei vaikuta ulkonäköön, perkkeihin, aseisiin eikä rikoksiin, eikä siitä kerrota erikseen (oletus).
- Etunimi kuuluu vain joko miesten tai naisten listaan, koska `looks.gd` `known` päättelee hahmon siitä. Kaikki nykyiset nimet ovat mukana, joten vanhat tallennukset toimivat.
- Tarkistettava: erikoismerkit (é, ñ, ł, ń, å, ') etsintäkuulutuksessa, kirjassa ja haudassa, pisimpien nimien mahtuminen sekä suomen omanto (`Rules.genitive`).
- Nimet samalla siemenluvulla muuttuvat, joten arvonnat, joihin nimi vaikuttaa, pitää tarkistaa testeistä.

### 117. Haulikko ei vaurioita ampujan omaa suojaa
- Haulikon laukaus sivuuttaa ampujan oman suojan kokonaan: suoja ei menetä HP:ta (käyttäjän pyyntö 29.12.2026).
- Koskee puolikasta ja täyttä suojaa, suoraan edessä ja kulmittain, yhdellä ja kahdella piipulla.
- Oletuksia:
  - Oma suoja on viereinen este, joka suojaa ampujaa kohteen suunnasta. Jos pelaaja tähtää itse suojaan, se vaurioituu kuten ennenkin.
  - Jos vihollinen on heti saman suojan takana, suoja ei vaurioidu, mutta se suojaa vihollista kuten ennenkin.
  - Kulmittain oleva oma suoja ei myöskään vähennä kauempana olevan vihollisen saamaa vauriota.
  - Sama koskee katkaistua haulikkoa sekä vihollisia ja tovereita.
- Toisto ja syy: `testaaja/LOYDOT.md`, vika 44.

### 118. Vapautetut elävät kaupungissa
- Kaikki vapautetut hahmot muuttavat kaupunkiin, liikkuvat siellä vapaasti ja elelevät (käyttäjän pyyntö 29.12.2026).
- Oletuksia:
  - Vapautettu on tehtävässä pelastettu vanki, hirttämiseltä pelastettu tai perille saatettu henkilö. Hänen nimensä ja ulkonäkönsä tallennetaan, joten hän on kaupungissa sama ihminen.
  - He kävelevät, istuvat kuistilla, juttelevat ja menevät välillä sisään. Öisin suurin osa on sisällä.
  - Nimi näkyy, kun hiiri on hahmon päällä, kuten kaupoissa. Ei laatikoita eikä uusia ohjetekstejä.
  - Kadulla on enintään 8 kerrallaan suorituskyvyn takia. Jos vapautettuja on enemmän, joukko vaihtuu päivittäin.
  - He eivät tuki pelaajan reittiä eivätkä anna rahaa tai etuja.
  - Vanhoista tallennuksista löytyy vain ensimmäinen ystävä. Muiden nimiä ei ole tallessa.

### 119. Nukkumisen animaatio
- Kun pelaaja nukkuu yön, se näytetään animaationa, jotta hän tietää nukkuneensa (käyttäjän pyyntö 29.12.2026).
- Oletuksia:
  - Noin 3 sekuntia: hahmo käy makuulle, ruutu tummenee, kuu vaihtuu aurinkoon ja aamu valkenee. Klikkaus ohittaa.
  - Huoneessa hahmo nukkuu sängyssä ja tallissa heinissä. Palkatut toverit nukkuvat vieressä.
  - Animaatio ei muuta levon sääntöjä. Testeissä ja boteilla se on pois päältä.

### 120. Viholliset vartioivat tehtävän kohdetta
- Käyttäjä 29.12.2026: osa tehtävistä on helppoja, koska viholliset eivät vartioi kohdetta.
- Mitattu versiolla 28-28, 8 kenttää tehtävää ja pääkallomäärää kohti. Vartioimaton = ei vihollista 6 ruudun sisällä alussa.

| Kohde | 1 pääkallo | 3 pääkalloa | 5 pääkalloa |
|---|---|---|---|
| Tarvikelaatikot | 23/24 | 23/24 | 21/24 |
| Sillan tuet | 28/32 | 32/32 | 15/32 |
| Muut 10 tehtävää yhteensä | 21/80 | 4/80 | 0/80 |

- Syy: `maps.gd` varaa vartijan paikan vain, kun kentällä on yksi kohde.
- Sääntö (käyttäjä hyväksyi 29.12.2026):
  - Vartijoita on tarvikelaatikoilla yksi laatikkoa kohti ja sillalla yksi kummassakin päässä. Yhden kohteen tehtävissä niitä on 1, ja 3 pääkallosta alkaen 2.
  - Vartijoita on enintään puolet vihollisista, ylöspäin pyöristettynä. Yhden pääkallon tehtävässä vartijoita on siis aina tasan 1.
  - Vartijat otetaan nykyisistä vihollisista. He pysyvät 6 ruudun sisällä kohteesta, kunnes huomaavat pelaajan tai kuulevat hälytyksen. Paikka ei saa olla katolla, jolta kohdetta ei näe.
- Heikkous: muualla kentällä on vähemmän vihollisia, joten matka kohteelle helpottuu.
- Mitattu 29.12.2026 (108 kenttää, päivällä, ketään ei tapeta): kohteelle pääsi huomaamatta ennen 26/108 ja vartijoiden kanssa 3/108. Yötä ja hiljaisia tappoja ei mitattu.

### 121. Suojien uudet HP:t
Käyttäjä 29.12.2026: 500 HP on paljon, jokaiselle esineelle sopiva HP perusteluineen. Testaajan ehdotus, jonka käyttäjä hyväksyi 29.12.2026:

| Suoja | Esineet ja HP (nyt -> ehdotus) |
|---|---|
| Täysi (HP ennen puolikasta) | hirsiseinä 500 -> 240, puu ja mänty 500 -> 200, kuollut puu 500 -> 140, hylly 100 -> 60 |
| Puolikas | kaivosvaunu 750 -> 400, lohkare ja kaivo 500 -> 300, hauta 500 -> 200, tolppa 250 -> 200, puupino 250 -> 140, ikkuna ja tukkipenkki 250 -> 120, kärryt ja tiski 50 -> 80, paaluaita 50 -> 70, laatikko ja juottokaukalo 50 -> 60, pöytä ja sänky 50 -> 40, heinäpaali 30 -> 40, karja-aita 50 -> 30, kyltti 50 -> 25 |
| Ennallaan | kassakaappi 1500, kallio 1000, kytkin ja hälytyskello 750, jättipuu 500, hiekkasäkit 200, lattia ja vesitorni 100, kaktus 30, ruutitynnyri 20, pensas, teltta, riippusilta ja kellon naru 10 |

- Laskelma: täyteen suojaan ammuttaessa vihollinen osuu 15 % ja vaurioittaa suojaa keskimäärin 14 HP / laukaus (revolveri). Viiden ampujan tulessa hirsiseinä laskee puolikkaaksi nyt 6,2 vuorossa ja ehdotuksella 3,0 vuorossa.
- Heikkous: myös pelaajan suojat heikkenevät, ja romahduksia tulee enemmän.
- Täysi suoja laskee puolikkaaksi, kun sen HP loppuu, ja puolikas kestää puolet täyden HP:sta kuten ennenkin. Muut säännöt (räjähdysten 10x vaurio, ylimenevä vaurio) eivät muutu.
- Testaus: samat bottitaistelut vanhoilla ja uusilla arvoilla. Jos peli vaikeutuu liikaa, ehdotetaan käyttäjälle, että nostetaan ensin hirsiseinä 300:aan ja puu 250:een.
- Mitattu 29.12.2026 (200 taisteluparia, Normaali): voitot 82 -> 78, kuolemat 88 -> 88, romahdukset 28 -> 39. Peli ei vaikeutunut mitattavasti, joten arvot pidetään.

### 122. Perääntyvä oikeasti perääntyy
- Käyttäjä 29.12.2026 videoista: kun viholliset ja liittolaiset päättävät perääntyä, he eivät peräänny vaan jäävät jonkin suojan taakse. Käyttäjä tarkensi säännöt samana päivänä.
- Syy (`enemy_ai.gd` `best_path`, `battle.gd`): etäisyydestä saa 5 pistettä / ruutu, mutta täydestä suojasta jopa 45, joten lähin suoja voittaa aina. Laukaus nollaa `idle_turns`-laskurin, joten kämppääminen voi jatkua koko taistelun.
- **Matka:** perääntyvä liikkuu joka vuorolla poispäin, kunnes on poissa näkemiensä vastustajien näkyvistä ja vähintään 12 ruudun päässä heistä. Vihollinen menee ensisijaisesti omiensa luo, toveri pelaajan taakse.
- **Ampuminen matkalla (käyttäjä):** jos hän pääsee yhdellä toiminnolla kauempana olevaan suojaan ja näkee sieltä vastustajan, hän ampuu suojasta ja jatkaa matkaa seuraavalla vuorolla. Näin pelaaja ei voi juosta avoimella hänen peräänsä. Muuten hän juoksee koko vuoron.
- **Samaan suojaan ei jäädä:** joka vuorolla pitää päästä vähintään 2 ruutua kauemmas (oletus).
- **Ei perääntymistä lopussa (käyttäjä):** viholliset eivät peräänny, kun heitä on elossa enintään 3. Kesken oleva perääntyminen päättyy silloin, ja he taistelevat.
- **Kuinka monta kertaa:**
  - Vihollinen perääntyy kerran taistelussa.
  - Toveri perääntyy niin monta kertaa kuin hän pystyy parantamaan itseään (käyttäjä). Paraneminen on side tai itsestään parantava perkki, kuten Toipuja (`regen`).
  - Toveri, joka ei voi parantaa itseään, perääntyy kerran (oletus).
- **Perillä:** hän sitoo haavansa ja lataa. Hän palaa, kun HP on taas perääntymisrajan yläpuolella, viimeistään 4 vuoron päästä, tai heti, jos vastustaja löytää hänet (oletus).
- Jos reittiä pois ei ole tai vastustaja on vieressä, hän puolustautuu suojasta kuten nyt (oletus).
- Valkoisen liinan pakenijat (kohta 95), pomot, nimetyt ja junan viholliset toimivat kuten ennen (oletus). Liinan pakenijoihin 3 vihollisen raja ei vaikuta.
- Korvaa kohdan 111 käytöksen 2 (järkevä perääntyminen) kaikilla vaikeustasoilla.
- Vaikutus: 1 pääkallon tehtävissä (1-2 vihollista) ei peräännytä lainkaan, 2 pääkallon tehtävissä (2-4) harvoin.

### 123. Suojaan asettumisen animaatio
- Hahmo asettuu näkyvästi suojaan, kun hän ottaa coverin (käyttäjän pyyntö 29.12.2026). Nyt hahmo vain seisoo suojan vieressä.
- Oletuksia:
  - Puolikkaan suojan takana hahmo kyykistyy, täyden suojan takana hän painaa selkänsä sitä vasten. Liike kestää noin 0,3 s.
  - Ampuessaan hän nousee tai kurkistaa suojan takaa ja palaa sitten asentoon.
  - Koskee pelaajaa, tovereita ja kaikkia vihollisia, jotka tietävät taistelusta. Tietämättömät vartijat seisovat kuten ennen.
  - Asento valitaan lähimmän nähdyn vastustajan suunnan mukaan. Kun suoja tuhoutuu, hahmo nousee tai kyykistyy uuden tilanteen mukaan.
  - Vain ulkoasu: osumiin, näkyvyyteen ja vaurioon se ei vaikuta. Animaatio kulkee muun liikkeen lomassa, joten vihollisten vuoro ei pitene.
  - Aseet eivät saa mennä suojan tai hahmon läpi missään asennossa.

### 124. Selän takana näkee huonommin
- Ongelma: kohteiden vartijoiden (kohta 120) jälkeen huomaamatta kohteelle pääsee enää 3/108 kentällä, ennen 26/108. Viholliset näkevät nyt 12 ruutua joka suuntaan.
- Sääntö (käyttäjä hyväksyi 29.12.2026): vihollinen, joka ei tiedä pelaajasta, näkee eteensä 12 ruutua (yöllä 8) kuten nyt, mutta selkänsä taakse vain 4 ruutua. Eteen tarkoittaa puolta ympyrästä katseen suunnassa.
  - Vartija kääntyy joka toisella vuorolla uuteen suuntaan, joten pelaaja voi odottaa oikeaa hetkeä. Suunta näkyy hahmosta itsestään, eikä uutta ohjetekstiä tule.
  - Hälytetty tai etsivä vihollinen näkee joka suuntaan kuten nyt. Äänet kuullaan kuten nyt.
- Tavoite samalla mittauksella: varovainen pelaaja pääsee kohteelle noin 25-35 % kentistä. Jos osuus on suurempi, selän taakse näkee 6 ruutua.
- Heikkous: myös muut viholliset on helpompi yllättää, joten taistelun alku helpottuu.
- Oletuksia: kierrosta kävelevä katsoo kulkusuuntaan. Sää rajoittaa näkemistä eteen kuten nyt, mutta selän taakse näkee aina 4 ruutua. Ruumiin huomaa 6 ruudun päästä edestä ja 4 ruudun päästä takaa. Raja koskee kaikkia tietämättömiä vihollisia, myös pomoja.
- Tietosivun teksti muuttuu muotoon "Vartija huomaa sinut edestä 12 ruudun päästä, ..." (käyttäjä hyväksyi 29.12.2026). Selän takaa näkemisen etäisyyttä ei kerrota.

### 125. Kämmenvamma hidastaa latausta, ei pienennä lipasta
Käyttäjän päätös 29.12.2026. Korvaa nykyisen toiminnan, jossa vamma pienentää lipasta (`kammen`, `capacity -0.25`).
- Yhdellä kämmenvammalla yksi lataus lisää 75 % lippaan koosta, kahdella 50 %. Lippaan koko ei muutu.
- Oletus: määrä pyöristetään ylöspäin. Lataus 0 / 1 / 2 vammalla: revolveri 6 / 5 / 3, pistooli 11 / 9 / 6, kivääri 4 / 3 / 2, haulikko ja sahattu 2 / 2 / 1, norsupyssy 1 / 1 / 1, jousi 6 / 5 / 3.
- Oletus: ladatut panokset lisätään aseessa oleviin, enintään täyteen. Toinen lataus siis täyttää loput.
- Oletus: taistelu alkaa täydellä lippaalla, eikä kesken taistelun saatu vamma poista panoksia aseesta.
- Oletus: sama sääntö koskee kaikkia hahmoja, myös vihollisia ja tovereita.
- Vamman teksti: "Yksi lataus täyttää vain 75 % lippaasta", kahdella vammalla 50 %.

### 126. Seitsemän uutta vammaa
Käyttäjä hyväksyi kaikki 29.12.2026. Muut vammasäännöt (raja 40, 35 %, osumakohta, lääkäri) ennallaan.
1. **Olkavamma** (vartalo, x2): kaikkien heitettävien kantama -1. TNT 5 / 4 / 3, puukko 4 / 3 / 2.
2. **Avohaava** (vartalo, x1): vuotaa 5 HP vuorossa taistelun 3 ensimmäistä vuoroa, yhteensä 15 HP. Side lopettaa vuodon. Ei vie alle 1 HP:n. Kesken taistelun saatuna 3 seuraavaa vuoroa.
3. **Kylkivamma** (vartalo, x1): siteet ja leikkaussarja parantavat puolet, side 35 -> 18 HP.
4. **Keuhkovamma** (vartalo, x1): -2 osumiin, jos on liikkunut samalla vuorolla. Ei vaikuta haulikkoon.
5. **Aivotärähdys** (pää, x1): taistelun ensimmäisellä omalla vuorolla vain 1 toiminto. Kesken taistelun saatuna seuraavalla vuorolla.
6. **Korvavamma** (pää, x2): kuuloetäisyys puolittuu, molemmilla 0. Pelaajalle sumussa ampuvat viholliset paljastuvat vain läheltä. Vihollinen kuulee laukauksen 14 -> 7 ruudun päästä.
7. **Leukavamma** (pää, x1): kaupat ja palkolliset 10 % kalliimpia. Ei vihollisille.
- Heikkous: vamma arvotaan tasan vaihtoehdoista, joten uudet harventavat vanhoja. Vartalovammoja 5 -> 9 (Rinta 20 % -> 11 %) ja päävammoja 2 -> 5 (Kallo ja Silmä 50 % -> 20 %).
- Oletus: vammat koskevat kaikkia hahmoja, paitsi Leukavamma vain pelaajaa. Yhden pääkallon vihollisten valmis vamma arvotaan muista kuin Leukavammasta.
- Oletus: Avohaava ja Aivotärähdys vaikuttavat jokaisen taistelun alussa, kunnes vamma on parannettu.
- Oletus: Korvavamma ei vaikuta siihen, mitä pelaaja oikeasti kuulee kaiuttimista.

### 127. Taistelu jatkuu tehtävän jälkeen: Palaa kaupunkiin
Käyttäjän päätös 29.12.2026: taistelu ei lopu heti, kun tehtävä täyttyy, vaan ruudulle tulee nappi "Palaa kaupunkiin". Pelaaja voi ensin loottaa ja taistella loppuun.
- Kun voiton ehto täyttyy, tehtävä on suoritettu eikä sitä voi enää menettää kohteen tai vangin takia. Ilmoitus "Tehtävä suoritettu" ja nappi, joka pysyy näkyvissä.
- Nappi toimii omalla vuorolla mistä ruudusta tahansa, ei maksa toimintoa ja antaa normaalin voiton palkkioineen.
- Koskee kaikkia seikkailun tehtäviä, myös "tapa kaikki" ja pomot. Oletus: prologi ja päivän haaste loppuvat heti kuten nyt.
- Oletus: jos vihollisia on elossa, saat vain itse poimitun saaliin. Jos kaikki ovat poissa, maassa oleva saalis tulee mukaan itsestään kuten nyt. Omat puukot palaavat aina (kohta 69 ennallaan).
- Oletus: kuolema ja junasta putoaminen ovat yhä kuolema ja epäonnistuminen, vaikka tehtävä olisi suoritettu. Ironmanin keskeytys on yhä pako (kohta 70).
- Oletus: kun vihollisia ei ole jäljellä, Toipuja ei enää paranna. Muuten vuoroja odottamalla saisi HP:t ilmaiseksi puoleen.

### 128. Yllätys: +5 osumiin huomaamatta
Käyttäjän päätös 29.12.2026: jos vihollinen ei ole huomannut pelaajaa ja pelaaja ei ole taistelussa, hän saa +5 osumiin.
- Ehto: kohde ei ole hälytettynä eikä yksikään muu elossa oleva vihollinen ole hälytettynä.
- Oletus: koskee vain pelaajaa ja kaikkia osumaheittoja: vartalo, pää, lähitaistelu, puukon heitto ja jousi. Haulikko osuu muutenkin aina.
- Oletus: koskee vain ensimmäistä laukausta. Laukaus hälyttää kuuloetäisyydellä olevat, ja yhdenkin hälytys poistaa bonuksen. Hiljaisella aseella bonus jatkuu, kunnes joku huomaa.
- Osumaerittelyssä oma rivi "yllätys +5".
- Revolverilla perushahmolla: avoin 65 -> 90 %, half 40 -> 65 %, full 15 -> 40 %. Päähän avoimeen 30 -> 64 %.

### 129. Tappopuun uusi haara: hiipiminen
Käyttäjän päätös 29.12.2026. Haara lähtee Asetaidosta toiselle puolelle kuin Overwatch. Perkkien nimet ovat oletuksia.
1. **Hiipijä** (2 tasoa): päälle ja pois, aktiivisena -1 ruutu liikettä. Vihollinen huomaa sinut taso x 1 ruutua lähempää, tai taso x 2, jos kädessä on lähitaisteluase tai jousi.
2. **Yllättäjä** (käyttäjän "ambush"): +10 % crittiin viholliseen, joka ei ole huomannut sinua, tai +20 % lähitaisteluaseella ja jousella.
3. **Varjotappaja:** +1 toiminto, kun tapat vihollisen, joka ei ole huomannut sinua.
- Huomaamisetäisyys tasolla 2 lähitaisteluaseella tai jousella: edestä 12 -> 8, selän takaa 4 -> 0, yöllä 8 -> 4. Muilla aseilla 10 / 2 / 6.
- Oletus: -1 liikettä vähennetään perusliikkeestä, joten huomaamatta 6 -> 4 ruutua toimintoa kohti ja taistelussa 3 -> 2.
- Oletus: Hiipijän kytkeminen ei maksa toimintoa. Näppäin V (vapaa) ja nappi. Toimii vain, kun kukaan ei ole hälytettynä, muuten kytkeytyy pois. Kädessä = valittuna oleva ase.
- Oletus: Varjotappajan toiminnolla voi myös hyökätä uudelleen, vaikka aseen vuororaja olisi täynnä (jousi ampuu normaalisti kerran vuorossa).
- Varjotappaja toimii kerran vuorossa (käyttäjän päätös 29.12.2026).
- Vaikutukset lasketaan yhteen kohdan 128 (+5 osumiin) ja Hiljaisen kuoleman (jousi 2x) kanssa. Vain pelaajalle.

### 130. Vihollisen viereen päätetty vuoro paljastaa
Käyttäjän päätös 29.12.2026 hiipimisen tasapainoksi: jos päätät vuorosi vihollisen viereen, hän huomaa sinut omalla vuorollaan.
- Oletus: koskee kaikkia, myös ilman Hiipijää, ja myös selän takaa ja vinottain. Ei seinän läpi: samat viereiset ruudut, joihin lähitaistelu yltää.

### 131. Vihollisten arki
Käyttäjän päätös 29.12.2026: viholliset "elelevät omaa elämäänsä", liikkuvat ja tekevät asioita päämäärän mukaan, esim. janoinen menee kärryille tai baariin juomaan.
- Nyt vain yksi kustakin ryhmästä partioi, muut seisovat paikallaan ja kääntyilevät.
- Tietämätön vihollinen valitsee tarpeen, kävelee paikalle 2 ruutua vuorossa (kuten partio), viipyy 2-4 vuoroa ja valitsee uuden.
- Oletuspaikat, jos kentällä on niitä: juominen (tiski, kärryt, kaivo), lämmittely nuotiolla, kortit pöydässä (kaksi yhdessä), hevosen juotto kaukalolla, puiden haku puupinolta, tupakka seinän vieressä, tarpeilla puun tai pensaan takana.
- Oletus: näkyvän vihollisen päällä näkyy lyhyt puhekupla ("Jano!"), josta reitin voi päätellä.
- Oletus: enintään puolet vihollisista on liikkeellä yhtä aikaa. Kohteen vartijat pysyvät 6 ruudun sisällä (kohta 120). Tarkka-ampujat eivät lähde paikaltaan.
- Myös pomot elävät arkea ja liikkuvat (käyttäjän päätös 29.12.2026): tarinapomot, nemesis ja nimetyt. Oletus: Tex liikkuu vain tasanteillaan ja silloillaan, eikä hän laskeudu maahan.
- Oletus: ruumiin näkeminen, laukaus tai pelaajan huomaaminen keskeyttää arjen kuten partion.
- Heikkous: liikkuvaa on vaikeampi kiertää, joten hiipimisen onnistuminen (tavoite 25-35 %) mitataan kohtien 128-131 jälkeen uudelleen.

### 132. Aarteesta tarvikkeita, harvoin ase
Käyttäjän päätös 29.12.2026: aarteessa ei ole enää aina tason II ase, vaan satunnaisia tarvikkeita, harvoin ase ja vielä harvemmin perkillinen ase.
- Oletus: tarvikkeita tulee aina 3 + pääkallojen määrä, eli 4-8 kpl. Lajit arvotaan kuten kaatuneiden saalis (kangas 4, ruuti 3, rauta 2, alkoholi 1,5).
- Oletus: lisäksi 20 % tavallinen ase, 4 % taso I ja 1 % taso II. Muuten (75 %) pelkkiä tarvikkeita.
- Kartan teksti: "Kaiva aarre esiin ja palaa". Se ei lupaa sisältöä, ja löytö näkyy tehtävän lopussa kuten muukin saalis.
- Aarteen keskiarvo kaupan hinnoilla: ennen noin 376 $, nyt 3 pääkallolla noin 104 $.
- Rahapalkkio pysyy 0,8-kertaisena: 80 / 144 / 208 $ 1 / 3 / 5 pääkallolla (käyttäjä perui noston 29.12.2026).

### 133. Uusi tuli: maassa, leviää hitaasti puurakenteita pitkin
Käyttäjän päätös 29.12.2026: uusi ulkoasu, tuli on maassa, polttaa kaikenlaista palavaa ja leviää hitaasti puurakenteita pitkin. Nyt tuli on leijuvia oransseja kuutioita ja sammuu aina 2 vuorossa (kuva: mallikuvat/palaminen_nyt.png).

**Ulkoasu**
- Voxeliliekit seisovat maassa tai palavan esineen pinnalla, eivät leiju. Ne kapenevat ylöspäin ja lepattavat: keltainen sydän, oranssi keskiosa, punainen kärki.
- Kipinöitä, tummaa savua ylhäällä (ei estä näkyvyyttä), lepattava valo ja mustunut maa, joka jää taistelun loppuun. Palava esine tummuu ennen kuin hajoaa.
- Palavat ruudut erottuvat yhä selvästi.

**Kohta 142 korvaa vaurion, lattiat ja sateen.**

**Leviäminen** (luvut oletuksia)
- Syttyvät: puu (lankku ja tukki), kangas, heinä, lehdet ja ruuti (`BURNS`). Kivi, metalli ja hiekka eivät pala.
- Polttopullo sytyttää halkaisijan 3 kuten nyt. Paljas maa palaa 2 vuoroa kuten nyt, eikä tuli leviä sitä pitkin.
- Palavassa ruudussa oleva esine palaa, kunnes se hajoaa. Vaurio 30-50 vuorossa kuten nyt, eli laatikko noin 2, puu 5 ja hirsiseinä 6 vuoroa.
- Kierroksen lopussa jokainen palava esine sytyttää yhden viereisen palavan esineen 40 %:n todennäköisyydellä, heinä, kangas ja lehdet 80 %. Myös ylös- ja alaspäin: seinästä kattoon ja välipohjaan. Ei vinottain eikä tyhjän ruudun yli.
- Ruutitynnyri räjähtää heti syttyessään, kuten nyt vauriosta.
- Palavassa ruudussa oleva hahmo saa 15-25 vauriota kuten nyt. Seinän palaminen ei vahingoita vieressä seisovaa.
- Sade: kohta 142.
- Simuloitu 9 x 6 -talo: 10 vuorossa hajonnut noin 20 %, 20 vuorossa noin 55 %. Enintään noin 10 ruutua palaa kerralla.
- Enintään 40 palavaa ruutua kentällä, jotta peli ei hidastu.

**Muut** (oletuksia)
- Kaikki tuli toimii samoin: polttopullo, talon polttaminen ja vihollisten pullot.
- Tapot ja vauriot lasketaan sytyttäjälle, myös viattomien ja liittolaisten kohdalla.
- Kukaan tekoälyhahmo ei kävele tuleen, ja palavasta ruudusta siirrytään pois. Tietämätön vihollinen, jonka vieressä palaa, alkaa etsiä mutta ei tiedä pelaajan paikkaa.
- Oman tehtävän kohde (kärry, vanki, matkalainen) voi palaa. Se on pelaajan riski.
- Heikkous: yksi pullo voi ajan kanssa polttaa koko talon, joten polttopullo vahvistuu selvästi. Mitataan boteilla.

### 134. Ruutitynnyri räjähtää isommin ja sytyttää tulipaloja
Käyttäjän päätös 29.12.2026: tynnyri ei ole enää TNT eri ulkonäöllä. Räjähdysalue +1, ja noin 20 % räjähtäneistä ruuduista syttyy satunnaisesti.
- Tulkinta: +1 ruutu joka suuntaan, eli halkaisija 3 -> 5 ja alue 9 -> 21 ruutua. Vaurio ennallaan (60-100, TNT:llä 80-140), samoin puolitus suojan takana.
- Jokainen räjähdysalueen ruutu syttyy 20 %:n todennäköisyydellä, keskimäärin noin 4 ruutua. Tuli noudattaa kohtaa 133: paljas maa palaa 2 vuoroa, palavista esineistä tuli leviää.
- Oletus: tuli syttyy räjähdyksen jälkeen, joten räjähdyksessä hajonneet esineet eivät enää pala. Ehjäksi jääneet puurakenteet voivat syttyä.
- Oletus: räjähdys näyttää isommalta ja jättää suuremman kuopan. Ketjureaktio muihin tynnyreihin toimii uudella alueella.
- Oletus: kenttä ei laita tynnyriä 3 ruudun sisälle pelaajan lähtöpaikasta, vangista tai suojeltavasta kohteesta.
- Isompi alue on vaarallinen myös pelaajalle. Se on tarkoitus: käyttäjä haluaa siitä lisää vaikeutta (29.12.2026).

### 135. Helpon viholliset heikommiksi ja vaikeustasojen tekstit lyhyiksi
Käyttäjän päätös 29.12.2026.
- Helpolla vihollisten vaurio on 25 % pienempi ja osuma -2. Normaali ja Vaikea eivät muutu.
- Laskettu perusosumalla +3: avoimessa 65 -> 55 %, half 40 -> 30 %, full 15 -> 5 %. Keskimääräinen vaurio laukausta kohti pienenee 37 % / 44 % / 75 %.
- Oletus: koskee kaikkia vihollisia, myös pomoja, ja kaikkea niiden tekemää vauriota (aseet, lyönnit, räjähteet, tuli), myös liittolaisiin. Pelaajan omat räjähteet eivät heikkene.
- Oletus: vaurio pyöristetään lähimpään ja on vähintään 1. Pelissä näkyvät prosentit ja vauriot ovat jo pienennettyjä.
- Aloituksessa vaikeustasoilla on vain nämä tekstit, ei perkkimääriä:
  - Helppo: "Viholliset ovat heikkoja"
  - Normaali: "Viholliset ovat vaikeampia kuin Helpolla"
  - Vaikea: "Viholliset ovat vaikeampia kuin Normaalilla"
- Tulkinta: käyttäjä kirjoitti Normaalin ja Vaikean kohdalle "helpompia", mutta tarkoitti todennäköisesti "vaikeampia".

### 136. Muistikirjan opas: kaikki pelin mekaniikat selitettynä
Käyttäjän päätös 29.12.2026: Tiedot-sivulle täydet selitykset kaikista pelin mekaniikoista, jotta ensimmäistä kertaa pelaava ymmärtää. Tämä korvaa säännön, että mekaniikka näkyy sivulla vasta, kun sen on kohdannut. Muualta poistettuja ohjetekstejä (kaupat, kartta, taistelu) ei palauteta: opas on ainoa paikka, jossa selitetään, ja pelaaja avaa sen itse.

**Rakenne** (oletuksia)
- Vasemmalla sivulla aihelista, oikealla valitun aiheen teksti. Ensimmäinen aihe "Näin aloitat" on valmiiksi auki. Pitkä aihe jatkuu seuraavalle sivulle, ei pientä tekstiä.
- Samat aiheet kaupungissa ja taistelussa. F1 avaa kaupungissa oppaan Näppäimet-aiheen, taistelussa näppäinohjeen kuten nyt.
- Pelaajan omat tiedot (oma reputaatio ja luotettavuus) näkyvät aiheensa alussa.
- Pomot tulevat listaan yhä vasta, kun ne on kohdattu, jotta tarina ei paljastu.
- Luvut luetaan rules.jsonista, ei kirjoiteta tekstiin käsin. Sama englanniksi.
- Uusi mekaniikka lisätään oppaaseen samassa paketissa, jossa se tulee peliin.

**Aiheet ja sisältö** (alla nykyiset luvut; jokainen väite tarkistetaan koodista toteutettaessa)
1. **Näin aloitat:** Valitse kartalta tehtävä. Pääkallot kertovat vaikeuden, aloita yhdestä. Tee tehtävä, palaa kaupunkiin, paranna itsesi ja osta tarvikkeita. Ironman-tilassa kuolema on lopullinen, ja hahmo siirtyy hautausmaalle.
2. **Vuoro:** Sinulla on 2 toimintoa vuorossa: liiku, ammu, lataa tai käytä esinettä. Vuoron jälkeen toimivat toverit ja viholliset.
3. **Liikkuminen:** 3 ruutua toimintoa kohti, vino askel maksaa 1,5. Kaksinkertainen matka, kun kukaan ei ole huomannut sinua. Tikkaat ja hyppy kerroksen alas maksavat 2. Korkeammalta putoaminen satuttaa.
4. **Osuminen:** Peli heittää 20-sivuisen nopan ja lisää siihen 3. Osut, kun summa on vähintään 11, eli avoimeen 65 %. Osumaprosentti näkyy ennen laukausta. Muokkaukset: half cover -5, full cover -10, ylempää +2 kerrosta kohti, alhaalta -1, iholla -2, optimietäisyyden yli -1 ruutua kohti.
5. **Suojat:** Mene esteen viereen niin, että se on sinun ja vihollisen välissä. Matala este = half, korkea = full. Suoja ei auta sivulta. Suojat hajoavat: puu nopeasti, tukki hitaammin, kivi ja metalli vain räjähteillä.
6. **Pää, critti ja huono heitto:** Päälaukaus tekee 3x vaurion, mutta osuma on -2 ja heitetään kahdella nopalla, joista huonompi jää voimaan. Critti on satunnainen 3x vaurio, ja se on mahdollinen vain lähellä.
7. **Aseet:** Paikat 1k, 2k ja lähitaistelu. Revolveri, kivääri, haulikko, jousi ja muut omilla riveillään: etäisyys, vaurio ja erikoisuus (haulikko osuu aina kartioon, jousi on äänetön). Lataus maksaa toiminnon, eivätkä varapanokset lopu.
8. **Lähitaistelu ja puukot:** Milloin osuu, heittäminen, verenvuoto ja mistä puukon saa takaisin.
9. **Räjähteet ja tuli:** TNT:n heitto, alue ja viive, savu, polttopullo, ansalanka, ruutitynnyrit. Tuli leviää puuta pitkin.
10. **Romahtaminen:** Kun kantavat seinät tai tolpat tuhoutuvat, katto tai parveke putoaa ja vie mukanaan sillä seisovat.
11. **Huomaaminen ja hiipiminen:** Viholliset näkevät eteen 12 ruutua, taakse 4 ja yöllä 8. Laukaus kuuluu 14 ja räjähdys 22 ruutua. Huomaamattomaan viholliseen saat +5. Vuoron päättäminen vihollisen viereen paljastaa sinut.
12. **Yö, sää ja lyhdyt.**
13. **Viholliset:** Tavallinen rosvo, haulikkomies, tarkka-ampuja, lääkäri, TNT-mies, eliitit ja nimetyt bossit: mistä tunnistaa ja mitä tekee. Haavoittunut voi paeta tai antautua, valkoinen liina.
14. **Terveys ja vammat:** Siteet taistelussa, lepo ja lääkäri kaupungissa. Vähintään 40 vaurion osuma voi jättää vamman (35 %). Lista kaikista vammoista ja vaikutuksista.
15. **Tehtävät:** Jokainen tyyppi yhdellä lauseella. Tavoitteen jälkeen kerää saalis ja paina Palaa kaupunkiin. Pakeneminen: kentän reunalta tai hevosella, mutta tehtävä epäonnistuu.
16. **Kokemus ja perkit:** Tehtävistä saa kokemusta ja uusia tasoja: pisteet selviytymispuuhun. 12 tapolla saa pisteen tappopuuhun. Perkin voi ottaa, kun sen alla oleva on otettu.
17. **Kaupunki:** Jokainen paikka yhdellä lauseella: saluuna, talli, kauppa, asekauppa, aseseppä, lääkäri, etsintäkuulutustaulu, farmi, hautausmaa. Yöpyä voi kerran tehtävää kohti, ja kauppojen hyllyt vaihtuvat joka vuorokausi. Myynti 50 % hinnasta.
18. **Valmistus ja aseiden tasot:** Tarvikkeet, reseptit ja perkit, joita ne vaativat. Aseen taso I-III = parannusten määrä. Uudelleenarvonta ja tason nosto.
19. **Toverit:** Palkka, parantaminen, pysyvä kuolema.
20. **Maine:** Reputaatio (armo ja liittolaiset) ja luotettavuus (onnistuneet tehtävät) sekä niiden vaikutus hintoihin, palkkioihin ja pakeneviin.
21. **Bossit ja nemesis:** Bossi, joka tappaa sinut, vahvistuu ja odottaa seuraavaa hahmoasi. Palkkio kasvaa. Etsintäkuulutustaulu.
22. **Juna ja muut erikoiskentät.**
23. **Näppäimet:** sama kuin F1:n ohje.

**Tyyli:** lyhyet lauseet, 3-6 riviä aihetta kohti, half ja full cover englanniksi kuten muualla. Kuva tai kuvake, jos sellainen on jo pelissä. Opas kertoo säännöt, ei parhaita taktiikoita tai perkkivalintoja, jotta pelaaja saa löytää ne itse.
**Heikkous:** paljon tekstiä. Siksi aihelista, ja pelkkä "Näin aloitat" riittää ensimmäiseen tehtävään.

### 137. Tason II aseet vasta 4-5 pääkallosta, taso III todella harvoin
Käyttäjän päätös 30.12.2026: pelaajan pitäisi ruveta saamaan tason II aseita vasta pääkallotasoilla 4-5 ja tason III aseita todella harvoin, esimerkiksi jos vihollispomo sattuu kantamaan sellaista.

**Nyt** (mitattu pelin koodilla, taso II vihollista kohti pääkalloilla 1-5):
- Normaali 0 / 0 / 0,6 / 0,7 / 2 %, Normaalin eliitit 0 / 3 / 4 / 9 / 10 %, Vaikea 0,7 / 2 / 2 / 4 / 4 %, Vaikean eliitit 7 / 12 / 13 / 14 / 15 %.
- Suurin lähde on asekauppa: joka vuorokausi 26 %:n todennäköisyydellä ainakin yksi tason II ase, jo päivästä 1. Pimeässä kaupassa sellainen on aina.
- Taso III tulee vain viideltä tarinapomolta (5 pääkalloa).

**Muutos**
- **Viholliset:** 1-3 pääkallon tehtävissä enintään taso I, myös eliiteillä ja Mestariaseella. 4-5 pääkallolla kuten nyt.
- **Asekauppa ja pimeä kauppa:** tason II aseita myydään vasta, kun hahmo on voittanut ensimmäisen vähintään 3 pääkallon tehtävän (käyttäjän päätös 30.12.2026). Pimeässä kaupassa on sitä ennen taso I, sen jälkeen aina II.
- **Asekaupan harvinaisuus** (käyttäjän päätös 30.12.2026: tasot I ja II harvinaisemmiksi, luvut oletuksia): ennen 3 pääkallon voittoa taso 0 90 % ja taso I 10 %, sen jälkeen 88 / 10 / 2 % (ennen 70 / 25 / 5). Kuuden aseen hyllyssä on ainakin yksi taso I 47 %:n (ennen 82 %) ja taso II 11 %:n (ennen 26 %) todennäköisyydellä vuorokaudessa.
- **Aarre (132):** 1-3 pääkallolla enintään taso I (5 %). 4-5 pääkallolla kuten nyt: 4 % taso I, 1 % taso II.
- **Taso III vain tarinapomoilla ja nemesiksellä** (käyttäjän päätös 30.12.2026). Muut nimetyt bossit ja tavalliset viholliset: enintään taso II, ja sekin vasta 4-5 pääkallolla.
- Tarinapomojen tason III aseet ennallaan. Nemesiksen aseen taso: kohta 141. Erikoisominaisuus ei siirry hänelle. Kaikilla pääkalloilla.
- Tien kohtaamisen palkinto on jo taso I, ei muutosta.
- Mestariase-perkillä saa nostaa aseen tasolle II milloin tahansa, kuten nyt (käyttäjän päätös 30.12.2026).

**Rahapalkkiot käyty läpi, ei muutoksia:** (60 + 40 x pääkallot) x tehtävän kerroin 0,8-1,8. Aarteen kerroin 0,8 on oikein: palkkio + tarvikkeet ovat noin 162 / 248 / 334 $ (1/3/5 pääkalloa), muut hakutehtävät 130 / 234 / 338 $.

### 139. Palkkiot, kokemus ja hinnat
Käyttäjän toive: vaikeammista tehtävistä oikeasti tuntuva kasvu palkkioon ja XP:hen, mutta aseet ja varusteet tuntuvat kalliilta. Käyttäjä muutti ehdotuksesta norsupyssyn hinnan (1200 -> 600 $) ja aseiden myynnin (kohta 140) 30.12.2026, muu ehdotus sellaisenaan. Norsupyssyn osto tuntuu 1 pääkallon pelaajasta melkein mahdottomalta.

| Pääkallot | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| Peruspalkkio nyt | 100 | 140 | 180 | 220 | 260 |
| Peruspalkkio uusi | 80 | 140 | 230 | 360 | 550 |
| XP nyt | 40 | 80 | 120 | 160 | 200 |
| XP uusi | 40 | 80 | 140 | 220 | 340 |

- Tehtäväkertoimet (0,8-1,8), eliitin +50 % ja haasteen +50 % ennallaan. Kerroin on keskimäärin 1,35.
- Nopein läpipeluu (130 pääkalloa): 5200 -> 6700 XP eli 13 -> 16 perkkiä 45:stä (36 %), kohdan 25 rajoissa (30-40 %).
- Asehinnat (taso 0; I x2, II x3): revolveri 100, jousi 150, sahattu haulikko 200, pistooli 250, haulikko 250, kivääri 450, norsupyssy 600 (käyttäjän luku), puukko 40, machete 80, kirves ja hakku 110.
- Varusteet: nahkaliivi 350, saappaat 450, hansikkaat 900, teräsliivi 1000, onnenkolikko 800.
- Farmi: sänky 600, paja 1200, talli 1200, lääkärin huone 1800, talo 4000.
- Ennallaan: tarvikkeet, huone 40, lääkäri 150, toverit, bossien palkkiot, ostettujen aseiden ja tavaroiden myynti 50 %.
- Laskettu kohdan 140 kanssa, montako tehtävää ostoon tarvitaan (pääkallot 1 / 2 / 3 / 4 / 5, noin 60-130 $ kuluja tehtävää kohti): haulikko 5 / 1,9 / 0,9 / 0,5 / 0,3, kivääri 9 / 3,4 / 1,6 / 1 / 0,6, norsupyssy 13 / 4,5 / 2,2 / 1,3 / 0,8.

### 140. Vihollisten pudottamat aseet ovat rikki
Käyttäjän päätös 30.12.2026.
- Vihollisen pudottama ase on rikki. Se menee varastoon, mutta sitä ei voi ottaa käyttöön, parantaa eikä antaa toverille ennen korjausta.
- Asekauppias korjaa sen. Hinta on 50 % aseen normaalista hinnasta (taso mukana, esim. kivääri I 900 $ -> korjaus 450 $). Ei vaadi perkkiä.
- Rikkinäisen aseen kauppias ostaa 10 %:lla normaalista hinnasta. Korjatun hän ostaa hinnalla 10 % + korjaushinta. Korjaamalla ei siis voita eikä häviä rahaa myynnissä.
- Oletus: korjaushintana käytetään samaa alennettua hintaa kuin korjatessa (Tinkijä -20 %), jottei alennuksella voi tehdä voittoa.
- Oletus: ostettujen, aarteesta löytyneiden ja palkinnoksi saatujen aseiden myynti pysyy 50 %:ssa, eivätkä ne ole rikki. Vanhoissa tallennuksissa jo olevat aseet ovat ehjiä.
- Oletus: taistelussa poimitut tason 0 puukot ovat ehjiä, koska ne heitetään saman tien.
- Rikkinäinen ase näkyy varastossa, saalisluettelossa ja kaupassa sanalla "rikki". Korjaus kulkee ostoskärryn kautta.
- Laskettu Normaalilla: aseiden myynti tuo noin 50 / 80 / 120 $ 3 / 4 / 5 pääkallon tehtävästä, kun vanhalla 50 %:n säännöllä se olisi noin 270 / 400 / 600 $.
- Tarinapomojen ja hahmon tappajan aseet ovat ehjiä (käyttäjän päätös 30.12.2026). Oletus: niiden myynti on 50 % kuten nyt. Muiden nimettyjen bossien aseet ovat rikki.

### 141. Nemesis pitää ensimmäisen uhrinsa aseet ja kehittää niitä
Käyttäjän päätös 30.12.2026. Korvaa säännön, jossa nemesis vaihtaa joka tapolla viimeisimmän uhrin aseeseen ja hänen perkkinsä sovitetaan siihen uudestaan.

**Ensimmäinen tappo**
- Nemesis ottaa hahmon mukana olleet aseet. Hänen perkkinsä valitaan niiden mukaan.
- Oletus: pääase on hahmon lempiase, jos se on ampuma-ase, muuten paras ampuma-ase. Lähitaisteluase on mukana iholla käytettäväksi. Asetasot säilyvät. Tarinapomon erikoisominaisuus ei siirry.

**Seuraavat tapot**
- Nemesiksen omat aseet eivät vaihdu. Uusi perkki tulee kuten ennen (kohta 79) ja sopii hänen omiin aseisiinsa. Vanhoja perkkejä ei enää vaihdeta.
- Hän ottaa uhrin lempiaseen varastoonsa. Hän ei käytä sitä taistelussa.
- Jos uhrilla oli korkeamman tason ase kuin nemesiksen pääase, pääase nousee samalle tasolle (enintään III). Jokaiselle uudelle tasolle arvotaan uusi parannus, vanhat säilyvät.
- Oletus: verrataan uhrin mukana olleiden aseiden korkeinta tasoa. Taso ei koskaan laske.

**Kun nemesis kuolee**
- Pelaaja saa ensimmäisen uhrin aseet ja kaikki varaston lempiaseet ehjinä.
- Nemesiksen aseeseen lisäämät tasot ja parannukset katoavat: ase palaa siihen tasoon ja niihin parannuksiin, jotka sillä oli, kun hän otti sen.
- Kartan ja etsintäkuulutuksen tiedoissa näkyy hänen nykyinen aseensa ja varastonsa.

**Oletuksia**
- Koskee kaikkia bossiketjun tappajia. Nimetty bossi, jolla on jo oma ase, ottaa ensimmäisen tapponsa jälkeen uhrin aseet kuten tavallinen vihollinen, ja siitä alkaen ne pysyvät.
- Ladattu kuolema: vain yksi kopio kuten ennen, jotta aseita ei voi monistaa. Tason nousu koskee myös ladattua kuolemaa.
- Tarkennus (vika 48): jos sama hahmo kuolee lataamisen jälkeen samalle tappajalle ja haudataan, tappaja saa kaikki hahmon mukana olleet aseet kuten ensimmäisestä taposta. Kopio korvautuu aidoilla aseilla, eikä pääase vaihdu.
- Jo olemassa olevat nemesikset pitävät nykyisen aseensa pääaseena.
- **Kopio saa jäädä** (käyttäjän päätös 30.12.2026): jos ladattu hahmo kuolee eri tappajalle ja haudataan, ensimmäiselle tappajalle jää kopio pääaseesta. Enintään yksi kopio tappajaa kohti. Tämä ei ole vika.

### 142. Tuli tuhoaa hitaammin, palaa lautalattioilla ja sammuu sateessa vähitellen
Käyttäjän päätös 30.12.2026 videon perusteella (mallikuvat/talopalo.mp4): leviämisen tahti on hyvä, mutta tuli tuhoaa ympäristöä liian nopeasti. Sateessa palon pitää sammua nopeasti niin, että talosta palaa noin 20 %. Tulen pitää levitä myös puisia lattioita pitkin.

- **Leviämisen tahti ennallaan:** 40 % / 80 % kierroksessa.
- **Vaurio rakenteille puoleen** (oletus): 30-50 -> 15-25 kierroksessa (`material_multiplier` 2 -> 1). Vaurio hahmoille ennallaan 15-25.
- **Lautalattia syttyy** (oletukset): myös pohjakerroksen lattia (`Ground.Kind.PLANK`) syttyy 40 %:n todennäköisyydellä, palaa 4 kierrosta ja levittää tulta viereisiin. Sen jälkeen se on hiiltynyt eikä syty uudestaan. Lattia ei häviä, joten siinä voi kävellä. Yläkerran lattiat palavat ja sortuvat kuten nyt.
- **Sade** (luvut oletuksia): tuli ei enää sammu heti. Palo etenee 8 kierrosta normaalisti (versiossa 42 toteutettu 10 kierrosta, mitattu tuho keskimäärin 23 %). Sitten se ei enää leviä, ja jokainen palava ruutu sammuu 25 %:n todennäköisyydellä kierroksessa. Sään teksti "tuli sammuu heti" muuttuu, esim. "tuli sammuu vähitellen".
- (Kohta 143 korvaa: maa 3 kierrosta, katto suojaa sateelta.) Paljas maa palaa 2 kierrosta kuten nyt, myös sateessa. Oletus: ruutitynnyrin räjähdys sytyttää tulia (kohta 134) nyt myös sateessa, ja ne sammuvat saman säännön mukaan.

Laskettu version 40 kopiolla samoissa taloissa kuin videossa:

| Tuhoutunut talosta | Kierros 5 | 10 | 15 | 20 | 30 | 40 |
|---|---|---|---|---|---|---|
| Video (vanhat säännöt) | 6 % | 29 % | 40 % | 47 % | 49 % | - |
| Uudet, kuiva sää (3 paloa) | 0-1 % | 6-18 % | 28-33 % | 40-42 % | 64-73 % | 80-92 % |

- Sateessa 10 paloa kahdessa talossa: tuhoa 9-28 %, keskimäärin 18 %, sammui kierroksilla 15-18.
- Pullo tekee seinään aukon hitaammin, mutta kuivalla säällä pitkä palo vie lopulta lähes koko talon, koska lattiat levittävät tulta.
- Lattioiden takia raja 40 palavaa ruutua tulee usein täyteen. Tarkistettava, ettei vuoron vaihto hidastu (testaaja mittasi 40 ruudulla 0,5-2 s).

### 143. Tuli hyppää maata pitkin, ja katto suojaa sitä sateelta
Käyttäjän päätös 30.12.2026. Täydentää kohtia 133 ja 142.

- **Tyhjä maa palaa 3 kierrosta** (ennen 2).
- **Maahan leviäminen:** palava esine tai lautalattia voi sytyttää viereisen tyhjän maaruudun. Oletus: 25 %:n todennäköisyys kierroksessa, enintään yksi ruutu palavaa ruutua kohti.
- Tuli pääsee maata pitkin vain yhden ruudun päähän palavasta materiaalista: palava maa ei sytytä uutta maata. Se voi sytyttää viereisen palavan esineen tavallisilla todennäköisyyksillä (40 / 80 %). Tuli voi siis ylittää yhden ruudun raon, ja tiiviisti rakennetut paikat voivat palaa kokonaan.
- Oletus: sama maaruutu syttyy leviämällä vain kerran taistelussa. Vesi, kallio ja junan ulkopuoli eivät pala.
- **Palavien ruutujen raja 40 -> 120** (oletus): nykyinen raja tulee täyteen jo yhdestä talosta ja estäisi isot palot. Vuoron vaihto mitattava. Jos se kestää yli 1 s, rajaa lasketaan tai laskentaa kevennetään.
- **Katto suojaa tulta sateelta:** ruutu, jonka yläpuolella on kattoa tai lattiaa, palaa ja levittää tulta sateessakin normaalisti. Sade sammuttaa vain taivasalla olevia ruutuja (10 kierroksen jälkeen 25 % kierroksessa, kuten versiossa 42). Kun katto palaa puhki, sade alkaa sammuttaa myös alla olevaa lattiaa.

Kokeiltu version 42 kopiolla (saluuna, raja 120, maahan leviäminen 25 %):

| Tuhoutunut talosta | Kierros 10 | 15 | 20 | 30 | 40 |
|---|---|---|---|---|---|
| Kuiva sää (2 paloa) | 7-10 % | 33 % | 48-54 % | 81-85 % | 95-98 % |
| Sade, katto suojaa (3 paloa) | 7-10 % | 22-33 % | 36-47 % | 53-76 % | 63-89 % |

- Sateessa palaa siis selvästi enemmän kuin kohdan 142 tavoite 20 %. Käyttäjä hyväksyi tämän 30.12.2026, joten 20 %:n tavoite ei ole enää voimassa.
- Kerralla paloi enimmillään 56-82 ruutua. Aavekaupungin talot ovat niin kaukana toisistaan, ettei tuli hypännyt talosta toiseen. Lähekkäiset esineet syttyivät.

### 144. Tekoäly varoo tulta ja pakenee aina poispäin vihollisistaan
Käyttäjän päätös 30.12.2026. Koskee vihollisia, bosseja, tovereita ja sivullisia. Tarkat luvut ovat oletuksia.

**Tuli**
- Nyt tekoäly vain väistää palavia ruutuja eikä huomaa jäävänsä tulen saartamaksi.
- Jokainen katsoo vuoronsa alussa, minne tuli voi seuraavaksi levitä: palavien ruutujen viereiset palavat esineet, lautalattiat ja tyhjä maa.
- Jos nämä ruudut katkaisisivat hänen viimeisen reittinsä turvaan (vähintään 3 ruudun päähän tulesta), hän lähtee heti. Se menee ampumisen, suojan ja muiden tehtävien edelle.
- Hän ei jää vuoronsa lopuksi ruutuun, joka voi syttyä seuraavaksi, jos muu ruutu on tarjolla. Palavasta talosta lähdetään ulos.
- Jos hän on jo saarroksissa, hän juoksee tulen läpi lyhintä reittiä eikä jää palamaan. Yksi palava ruutu tekee 15-25 vauriota.
- Tietämätön vihollinen siirtyy ensin turvaan ja alkaa sitten etsiä sytyttäjää. Hän ei saa tietää pelaajan paikkaa.

**Pakeneminen**
- Syy: tavallinen perääntyminen (kohta 122) vie jo poispäin, mutta valkoisen liinan pakenijat ja karkaavat bossit juoksevat lähimmälle kentän reunalle (`_nearest_edge`), vaikka se olisi pelaajan takana.
- Uusi sääntö kaikille: reitti ei saa viedä lähemmäs ketään vastustajaa, jonka pakenija tietää, kuin missä hän nyt on. Reuna valitaan sen mukaan, ei lyhimmän matkan mukaan.
- Jos sellaista reittiä ei ole, hän valitsee reitin, jolla etäisyys vastustajiin pysyy suurimpana. Jos sekin veisi vastustajan viereen, hän puolustautuu suojasta.
- Tuli menee edelle: palavasta paikasta saa paeta myös vastustajaa kohti, jos muuta reittiä ei ole.

### 145. Hahmo syttyy palamaan
Käyttäjän päätös 30.12.2026. Koskee pelaajaa, vihollisia, bosseja, tovereita ja sivullisia.

- **Syttyminen on satunnaista, ja hahmo on tulelle leviämiskohde kuten tyhjä maa** (käyttäjän tarkennus 30.12.2026): 25 %, sama luku kuin `burning.ground`. Palavan talon läpi voi siis juosta, mutta siinä voi syttyä.
  - Liike palavien ruutujen läpi tai vierestä: yksi 25 %:n heitto koko liikettä kohti (oletus), ei jokaisesta ruudusta. Tulen läpi kulkeminen tekee lisäksi 15-25 kuten nyt.
  - Kierroksen loppu palavan ruudun vieressä (4 sivua, ylä- ja alapuoli): yksi 25 %:n heitto, vaikka palavia naapureita olisi monta (oletus).
  - Varma syttyminen (oletus): polttopullo osuu suoraan, tai hahmo on palavassa ruudussa kierroksen lopussa.
  - Vedessä ja sateessa taivasalla ei syty.
- **Poistuttuaan tulesta hän palaa vielä 2 kierrosta: 10-15 vauriota kummankin kierroksen lopussa.** Oletus: niin kauan kuin hän seisoo tulessa, hän saa vain tulen oman vaurion (15-25), eivät molempia.
- Uusi osuma tulesta aloittaa 2 kierrosta alusta. Vauriot eivät kasaannu.
- **Sammuttaminen:** kieriminen maassa, 1 toiminto. Vesi sammuttaa heti, samoin sade taivasalla. Tulessa seisova ei voi sammuttaa itseään (oletus).
- **Palava hahmo voi sytyttää ympäristönsä:** kierroksen lopussa jokainen ympäröivä ruutu (8 kpl, sama kerros) syttyy 10 %:n todennäköisyydellä. Mikä tahansa ruutu kelpaa, myös tyhjä maa, joka palaa 3 kierrosta. Oletus: 10 % heitetään jokaiselle ruudulle erikseen. Vesi, kallio, tyhjä ilma ja sateen kastelema ruutu eivät syty. 120 ruudun raja pätee.
- Luvut: yksi juoksu tulen läpi tekee 20 HP, ja syttyessä 25 HP lisää, jos ei sammuta: keskimäärin 26 HP. Kahdella liikkeellä syttyy 44 %. Vähintään yksi ruutu syttyy kahden kierroksen aikana noin 81 %:n todennäköisyydellä.
- Vauriosta saa kunnian tulen sytyttäjä. Palovaurio ei tee kriittistä osumaa eikä tavallista vammaa (oletus). Palovamma: kohta 147.
- Tekoäly (oletus): menee ensin pois tulesta ja sammuttaa sitten itsensä, jos palo voisi tappaa hänet tai HP on alle puolet. Ei jää palavana toverin viereen, jos muu ruutu on tarjolla.
- Näkyvyys: liekit hahmon päällä ja "Sammuta"-nappi vain palaessa. Opas ja englanti mukaan.

### 146. Side pikapalkkiin
Käyttäjän päätös 30.12.2026. Korvaa nykyisen Side-napin ja "Kenet hoidat?" -valikon.

- Side on pikapalkissa oma paikkansa kuten aseet ja heitettävät: kuva ja jäljellä oleva määrä. Näppäin on yhä 6.
- Valinta ei vielä käytä sidettä. Kun side on valittuna, pelaaja klikkaa itseään tai toveria, ja vasta se hoitaa.
- Kantama on sama kuin lyömäaseilla, eli viereinen ruutu.
- Hoidettavat hahmot korostetaan, ja hiiren kohdalla näkyy, paljonko side parantaa. Terveen klikkaaminen ei tee mitään eikä kuluta sidettä.
- Hinta 1 toiminto ja 35 HP kuten nyt. Esc peruu valinnan.

### 147. Palovamma
Käyttäjän päätös 30.12.2026.

- **Hahmo saa palovamman, kun hän on palanut 2 täyttä kierrosta putkeen** eli ottanut palovauriota kahden peräkkäisen kierroksen lopussa. Varma, ei arvontaa. Tulessa seisominen ja palaminen tulen jälkeen lasketaan samaan putkeen.
- Sammuttaminen ennen toisen kierroksen loppua estää vamman ja aloittaa laskun alusta.
- **Vaikutus (käyttäjän päätös 30.12.2026): -15 max HP ja 15 % enemmän vauriota kaikesta** (luodit, lyömäaseet, räjähdykset, tuli, putoaminen). Lasketaan lopullisesta vauriosta ja pyöristetään lähimpään (oletus). Vertailu: 100 HP:n hahmo kestää saman kuin terve 74 HP:n hahmo, Vatsavammalla 70 HP.
- Enintään 1. Ei tule luodeista, joten se ei ole mukana tavallisessa vamma-arvonnassa eikä yhden pääkallon vihollisten valmiissa vammoissa.
- Koskee kaikkia hahmoja (oletus). Paranee lääkärillä ja leikkaussarjalla kuten muut vammat.
- Muistikirja, opas ja englanti ("Burn injury") mukaan.

### 148. Lehmille tekoäly ja HP
Käyttäjän pyyntö 31.12.2026. Nyt lehmät ovat paikallaan seisovia esteitä (`grid.blocked`), joihin ei voi osua ja jotka katoavat karkaamisen jälkeen.

- **Oma HP:** 120 (oletus). Revolverilla noin 4 osumaa, kiväärillä 3. Lehmää voi ampua, lyödä ja räjäyttää, ja hiiren kohdalla näkyvät nimi ja HP. Kuollut lehmä jää maahan eikä estä kulkua (oletus).
- **Rauhassa** (oletus): jokainen lehmä siirtyy 25 %:n todennäköisyydellä yhden ruudun kierroksessa aitauksen sisällä.
- **Lehmään osutaan:** koko lauma lähtee karkuun poispäin ampujasta. Aitauksessa se murtaa aidan siltä puolelta ja käyttää nykyistä ryntäystä: 14 ruutua, 25-45 vauriota tielle jääville (oletus). Kunnian ja syyn saa ampuja.
- **Ammutaan lähellä:** laukaus enintään 6 ruudun tai räjähdys enintään 12 ruudun päässä säikäyttää (oletus). Lehmä juoksee enintään 6 ruutua poispäin äänestä, 2 kierrosta viimeisestä säikähdyksestä. Pelkkä säikähdys ei murra aitaa, joten aitauksessa ne siirtyvät kauimmaiseen laitaan (oletus).
- Lehmät pakenevat myös tulta. Näkemiseen tarvitaan näkölinja, mutta ääni kuuluu seinän läpi (oletus).
- Karanneet lehmät jäävät kentälle ja käyttäytyvät samoin, eivät enää katoa (oletus).
- Lehmä vie yhden ruudun ja estää kulun, mutta ei anna suojaa eikä katkaise näkölinjaa (oletus). Lehmä ei koskaan ole vihollinen: ei estä voittoa, ei kuluta kenenkään vuoroa eikä anna rahaa, kokemusta tai tappoja. Tekoäly ei ammu lehmiä (oletus).
- Kaikki lehmät liikkuvat yhtä aikaa, yhteensä enintään noin 1 sekunti kierroksessa.
- Tasapaino: aidan (30 HP) rikkominen päästää lauman irti jo nyt, ja revolverin osuma rikkoo sen noin 69 %:n todennäköisyydellä. Lehmään ampuminen ei siis ole uusi ylivoimainen keino, mutta suunnan voi valita paremmin.
- Opas ja englanti mukaan lyhyesti. Olemassa oleva karja-aidan ryntäys säilyy.

### 149. Näkölinja katkeaa seiniin myös pelaajalla
Käyttäjän pyyntö 31.12.2026: "line of sight joka katkeaa seinistä, joka vaikuttaa havaitsemiseen".

- Nykytila: viholliset tarvitsevat jo näkölinjan (`_notices` kutsuu `Combat.can_see`). **Pelaajan puoli ei tarvitse:** `_in_sight`, `_glimpsed` ja `_update_fog` katsovat vain etäisyyttä, joten vihollinen näkyy seinän läpi, jos hän on alle 12 ruudun päässä.
- **Uusi sääntö:** pelaaja näkee hahmon vain, kun hän tai toveri on näköetäisyydellä ja `can_see` on tosi. Sama sääntö kuin vihollisilla: seinä ja täysi suoja katkaisevat, ikkuna, ovi ja puolisuoja eivät, ja kulman takaa voi kurkistaa.
- Koskee vihollisia, ruumiita, vankia ja lehmiä. Rakennukset ja maasto näkyvät kuten nyt (oletus).
- Kun vihollinen menee seinän taakse, hän katoaa näkyvistä. Laukaus paljastaa ampujan kuten nyt (`revealed`).
- Ääni kulkee seinien läpi kuten nyt, myös hälytyksen leviäminen (oletus).
- Näkyvyys päivittyy joka askeleella. Jos pelaaja huomaa liikkeen aikana uuden vihollisen, liike pysähtyy (oletus), jottei hän kävele väijytykseen sokkona.
- Lokin, vihjeiden, kohdekorostusten, kameran ja äänten pitää noudattaa samaa sääntöä, jotta ne eivät paljasta piilossa olevaa.
- **Tehtävänuoli (käyttäjä hyväksyi 31.12.2026):** nuoli osoittaa yhä lähimmän vihollisen, pomon tai etsintäkuulutetun suunnan, jottei viimeistä vihollista tarvitse etsiä sokkona. Matka ruutuina näkyy vain, kun kohde on näkyvissä.
- Nopeus: `can_see` on välimuistissa, mutta `_update_fog` ajetaan joka kuvassa. Laske näkyvyys uudelleen vain, kun joku vaihtaa ruutua tai kenttä muuttuu.
- Heikkous: peli vaikeutuu varsinkin taloissa ja kaivoksessa, koska huoneen sisältö selviää vasta ovelta tai ikkunasta. Mitataan boteilla ennen ja jälkeen. Botti ei saa käyttää piilossa olevien paikkoja.

### 150. Pellot: leikattu ja korkea vilja
Käyttäjän pyyntö 31.12.2026. Käyttää kohdan 149 näkölinjaa.

- **Leikattu pelto:** matala sänki ja muutama viljalyhde. Sänki on vain ulkonäköä. Lyhde on puolisuoja, materiaali `heina` (oletus).
- **Korkea vilja rajoittaa näkemistä** (oletus): näkölinja saa kulkea enintään 2 viljaruudun läpi, kohteen oma ruutu mukaan lukien. Pellon reunalla seisova siis näkyy, mutta syvemmällä oleva ei. Viereiseen ruutuun näkee aina.
  - Sama sääntö pelaajalle, vihollisille, tovereille ja lehmille. Ampuminen vaatii näkölinjan, joten viljan läpi ei voi ampua, jos ei näe.
  - Katolta ja muualta ylempää näkee viljan yli.
  - Vilja ei anna suojaa osumilta eikä hidasta liikettä.
- **Kahina:** viljassa liikkuminen kuuluu 3 ruudun päähän. Hiipiessä se ei kuulu (oletus).
- **Tuli:** vilja leviää kuten heinä (`burning.spread` 0.8), ja palanut ruutu muuttuu mustaksi sängeksi. Räjähdys kaataa viljan alueeltaan. Kummankin jälkeen ruutu ei enää rajoita näkemistä.
- **Missä** (oletus): Karjatilalla aina 1-2 peltoa, Aavekaupungissa 40 %. Koko 6x6 - 10x8. Kumpikin tyyppi 50 %, mutta Karjatilalla vähintään yksi korkea. Korkeaa viljaa enintään 90 ruutua kentässä, koska tulen raja on 120 ruutua. Pelto ei saa tukkia reittejä, tehtäväkohteita eikä aloituspaikkaa.
- Vihollinen voi vartioida tai partioida viljassa, mutta tekoäly ei piiloudu sinne tahallaan (oletus). Hälytetty etsii viljasta viimeksi tiedettyä paikkaa kuten nyt.
- Pelaajan ja tovereiden kohdalla vilja himmenee, jotta omat hahmot näkyvät. Piirto MultiMeshillä.
- Heikkous: pellon keskellä on lähes näkymätön. Vastapainona tuli, räjähteet, kahina ja katot. Mitataan, nouseeko hiipimisen onnistuminen yli tavoitteen 25-35 %.
- Opas ja englanti mukaan lyhyesti.

### 151. Hiipiessä näkyvät vihollisten havaintoalueet
Käyttäjän pyyntö 31.12.2026.

- Kun hiipiminen [V] on päällä, maassa näkyvät ruudut, joissa viholliset huomaisivat pelaajan. Pois päältä kytkettynä alueet katoavat. Hiipiminen vaatii yhä perkin Hiipijä.
- Alue lasketaan samalla funktiolla kuin oikea havaitseminen (`_notices`): etäisyys, seinät, vilja, savu, selän taakse 4 ruutua, yö ja valo, sää sekä pelaajan hiipimisbonus kädessä olevalla aseella. Näyttö ei saa koskaan olla eri mieltä säännön kanssa.
- Mukana myös vihollisen viereiset ruudut, koska vuoron päättäminen viereen paljastaa (oletus).
- Vain viholliset, jotka pelaaja näkee. Piilossa oleva ei näy, eikä alue saa paljastaa häntä. Alue ei siis lupaa, että muu maasto on turvallista.
- Kaikkien alueet yhtenä värinä, joka erottuu overwatch-alueesta. Hiiri vihollisen päällä korostaa vain hänen alueensa (oletus).
- Alue kertoo tilanteen nyt: viholliset voivat kääntyä ja liikkua omalla vuorollaan.
- Lasketaan uudelleen vain, kun hiipiminen kytketään, ase vaihtuu, vihollinen tulee näkyviin tai kenttä muuttuu.

### Yön 31.12.2026 avoimet kysymykset ja oletukset
Käyttäjä ei vastaa yöllä ja haluaa kysymykset yöajon lopuksi. Muut kuin ratkaistuksi merkityt eivät ole vielä käyttäjän päätöksiä.

- **Kysymys 1, ratkaistu 31.12.2026:** tehtävänuoli saa näyttää piilossa olevan vihollisen suunnan ("Saa näyttää"). Matkaa ei näytetä (`alert.arrow_distance`), eli peli jää ennalleen.
- **Kysymys 2, ratkaistu 31.12.2026:** savu saa piilottaa viholliset myös pelaajalta ("Saa piilottaa"). Sama sääntö molemmille, eli peli jää ennalleen.
- Kehityksen oletukset versiossa 49:
  - Taistelussa liike pysähtyy vain ennen näkemättömään viholliseen.
  - Laukaus lehmään osuu aina. Irrallaan oleva lauma juoksee enintään 6 ruutua eikä tallo ketään.
  - Viljan 2 ruudun rajaan lasketaan myös katsojan oma ruutu.
  - Vain pelaajan kävely kahisee viljassa.
  - Loki kertoo vihollisen kuolemasta, vaikka hän olisi piilossa.

### 152. Tehtävänuolen selitys F1-oppaaseen (hyväksytty 31.12.2026)
Nuolta ei selitetä pelaajalle missään, ja versiosta 49 alkaen matka puuttuu, kun vihollinen on piilossa. Käyttäjä: "Lisätään".

- Yksi rivi F1-oppaaseen (`hud.gd` `HELP`, palsta "Kamera ja näkymä"): **"Nuoli ylhäällä"**, "suunta kohteeseen. Ilman matkaa: vihollinen on piilossa".
- Käännös `en.json`-tiedostoon: "Arrow at the top", "direction to the target. No distance: the enemy is hidden".
- Selitys vain oppaaseen, ei prologiin eikä ponnahdusikkunaan. Sama lista näkyy myös muistikirjassa (Tab, Tiedot, Näppäimet), joten rivi tulee sinne samalla. Nuolen toiminta ei muutu.
- Rivin pitää mahtua oppaaseen molemmilla kielillä. Jos se ei mahdu, tekstiä saa lyhentää (oletus).

### 153. Lääkärin kauppa ja kärry sekä savupommi ja polttopullo kauppaan (hyväksytty 31.12.2026)
Käyttäjä: "ok poistetaan 3 pistetään leikkausarja ja pandaget lääkärille myyntiin pistä sillekkin sen takia kärry, pistä pelaajan haavat näkymään vahan niinkun itemeinä ja kun ostaa sen niin se paranee". (3 = rintalevy.)

**Kauppa**
- Uutta myynnissä: savupommi 30 $ ja polttopullo 45 $, varastossa 1 kumpaakin (hinnat ja määrät oletuksia). Niitä saa ostaa ja käyttää ilman valmistusperkkiä.
- Rintalevyä, läpäiseviä luoteja, täyteisluoteja ja naulapommia ei myydä. Ne saa vain valmistamalla.
- Side siirtyy kaupasta lääkärille (oletus: ei myydä molemmissa). Hinta 25 $ ja varasto 2 pysyvät.

**Lääkäri**
- Sama ostoskärry kuin kaupassa ja asekaupassa.
- Myynnissä side ja leikkaussarja. Leikkaussarja 200 $, varastossa 1 (oletus). Sarja on kalliimpi kuin yhden vamman hoito (150 $), koska se toimii myös taistelussa.
- Pelaajan jokainen vamma näkyy omana rivinään kuten tavara: kuva, nimi, vaikutus, hinta ja "Kärryyn". Vamma paranee, kun kärry maksetaan. Hinta on nykyinen `doctor_price()` alennuksineen.
- Sama vamma voi olla kärryssä vain kerran. Jos vamman hoitaa omalla leikkaussarjalla, se poistuu kärrystä.
- "Tai hoida se itse" (oma leikkaussarja) säilyy.
- Toverien hoito ja vammat toimivat samalla kärryllä (oletus).
- Terveelle pelaajalle näkyy yhä "Olet terve", mutta tavarat ovat silti ostettavissa.

**Määrät ja täydennys (käyttäjä 31.12.2026: "määrät myös harvinaisempia esineet voisi restokata harvemmin esim 1-6 päivää tee se niin")**

| Tavara | Varastossa | Täydentyy (päivää) |
|---|---|---|
| Kangas | 4 | 1 |
| Ruuti | 4 | 1 |
| Rauta | 2 | 1 |
| Side | 2 | 1 |
| Alkoholi | 1 | 2 |
| TNT | 3 (ennen ei rajaa) | 2 |
| Savupommi | 1 | 3 |
| Polttopullo | 1 | 4 |
| Leikkaussarja | 1 | 6 |

- Taulukon luvut ovat oletuksia, `rules.json`-tiedostoon kohtaan `shop` (`stock` ja uusi `restock_days`). Yksi päivä on käytännössä yksi tehtävä, koska tehtävien välissä nukutaan kerran.
- Aika alkaa ensimmäisestä ostosta, joka vie varaston alle täyden määrän. Uusi osto ei siirrä päivää. Kun päivä tulee, varasto palaa täyteen määrään.
- Kampanja alkaa täysillä varastoilla. Täydennyspäivä tallentuu, eikä lataus täytä varastoa.
- Näkyy tavaran rivillä: "Varastossa 1." ja vajaana lisäksi "Lisää 3 päivän päästä."
- Kanta-asiakas kaksinkertaistaa määrän, ei aikaa.
- Kaupan teksti "Varasto vaihtuu joka vuorokausi." ei enää pidä paikkaansa tarvikkeille: poista se tai rajaa se aseisiin.
- Asekaupan hylly ja pimeän kaupan ase vaihtuvat yhä joka vuorokausi.

**Myynti takaisin (oletus)**
- Puolet ostohinnasta tekisi leikkaussarjasta rahantekokoneen: aineet maksavat 75 $, myynti toisi 100 $. Siksi valmistettavista uusista tavaroista saa myydessä noin puolet aineiden hinnasta: savupommi 8 $, polttopullo 13 $, leikkaussarja 35 $.
- Side ja leikkaussarja myydään lääkärille, muut kauppaan.

**Huomioitavaa**
- Vanhassa tallennuksessa uusien tavaroiden varasto pitää täyttää latauksessa, jottei niissä lue heti "Loppu".
- Enimmäismäärät pysyvät (savupommi 2, polttopullo 2, leikkaussarja 1, side 3, taskut lisäävät).
- Päivitä opas ja muistikirja, jos niissä sanotaan, mistä siteen saa.

### 154. Liput kielten viereen ja oletuskieleksi englanti (hyväksytty 31.12.2026)
Käyttäjä: "lisää liput kielien viereen ja tee oletus kieleksi englanti".

- **Liput:** kielen nimen vieressä on pieni lippu molemmissa paikoissa, joissa kielen voi vaihtaa: päävalikossa (`menu.gd`) ja muistikirjan asetuksissa (`notebook.gd`). Lippu vaihtuu samalla, kun kieli vaihtuu.
- Suomella on Suomen lippu ja englannilla **Britannian lippu**. Versiossa 56 oli Yhdysvaltain lippu (minun oletukseni), ja käyttäjä huomautti siitä 31.12.2026. Tekstit ovat brittienglantia (kohta 159).
- Liput piirretään koodilla pikselityyliin kuten pelin muut kuvat (oletus). Lippuemojeja ei käytetä, koska Windows näyttää ne kirjaimina.
- **Oletuskieli:** kun asetuksissa ei ole kieltä, peli alkaa englanniksi (`lang.gd` `english()`). Myös tuntematon kieli tarkoittaa englantia (oletus).
- Pelaajan aiemmin valitsema kieli säilyy. Jos hän ei ole koskaan vaihtanut kieltä, peli vaihtuu päivityksessä englanniksi, ja suomen saa takaisin samasta napista.
- Suomi pysyy lähdekielenä koodissa ja tallennuksissa. Testit ajetaan edelleen suomeksi, ellei testi valitse kieltä itse (oletus).

### 155. Englannin sanat pois suomenkielisestä pelistä (hyväksytty 31.12.2026)
Käyttäjä: "ettei suomessa olisi englanninkielisiä lainauksia" ja ehdotuslistasta "social vaihda voisi olla sosiaalinen tai vastaava muuten kaikki oli hyviä". Koskee vain pelaajalle näkyvää suomea. Aiemmat IDEAT.md:n kohdat käyttävät vielä vanhoja sanoja, ja ne tarkoittavat samoja asioita.

| Ennen | Nyt |
|---|---|
| half cover, full cover (myös HALF ja FULL kentällä) | matala suoja, korkea suoja |
| critti, KRITTI | kriittinen osuma, KRIITTINEN |
| bossi, bossi +1, merkittävä bossi | pomo, pomo +1, pääpomo |
| jengien viisi pomoa | jenginjohtaja |
| Overwatch | Vartio |
| Parry, Slamfire, Fanhammer | Torjunta, Jatkolaukaus, Pikasarja |
| taitopuut Survival, Crafting, Social | Selviytyminen, Valmistus, Sosiaalinen |
| Reputaatio | Maine |
| perkki Maine | Hyvä maine |
| Ironman | Yksi elämä |
| Mr. ja Mrs. hautakivissä ja nimissä | Herra ja Rouva |

- Englanninkielisessä pelissä nimet pysyvät ennallaan, paitsi Fanhammer on **Fan the Hammer**.
- **Machete** (suomi) jää. **Molotov** jäi aluksi englanniksi, mutta kohta 170 vaihtoi sen (1.1.2027).
- Vain näkyvät tekstit muuttuvat. Perkkien, puiden ja asetusten tunnukset sekä tallennukset pysyvät samoina, ja vanhat tallennukset toimivat (oletus).
- Pidemmän sanan pitää mahtua paikalleen. Ahtaassa paikassa saa käyttää lyhyempää muotoa, esim. kentällä MATALA ja KORKEA (oletus).

### 156. Palaa kaupunkiin oikeaksi napiksi ylös keskelle (hyväksytty 31.12.2026)
Käyttäjä: "pistä palaa kaupunkiin teksti oikeaksi napiksi ja keskelle ylös kellon alapuolelle". Täydentää kohtaa 127, jonka säännöt eivät muutu.

- Nyt teksti on oikeassa alakulmassa aseiden yläpuolella ilman taustaa (`hud.gd`, `_buttons["return"]`). Se siirtyy ruudun ylälaitaan keskelle, kellon ja vuorotekstin alle.
- Oikea nappi: tausta, reunus ja väri hiiren alla, samalla tyylillä kuin valikoiden napit (`Ui.button`), kultainen teksti.
- Tavoiteteksti ("Rosvoja jäljellä...") ja tehtävänuoli siirtyvät napin alle, jos ne näkyvät yhtä aikaa. Mikään ei saa mennä päällekkäin kummallakaan kielellä (oletus).
- Vihollisen vuorolla nappi näkyy himmeänä eikä toimi, kuten nyt (oletus). Klikkaus napin kohdalla ei saa liikuttaa hahmoa tai ampua.

### 157. Tallennustavan valinta selvemmäksi (hyväksytty 31.12.2026)
Käyttäjä: "ironman ja lataa milloin vain täyttyy erotella jotenkin pelaaja oli vähän hämmentynyt kun niissä luki vain choose". Uuden seikkailun ruudussa (`menu.gd`, `choose_mode`) molemmissa napeissa lukee nyt "Valitse". Alla oleva toteutus on oletus.

- Vaikeuden alle väliotsikko **"Mitä tapahtuu, kun kuolet?"** / "What happens when you die?".
- Kumpikin tapa on oma kehystetty laatikkonsa, jossa on kuva, nimi, yksi lause ja nappi:

| | Vapaa tallennus / Save and Retry (käyttäjän valinta) | Yksi elämä / Ironman |
|---|---|---|
| Järjestys | ensin | toisena |
| Kehys | vihreä | punainen |
| Kuva | muistikirja | hautakivi |
| Teksti | Voit ladata tallennuksen ja yrittää uudelleen. / Load your save and try again. | Hahmo kuolee lopullisesti, ja tallennus poistetaan. Kesken jätetty taistelu on pako. / Your character dies for good and the save is deleted. Leaving a battle counts as fleeing. |
| Nappi | Pelaa vapaasti / Play with saves | Pelaa yhdellä elämällä / Play Ironman |

- Nappi kertoo aina, kumman tavan se aloittaa. Kuvat piirretään koodilla kuten pelin muut kuvat.
- Säännöt ja tallennukset eivät muutu. Suomenkielinen nimi Yksi elämä tulee kohdasta 155.

### 158. Esc avaa aloitusvalikon asetukset kaikkialla (hyväksytty 31.12.2026)
Käyttäjä: "esciä painamalla pitää saada aina pelin aloituksen options auki riippumatta onko pelin tappelussa vai kylässä".

- Esc avaa valikon taistelussa ja kaupungissa, myös kotifarmilla, hautausmaalla, prologissa ja päivän haasteessa. Toinen Esc sulkee sen ja peli jatkuu samasta kohdasta.
- **Sisältö** (oletus), samat napit ja tyyli kuin päävalikossa: Jatka, Äänet, Musiikki, Koko näyttö, Kieli lippuineen, Näppäimet (F1-ohje) ja poistuminen päävalikkoon. Kielen vaihto näkyy heti myös valikon takana.
- **Poistuminen** noudattaa nykyisiä sääntöjä: kaupungissa tallenna ja lopeta, taistelussa sama kuin F10. Ironmanissa kysytään ensin, koska kesken jätetty taistelu on pako.
- **Peli on pysähdyksissä**, kun valikko on auki, myös vihollisen vuorolla ja kesken animaation. Klikkaukset ja näppäimet eivät mene valikon läpi (oletus).
- **Peruminen taistelussa:** Esc ei enää peru valintaa. Oikea hiiri peruu jo nyt samalla tavalla, joten se jää. Ruudun ohje "Esc: peru" on jatkossa "Oikea hiiri: peru   Esc: valikko", ja F1-oppaan rivi muuttuu samoin, molemmilla kielillä.
- **Kun jokin ikkuna on jo auki** (muistikirja, ohje, kärry, kysymys, etsintäkuulutus, vikaraportti), Esc sulkee ensin sen kuten nyt. Seuraava Esc avaa valikon (oletus). Kaupungin kaupoissa ja muissa ikkunoissa, joita Esc ei nyt sulje, se toimii samoin.

### 159. Pelin englanti brittienglanniksi (hyväksytty 31.12.2026)
Käyttäjä: "vaihda se perinteiseen britti englantiin". Korvaa kielivartijan aiemman linjan (Yhdysvaltain englanti).

- Kaikki pelaajalle näkyvä englanti noudattaa brittiläistä kirjoitustapaa: colour, favourite, neighbour, traveller, duellist, moustache, armour, grey, licence (substantiivi), defence. Verbit -ise-muodossa (oletus).
- Vain kirjoitustapa ja selvästi amerikkalaiset ilmaukset muuttuvat. Muut kielikorjaukset pysyvät.
- Lännen sanat jäävät: sheriff, saloon, store, gunslinger ja muut vastaavat. Hinnat ovat yhä dollareita muodossa $25 (oletus).
- Suomi, tunnukset ja tallennukset eivät muutu.

### 160. Taistelumusiikki (hyväksytty 1.1.2027)
Käyttäjä: "oliko taistelu musiikki lisätty?" ja ehdotuksesta "Lisätään". Nyt taistelussa soi vain "wind" tai "train", ja "music" soi valikossa ja kaupungissa.

- **Ennen havaitsemista** vain tuuli tai juna, kuten nyt. Musiikki alkaa, kun ensimmäinen vihollinen huomaa pelaajan (`_raise_alarm`).
- **Tavallinen taistelu:** vähintään 3 rauhallista ja jännittävää kappaletta, joista arvotaan yksi per taistelu. Sama kappale ei soi kahdessa peräkkäisessä taistelussa (oletus). Arvonta ei saa käyttää pelin satunnaislukuja, jotta päivän haaste ja testien siemenet eivät muutu.
- **Pomo ja nemesis:** oma, uhkaavampi kappale. Nemesis käyttää samaa kuin pomot (oletus).
- **Loppu:** musiikki vaimenee takaisin tuuleen, kun kukaan elossa oleva vihollinen ei enää jahtaa tai etsi pelaajaa, sekä loppuruudussa. Alku ja loppu häivytetään noin 2 sekunnissa (oletus).
- Musiikki soi tuulen tai junan päällä, joten `sounds.gd` tarvitsee sille oman soittimen. Nyt `loop` soittaa vain yhtä taustaääntä kerrallaan.
- **Voimakkuus** hiljaisempi kuin valikossa: laukaukset, askeleet ja sumusta kuuluvat äänet erottuvat aina. Lähtöarvo -22 dB (oletus, valikko on -18).
- Kierto vähintään 60 s ilman kuuluvaa saumaa, jotta pitkä taistelu ei ala toistaa itseään (oletus).
- Käyttäjä kuunteli ja hyväksyi kappaleet 1.1.2027 ("musiikki on hyvää"): Ratsastus, Väijytys, Takaa-ajo sekä Pomo ja nemesis.
- Kappaleet tehdään koodilla (`tests/make_sounds.gd`) kuten muutkin äänet. Mitään ei ladata, joten lisenssiasioita ei tule.
- Nykyinen Musiikki-nappi sammuttaa ja käynnistää tämänkin heti, myös Esc-valikosta. Uutta tekstiä ei tule.
- Tallennuksen lataus kesken taistelun: musiikki jatkuu, jos viholliset olivat jo hälytettyjä.

### 161. Pelin logo (hyväksytty 1.1.2027, "kuva on hyvä")
Käyttäjä: "pelin logo voisi olla länkkäri hattu jossa on reikä classiseen länkkäri tyyliin ja se lepää preerialla auringon puoliksi laskeutuneena se on punertava ja tummentunut".

- Klassinen länkkärihattu lepää preerialla. Kuvussa on luodinreikä, josta ilta-aurinko paistaa läpi (oletus).
- Aurinko on puoliksi laskenut, punertava ja tummentunut. Taivas tummuu ylöspäin.
- Ei tekstiä, joten sama logo käy, vaikka pelin nimi vaihtuu (oletus).
- Korvaa Godotin logon ohjelman kuvakkeessa ja ikkunassa, myös kokoina 16-256 px.
- Käyttäjän tarkennus: "tee logo voxeleista ja reikä keskelle". Hattu, aurinko, maa ja kalliot ovat vokseleita, ja reikä on kuvun keskellä.
- Toinen tarkennus: "tee hatusta vähän pienenpi aiempi kuva oli temaattisesti hyvä se vain tavitsi reiän keskelle ja voxelisoida". Sommitelma on siis ensimmäisen luonnoksen: hattu suoraan edestä, auringon kehä ja kalliot sivuilla.
- Hyväksytty kuva: `readme-kuvat/logo-1024.png` (läpinäkyvät kulmat). Kuvan piirtää muistiinpanokansion `logo-vokseli.html`.
- Kokoihin 16-32 px tiukemmin rajattu versio samasta kuvasta, jos hattu ja reikä erottuvat siinä paremmin (oletus, tarkistetaan kuvasta).

### 162. Pelin nimi: One Last Bounty (hyväksytty 1.1.2027)
Käyttäjä: "tehdään pelin nimeksi One last bounty". Kirjoitusasu **One Last Bounty** (oletus), sama molemmilla kielillä.

- Vaihtuu kaikkialla, missä pelaaja näkee nimen: ikkuna, päävalikon otsikko, päivän haasteen jaettava rivi, README, lisenssitiedot, zip-paketti ja ohjelmatiedosto.
- **Tallennukset eivät saa kadota.** Godot päättää tallennuskansion `config/name`-arvosta, joten pelkkä nimen vaihto piilottaisi seikkailun, hautausmaan ja asetukset. Vanhat tiedostot pitää löytyä uudella nimellä, ja se testataan oikealla vanhalla tallennuksella.
- **Päivän haaste pysyy samana:** `daily.gd` rivin 37 siemen "länkkäripeli " ei muutu.
- GitHub-projektin nimeksi vaihtuu `one-last-bounty` (käyttäjä 1.1.2027: "Vaihdetaan"). Vanhat linkit ohjautuvat uuteen, joten vanhalla nimellä ei saa luoda uutta projektia.
- Haku 1.1.2027: samannimistä peliä ei löytynyt. Lähimmät ovat Bounty of One (Steam), One More Bounty (itch.io) ja The Last Bounty Hunter.

### 163. Kaivosvaunu poikittain kiskoilla (käyttäjän ilmoittama vika 1.1.2027)
Käyttäjä lähetti kuvan: "minecartit on väärin". Kiskot kulkevat aina x-suunnassa (`rail_x`), ja vaunu liikkuu x-suunnassa. Mallissa (`voxel_props.gd` `_mine_cart`) pyörät ovat kuitenkin x-sivuilla eli vaunu osoittaa z-suuntaan.

- Vaunu käännetään 90 astetta: pyörät pitkillä sivuilla, pitkä sivu ja kulkusuunta kiskojen mukaan.
- Pyörät ovat kiskojen päällä: sama leveys kuin kiskoilla, eivät kiskojen ulkopuolella eivätkä maan sisällä.
- Vain ulkoasu. Ruutu, suoja, HP ja työntäminen eivät muutu.
- Korjaus tarkistetaan kuvasta kaivoskentällä, myös työnnön aikana ja TNT kyydissä.

### 164. Asekauppa on englanniksi Weapon store (hyväksytty 1.1.2027)
Käyttäjä: "ase kaupan ei pitäisi olla gun store vaan weapon store".

- "Gun store" -> "Weapon store" kaikissa teksteissä (`en.json` rivit 755, 1108, 1112 ja 1525), lauseen sisällä "weapon store".
- Gunsmith eli aseseppä pysyy (oletus). Suomi ei muutu.

### 165. Kostotehtävät ovat 3-5 pääkalloa (hyväksytty 1.1.2027)
Käyttäjä: "revenge missiot pitää olla 3-5 pääkallon vaikeuksisia". Ennen tehtävän vaikeus oli sama kuin kentässä, jossa hahmo kuoli, eli myös 1 tai 2.

- Koskee tehtävää "Kosta: tapa ..." (`objective` "nemesis", `campaign.gd` `_rival_mission`).
- Kuolema 1-2 pääkallossa -> kostotehtävä 3. Kuolema 3, 4 tai 5 pääkallossa -> sama taso kuin ennen (oletus).
- Alaraja 3 tulee `rules.json`-tiedostoon kohtaan "nemesis".
- Tappajan laukaukset (kaksi vuorossa 3 pääkallosta alkaen), perkit, vihollismäärä, palkkio ja XP tulevat uuden tason mukaan kuten muissakin tehtävissä.
- Merkittävän bossin haara pysyy 1, 2, 3, 4 ja 5: neljä ensimmäistä ovat välitehtäviä, ja itse kosto on 5 (oletus).
- Koskee myös kesken olevia seikkailuja: kartalla jo oleva 1-2 pääkallon kostotehtävä nousee 3:een, kun tallennus ladataan (oletus).
- Tehtävä pysyy vapaaehtoisena.

### 166. Haulikkovihollinen ampuu täyden suojan rikki (hyväksytty 1.1.2027)
Käyttäjä: "hänellä oli haulikko mutta ei ampunut koska olin full coverin takan haulikko äijjien pitäisi silti ampua, jotta saavat suojaa putoamaan muuten se on liian helppoa manuuverata ympäri suojaa ja vain ammuskella".

Syy: `EnemyAI.shot_value` antaa haulikolle osuuden, joka menee suojan läpi. Full coverin takana se on 0, joten `can_shoot` on false eikä hän ammu koskaan, vaikka laukaus vaurioittaisi suojaa.

- Haulikkovihollinen, joka näkee pelaajan ja on kantaman sisällä, ampuu hänen full coveriaan, kun suoraa laukausta ei ole.
- **Järjestys** (oletus): 1) jos hän pääsee tällä vuorolla paikkaan, josta laukaus vahingoittaa pelaajaa, hän tekee sen. 2) Muuten hän ampuu suojaa. 3) Jos hän on liian kaukana, hän lähestyy kantaman päähän.
- **Molemmat piiput suojaan** (oletus), jos ladattuna on kaksi: 80-110 vauriota. Muuten yksi, 40-60. Lataus maksaa toiminnon kuten nyt. Puu (200 HP) putoaa half coveriksi 2-3 laukauksella, hirsiseinä (240) kolmella ja hylly (60) yhdellä.
- **Ei tuhlaa kestävään:** jos suoja ei putoaisi tasoa kolmella laukauksella (kallio, kassakaappi), hän kiertää kuten ennen (oletus). Raja `rules.json`-tiedostoon kohtaan "ai".
- Kun suoja on pudonnut half coveriksi, nykyiset säännöt pätevät: 25 % vauriosta menee läpi ja loput kuluttavat suojaa.
- Ei ammu suojaa, jos perääntyy, on TNT:n vaara-alueella tai ei tiedä, missä pelaaja on. Täyteinen ja muut erikoislaukaukset menevät edelle.
- Loki kertoo, mihin hän ampuu, esim. "Haulikkorosvo ampuu suojaa". Kielivartija tarkistaa tekstin.
- Koskee kaikkia haulikon käyttäjiä: haulikkorosvo, Rautaleuka ja hänen jenginsä, nimetyt, nemesis, farmarit ja toverit. Toveri ei ammu, jos pelaaja on kartiossa (kuten ennen).
- **Mittaus:** sama botti ja samat kentät ennen ja jälkeen, Normaali 1-3 pääkalloa. Muutos tekee peliä vaikeammaksi, joten voitto- ja kuolemaprosentti raportoidaan ennen kuin muita lukuja muutetaan.

### 167. Keskeytyneen liikkeen saa kävellä loppuun (hyväksytty 1.1.2027)
Käyttäjä: "jos olen liikkumassa coverin taakse kuusi askelta ja vihollinen huomaa minut neljännellä askeleella niin minun pitäisi saada astua ne kaksi askelta ilman että joudun käyttämään toista apta".

Nyt `try_move` katkaisee polun ruutuun, jossa joku huomaa pelaajan tai pelaaja näkee uuden vihollisen. Toiminto on silloin jo maksettu, mutta loppu liikkeestä häviää. Lisäksi vauhti puolittuu, kun joku on huomannut pelaajan.

- Liike pysähtyy yhä samassa kohdassa, jotta pelaaja ehtii reagoida. Kulkematta jäänyt matka jää käyttöön: suunniteltu matka miinus kuljettu matka. Esimerkissä 6 - 4 = 2 ruutua.
- **Hinta on sama kuin alkuperäisessä liikkeessä.** Jo maksetun toiminnon loppumatka on ilmainen. Jos alkuperäinen liike olisi maksanut 2 toimintoa ja vasta yksi on maksettu, loput suunnitellusta matkasta maksaa enintään sen toisen. Matka lasketaan sillä vauhdilla, jolla liike alkoi.
- Suunnan saa vaihtaa: loppumatkan voi kävellä mihin tahansa ruutuun, johon se riittää, esim. lähempään suojaan (oletus).
- Loppumatka häviää, kun pelaaja tekee jotain muuta (ampuu, lataa, käyttää esineen) tai lopettaa vuoron (oletus). Ensin siis askeleet, sitten laukaus.
- **Vuoro ei saa loppua itsestään,** jos toiminnot ovat 0 mutta loppumatkaa on jäljellä.
- Jos liike keskeytyy uudestaan, sama sääntö koskee jäljellä olevaa matkaa. Overwatch ja muut vaarat toimivat loppumatkalla normaalisti.
- Ei koske liikettä, jonka vamma, putoaminen, ansa tai overwatch-osuma pysäytti (oletus). Maahan menneellä loppumatkaa ei ole.
- Ilmaiset ruudut näkyvät maassa kuten tavallinen liikealue, ja hahmon yllä lukee hetken esim. "2 ruutua jäljellä". Kielivartija tarkistaa tekstin.
- Koskee sekä huomaamatonta kävelyä että taistelua, jossa näkyviin tulee uusi vihollinen.

### 168. Full coverilla yksi yhteinen HP (hyväksytty 1.1.2027)
Käyttäjä: "lisätään halfcoverien hpt nykyisiin fulcovereihin ja kun sen hp tippuu halfcoverin hpseen niin silloin se lasketaan half coveriksi".

Nyt full coverilla on kaksi peräkkäistä HP-palkkia (`prop.gd` `damage`): ensin täysi HP, sitten puolikkaan HP, joka on 50 % täydestä. Ylimenevä vaurio jatkuu jo seuraavaan. Uudessa säännössä ne ovat yksi luku.

| Suoja | HP yhteensä | Half cover, kun HP on enintään |
|---|---|---|
| Hylly | 90 (60 + 30) | 30 |
| Kuollut puu | 210 (140 + 70) | 70 |
| Puu ja mänty | 300 (200 + 100) | 100 |
| Hirsiseinä | 360 (240 + 120) | 120 |
| Jättipuu | 750 (500 + 250) | 250 |
| Kallio | 1500 (1000 + 500) | 500 |
| Kassakaappi | 2250 (1500 + 750) | 750 |

- Sama kaava muille esteille, jotka putoavat fullista halfiin (teltta 15 / 5, vesitorni 150 / 50). Lattiat ja riippusilta pysyvät ennallaan, jos niillä ei ole half-tasoa (oletus).
- **Kestävyys ei muutu:** sama vauriomäärä pudottaa suojan halfiksi ja sama tuhoaa sen kokonaan. Vain luku, joka pelaajalle näkyy, on yksi ja laskee alusta loppuun hyppäämättä.
- Esimerkki: puu 300 HP, haulikko tekee 95 -> 205, 95 -> 110, 95 -> 15. Puu on half coveria kolmannesta laukauksesta alkaen.
- Kohdistettaessa näkyy "korkea suoja 205 / 300 HP" ja raja, jossa siitä tulee matala (oletus). Kielivartija tarkistaa tekstin.
- Alun perin half-tasoiset suojat eivät muutu. Voxelien irtoaminen, kantaminen ja räjähdysten 10x vaurio pysyvät ennallaan.
- Kohdan 166 kolmen laukauksen raja lasketaan vauriosta, joka vielä tarvitaan half-rajaan.

### 169. Karkaava pomo käyttää liikkumiseen vain puolet toiminnoistaan (hyväksytty 1.1.2027)
Käyttäjä: "kun pomot haluavat lähteä karkuun he saava käyttää vain puolet apsta liikkumiseen pois koska muuten ne on melkein mahdotonta napata".

Nyt karkaava pomo (`battle.gd` `_slip_away`, alle 30 % HP) juoksee kaikilla toiminnoillaan: 2 x 3 = 6 ruutua vuorossa. Pelaaja liikkuu taistelussa saman verran, joten hän ei ehdi sekä seurata että ampua.

- Liikkumiseen menee puolet vuoron toiminnoista, alaspäin pyöristettynä mutta vähintään 1. Kahdella toiminnolla matka on siis 3 ruutua. Pelaaja pysyy perässä yhdellä toiminnolla ja ampuu toisella.
- **Toinen puoli** (oletus): pomo ampuu, jos hän näkee vastustajan ja laukauksesta on hyötyä, muuten lataa tai sitoo haavansa. Hän ei käytä sitä liikkumiseen. Ylös nouseminen maasta kuluu tästä puolesta.
- Ensin liike, sitten muu teko (oletus). Reunalle päässyt karkaa heti kuten ennen.
- Koskee pomoja, jotka voivat karata kentältä: nemesis ja nimetyt, myös junassa.
- Ei muuta (oletus): tarinapomojen vetäytyminen suojaan, valkoisen liinan pakenijat, 30 % HP-raja ja karkaamisten enimmäismäärä.
- Osuus `rules.json`-tiedostoon kohtaan "nemesis".
- Pitkää mittausta ei ajeta, sääntö jää (käyttäjä 2.1.2027).
- **Mittaus:** kuinka suuri osa karkaamaan lähteneistä pomoista pääsee pakoon ennen ja jälkeen, samat kentät ja sama botti.

### 170. Ajanmukaiset nimet neljälle tavaralle (hyväksytty 1.1.2027)
Käyttäjä kysyi tavaroiden ajanmukaisista nimistä ja hyväksyi ehdotuksen: "Vaihdetaan kaikki".

| Nyt (suomi / englanti) | Uusi (suomi / englanti) |
|---|---|
| Polttopullo / Molotov | Polttopullo / Fire Bottle |
| TNT / TNT | Dynamiitti / Dynamite |
| Alkoholi / Alcohol | Viski / Whiskey |
| Leikkaussarja / Surgery Kit | Lääkärinlaukku / Doctor's Bag |

- Koskee kaikkia näkyviä tekstejä: kauppa, reseptit, perkit, opas, loki, muistikirja ja tehtävät. Myös "Kotitekoinen TNT" on "Kotitekoinen dynamiitti" / "Homemade Dynamite". Taivutusmuodot korjataan (TNT:tä -> dynamiittia).
- Korvaa kohdan 155 päätöksen, jossa Molotov jäi englanniksi. Machete jää.
- Whiskey kirjoitetaan e:llä, koska kyse on amerikkalaisesta viskistä, vaikka pelin englanti on muuten brittiläistä (oletus).
- Koodin tunnukset (`tnt`, `fire`, `alcohol`, `kits`), luvut ja tallennukset eivät muutu (oletus).
- Dynamiitti on pidempi kuin TNT: pienet napit ja pikapalkki tarkistetaan kuvista molemmilla kielillä.
- Kielivartija tarkistaa tekstit.

### 171-187. Käyttäjän 17 ideaa (hyväksytty 2.1.2027, aloituslupa annettu)
**Käyttäjä antoi aloitusluvan kaikille kuudelle paketille 2.1.2027 ("kaikki").** Paketit tehdään järjestyksessä, ja jokainen julkaistaan erikseen testattuna. Sisällön hän hyväksyi samana päivänä: viisi tarkennusta (merkitty "käyttäjä") ja "kaikki muu ok". Kohdat, joissa lukee "oletus", ovat ideointisession tarkennuksia.

**Paketti 1: pienet** (julkaistu, versio 64)
- **171. Ambushed.** Kun pelaaja hyökkää huomaamattomana, viholliset, jotka eivät olleet huomanneet häntä, eivät voi hyökätä ensimmäisellä vuorollaan. He saavat liikkua suojaan, mutta eivät ampua, heittää tai lyödä. Nykyiset yllätysedut pysyvät.
- **172. Suppressed**, haulikkoperkki. Vihollinen, jota kohti on ammuttu haulikolla, saa -3 osumiin seuraavan vuoronsa loppuun. Käyttäjä: pätee myös korkean suojan takana, "tärkein fakta on että vihollista päin on ammuttu". Vaurion ei siis tarvitse mennä läpi. Ei kasaudu. Koskee kaikkia kartiossa, myös avoimella (oletus). Paikka Hajonnan jälkeen (oletus).
  - Vihollisen osumat pelaajaan (d20 + 3 >= 11): avoimella 65 -> 50 %, matalan suojan takana 40 -> 25 %, korkean takana 15 -> 0 %.
- **173. Sharp Eyes.** +1 näköetäisyyttä, 3 tasoa: päivällä 12 -> 15, yöllä 8 -> 11.
- **174. Eagle Eyes.** Puolittaa etäisyyden tarkkuusmiinuksen (revolveri 12 ruudusta -6 -> -3). Vaatii Sharp Eyesin.
- **175. Ovet.** Suljettu ovi on näköeste ja korkea suoja, 60 HP, hajoaa suoraan ilman matalaa vaihetta. Käyttäjä: oven voi avata ilmaiseksi klikkaamalla sitä. Klikkaus toimii viereisestä ruudusta, sulkee myös, ja reitti oven läpi avaa sen (oletus). Viholliset avaavat ovia, ja avaaminen kuuluu 4 ruutuun (oletus).
- **176. Hudit jatkavat matkaa.** Ohi mennyt laukaus osuu 25 %:n todennäköisyydellä ensimmäiseen kohteen takana samalla linjalla olevaan hahmoon tai esineeseen, täysi vaurio, kaikki puolet. Ei haulikoille, paitsi täyteisluodille. Pelastettava vanki ei voi kuolla harhaluotiin.

Kehityssession säädöt pakettiin 1 (versio 64, oletuksia):
- Suomenkieliset nimet: Yllätetty, Lamauttava tuli, Tarkat silmät, Kotkan silmät.
- Lamauttava tuli on Hajonnan vieressä. Tarkat silmät vaatii Kovat panokset. Viholliset eivät saa näitä perkkejä.
- Ovista noin 75 % on alussa kiinni. Ladoissa, farmilla ja kaupungissa ei ole ovia. Hiipiessä ovi kuuluu 2 ruutuun, muuten 4. Ovea ei voi sulkea, jos aukossa on joku tai jotain.
- Harhaluoti osuu vain samassa kerroksessa, aina vartaloon, ilman kriittistä osumaa.
- Myös räjähdyksellä tai tulella voi yllättää.

- **Vaikeus version 64 jälkeen:** käyttäjä 2.1.2027: "Pidetään ennallaan". Mitattu 63 -> 64, 105 paria: voitto 87 -> 94 %, kuolema 9,5 -> 4,8 %. Mittaus 64 vastaan 65: "Jätä väliin".

**Paketti 2: varusteet yhdessä** (julkaistu, versio 65)
- **177. Ammukset.** Käyttäjän oma malli: kaikissa aseissa lasketaan panokset, maksimi 10 x lipas, vihollisella 40-100 % maksimista. Saaliiksi pelaaja saa sen, mitä vihollisen lippaassa on kuollessa, ei hänen varastoaan.
  - Hinnat / kpl (oletus): revolveri ja pistooli 2 $, haulikot 3 $, kivääri 4 $, norsupyssy 15 $, nuoli 2 $. Haulikko ja sahattu käyttävät samoja. Uusi hahmo saa 5 lipasta, ja vanha tallennus täytetään maksimiin. Lähitaistelu toimii aina.
- **178. Heitettävien slotti.** Kaikki heitettävät yhdessä slotissa, enintään 3, taskuperkillä 5. Lajeja saa sekoittaa. Tehtävän lainadynamiitti ja lainalangat eivät vie tilaa. Vanhan tallennuksen ylimääräiset menevät varastoon (oletus). Puukot erikseen kuten nyt (oletus).
- **179. Tuli- ja myrkkynuolet.** Kaupasta tai perkillä Craft Special Arrows (Valmistus, vaatii Polttopullon). Tulinuoli sytyttää yhden ruudun, myrkky 10 vauriota / vuoro 3 vuoroa.

Kehityssession säädöt pakettiin 2 (versio 65, oletuksia):
- Ostettu ase tulee ladattuna. Panokset myydään asekaupassa lipas kerrallaan tai täyteen.
- Tovereilla on taistelun alussa täydet panokset, eivätkä ne vie pelaajan panoksia.
- Erikoisluoti tai -nuoli säästää tavallisen panoksen. Panokseton vihollinen vaihtaa asetta tai tulee lähitaisteluun.
- Heitettäviä siirretään varastoon ja takaisin muistikirjan sivulla Aseet.
- Erikoisnuolet: tulinuoli 20 $, myrkkynuoli 15 $, enintään 6 kumpaakin. Valmistus tekee 3: tuli = kangas ja viski, myrkky = rauta ja viski.
- Päivän haasteessa on 1 dynamiitti (ennen 2), jotta slotin raja pitää.

**Paketti 3: seuralaiset** (julkaistu, versio 66)
- **180. Seuralaiset vain pelastetuista.** Kaupungista ei voi palkata. Pelastetut liikkuvat kaupungissa, satunnaiset perkit. Toveri-perkki antaa luvan ottaa yhden mukaan, Sheriffi toisen.
  - **Palkka pysyy (käyttäjä 2.1.2027: "sheriffi palkat yhä ovat").** Korvaa aiemman kohdan "ilmaiseksi". Hinta kuten ennen: 200 $ + 25 $ / perkki kertamaksuna, maine vaikuttaa hintaan, Sheriffi puolittaa. Kaupunkiin jätetyn paluu ei maksa uudestaan (oletus). Vanhan tallennuksen jo koulutetun toverin kertavaihto on käytetty (kehityssession oletus).
  - Käyttäjä: jos pelaajalla ei ole seuralaisia, kartalla on vähintään yksi pelastustehtävä, mutta "ei missään nimessä kaikista missioista". Taattuja on siis yksi, muut arvotaan kuten nyt ja pelastuksia on yhtä aikaa enintään 2 (oletus). Vanhan tallennuksen toverit jäävät (oletus).
- **181. Seuralaiset kehittyvät** kuten pelaaja. Perkit valitaan automaattisesti varusteiden mukaan. Koulutus-perkillä pelaaja saa kerran toveria kohti vaihtaa kaikki hänen perkkinsä ja valitsee sen jälkeen jokaisen uuden perkin (käyttäjä 2.1.2027).

Kehityssession säädöt pakettiin 3 (versio 66, oletuksia):
- Toverit otetaan mukaan ja jätetään saluunassa. Jätetty toveri säilyttää perkkinsä ja voi palata. Kuollut poistuu myös kaupungista.
- Perkit (2-8) arvotaan pelastetun nimestä, joten ne eivät vaihdu.
- Pelastustehtäviä ovat Vapauta vanki ja Pelasta tuomittu. Taattu tehtävä on sivutehtävissä. Myös suojeltu matkalainen muuttaa kaupunkiin.
- Toveri saa saman tehtäväkokemuksen kuin pelaaja ilman lisiä ja tappopuun pisteen 12 omasta taposta.
- Koulutus: uudet perkit odottavat pelaajan valintaa.
- Kohdan 171 korjaus (yllätys vihollista kohti) tulee versioon 66.

**Paketti 4: kentät** (julkaistu, versiot 67-68)
- **182. Luontokentät.** Leiri tiheän metsän keskellä, jokia ja järviä. Joen yli kahlataan 1 ruutu / toiminto tai mennään puu- tai kivisiltaa. Vesi sammuttaa palavan hahmon. Ensin metsä, joki ja sillat, kukkulat viimeisenä. Fps mitataan tiheässä metsässä.
- **183. Moniosaiset kentät.** 2-3 osaa: helpompi alue ensin, siirtymänä kanjonin silta tai räjäytettävä luolan suuaukko ja tunnelikenttä. HP ja tavarat säilyvät, takaisin saa kääntyä. **Käyttäjä 2.1.2027: "vain viimeinen kenttä on missio aiemmat ovat vain matkustusta".** Välikentissä ei ole tehtävää eikä palkkiota, vaan niiden läpi pitää päästä uloskäynnille. Vihollisia ei tarvitse tappaa. Käyttäjä 2.1.2027: välikentistä ei saa kokemusta, mutta kaiken muun saa (saalis ym.). Tappopuun pisteet tulevat tapoista kuten nyt (oletus). Räjäytykseen lainadynamiittia. Vaikeustaso vapaa.

Kehityssession säädöt kohtaan 182 (versio 67, oletuksia):
- Metsäleiri on viides tavallinen kenttätyyppi, maasto Metsä, noin 290 puuta. Nopeus sama kuin rosvoleirissä.
- Joki kulkee kentän poikki, kaksi siltaa: puu ja kivi. **Käyttäjä 2.1.2027: molemmat sillat voi räjäyttää, puusillan myös polttaa. Jos kenttää ei voi sen takia läpäistä, pelaaja epäonnistuu.** Sillalla oleva putoaa veteen (oletus). Tehtävä epäonnistuu vasta, kun tavoitteeseen ei pääse myöskään kahlaamalla, ja pelaaja palaa elossa kaupunkiin (oletus).
- Osassa kentistä on järvi: reunoilla kahlataan, keskellä on liian syvää. Vesi ei syty.
- Kukkulat tehdään kohdan 183 jälkeen.

Kehityssession säädöt kohtaan 183 (versio 68, oletuksia):
- Noin joka kolmas sivutehtävä on moniosainen. Pomot, nemesis ja sarjat ovat yksiosaisia.
- 2 osaa: kanjonin silta ja tehtävä. 3 osaa: luolan suuaukko, luola ja tehtävä. Alkuosat ovat yhden pääkallon helpompia.
- Suuaukon kivet murtuvat yhdellä dynamiitilla, lainaksi 3. Luola on aina pimeä, eikä hevosta voi vihellellä sinne.
- Osan jälkeen voi jatkaa tai palata kaupunkiin. Päivä vaihtuu vasta koko tehtävän lopussa. Peli jatkuu seuraavasta osasta, jos sen sulkee välissä.
- Alkuosista ei palkkiota eikä kokemusta (korjauspyyntö lähetetty 2.1.2027, koodissa oli 0,6x palkkio ja kokemus).

**Paketti 5** (julkaistu, versio 69)
- **184. Näkyvät vammat, arvet ja raajat.** Vammat näkyvät kehossa ja jättävät kevyitä arpia (asetus päälle / pois). 100+ vauriota torsoon: 25 % menettää raajan (käsi x2, jalka x2), muuten heitetään tavallinen vamma. Puinen korvike on huonompi kuin oma raaja. Koskee myös vihollisia. Lisäksi silmälappu, puuttuva korva, puuttuvat sormet, palanut iho, ontuminen ja verinen side.
  - **Käyttäjä 2.1.2027:** raajan menetys poistaa kaikki sen raajan aiemmat vammat. Raajoja voi menettää useita samassa taistelussa, mutta yhdestä vauriosta tulee enintään yksi vamma. Molemmat kädet poissa: ei voi hyökätä. Molemmat jalat poissa: 1 ruutu / toiminto.
  - Käden vammoja ovat Käsi, Kämmen ja Olka, jalan Jalka (oletus). Menetettyyn raajaan ei voi enää saada niitä.
  - Yksi käsi poissa: ei kahden käden aseita. Yksi jalka poissa: -1 liike (oletus). Puukäsi sallii kahden käden aseet, -2 osumiin. Puujalka: -0,5 liikettä (oletus).
  - Korvike lääkäriltä 300 $ (oletus). Jos molemmat kädet puuttuvat eikä rahaa ole, lääkäri antaa yhden puukäden velaksi, jotta peli ei jää jumiin (oletus).
- **185. Plate Armour.** Pimeä kauppa, hyvin harvinainen ja kallis. -35 kaikesta vauriosta. Käyttäjä 2.1.2027: levy voi ottaa kaiken vaurion itseensä, eli vähimmäisvauriota ei ole. Hajoaa, kun on pysäyttänyt 150 vauriota, korjaus raudalla. -1 liike, -2 optimietäisyys ja näkö.
- **186. Farmi vaatii materiaaleja.** Lankkuja, rautaa, kiviä ja nauloja, hinnat +25 %. Materiaalit menevät suoraan farmille. Niitä saa palkkiona ja kaupasta. Jo ostetut huoneet pysyvät (oletus).

Kehityssession säädöt pakettiin 5 (versio 69, oletuksia):
- Raajan voi viedä kaikki vähintään 100 vaurion vahinko paitsi päähän osuva, myös räjähdys.
- Puukäden velka näkyy miinuksena rahoissa ja maksetaan seuraavista palkkioista.
- Puuttuva raaja näkyy aina. Asetus piilottaa siteet ja arvet.
- Levyhaarniska 4000 $, tarjolla noin 12 %:na päivistä. Yksi rauta korjaa 30 kestävyyttä. Hajonnut ei suojaa eikä paina.
- Farmi: sänky 750 $, 10 lankkua, 5 naulaa; talo 5000 $, 40 lankkua, 30 naulaa, 30 kiveä, 10 rautaa. Farmin rauta on eri varasto kuin valmistuksen rauta.

**Paketti 6**
- **187. Partner mode ja coop.** Yksi pelaaja ohjaa kahta hahmoa tai kaksi pelaajaa kumpikin omaansa. Downed: 100 HP, ei voi tehdä mitään, makaa pidellen kylkeään, vuotaa 10 HP / vuoro (Vaikea 20), viholliset kohtelevat normaalisti. Nosto vie 2 toimintoa ja lääkärinlaukun tai 2 sidettä. Enemmän vihollisia. Ensin yksinpeli, sitten coop samalla koneella, verkkopeli viimeisenä.
Suunnitelma, vaihe 1 (kehityssessio 2.1.2027, oletuksia; käydään läpi käyttäjän kanssa aamulla):
- Uudessa seikkailussa valinta "Kaksi hahmoa". Omat perkit, aseet, vammat ja HP, yhteiset rahat, varasto, farmi ja tehtävät.
- Omat toiminnot samalla vuorolla, hahmoa vaihdetaan napilla tai klikkaamalla.
- Seikkailu päättyy, kun molemmat ovat kaatuneina tai kuolleina. Vihollisia noin 50 % enemmän. Vanhat tallennukset jatkuvat yhdellä hahmolla.
- Jos toinen hahmo kuolee lopullisesti, seikkailu jatkuu yhdellä (käyttäjä hyväksyi 2.1.2027).
- Vaihe 2 on coop samalla koneella, vaihe 3 verkkopeli.

### 188. Vapaa liikkuminen kartalla ja hienompi kartta (hyväksytty 2.1.2027)
Käyttäjä: "lisätään batlebrothers tyylinen mapissa liikkuminen ja hienompi ja yksityiskohtaisempi kartta". Ehdotuksen yksityiskohdat käyttäjä hyväksyi vastauksellaan "muut" (tulkinta: muu viestissä ehdotettu sopii). Nyt kartta (`travel_map.gd`) on kuva, jolta valitaan tehtävä, ja matka on välitön. Omat mallit ja säännöt, ei kopioita.

Säännöt:
- **Liikkuminen:** pelaajan hahmo ratsastaa kartalla klikattuun paikkaan. Aika kuluu vain liikkuessa, ja matkan voi pysäyttää.
- **Maasto:** tie 1x, preeria 0,8x, metsä 0,5x, vuoret 0,4x. Joen yli vain silloista ja kahlaamoista. Koko kartan yli noin 2 päivää.
- **Liikkuvat ryhmät:** rosvojoukkoja, kauppiaita, seriffin miehiä ja etsityn pomon jengi. Ryhmän pääkallot näkyvät, ja ne ajavat takaa tai pakenevat. Kiinni jäädessä taistelu alkaa sen maaston kentällä. Nykyinen väijytys tiellä sulautuu tähän.
- **Näkö:** pelaaja näkee ryhmät vain läheltä, yöllä lyhyemmältä. Muu kartta tuntuu siksi elävältä.
- **Ulkoasu:** voxelityylinen kartta, jossa on metsiä, vuoria, jokia, rautatie, kaupunki, farmi ja hylättyjä paikkoja. Käydyt paikat jäävät näkyviin.
- **Päivät:** nyt yksi tehtävä on yksi päivä. Uudessa aika tulee matkasta, joten kaupan täydennys (1-6 päivää) ja tehtävien vaihtuminen pitää tasapainottaa uudelleen.
- Kaupan täydennysaika uudella kartalla on 2-9 päivää, ennen 1-6 (käyttäjä hyväksyi 2.1.2027).
- Ei ruokaa eikä päiväpalkkoja, jotta matkasta ei tule kirjanpitoa.
- Sopii yhteen kohdan 183 kanssa: kanjonin silta tai tunneli voi olla kartalla portti seuraavalle alueelle.
- Heikkoudet: iso työ (samaa luokkaa kuin partner mode), ja matka voi alkaa tuntua odottelulta. Siksi nopeutus ja suora matka jo käytyihin paikkoihin.
- Järjestys: paketin 5 jälkeen, ennen partner modea.

### 189-202. Käyttäjän toinen idealista: elävä maailmankartta (hyväksytty 2.1.2027)
**Käyttäjä antoi aloitusluvan kehityssessiolle 2.1.2027 ("aloita").** "K" = käyttäjän oma sääntö, "E" = ideointisession ehdotus. Käyttäjä hyväksyi ehdotukset 2.1.2027 ("muut ok") kahdella muutoksella: nälkä ja jano voivat tappaa.

- **189. Linnat ja katedraalit.** K: todella harvinaisia, haastavia, aina moniosaisia. Linnan 1. kenttä on ulkopuoli: osa vihollisista muureilla, osa ulkona, pelaajan pitää päästä sisään. Portti on heikko kohta, mutta paljon kestävämpi kuin tavallinen seinä. Pelaaja ei voi avata sitä, mutta sen voi polttaa. Muurit ovat hyvin kestävää kiveä. 2. kenttä on muurien sisällä, ja pelaaja aloittaa siitä kohdasta, josta murtautui, myös itse räjäytetystä reiästä.
  - E: teemana vanha espanjalainen linnoitus ja lähetysasema, jotta ne sopivat länteen. 4-5 pääkalloa. Portti 1500 HP, muuri 4000 HP (dynamiitti tekee 800-1400 rakenteisiin): portti 2 dynamiittia, muuri 3-5. Ei lainadynamiittia (kohta 204), portin voi myös polttaa.
- **190. Ruoka.** K: ruokaa saa kantaa rajattomasti, mutta se pilaantuu. Monta ruokalajia, joiden hinta-laatusuhde vaihtelee. Vain osa on myynnissä, arvotaan joka täydennyksessä. Korvaa kohdan 188 säännön "ei ruokaa".
  - E: yksi annos / vuorokausi. Pavut, kuivaliha, leipä, liha, hedelmät ja säilykkeet, 1-15 vuorokautta säilyviä. Ilman ruokaa HP ei palaudu ja max HP laskee 10 / vuorokausi. K: nälkä voi tappaa, eli alarajaa ei ole. Syöminen palauttaa max HP:ta 20 / vuorokausi (oletus). Selvä varoitus ennen kuolemaa (oletus).
- **191. Näkyvät paikat.** K: linnat ja muut suuret paikat näkyvät kartalla. Jos niissä ei ole tehtävää, ne ovat hylättyjä ja niitä voi tutkia.
- **192. Piilopaikat.** K: löytyvät sattumalta kartalta, vähintään 3 pääkalloa. Lähettävät joukkoja, joiden voima on enintään leirin voima - 1. Tuhoamisesta 50 $ x pääkallot kaupungista, ja leiristä satunnaisia tarvikkeita, aarteita ja harvoin paranneltu ase.
  - E: joukko lähtee 2-4 päivän välein, enintään 2 / leiri yhtä aikaa. Uusi leiri syntyy 10-15 päivän kuluttua, enintään 4 kerralla.
- **193. Vesi ja leili.** K: täyttö ilmaiseksi kaupungissa, joissa ja järvissä. Riittää 2 vuorokautta, ei pilaannu. Valmistuspuuhun perkki Better Water Storage x3, +1 vuorokausi / taso (enintään 5).
  - E: ilman vettä -1 liike ja 10 HP / 12 tuntia. K: jano voi tappaa, eli alarajaa ei ole. Selvä varoitus, ja kartta pysähtyy, kun HP on 20 (oletus).
- **194. Ei paluuta kaupunkiin taistelun jälkeen.** K: voiton, paon ja häviön jälkeen pelaaja on kartalla taistelupaikan vieressä. Haettu esine tai ihminen pitää viedä kaupunkiin, ja viholliset voivat yrittää siepata matkalla. Suojeltavat ovat aseistettuja mutta varovaisia. Pelastettu ottaa aseensa läheltä, esim. hirtettävän ase roikkuu paalussa.
  - E: tapporetken palkkio tulee heti, vain haku- ja pelastustehtävät viedään kaupunkiin. Sieppaus enintään kerran / tehtävä.
- **195. Kaatunut puu.** K: puusta tulee nyt typerän näköinen ruskea 1x1-tukki, ja asteittainen tuhoutuminen korvaa sen. Koodissa syy on `prop.gd`:n malli `T_half`. E: sama runko säilyy, lehvistö ja yläosa katoavat ja runko kuluu osumakohdasta kannoksi.
- **196. Tehtävä vie kellon verran aikaa.** K: ei enää vuorokautta. E: 1 kierros = 2 minuuttia, vähintään 15 minuuttia. Päiviin sidotut asiat (kauppa, pomot, tehtävien vaihtuminen) lasketaan kellosta, tehtävät vaihtuvat 3 päivän välein.
- **197. Aika kulkee koko ajan kartalla.** K: välilyönti pysäyttää. Korvaa kohdan 188 säännön, jossa aika kuluu vain liikkuessa. E: kartta avautuu pysäytettynä, ja valikot, kohtaamiset ja taistelut pysäyttävät ajan.
- **198. Kartan ulkonäkö muuttuu kellonajan mukaan** (K).
- **199. Puolueettomat ryhmät ja rikollisuus.** K: karavaaneja, matkalaisia, palkkionmetsästäjiä, lainvalvojia ja muita. Rosvot taistelevat niiden kanssa, ja pelaaja voi auttaa tai ryöstää. Viattomien ryöstämisestä kertyy palkkio pelaajan päästä, ja mitä suurempi se on, sitä kovemmat jahtaavat ja pidemmälle. Nyt pelissä on vain kauppiaat ja seriffin miehet. Seriffin miehet rauhanvartijoina: kohta 205.
  - E: pois pääsee maksamalla seriffille palkkion 1,5-kertaisena tai se laskee 10 $ / päivä. Kaupunkiin pääsee aina, jotta peli ei lukkiudu. Ryöstö laskee mainetta.
- **200. Viattomalle kuolleen ase ei ole saatavissa** eikä tappajasta tule etsintäkuulutettua (K).
- **201. Todella iso maailmankartta** (K). Nyt 84 x 64 ruutua ja noin 2 vuorokautta laidasta laitaan. E: 168 x 128 eli 4x pinta-ala, noin 4 vuorokautta, ja 2-3 pientä kylää tai kauppa-asemaa, koska muuten paluu kaupunkiin on liian pitkä. Fps mitataan.
- **202. Tehtäväkirja.** K: tehtävät ovat kirjassa etsintäkuulutusten vieressä, ja hyväksytty tehtävä näkyy kartalla. E: enintään 3 hyväksyttyä kerralla.
- Maaston nopeudet (K: tie ja avoin pelto nopeimmat) ovat jo pelissä: tie 1, preeria 0,8, metsä 0,5, vuoret 0,4.

E, järjestys: A) 195, 198, 200, 202. B) 194, 196, 197. C) 201, 191, 190, 193. D) 192, 199. E) 189.
Suurin riski: ruoka, vesi, iso kartta ja paluumatkat lisäävät kaikki matkustamista. Taistelun pitää pysyä pääasiana, joten nopeutus on tarpeen ja osuus peliajasta mitataan.

### 203. Muita suuria kenttiä (hyväksytty 2.1.2027)
Käyttäjä: nämä tulevat linnan ja katedraalin lisäksi, öljykenttää ei oteta. Tehdään paketissa E. Samat säännöt kuin kohdassa 189: harvinainen, moniosainen, 4-5 pääkalloa, näkyy kartalla.
- **Vankila:** 1) piha, muuri ja vartiotornit, 2) sellisiipi. Vankeja voi vapauttaa taistelemaan puolella, mutta osa heistä kääntyy pelaajaa vastaan. Uusi seuralainen mahdollinen.
- **Pato:** 1) laakso ja työmaa, 2) padon harja ja koneisto. Padon voi räjäyttää: vesi pyyhkii alemman tason ja kaikki sillä, mutta saalis menee mukana.
- **Jokilaiva:** 1) satama, 2) siipirataslaiva kolmessa kerroksessa. Höyrykattila räjähtää, ja laivan voi upottaa.
- **Kalliokylä:** 1) nousu kanjonin seinää, 2) hylätty kaupunki kalliokielekkeellä. Köysisiltoja, tikkaita ja putoamisia.
- Järjestys: Vankila, Jokilaiva, Kalliokylä, Pato (oletus). Pato on teknisesti riskialttein (liikkuva vesi), joten vesi nousee ruutu kerrallaan vuorojen välissä.

### 204. Tehtävät eivät anna ilmaisia esineitä (hyväksytty 2.1.2027)
Käyttäjä: "missiot ei saa antaa ilmaisia esineitä vaan pelaaja pitää itse varustautua haluamallaan tavalla". Korvaa aiemmat lainat, myös väijytyksen lainalangat (päätös 27.12.2026). Tehdään paketissa A.
- Lainat poistuvat: `cavemouth` (3 dynamiittia), `demolition` (3 dynamiittia) ja `ambush` (2-4 ansalankaa). Myöskään uudet suuret kentät eivät lainaa mitään.
- Koskee lainoja tehtävän alussa. Palkkiot, saalis ja aarteet pysyvät (oletus). Prologin opetuslaina ja päivän haaste pysyvät, koska ne eivät ole seikkailun tehtäviä (oletus).
- Kartta ja tehtäväkirja kertovat ennen lähtöä, mitä tehtävä vaatii, esim. "Vaatii dynamiittia", ja varoittavat, jos sitä ei ole mukana (oletus). Lähteä saa silti.
- Ilman dynamiittia luolan suulta voi kääntyä takaisin. Myös muu riittävä vaurio murtaa kivet ja sillan tuet (oletus).
- Kaupungin kaupassa on aina vähintään 3 dynamiittia, jos kartalla on sitä vaativa tehtävä (oletus). Sillan räjäytyksen palkkio nousee 120 $ korvaamaan ostetut 3 dynamiittia (oletus).
- Väijytyksessä pelaaja käyttää omia ansojaan, dynamiittia ja sijoittumista 4 vuoron aikana.

### 205. Seriffin miehet ovat rauhanvartijoita (hyväksytty 2.1.2027)
Käyttäjä: "Seriffin miehet eivät kerro pelajalle mitään lokaatioita vaan ne ovat ns friendly peace ceeppereitä teillä".
- Vihje rosvojen sijainnista poistuu (`travel_map.gd`, `tip`, `tip_hours`).
- He partioivat teillä, taistelevat rosvoja vastaan ja auttavat pelaajaa, jos taistelu alkaa heidän lähellään (oletus). Jahtaavat vain etsintäkuulutettua pelaajaa (kohta 199). Vihjeen poisto paketissa A, muu paketissa D.

### 206. Ryhmän ruoka, vesi ja varusteet (hyväksytty 2.1.2027, tarkentaa kohtia 190 ja 193)
Käyttäjä: "seuralaiset tarvitsevat myös ruokaa coopissa kummatkin pelaajat manageevat omaa inventoriaan ja ruokia ja vettä soolo kahden ukon pelissä pelaajilla on kaksi vesi leiliä toverit eivät kanna itse mitään".
- **Toverit** syövät ja juovat pelaajan varastosta: 1 annos ja 1 vuorokauden vesi / toveri. He eivät kanna mitään.
- Leilissä on 2 vuorokausiannosta, ja ryhmä jakaa sen (käyttäjä 2.1.2027: "eli kaikki ukot kuluttaa"): yksin 2 vuorokautta, yhden toverin kanssa 1, kahden kanssa 16 tuntia. Better Water Storage +1 annos / taso.
- **Kaksi hahmoa yksin:** kaksi leiliä, yhteinen ruoka ja varasto (oletus). Riittää 2 vuorokautta.
- **Coop (sama kone ja verkko):** kummallakin omat tavarat, ruoka ja leili. Tavaroita voi antaa toiselle, kun hahmot ovat vierekkäin tai kartalla (oletus). Rahat ja farmi pysyvät yhteisinä (oletus).
- Nälkäinen tai janoinen toveri kärsii samat haitat kuin pelaaja ja voi kuolla (oletus).

## Harkinnassa

### Taustatietoa: 300 reilua bottipeliä versiolla 21 (28.12.2026)
100 peliä joka vaikeustasolla, ironman, ei huijauksia. Kukaan ei läpäissyt peliä. Lähde: `testaaja/tulokset300/`. Alla olevissa taisteluluvuissa ei ole mukana tiejengin väijytyksiä, joista botti pakeni aina.

| | Helppo | Normaali | Vaikea |
|---|---|---|---|
| Voitettuja tehtäviä, mediaani / paras | 37,5 / 85 | 31,5 / 68 | 3 / 33 |
| Tarinan voittoja 50:stä, mediaani / paras | 25 / 49 | 22,5 / 43 | 3 / 23 |
| Vähintään yksi pomo voitettu | 5 | 0 | 0 |
| Voitto-%, 1 / 2 / 3 / 4 / 5 pääkalloa | 98 / 96 / 86 / 80 / 57 | 97 / 93 / 69 / 80 (15 taistelua) / 0 (1 taistelu) | 81 / 48 / - / - / - |
| Kuolema-%, 1 / 2 / 3 pääkalloa | 1,3 / 2,5 / 7,7 | 1,2 / 3,6 / 21,5 | 11,3 / 33,9 / - |

- Helpon ja Normaalin ero koko pelissä mahtuu sattumaan (3 voittoa, 95 % väli noin -3...+9). Ero alkaa kolmesta pääkallosta.
- Botti ei päässyt Normaalilla yhteenkään pomotaisteluun, joten pomojen vaikeudesta Normaalilla ei ole tietoa.

### Taustatietoa: 300 bottipeliä tuplaterveydellä, HUIJAUSAJO (29.12.2026)
Pelaajan max HP oli 2x, muu ennallaan. Sama botti ja samat hahmot kuin reilussa ajossa. Versio 28-23, eli ilman vartijoita (kohta 120) ja uusia suojien HP:ita (kohta 121). Reilu -> tuplaterveys:

| | Helppo | Normaali | Vaikea |
|---|---|---|---|
| Läpäisyjä / 100 | 0 -> 6 | 0 -> 0 | 0 -> 0 |
| Vähintään yhden pomon voittaneet | 5 -> 29 | 0 -> 8 | 0 -> 0 |
| Voitettuja tehtäviä, mediaani | 37,5 -> 63 | 31,5 -> 52,5 | 3 -> 13,5 |
| Tarinatehtäviä 50:stä, mediaani | 25 -> 36,5 | 22,5 -> 28 | 3 -> 11,5 |

- Tex on seinä: Helpolla 6 voittoa 35 taistelusta (muut pomot 75/94), Normaalilla 0/10.
- Käyttäjä katsoi kuolemavideot 29.12.2026: ongelma on botissa, ei pelissä. Botti ei yrittänyt kiivetä Texin luo eikä kaataa puuta TNT:llä. Texiä ei muuteta.
- Koko raportti: `testaaja/tulokset300_2hp/TULOS.md`.

### Taustatietoa: 400 pomotaistelua Normaalilla versiolla 28-24 (28.12.2026)
Reilu botti, ei huijauksia, 80 taistelua pomoa kohti. Hahmot ovat Helpon peleistä, koska Normaalilla kukaan ei päässyt pomolle. Lähde: `testaaja/pomot400/`.

| Pomo | Voitto | Kuolema | Pako | Voitto-% |
|---|---|---|---|---|
| Kalkkaro | 60 | 4 | 16 | 75 |
| Rautaleuka | 54 | 15 | 11 | 68 |
| Hopeahammas | 51 | 20 | 9 | 64 |
| Musta Jack | 34 | 28 | 18 | 43 |
| Yksisilmä-Tex | 3 | 52 | 25 | 4 |

- Tex, yksi muutos kerrallaan samoilla 80 parilla: erikoisnäkö pois 20 voittoa, kivääri kaikille 15, rohkeampi eteneminen 5.
- Lisätesti, botti kaataa puita TNT:llä (2 x 80 taistelua): 1 voitto kummallakin tavalla. Keino toimii mekaanisesti, mutta yli puolet kuolemista tapahtui ennen ensimmäistä heittoa. Tex putosi 7 kertaa (63-120 vauriota 200:sta), ja vain yksi putoaminen johti voittoon.
- Sama testi Helpolla: 219/400 voittoa, Tex 5/80. Tex on siis poikkeus kaikilla tasoilla.
- Botti ei käyttänyt savupommeja eikä katkaissut siltoja. Ihminen voi pärjätä paremmin.
- Hahmoja on vähän: ensimmäisessä vaiheessa 8, viimeisessä 5 tilannetta 3 pelistä. Vaiheita ei voi verrata suoraan.

### Taustatietoa: botin voittoprosentit ennen kohtaa 39
Kehityssession mittaus pelin omalla botilla. Botti on selvästi ihmistä huonompi, käyttää vain tier 0 -revolveria ja -haulikkoa, ja pelejä on vähän (3-18 kohtaa kohti). Luvut ovat suuntaa antavia.

| Hahmo | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| Aloittelija, 0 perkkiä | 6/17 | 1/16 | 0/18 | 0/12 | 0/11 |
| Keskivaihe, 16 perkkiä | 12/14 | 1/9 | 1/9 | 0/10 | 0/11 |
| Loppuvaihe, 32 perkkiä | 10/12 | 6/10 | 4/10 | 0/8 | 0/3 |

- Perkit auttavat selvästi. Hyppy 1 -> 2 pääkalloa on jyrkin, koska vihollisten määrä kaksinkertaistuu (1-2 -> 2-4) ja samalla tulevat perkit, dynamiittirosvo ja tier I -aseet.
- Ideointisession oma malli antoi loppuvaiheelle paljon paremmat luvut (4 pääkalloa 97 %). Malli ei sisällä liikettä, sivustoja eikä dynamiittia, joten se on todennäköisesti liian toiveikas. Totuus selviää vasta ihmisen pelaamisesta.

## Hylätyt

- **Öljykenttä suurena kenttänä (203):** käyttäjä 2.1.2027: ei oteta mukaan. Muut ehdotetut kentät hyväksyttiin.
- **Varmistus kertaostoksille (109):** käyttäjä 2.1.2027 testaajan istunnossa: "Ei varmistusta".
- **Junan lattia palaa kuten lautalattia:** käyttäjä hylkäsi 30.12.2026. Koko juna syttyisi, ja tehtävästä tulisi joko mahdoton tai liian helppo. Junan lattia pysyy palamattomana kuten nyt (palaa enintään 3 kierrosta kuten tyhjä maa). Kokeessa palava lattia levitti tulen 4 palossa 4:stä vaunusta toiseen.
- **Auto loot -perkki** (kohta 138): käyttäjä perui 30.12.2026, koska peli kerää saaliin jo itsestään, kun kaikki viholliset ovat poissa.
- **Aseen nosto tasolle II vasta 4 pääkallon voitosta** (kohta 137): käyttäjä piti noston vapaana 30.12.2026.
- **Aarretehtävän rahapalkkio 0,8x -> 1,3x** (kohta 132): käyttäjä hyväksyi ja perui sen heti 29.12.2026.
- **Käsi-, Rinta-, Kallo- ja Silmävamman vaikutus haulikkoon** (vähemmän vauriota tai kantamaa): käyttäjä piti nykyisen 29.12.2026. Haulikko osuu aina, myös vammautuneena.
- Etsintäkuulutukset (käyttäjä otti uuden version mukaan 27.12.2026, kohta 80), Sanomalehti, Raukeava lupa, Aloituksen suoja, Silmien väliin 5 -> 3 tasoa ja Musta Jackin Fanhammerin raja: käyttäjä hylkäsi 26.12.2026, ei kertonut syytä.
- Liikkeen peruminen, vihollisten huudahdukset ja tehtävät, jotka heikentävät pomoa: käyttäjä hylkäsi 26.12.2026, ei kertonut syytä.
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
- Rinnan koon valinta hahmon luonnissa (kohta 74): käyttäjä poisti sen turhana 27.12.2026.
- **Eliitin tappo kahtena tappona:** käyttäjä hylkäsi 27.12.2026. Tappolaskuri laskee sieluja, eikä eliitillä ole niitä enempää kuin muilla.
- **Bossien kymmenen valmista erikoisasua** (hautausurakoitsija, rautakäsi, korppi jne.): käyttäjä korvasi ne 27.12.2026 vihollisen omalla ulkonäöllä ja komeammalla asulla.
- **Salainen testitila** (huijausvalikko kesken pelin): hylättiin 27.12.2026, koska testaaja ohjaa peliä jo suoraan koodilla. Tilalle tuli vikaraporttinappi (kohta 82).
- **Tallin yö puoleen max HP:sta** (kohta 94): käyttäjä piti 25 HP 27.12.2026.
- **Luotettavuus vain 20 viimeisestä tehtävästä** (kohta 96): käyttäjä valitsi koko pelin 27.12.2026.
