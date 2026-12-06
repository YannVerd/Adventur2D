# Adventur2D

Action-aventure en vue de dessus façon Zelda, en rogue-lite : des runs courts dans un donjon, et des compétences gagnées qui restent acquises d'un run à l'autre. Projet d'apprentissage de Godot 4 et GDScript.

## Lancer le projet

1. Installer [Godot 4](https://godotengine.org/download) (version standard, pas .NET).
2. Dans le gestionnaire de projets, cliquer sur « Importer » et choisir `project.godot`.
3. Appuyer sur F5 : le héros (un chevalier) se déplace avec ZQSD, les flèches ou le stick gauche d'une manette, dans une première salle de donjon plus grande que l'écran. La caméra le suit et s'arrête aux bords de la salle ; murs et trous bloquent le passage. Espace, J ou le bouton X de la manette donne un coup d'épée dans la direction regardée : trois coups cassent une caisse. Trois gobelins attendent dans les coins : ils poursuivent le héros quand il s'approche, le blessent au contact (5 points de vie, une seconde d'invincibilité après chaque coup) et meurent après trois coups d'épée. À 0 point de vie, la salle redémarre.

## Organisation

| Dossier | Contenu |
| --- | --- |
| `scenes/` | Scènes Godot (`.tscn`) : `main` (scène principale), `player` (héros), `rooms/` (les salles du donjon), `props/` (objets du décor, comme la caisse), `enemies/` (les monstres) |
| `scripts/` | Scripts GDScript (`.gd`), dont `components/` (briques réutilisables comme `Hitbox` et `Hurtbox`) |
| `assets/` | Graphismes et sons (voir `CREDITS.md`), dont le TileSet du donjon dans `assets/tilesets/` |

Résolution interne de 320×180 pixels, agrandie par un facteur entier pour garder le pixel art net.

## Combat : Hitbox et Hurtbox

Deux composants `Area2D` séparent « ce qui frappe » de « ce qui encaisse » :

- `Hitbox` (l'épée) : sur la couche physique 2 `attaques_heros`, elle ne surveille rien.
- `Hurtbox` (la caisse, les monstres, le héros) : sur aucune couche, elle surveille les couches d'attaque adverses et émet le signal `hurt` quand une Hitbox y entre. Son réglage `invincibility_time` lui fait ignorer les coups pendant un moment après en avoir reçu un.

| Qui | Hitbox (frappe) sur la couche | Hurtbox (encaisse) surveille |
| --- | --- | --- |
| Héros | 2 `attaques_heros` (l'épée) | 3 `attaques_ennemis` |
| Gobelin | 3 `attaques_ennemis` (son corps) | 2 `attaques_heros` |
| Caisse | aucune | 2 `attaques_heros` |

Couches physiques nommées dans Projet > Paramètres du projet > Noms de calques > Physique 2D : 1 `monde`, 2 `attaques_heros`, 3 `attaques_ennemis`. Dans l'Inspecteur, la couche 3 correspond à la valeur 4 dans le fichier `.tscn` (chaque couche est un bit : 1, 2, 4, 8…).
