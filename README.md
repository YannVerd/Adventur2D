# Adventur2D

Action-aventure en vue de dessus façon Zelda, en rogue-lite : des runs courts dans un donjon, et des compétences gagnées qui restent acquises d'un run à l'autre. Projet d'apprentissage de Godot 4 et GDScript.

## Lancer le projet

1. Installer [Godot 4](https://godotengine.org/download) (version standard, pas .NET).
2. Dans le gestionnaire de projets, cliquer sur « Importer » et choisir `project.godot`.
3. Appuyer sur F5 : le héros (un chevalier) se déplace avec ZQSD, les flèches ou le stick gauche d'une manette, dans une première salle de donjon plus grande que l'écran. La caméra le suit et s'arrête aux bords de la salle ; murs et trous bloquent le passage. Espace, J ou le bouton X de la manette donne un coup d'épée dans la direction regardée : trois coups cassent une caisse.

## Organisation

| Dossier | Contenu |
| --- | --- |
| `scenes/` | Scènes Godot (`.tscn`) : `main` (scène principale), `player` (héros), `rooms/` (les salles du donjon), `props/` (objets du décor, comme la caisse) |
| `scripts/` | Scripts GDScript (`.gd`), dont `components/` (briques réutilisables comme `Hitbox` et `Hurtbox`) |
| `assets/` | Graphismes et sons (voir `CREDITS.md`), dont le TileSet du donjon dans `assets/tilesets/` |

Résolution interne de 320×180 pixels, agrandie par un facteur entier pour garder le pixel art net.

## Combat : Hitbox et Hurtbox

Deux composants `Area2D` séparent « ce qui frappe » de « ce qui encaisse » :

- `Hitbox` (l'épée) : sur la couche physique 2 `attaques_heros`, elle ne surveille rien.
- `Hurtbox` (la caisse, plus tard les monstres) : sur aucune couche, elle surveille la couche 2 et émet le signal `hurt` quand une Hitbox y entre.

Couches physiques nommées dans Projet > Paramètres du projet > Noms de calques > Physique 2D : 1 `monde`, 2 `attaques_heros`, 3 `attaques_ennemis` (pour plus tard).
