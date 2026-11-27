# Démonstration de bout en bout (≈ 5 min)

## Préparation
1. Terminal 1 — backend : `cd backend` puis `node server.js` (avec `OWM_KEY` définie).
2. Vérifier : `http://localhost:3000/soap?wsdl` affiche le WSDL, `http://localhost:3000/favoris` du JSON.
3. Terminal 2 — Flutter : `cd flutter_app` puis `flutter run -d chrome` (ou émulateur Android).

## Scénario
1. **Recherche** — onglet *Recherche*, saisir « Tunis » : météo actuelle, humidité / vent / pression, prévisions 5 jours.
   → *Montrer le terminal : l'app appelle `GET /meteo/Tunis`, le serveur appelle OpenWeatherMap.*
2. **Service SOAP** — sur la même page, la carte colorée affiche le message de confort et la température en °F.
   → *Ces valeurs viennent de `celsiusEnFahrenheit` et `indiceConfort` (POST /soap).*
3. **Ajouter un favori** — cliquer sur l'étoile : « Tunis ajoutée aux favoris » (POST /favoris).
4. **Lire** — onglet *Favoris* : la liste s'affiche (GET /favoris). Taper sur une ville pour ouvrir son détail.
5. **Modifier** — icône crayon, renommer une ville (PUT /favoris/{id}).
6. **Supprimer** — icône corbeille (DELETE /favoris/{id}).
7. **Erreur** — rechercher « azertyxyz » : message « Ville introuvable » (404 géré).

## Montrer les livrables SOA
- `docs/openapi.yaml` : coller dans https://editor.swagger.io pour afficher la documentation REST.
- `docs/ConversionMeteo.wsdl` : l'ouvrir dans SoapUI (New SOAP Project).
- **Postman** : *Run collection* → tous les tests passent (REST + SOAP).
- **SoapUI** : exécuter le TestSuite → assertions vertes.
- Terminal : `node tests/smoke-test.js` → récapitulatif « N réussis, 0 échoués ».
