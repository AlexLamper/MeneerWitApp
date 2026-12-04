# Publiceren — Google Play (Android)

Alles wat je nodig hebt voor de Play Store-inzending. Sinds versie 1.1.0 toont de
app na elk spel een advertentie (Google AdMob) en kun je die voor eenmalig €1,99
uitzetten (in-app aankoop `remove_ads`).

## App-gegevens

- **App-naam:** Meneer Wit
- **Package / applicationId:** `com.meneerwit.app` (permanent — kan na de eerste upload niet meer wijzigen)
- **Categorie:** Spellen → Bordspellen (of "Woordspellen")
- **Prijs:** Gratis
- **Bevat advertenties:** Ja
- **In-app aankopen:** Ja — "Zonder advertenties", € 1,99, eenmalig (niet-verbruiksartikel)
  - Product-ID (Play én App Store): `remove_ads`

## Listing (Nederlands)

**Korte beschrijving (max 80 tekens):**
> Het gratis Nederlandse Undercover / Mister White woordspel. Speel offline!

**Volledige beschrijving:**
> Meneer Wit is de gratis Nederlandse versie van het populaire party-spel
> **Undercover / Mister White**. Een spel van misleiding en deductie dat je met
> 3 tot 10 spelers op één telefoon speelt (pass-and-play).
>
> Iedereen krijgt in het geheim een woord — behalve Mister White, die niets krijgt.
> Geef om de beurt een hint, ontmasker de indringers en stem wie eruit moet. Maar pas op:
> de Undercover heeft een lijkend woord en Mister White kan alsnog winnen door het
> geheime woord te raden!
>
> ✦ Advertenties uitzetten kan met een eenmalige in-app aankoop
> 👥 3 tot 10 spelers
> 🧠 1600+ Nederlandse woorden in 24 categorieën
> 🎭 Instelbaar aantal Undercovers en Mister Whites
> 🏆 Lokale ranglijst (alleen op dit apparaat, alleen met toestemming)
> 🌙 Licht & donker thema
> 📴 Speelbaar zonder account — ook offline
>
> Perfect voor feestjes, op reis of een avondje met vrienden!

**Trefwoorden / tags:** undercover, mister white, mr white, woordspel, party game,
gezelschapsspel, Nederlands, wie is de mol.

## App Store (Apple) — regels uit review (dec 2026)

- **Ondertitel / naam / trefwoorden:** géén prijsverwijzingen ("gratis", "free",
  "€"). Guideline 2.3.7. Ondertitel: `Undercover & Mister White spel`.
- **Screenshots:** géén prijs- of "gratis"-teksten (Guideline 2.3.14). De
  startpagina toont daarom "Speelt offline" i.p.v. "Gratis te spelen".
- **Ranglijst:** staat alleen lokaal op het apparaat. Vóór het eerste spel
  vraagt de app toestemming om namen/scores te bewaren; aan/uit-schakelaar op
  het ranglijstscherm (Guideline 5.1.2).

## Data Safety (Gegevensveiligheid-formulier)

De app zelf verzamelt niets, maar de Google Mobile Ads SDK (AdMob) wel:

- Verzamelt of deelt de app gebruikersdata? **Ja** (via de advertentie-SDK).
- **Apparaat- of andere ID's** (advertentie-ID): verzameld én gedeeld — doel:
  advertenties of marketing, analyse, fraudepreventie.
- **Locatie bij benadering** (afgeleid van IP-adres): verzameld — doel: advertenties.
- **App-activiteit / app-interacties**: verzameld — doel: advertenties, analyse.
- **Diagnostiek / crashlogs** (van de SDK): verzameld — doel: analyse.
- Data wordt versleuteld verzonden: **Ja**. Gebruikers kunnen verwijdering aanvragen: via Google.
- Aankopen gaan via Google Play Billing; de app ontvangt geen betaalgegevens.
- (Spelersnamen en scores blijven uitsluitend lokaal op het apparaat in `shared_preferences`.)

App Store (App Privacy): "Data Used to Track You": Device ID, Advertising Data;
"Data Linked to You": geen; "Data Not Linked to You": Coarse Location, Product
Interaction, Advertising Data, Crash Data. De app vraagt om ATT-toestemming
(`NSUserTrackingUsageDescription` staat in `Info.plist`).

## Content rating

PEGI-vragenlijst: party-/woordspel, geen geweld, gokken of aanstootgevende content.

## Privacybeleid

Gehost op **https://www.meneerwit.com/privacy** (zie de website-repo
`app/privacy/page.tsx`). Het beschrijft advertenties (AdMob/AdSense), de
toestemmingsmelding en de aankoop "zonder advertenties".

## AdMob

- `app-ads.txt` staat op https://www.meneerwit.com/app-ads.txt (wordt gegenereerd
  uit de omgevingsvariabele `ADMOB_PUBLISHER_ID` van de website).
- Zet in Play Console / App Store Connect de **website** van de ontwikkelaar op
  `https://www.meneerwit.com`, anders kan AdMob `app-ads.txt` niet vinden.
- Advertentie-ID's: `lib/monetization/ad_config.dart` (ad units),
  `AndroidManifest.xml` en `ios/Runner/Info.plist` (app-ID's).

## Screenshots

Maak minimaal 2 telefoon-screenshots (Play vereist het). Aanrader: startscherm,
kaart-onthulling, stemscherm en winscherm.
