# FOR KNIGHT — SPÉCIFICATIONS TECHNIQUES DES MINI-JEUX

## Règles communes

- **Vies** : 3 vies au départ pour chaque mini-jeu.
- **Chronomètre** : obligatoire, variable `@export var duree_max: float`.
- **Sauvegarde auto** : après chaque mini-jeu réussi.
- **Échec** : relance immédiate du mini-jeu (sauf MJ3 : ne relance pas la cinématique 1).

## MJ1 — La Forêt (Must)

- **Vue** : Top-down (vue de haut).
- **Contrôles** : Flèches Haut / Bas (et ZQSD Haut/Bas).
- **Mécanique** : Runner/Esquive. Le décor défile ; Galand change de voie (haut/bas) pour éviter ours, racines, arbres.
- **Objectif** : Atteindre la Porte ancienne à la fin du parcours.
- **Victoire** : Atteindre la porte. -&gt; Flag `mj1_reussi = true`, obtention `artefact_1 = true`.
- **Défaite** : 3 vies perdues ou chrono à 0 avant la porte.
- **Durée** : `@export` (défaut \~30s).
- **Instructeur** : Frère Aubin (dialogue avant l'épreuve).

## MJ2 — Le Donjon (Must)

- **Vue** : Top-down (vue de haut).
- **Contrôles** : Flèches Haut / Bas.
- **Mécanique** : 3 rangées horizontales/verticales. Pièges et flèches arrivent des parois/sol avec avertissement visuel 1s avant tir. Double projectiles possibles.
- **Artefact 1** : Si Galand est touché alors que l'Artefact 1 est prêt, il absorbe 1 tir, devient inactif 2.0s (`@export var recharge_artefact1 = 2.0`), puis se réactive. Pas d'invulnérabilité après un dégât.
- **Objectif** : Atteindre la sortie / l'autel au bout du donjon.
- **Victoire** : Atteindre la sortie -&gt; `mj2_reussi = true`, `artefact_2 = true`.
- **Défaite** : 3 vies perdues ou chrono à 0.
- **Durée** : `@export` (défaut \~30s).
- **Instructeur** : Dame Ysandre.

## MJ3 — La Salle du Trône (Should)

- **Vue** : Arène fixe 2D, déplacement 4 directions (Haut/Bas/Gauche/Droite).
- **Contrôles** : Flèches directionnelles / ZQSD.
- **Structure** :
  1. **Cinématique 1** : Arrivée de Galand, Chambellan Aldric, révélation du Sorcier. Le Sorcier touche Galand -&gt; le 3e artefact lui revient directement. (Ne se rejoue PAS en cas d'échec de l'arène).
  2. **Phase jouable** : Esquive des attaques du Sorcier dans l'arène pendant `@export var duree_max = 45.0`.
     - Si 3 vies perdues -&gt; Échec -&gt; Relance directe à la Phase jouable (pas la Cinématique 1).
     - Si le chrono atteint 0 avec &gt;= 1 vie -&gt; **RÉUSSITE de la phase** (Exception à la règle générale : le chrono à 0 n'est PAS un échec ici).
  3. **Cinématique 2** : Le Sorcier lance l'attaque dévastatrice, Galand touché mais protégé par les 3 artefacts liés. Révélation de la mise en scène, le Sorcier prend les 3 artefacts et part avec le secret.
- **Flags** : `mj3_termine = true`, `artefact_3 = true`, `twist_decouvert = true`.
- **Instructeur / PNJ** : Chambellan Aldric (présent au début).

## Flux global et Drapeaux (Flags)

- `intro_faite` : après la scène du père / fée / annonce.
- `mj1_reussi` + `artefact_1` : débloque le donjon.
- `mj2_reussi` + `artefact_2` : débloque la salle du trône.
- `mj3_termine` + `twist_decouvert` : débloque l'épilogue.
- `chevalier_nomme` : fin du jeu.