Carnet de bord — Youssi (Graphisme, Interface et Son)
Travail réalisé
Histoire et cohérence globale
Révision complète de l’histoire pour plus de cohérence entre le ton, les épreuves et les personnages.

Création d’un nouvel univers : royaume de Spade, village de Heart, héros Galand (fils de boulanger), père ancien chevalier blessé, fée gardienne, Faux Roi / Sorcier et système des 3 artefacts.

Choix d’un ton médiéval sombre qui bascule dans le fantastique/mystère à la fin.

Remplacement des anciens noms comiques des instructeurs par des noms cohérents : Frère Aubin, Dame Ysandre, Chambellan Aldric.

Ajout des cris de fond des autres candidats (« Argh ! », « Sauvez-moi ! », etc.) pour renforcer l’ambiance.

Recherche d’assets et création de sprites
Recherche de packs gratuits/libres sur internet (itch.io, OpenGameArt, packs CC0).

Récupération du pack de base Free-Base 4-Direction-Male-Character-Pixel-Art pour Galand.

Personnalisation de Galand dans LibreSprite : cheveux noirs, écharpe orange, tunique claire, bottes marron.

Réalisation des vues face (down), dos (up) et profil droit (right) pour le mini-jeu 1 et le donjon (le profil gauche sera obtenu par miroir dans Godot).

Export des animations en PNG séparés (64×64) et configuration dans AnimatedSprite2D avec SpriteFrames.

Recherche et sélection des 3 artefacts sur itch.io :

Étoile dorée à rubis → Artefact 1 (bouclier temporaire),

Clé ancienne → Artefact 2 (accès à la 3e épreuve),

Couronne → Artefact 3 (marque de l’Élu).

Création personnelle d’une animation de bouclier énergétique (7 frames, même palette or/clair que l’artefact 1).

Création personnelle de l’icône de vies originale : un sceau composé de 3 triangles (jaune lumineux quand actif, vert sombre quand éteint), en 4 états (vie_3, vie_2, vie_1, vie_0), pour éviter les cœurs génériques.

Recherche et récupération de tuiles/décors sombres pour la forêt (arbres morts, racines, ruines, crânes, rochers).

Cartes et scènes dans Godot
Construction de la scène MJ1 Forêt avec de vrais nœuds : Monde, Sol (TileMapLayer), Decor (TileMapLayer), Obstacle (Node2D), porte et Galand (AnimatedSprite2D).

Placement manuel des obstacles (ours, racines, arbres) sur les 3 voies au lieu d’une génération aléatoire, pour garantir qu’une voie reste toujours libre et maîtriser la difficulté.

Simplification du script mj1_foret.gd : suppression de la génération procédurale et du dessin automatique _draw(), remplacement par un code simple à base de if et de nœuds réels.

Ajout de variables @export (durée, vitesse, distance, hauteurs des voies) et d’une jauge médiévale temporaire dessinée en code (« TENIR BON ! ») en attendant une version en image.

Simplification du script de la carte du royaume (extends Lieu) : remplacement des pastilles créées par code par 4 nœuds nommés (Heart, Foret, Donjon, Trone) et gestion des états (ouvert / verrouillé / réussi) par simple changement de couleur (modulate).

Préparation de la carte d’introduction avec le père de Galand et la fée.

Interface et intégration
Préparation de l’UI : icônes de vies à 3 triangles, icônes des artefacts, boîte de dialogue sombre.

Vérification de la cohérence visuelle entre les sprites, les décors sombres et l’interface.

Suivi des exports PNG transparents, nommage des fichiers et rangement dans l’arborescence Godot.

Problèmes rencontrés et solutions
Problème	Cause	Solution
L’histoire initiale manquait de tension et de lien entre les épreuves	Concept trop linéaire, sans antagoniste ni fil rouge	Réécriture complète avec le Sorcier/Faux Roi, la fée et les 3 artefacts
Les instructeurs et certains noms ne collaient pas au ton sombre	Noms humoristiques hérités de la première version	Renommage en Frère Aubin, Dame Ysandre et Chambellan Aldric
Les sprites de Galand étaient séparés en plusieurs PNG après export LibreSprite	LibreSprite exporte frame par frame depuis le fichier .ase	Utilisation des PNG séparés dans SpriteFrames (Godot ne lit pas .ase directement) et conservation du .ase comme sauvegarde
Avertissement sur AnimatedSprite2D : aucune image affichée	Ressource SpriteFrames vide	Création de SpriteFrames et ajout des animations right, up, down
Fichiers modifiés disparus du projet	Clique accidentel sur « Discard changes » dans GitHub Desktop	Récupération des fichiers dans la Corbeille Windows + sauvegarde hors dépôt + commits réguliers
Le mini-jeu 1 se terminait immédiatement	La porte était restée à X = 0, donc distance totale négative	Déplacement de la porte au bout du chemin + sécurité dans le code si X < 500
Le décor ne défilait pas et les personnages bougeaient sur place	L’ancien script utilisait _draw() et ne déplaçait pas le nœud Monde	Remplacement par un script simple qui déplace $Monde.position.x
Code trop complexe à comprendre pour l’équipe	Scripts générés par IA avec _draw(), RNG et fonctions imbriquées	Réécriture en code simple : if, variables claires, @export, nœuds nommés
Difficulté à trouver un style cohérent	Mélange de plusieurs packs et anciennes idées	Sélection d’un thème unique : forêt morte / ruines sombres + accents dorés/cyan pour la magie
Techniques et outils utilisés
LibreSprite : retouche de sprites, recoloration, création des icônes de vie, du bouclier énergétique et des artefacts.

Recherche d’assets libres : itch.io, packs CC0, découpage manuel des tuiles.

Godot 4 — Nœuds : TileMapLayer, Node2D, Area2D, Sprite2D, AnimatedSprite2D, CollisionShape2D.

SpriteFrames : création d’animations à partir de PNG séparés.

Variables @export : réglage de la durée, de la vitesse, de la distance et des voies sans modifier le code.

Défilement par nœud Monde : Monde.position.x = 0 - distance pour faire avancer le décor.

Travail en équipe : rédaction de documents de passation (HISTOIRE_COMPLETE, CHANGEMENTS, SPECS_MINIJEUX, fiches par membre) pour aligner toute l’équipe sur la nouvelle version.

GitHub Desktop : commits réguliers et sauvegardes locales pour éviter les pertes de fichiers.