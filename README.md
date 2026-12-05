# Adventur2D

Action-aventure en vue de dessus façon Zelda, en rogue-lite : des runs courts dans un donjon, et des compétences gagnées qui restent acquises d'un run à l'autre. Projet d'apprentissage de Godot 4 et GDScript.

## Lancer le projet

1. Installer [Godot 4](https://godotengine.org/download) (version standard, pas .NET).
2. Dans le gestionnaire de projets, cliquer sur « Importer » et choisir `project.godot`.
3. Appuyer sur F5 : le héros (un chevalier) se déplace avec ZQSD, les flèches ou le stick gauche d'une manette, dans une première salle de donjon plus grande que l'écran. La caméra le suit et s'arrête aux bords de la salle ; murs et trous bloquent le passage.

## Organisation

| Dossier | Contenu |
| --- | --- |
| `scenes/` | Scènes Godot (`.tscn`) : `main` (scène principale), `player` (héros), `rooms/` (les salles du donjon) |
| `scripts/` | Scripts GDScript (`.gd`) |
| `assets/` | Graphismes et sons (voir `CREDITS.md`), dont le TileSet du donjon dans `assets/tilesets/` |

Résolution interne de 320×180 pixels, agrandie par un facteur entier pour garder le pixel art net.
