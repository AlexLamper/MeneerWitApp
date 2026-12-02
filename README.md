# Meneer Wit

De gratis Nederlandse versie van **Undercover / Mister White** — nu als mobiele app.

Meneer Wit is een party-spel van misleiding en deductie dat je lokaal (pass-and-play)
op één telefoon speelt met 3 tot 10 spelers. Geen account nodig en gratis te spelen:
na elk spel komt een korte advertentie, die je eenmalig voor €1,99 kunt uitzetten. Dit is de native Flutter-app, gebaseerd op
[www.meneerwit.com](https://www.meneerwit.com).

## Spelregels

Er zijn drie rollen:

- **Burger** — krijgt het geheime woord en moet de indringers vinden.
- **Undercover** — krijgt een woord dat lijkt op dat van de Burgers en moet onopgemerkt blijven.
- **Mister White** — krijgt geen woord en moet het geheime woord raden door goed te luisteren.

Elke ronde geeft iedereen om de beurt één hint over zijn woord. Daarna stemt de groep
wie eruit moet. Wie wint?

- **Burgers** winnen als alle Undercovers én Mister Whites zijn uitgeschakeld.
- **Infiltranten** winnen zodra er nog maar één Burger over is.
- **Mister White** wint direct als hij na ontmaskering het woord van de Burgers raadt.

## Functies

- 1600+ Nederlandse woordparen, verdeeld over 24 categorieën
- Instelbaar aantal Undercovers en Mister Whites
- Optionele hint voor Mister White (toont de categorie)
- Eigen woorden gebruiken
- Lokale ranglijst met scores per speler
- Licht / donker / systeem thema
- Geen account nodig, speelbaar zonder internet
- Advertentie na elk spel (AdMob, met AVG-toestemmingsmelding) — eenmalig €1,99 om uit te zetten

## Tech

- **Flutter** (Dart) — Android & iOS
- `provider` voor state management
- `shared_preferences` voor de ranglijst en instellingen
- `confetti` voor het winscherm
- `google_mobile_ads` voor de advertentie na elk spel (+ UMP-toestemming)
- `in_app_purchase` voor "zonder advertenties" (product `remove_ads`)

## Advertenties & aankopen

Alles zit in `lib/monetization/`:

- `ad_config.dart` — AdMob ad unit ID's. Zolang een productie-ID leeg is, toont
  een release-build géén advertenties (debug-builds gebruiken Google's testadvertenties).
- `monetization.dart` — toestemming (UMP + iOS ATT), het laden/tonen van de
  interstitial na een spel, en de aankoop/herstel van `remove_ads`.

De advertentie verschijnt wanneer spelers na "Einde spel" op *Opnieuw spelen* of
*Terug naar start* tikken. Google bepaalt wanneer de advertentie weggeklikt kan worden
(bij video-advertenties na ca. 5 seconden).

## Aan de slag

```bash
flutter pub get
flutter run
```

### Tests

```bash
flutter test
```

### Release

Elke push naar `main` bouwt automatisch:

- **iOS** → TestFlight (`.github/workflows/ios-release.yml`)
- **Android** → Google Play, productietrack (`.github/workflows/android-release.yml`).
  Vereist de secrets `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`,
  `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` en `PLAY_SERVICE_ACCOUNT_JSON`.

Handmatig:

```bash
flutter build appbundle --release
```

De woordenlijst staat in `assets/words.json`. De spel-logica zit in
`lib/game/game_controller.dart` en de schermen in `lib/screens/`.

## Credits

Gemaakt door **Alex Lamper**. Gebaseerd op het originele webspel
[meneerwit.com](https://www.meneerwit.com). Lettertype: Geist (OFL).
