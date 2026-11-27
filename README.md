# Application Météo — Mini-projet Flutter + SOA

Application mobile Flutter qui affiche la météo en temps réel (actuelle + 5 jours), permet de
rechercher des villes et de gérer des villes favorites (CRUD). Le volet SOA est composé d'une
**API REST** et d'un **service SOAP**.

## Architecture

```
Flutter (mobile/web)
   ├── REST  ──> GET /meteo/{ville}  ──> API externe OpenWeatherMap (appel côté serveur)
   │             /favoris (GET, POST, PUT /{id}, DELETE /{id})
   └── SOAP  ──> /soap  ConversionMeteo : celsiusEnFahrenheit(temperature)
                                          indiceConfort(temperature, humidite, vent)
```

## Contenu du dépôt

| Chemin | Contenu |
|---|---|
| `backend/server.js` | API REST + service SOAP (Node.js, aucune dépendance npm) |
| `flutter_app/` | Application Flutter |
| `docs/ConversionMeteo.wsdl` | Fichier WSDL du service SOAP |
| `docs/openapi.yaml` | Définition OpenAPI 3.0 de l'API REST |
| `tests/Meteo.postman_collection.json` | Collection Postman (REST + SOAP, avec tests) |
| `tests/ConversionMeteo-soapui-project.xml` | Projet SoapUI (4 tests avec assertions) |
| `tests/smoke-test.js` | Test automatique de bout en bout en ligne de commande |
| `DEMO.md` | Scénario de démonstration de bout en bout |

## Lancer le backend

Prérequis : Node.js >= 18 et une clé gratuite OpenWeatherMap (https://openweathermap.org/api).

```
cd backend
# PowerShell : $env:OWM_KEY="votre_cle"; node server.js
# CMD        : set OWM_KEY=votre_cle && node server.js
# Mac/Linux  : OWM_KEY=votre_cle node server.js
```
Le serveur écoute sur http://localhost:3000.
Une clé OpenWeatherMap neuve peut mettre jusqu'à 2 h pour être activée.

## Lancer l'application Flutter

```
cd flutter_app
flutter create .        # une seule fois : génère android/, ios/, web/
flutter pub get
flutter run             # ou : flutter run -d chrome
```
- Chrome / iOS / bureau : `http://localhost:3000` (automatique)
- Émulateur Android : `http://10.0.2.2:3000` (automatique)
- Téléphone réel : modifier `base` dans `lib/api_service.dart` avec l'IP du PC
- Android : ajouter `<uses-permission android:name="android.permission.INTERNET"/>` et
  `android:usesCleartextTraffic="true"` dans `android/app/src/main/AndroidManifest.xml`

## API REST (voir `docs/openapi.yaml`)

| Méthode | URL | Description | Codes |
|---|---|---|---|
| GET | `/meteo/{ville}` | Météo actuelle + prévisions 5 jours (JSON) | 200, 404, 502 |
| GET | `/favoris` | Lister les favoris | 200 |
| POST | `/favoris` | Ajouter `{"ville":"Paris"}` | 201, 400, 409 |
| PUT | `/favoris/{id}` | Modifier `{"ville":"Lyon"}` | 200, 400, 404 |
| DELETE | `/favoris/{id}` | Supprimer | 204, 404 |

## Service SOAP (voir `docs/ConversionMeteo.wsdl`)

- Endpoint : `POST http://localhost:3000/soap` — WSDL : `GET http://localhost:3000/soap?wsdl`
- `celsiusEnFahrenheit(temperature)` → `resultat` (ex. 21 → 69.8)
- `indiceConfort(temperature, humidite, vent)` → `message` (ex. « Conditions agréables »)

## Tests

- **Ligne de commande** : `node tests/smoke-test.js` (backend lancé)
- **Postman** : Import → `tests/Meteo.postman_collection.json` → Run collection
- **SoapUI** : File → Import Project → `tests/ConversionMeteo-soapui-project.xml`, backend lancé,
  puis exécuter le TestSuite. Alternative : File → New SOAP Project avec le WSDL
  `http://localhost:3000/soap?wsdl` ou `docs/ConversionMeteo.wsdl`.

## Limites connues

Les favoris sont stockés en mémoire : ils sont réinitialisés au redémarrage du serveur.
