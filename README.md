# One Last Bounty

Vuoropohjainen taktiikkapeli villissä lännessä. Ohjaat yksinäistä pyssymiestä,
otat kaupungista tehtäviä ja taistelet kentillä, joilla suojat ja rakennukset
voi ampua tai räjäyttää hajalle.

Peli on kehityksessä, mutta pelattavissa.

![Dynamiitti hajottaa karjatilan](kuvat/rajahdys.png)

![Talon kulma on romahtanut ja palaa](kuvat/romahdus.png)

## Kokeile peliä

Lataa uusin zip-paketti [Releases-sivulta](https://github.com/OnniTorppa/one-last-bounty/releases/latest)
ja pura se (Windows).

## Ominaisuudet

- Tuhoutuva ja romahtava vokseliympäristö
- Satunnaisesti luodut kentät
- Hahmonkehitys, vammat, varusteet ja kauppa
- Suomen- ja englanninkielinen käyttöliittymä

## Tekijä ja työtapa

Suunnittelin pelin säännöt, taistelun, hahmonkehityksen ja talouden sekä
tasapainotin ne. Kehitys on tekoälyavusteista (Claude Code): päätin
ominaisuuksista ja työjärjestyksestä, testasin versioita ja annoin
korjauspyynnöt. Koodin kirjoitti pääosin tekoäly.

## Tekniikka

Godot 4.8 ja GDScript. Pelin sääntöjä ja kenttiä tarkistetaan automaattisilla testeillä.

## Lisenssi

Peliä saa ladata, pelata, muokata ja jakaa ilmaiseksi ei-kaupallisesti. Pelin
myyminen ja muu kaupallinen käyttö on kielletty. Tarkat ehdot ovat tiedostossa
[LICENSE.md](LICENSE.md) (PolyForm Noncommercial 1.0.0).

Peli käyttää Godot-moottoria, jolla on oma MIT-lisenssinsä. Se ja moottorin
kirjastojen lisenssit ovat pelipaketin tiedostossa `GODOT-LISENSSI.txt`.
