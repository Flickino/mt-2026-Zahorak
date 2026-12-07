# Spustenie STC

Potrebné: Flutter 3.47+ a Android telefón s povoleným ladením cez USB (alebo Android emulátor).

```bash
cd projekt/code/app
cp env.example .env
flutter pub get
flutter run --dart-define-from-file=.env
```

Kamera s rozpoznávaním postoja funguje len na Androide. Náhľad v prehliadači (bez kamery, so simuláciou klikov): `flutter run -d chrome --dart-define-from-file=.env`

Testy: `flutter test`
