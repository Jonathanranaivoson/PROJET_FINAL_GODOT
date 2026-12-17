# For Knight — v2.0 (base de jeu : tâche 05_02 Programmation)

Jeu d'exploration Godot 4.3 (GDScript), équipe **Dev'devy**. Construit à partir du projet de départ du prof, en respectant le contrat technique v2.0 (fichier 07).

## Ouvrir et lancer
1. Godot 4.3 ou plus récent → Importer → `project.godot`.
2. F5 : l'écran titre (`Main.tscn`) se lance.

## Commandes
- Flèches ou ZQSD (touches physiques) : se déplacer / changer de voie
- E ou Entrée : interagir, avancer dans un dialogue
- Échap : retour au titre

## Parcours
Titre → Intro (village Heart) → MJ1 Forêt → MJ2 Donjon → MJ3 Salle du trône → Épilogue → Fin.
L'étape en cours est déduite des drapeaux ; la sauvegarde ne stocke que les drapeaux, donc « Continuer » reprend au bon endroit. Sauvegarde automatique après chaque `mjX_reussi`.

## Structure (contrat v2.0)
- `scenes/` : Main, Intro, MJ1_Foret, MJ2_Donjon, MJ3_Trone, Epilogue
- `scripts/` : game_state, transition, dialogue, sons (autoloads), minijeu (classe de base), mj1/mj2/mj3, etc.
- `dialogues/dialogues.json` : tous les dialogues
- `assets/{sprites,ui,audio}/` : à remplir (Youssi)

## Variables `@export` (réglage par Harena)
`duree_mj1` 30 · `duree_mj2` 30 · `duree_mj3` 45 · `recharge_artefact_1` 2.0 · `vies_max` 3
Autres : `invulnerabilite` (MJ3, 0.8 s), `longueur_parcours`, `avertissement` (1 s), `vitesse_fleche`, `part_du_temps`.

## Dialogues (IDs du contrat)
`intro_pere`, `fee_buisson`, `annonce_royale`, `instructeur_aubin`, `instructeur_ysandre`, `chambellan_aldric`, `twist_sorcier`, `epilogue_roi`.
Ajouts internes : `instructeur_aubin_fin`, `instructeur_ysandre_fin`, `twist_sorcier_fin`.
Effets possibles : `pose_drapeau`, `donne_objet`, `sauvegarde`.

## Drapeaux
Contrat : `intro_faite`, `mj1_reussi`, `artefact_1`, `mj2_reussi`, `artefact_2`, `mj3_termine`, `artefact_3`, `twist_decouvert`, `chevalier_nomme`.
Internes (hors contrat) : `cine1_vue` (la cinématique 1 n'est pas rejouée après un échec dans l'arène), `pere_vu`, `fee_vue`.

## Règles MJ3
`vies == 0` → l'arène recommence sans la cinématique 1. `temps == 0` et `vies > 0` → cinématique 2 (victoire).

## État actuel (provisoire)
- Visuels dessinés en code (placeholders) : à remplacer par les assets de Youssi.
- Textes de dialogue provisoires (≈52 lignes) : à réécrire par Rajo (le brief demande ≈60 minimum).
- Audio : hook `Sons` ; déposer `res://assets/audio/<nom>.ogg|wav|mp3`, un fichier absent est ignoré.
- Équilibrage (durées, bouclier Artefact 1 assez fort) : à ajuster par Harena.
- Testé par bots et tests headless ; pas encore de test humain.
