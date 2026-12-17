# CONTRAT TECHNIQUE (À respecter par tous)

## 1. Technique de base
- Moteur : **Godot 4+**
- Langage : **GDScript**
- Résolution : **640 × 360** (pixel art)
- Langue : **Français**

## 2. Contrôles définitifs
- **Déplacement / Esquive** : Flèches directionnelles + ZQSD.
- **Interaction / Valider dialogue** : E ou Entrée.
- **MJ3** : 4 directions (Haut, Bas, Gauche, Droite).

## 3. Arborescence Godot recommandée
- `res://scenes/` : `Main.tscn`, `Intro.tscn`, `MJ1_Foret.tscn`, `MJ2_Donjon.tscn`, `MJ3_Trone.tscn`, `Epilogue.tscn`.
- `res://scripts/` : scripts GDScript.
- `res://assets/sprites/`, `res://assets/ui/`, `res://assets/audio/`.
- `res://dialogues/dialogues.json`.

## 4. Identifiants de dialogues (sans accents ni espaces)
`intro_pere`, `fee_buisson`, `annonce_royale`, `instructeur_aubin`, `instructeur_ysandre`, `chambellan_aldric`, `twist_sorcier`, `epilogue_roi`.

## 5. Drapeaux (Flags) exacts
- `intro_faite`
- `mj1_reussi`
- `artefact_1`
- `mj2_reussi`
- `artefact_2`
- `mj3_termine`
- `artefact_3`
- `twist_decouvert`
- `chevalier_nomme`

## 6. Variables `@export` obligatoires
- `duree_mj1: float` (défaut 30.0)
- `duree_mj2: float` (défaut 30.0)
- `duree_mj3: float` (défaut 45.0)
- `recharge_artefact_1: float` (défaut 2.0)
- `vies_max: int` (défaut 3)

## 7. Règles impératives
- Sauvegarde auto après chaque `mjX_reussi`.
- MJ3 : si `vies == 0` -> relancer l'arène SANS la cinématique 1. Si `temps == 0` et `vies > 0` -> lancer la cinématique 2.