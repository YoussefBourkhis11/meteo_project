# Description

flutter_app est une application mobile de météo en temps réel écrite en Flutter. Elle ne contacte jamais directement l'API météo externe. Elle passe par le backend, qui expose une API REST pour la météo et les favoris, et un service SOAP pour les conversions et l'indice de confort. Le seul package ajouté est http.

## Fonctionnalités

Onglet <Recherche>

- Recherche manuelle d'une ville, par le bouton loupe ou la touche Entrée du clavier.
- Météo actuelle : ville et pays, température en °C, description et icône.
- Données détaillées : humidité (%), vent (km/h) et pression (hPa).
- Prévisions sur 5 jours : date, icône, description et température.
- Bouton étoile pour ajouter la ville aux favoris.
- Le résultat de la recherche est conservé quand on change d'onglet.

Onglet <Favoris>

- Lire : la liste des villes favorites s'affiche, et un geste de tirer vers le bas la rafraîchit.
- Créer : le bouton + ouvre une boîte de dialogue pour saisir une ville.
- Modifier : l'icône crayon permet de renommer une ville.
- Supprimer : l'icône corbeille retire la ville de la liste.
- Un appui sur une ville ouvre une page de détail avec sa météo complète.

### capture d'écran

interface d'un application

![ecran de recherche](<interface 1.png>)

![ecran de recherche](<interface 2.png>)

![ecran de favoris](<interface 3.png>)

![ajouter une ville](<interface 4.png>)

![modifier la ville](<interface 5.png>)