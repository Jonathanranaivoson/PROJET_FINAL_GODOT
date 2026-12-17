# FICHE TÂCHES — JONATHAN (Programmation)

## Objectif
Assurer une version jouable de bout en bout sous Godot 4 (GDScript).

## Tâches concrètes
1. **Machine à états globale** : Intro -> Forêt -> Donjon -> Salle du trône -> Épilogue.
2. **Système de sauvegarde automatique** : sauvegarder les flags (`mj1_reussi`, `artefact_1`, etc.) après chaque épreuve réussie.
3. **Chargement des dialogues** depuis JSON (identifiants du fichier 07).
4. **Intégrer les variables `@export`** pour toutes les durées et la recharge de l'Artefact 1 (2s).
5. **Coder la logique des mini-jeux** (avec Harena) :
   - MJ1 : détection de collision obstacles / porte.
   - MJ2 : 3 rangées, tirs avec warning 1s, cooldown artefact 1 (2s).
   - MJ3 : exception critique -> `if temps_ecoule <= 0 and vies > 0: lancer_cinematique_2()` ; si `vies <= 0`: relancer uniquement l'arène.
6. **Gérer les transitions et l'écran titre**.