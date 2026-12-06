# Adventur2D

Action-aventure en vue de dessus façon Zelda, en rogue-lite : des runs courts dans un donjon, et des compétences gagnées qui restent acquises d'un run à l'autre. Projet d'apprentissage de Godot 4 et GDScript.

## Lancer le projet

1. Installer [Godot 4](https://godotengine.org/download) (version standard, pas .NET).
2. Dans le gestionnaire de projets, cliquer sur « Importer » et choisir `project.godot`.
3. Appuyer sur F5 : le héros (un chevalier) se déplace avec ZQSD, les flèches ou le stick gauche d'une manette, dans une première salle de donjon plus grande que l'écran. La caméra le suit et s'arrête aux bords de la salle ; murs et trous bloquent le passage. Espace, J ou le bouton X de la manette donne un coup d'épée dans la direction regardée : trois coups cassent une caisse. Des gobelins attendent dans les coins : ils poursuivent le héros quand il s'approche, le blessent au contact (5 points de vie, une seconde d'invincibilité après chaque coup) et meurent après trois coups d'épée. Une arche au nord et un passage à l'est mènent à deux autres salles ; les monstres tués et les caisses cassées le restent quand on revient. Chaque run commence au village : le marchand (s'approcher, puis E ou le bouton Y de la manette) vend trois compétences contre des éclats, et l'arche du nord mène au donjon. La porte au sud de la première salle ramène au village : cela termine le run (donjon remis à neuf, héros soigné, éclats gardés). Les gobelins lâchent 1 ou 2 éclats en mourant, les caisses parfois un ; on les ramasse en passant dessus. À 0 point de vie, l'écran Game Over ramène au village : le donjon est remis à neuf, mais les éclats et les compétences restent (jusqu'à la fermeture du jeu pour l'instant : la sauvegarde arrive à l'étape 9).

## Organisation

| Dossier | Contenu |
| --- | --- |
| `scenes/` | Scènes Godot (`.tscn`) : `main` (scène principale), `player` (héros), `rooms/` (le village et les salles du donjon), `props/` (la caisse, la porte, l'éclat), `enemies/` (les monstres), `npc/` (le marchand), `ui/` (HUD, boutique, Game Over, fondu) |
| `resources/` | Données sans code : `competences/` contient une ressource `Competence` (`.tres`) par compétence en vente |
| `scripts/` | Scripts GDScript (`.gd`), dont `components/` (briques réutilisables comme `Hitbox` et `Hurtbox`), `autoload/` (`GameState`, l'état du run, les éclats et les compétences) et `competences/` (la classe `Competence`) |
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

## Salles, portes et GameState

La scène principale (`main.tscn`) contient le héros, le HUD, le fondu (`Transition`) et le Game Over, mais aucune salle : `main.gd` instancie la salle du moment. Quand le héros entre dans une `Porte`, la salle émet `door_entered`, l'écran passe au noir, la salle est détruite, la suivante est instanciée et le héros apparaît devant la porte d'arrivée.

Une salle détruite oublie tout. C'est le rôle de `GameState`, un autoload (Projet > Paramètres du projet > Globales) qui vit du lancement à la fermeture du jeu : il retient la salle en cours, la porte d'arrivée, et les objets du groupe `remembered` (gobelins, caisses) qui ont disparu. Le Game Over appelle `GameState.new_run()` avant de relancer.

| Salle | Taille (cases) | Sorties |
| --- | --- | --- |
| `village` | 20 × 12 | `PorteDonjon` (arche) vers `room_01` ; y revenir termine le run |
| `room_01` | 30 × 17 | `PorteNord` (arche) vers `room_02`, `PorteEst` vers `room_03`, `PorteSud` vers le village |
| `room_02` | 20 × 14 | `PorteSud` vers `room_01` |
| `room_03` | 24 × 15 | `PorteOuest` vers `room_01` |

Pour ajouter une salle :

1. Dupliquer une salle existante (clic droit sur `room_03.tscn` > Dupliquer), puis repeindre `Sol` et `Murs` en laissant une ouverture de 2 cases dans un mur.
2. Y glisser `scenes/props/porte.tscn` au milieu de l'ouverture, en enfant direct de la racine. Dans l'Inspecteur : `Wall` (le mur où elle est), `Target Room` (la salle d'en face) et `Target Door` (le nom de la porte d'arrivée là-bas).
3. Faire de même dans l'autre salle, pour pouvoir revenir.
4. Monstres et caisses se posent en enfants directs de la racine de la salle : c'est là que `room.gd` les cherche pour `GameState`.

## Le héros : une machine à états

`player.gd` range le comportement du héros en états : `MOVE` (marcher), `ATTACK` (coup d'épée), `CHARGE` (attaque chargée), `ROLL` (roulade), `KNOCKBACK` (repoussé) et `DEAD`. Chaque état a sa fonction, appelée à chaque image physique par un `match` dans `_physics_process()`. On change d'état uniquement par `_change_state()`, qui appelle `_exit_state()` (ranger l'ancien) puis `_enter_state()` (préparer le nouveau).

| État | On y entre quand… | On en sort quand… |
| --- | --- | --- |
| `MOVE` | rien d'autre ne se passe | on frappe, on roule, on est touché |
| `ATTACK` | Attaque est pressée, ou on relâche une charge complète | l'animation `attaque` se termine |
| `CHARGE` | Attaque est encore enfoncée à la fin d'un coup (compétence « Attaque chargée ») | on relâche : coup chargé (3 fois les dégâts, épée 1,6 fois plus grande) si la charge a duré 0,6 s |
| `ROLL` | Roulade est pressée (compétence « Roulade ») | 0,28 s plus tard ; la Hurtbox ne surveille rien pendant ce temps |
| `KNOCKBACK` | un monstre nous touche | le recul est épuisé |
| `DEAD` | les PV tombent à 0 | jamais : le Game Over relance la scène |

## Butin et compétences

- `Eclat` (`scenes/props/eclat.tscn`) : une `Area2D` qui ajoute sa valeur à `GameState.eclats` quand le héros la touche. `Eclat.lacher(salle, position, nombre)` les fait jaillir ; le gobelin et la caisse l'appellent en mourant ou en se cassant.
- `Competence` (`scripts/competences/competence.gd`) : une `Resource` maison (identifiant, nom, description, prix, icône). Les trois compétences sont dans `resources/competences/` et se modifient dans l'Inspecteur.
- Le marchand (`scenes/npc/marchand.tscn`) liste dans l'Inspecteur les compétences qu'il vend et ouvre la boutique (`scenes/ui/boutique.tscn`), qui met le jeu en pause.
- `GameState.buy()` vérifie le prix, retire les éclats et émet `competences_changed` ; le héros s'y branche pour appliquer un cœur acheté tout de suite.

| Compétence | Prix | Effet |
| --- | --- | --- |
| Cœur supplémentaire | 6 éclats | +1 cœur |
| Roulade | 10 éclats | Maj, K ou B (manette) : roulade rapide, intouchable |
| Attaque chargée | 15 éclats | garder Attaque enfoncée après un coup, puis relâcher |

Contrôles ajoutés à cette étape : `roll` (Maj, K, bouton B) et `interact` (E, bouton Y).
