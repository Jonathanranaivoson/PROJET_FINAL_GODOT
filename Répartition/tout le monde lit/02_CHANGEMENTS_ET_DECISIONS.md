# FOR KNIGHT — CHANGEMENTS MAJEURS ET JOURNAL DE DÉCISIONS
Version : 2.0

## 1. Tableau Avant → Après
| Élément | Ancienne version (obsolète) | Nouvelle version validée (v2.0) |
|---|---|---|
| **Lieux** | Village, Forêt, Donjon, Château fort, Château royal | Village/Fleuve, Forêt, Donjon, Salle du trône (Château) |
| **Histoire** | Roi juste, méritocratie simple, pas d'antagoniste | Légende du Sorcier, Faux Roi, Galand l'Élu, fée gardienne |
| **Héros** | Jeune homme sans passé | **Galand**, fils de boulanger, entraîné par son père blessé |
| **Instructeurs** | Fabien des bois, Lord Youssi, Harena Potter | **Frère Aubin** (Forêt), **Dame Ysandre** (Donjon), **Chambellan Aldric** (Trône) |
| **MJ1 Forêt** | Attraper des fruits au panier (vue de côté) | **Runner/Esquive vue de haut**, Haut/Bas, éviter ours/racines, atteindre la Porte ancienne |
| **MJ2 Donjon** | Vue de côté, 3 lignes verticales | **Vue de haut**, 3 rangées, Haut/Bas, flèches/pièges avec avertissement 1s |
| **MJ3 Final** | Parcours d'obstacles château fort | **Arène fixe 4 directions** contre le Sorcier + Cinématiques 1 & 2 |
| **Récompenses** | Médaille, Clé, Insigne décoratifs | **Artefact 1** (bouclier 2s), **Artefact 2** (clé), **Artefact 3** (revient à Galand) |
| **Fin** | Cérémonie simple | Roi libéré, Galand nommé Chevalier, fragment en lui (hook For Knight 2) |
| **Ton** | Humour / clin d'œil (Harena Potter) | **Conte médiéval sombre**, bascule dramatique |

## 2. Journal de décisions
| Date | Décision et motif | Décidée par |
|---|---|---|
| 15/12/2026 | Remplacement du panier de fruits par un runner/esquive top-down (plus logique pour un chevalier et conforme GDD) | Rajo |
| 15/12/2026 | Ajout du twist du Faux Roi/Sorcier et des 3 artefacts pour créer un enjeu narratif | Rajo |
| 15/12/2026 | Changement des noms des instructeurs pour coller au ton médiéval sombre | Rajo |
| 15/12/2026 | Vue de haut obligatoire pour Forêt et Donjon (contrainte TP), Arène fixe 4 directions pour le boss | Rajo |
| 15/12/2026 | Exception chrono MJ3 : arriver à 0 avec >=1 vie déclenche la Cinématique 2 (victoire), pas un échec | Rajo |
| 15/12/2026 | 3 vies pour tous les mini-jeux ; recharge Artefact 1 = 2 secondes | Équipe |

## 3. Paramètres à mettre en `@export` dans Godot (pour équilibrage)
- Durée MJ1 (Forêt) : *valeur par défaut 30s (à ajuster à l'export)*
- Durée MJ2 (Donjon) : *valeur par défaut 30s (à ajuster)*
- Durée MJ3 (Arène) : *valeur par défaut 45s (à ajuster)*
- Temps de recharge Artefact 1 : `2.0` secondes
- Vies : `3` pour chaque mini-jeu