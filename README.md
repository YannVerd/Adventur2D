# Adventur2D

Action-aventure en vue de dessus façon Zelda, en rogue-lite : des runs courts dans un donjon, et des compétences gagnées qui restent acquises d'un run à l'autre. Projet d'apprentissage de Godot 4 et GDScript.

## Lancer le projet

1. Installer [Godot 4](https://godotengine.org/download) (version standard, pas .NET).
2. Dans le gestionnaire de projets, cliquer sur « Importer » et choisir `project.godot`.
3. Appuyer sur F5 : le héros (un chevalier) se déplace avec ZQSD, les flèches ou le stick gauche d'une manette, dans une première salle de donjon plus grande que l'écran. La caméra le suit et s'arrête aux bords de la salle ; murs et trous bloquent le passage. Espace, J ou le bouton X de la manette donne un coup d'épée dans la direction regardée : trois coups cassent une caisse. Des gobelins attendent dans les coins : ils poursuivent le héros quand il s'approche, le blessent au contact (5 points de vie, une seconde d'invincibilité après chaque coup) et meurent après trois coups d'épée. L'arche au nord mène au reste du donjon, tiré au hasard à chaque run : trois salles parmi quatre, peuplées de gobelins, d'orcs et de squelettes archers, puis la salle du démon, le boss. Le vaincre ouvre la sortie qui ramène au village. Les monstres tués et les caisses cassées le restent quand on revient dans une salle. Chaque run commence au village : le marchand (s'approcher, puis E ou le bouton Y de la manette) vend trois compétences contre des éclats, et l'arche du nord mène au donjon. La porte au sud de la première salle ramène au village : cela termine le run (donjon remis à neuf, héros soigné, éclats gardés). Les gobelins lâchent 1 ou 2 éclats en mourant, les caisses parfois un ; on les ramasse en passant dessus. À 0 point de vie, l'écran Game Over ramène au village : le donjon est remis à neuf, mais les éclats et les compétences restent (jusqu'à la fermeture du jeu pour l'instant : la sauvegarde arrive à l'étape 9).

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

Couches physiques nommées dans Projet > Paramètres du projet > Noms de calques > Physique 2D : 1 `monde`, 2 `attaques_heros`, 3 `attaques_ennemis`, 4 `trous`. Les trous du sol ont leur collision sur la couche 4 (calque physique 1 du TileSet) : le héros et les monstres surveillent les couches 1 et 4 (masque 9) et ne les traversent pas, alors que les flèches et boules de feu, qui ne surveillent que la couche 1, passent par-dessus. Dans l'Inspecteur, la couche 3 correspond à la valeur 4 dans le fichier `.tscn` (chaque couche est un bit : 1, 2, 4, 8…).

## Salles, portes et GameState

La scène principale (`main.tscn`) contient le héros, le HUD, le fondu (`Transition`) et le Game Over, mais aucune salle : `main.gd` instancie la salle du moment. Quand le héros entre dans une `Porte`, la salle émet `door_entered`, l'écran passe au noir, la salle est détruite, la suivante est instanciée et le héros apparaît devant la porte d'arrivée.

Une salle détruite oublie tout. C'est le rôle de `GameState`, un autoload (Projet > Paramètres du projet > Globales) qui vit du lancement à la fermeture du jeu : il retient la salle en cours, la porte d'arrivée, et les objets du groupe `remembered` (gobelins, caisses) qui ont disparu. Le Game Over appelle `GameState.new_run()` avant de relancer.

## Le donjon d'un run

Le donjon change à chaque run. `GameState.new_run()` (au lancement, après un Game Over, au retour au village) tire un nouvel ordre de salles et une nouvelle « graine » :

```
village -> room_01 (entrée, fixe) -> 3 salles tirées parmi 4 -> salle_boss
```

On monte toujours vers le nord : chaque salle du donjon s'entre par sa `PorteSud` et se quitte par sa `PorteNord`. Ces portes ne connaissent pas leur destination : leur `Destination` vaut `Salle suivante` ou `Salle précédente`, et `main.gd` demande à `GameState` quelle salle c'est pour ce run. Les portes fixes (village, sortie du boss) gardent `Destination : Salle choisie` avec `Target Room` et `Target Door`.

| Salle | Taille (cases) | Rôle |
| --- | --- | --- |
| `village` | 20 × 12 | `PorteDonjon` (arche) vers `room_01` ; y revenir termine le run |
| `room_01` | 30 × 17 | entrée fixe : `PorteSud` vers le village, `PorteNord` vers la salle suivante |
| `room_02` | 20 × 14 | tirage |
| `room_03` | 24 × 15 | tirage |
| `room_04` | 22 × 14 | tirage : quatre blocs de trous |
| `room_05` | 28 × 15 | tirage : longue salle coupée par une rangée de trous |
| `salle_boss` | 24 × 16 | le démon ; la sortie nord, fermée, s'ouvre à sa mort et ramène au village |

Pour ajouter une salle au tirage :

1. Dupliquer une salle du tirage (clic droit sur `room_04.tscn` > Dupliquer, puis renommer la racine), et repeindre `Sol` et `Murs` en gardant une ouverture de 2 cases au sud et une au nord.
2. Garder ses deux portes `PorteSud` (`Wall : Bas`, `Destination : Salle précédente`) et `PorteNord` (`Wall : Haut`, `Destination : Salle suivante`) au milieu des ouvertures.
3. Ajouter le chemin de la scène à `ROOM_POOL` dans `scripts/autoload/game_state.gd`.
4. Monstres, points d'apparition et caisses se posent en enfants directs de la racine de la salle : c'est là que `room.gd` les cherche.

## Les monstres

Tous les monstres héritent de la classe `Ennemi` (`scripts/enemies/ennemi.gd`) : points de vie, recul, flash, mort et éclats y sont écrits une fois. Chaque monstre ne décrit que sa façon de bouger, en réécrivant `_get_movement()`.

| Monstre | Scène | Comportement |
| --- | --- | --- |
| Gobelin | `gobelin.tscn` | fonce sur le héros, 3 PV |
| Orc | `orc.tscn` | scène héritée du gobelin (même script, autre sprite) : plus lent, 6 PV, recule moins, lâche plus d'éclats |
| Squelette | `squelette.tscn` | garde ses distances et tire des flèches (`fleche.tscn`) après avoir visé (il rougit) ; 2 PV |
| Démon (boss) | `demon.tscn` | poursuit, rougit, charge en ligne droite, souffle ; sous la moitié de ses 24 PV il accélère et lance un cercle de boules de feu (`boule_de_feu.tscn`) après chaque charge |

Flèches et boules de feu sont des `Projectile` : une `Hitbox` qui avance seule et disparaît sur un mur ou sur le héros.

Dans les salles du tirage, les monstres ne sont pas posés directement : on pose des points d'apparition (`Apparition`, un `Marker2D` avec le script `scripts/enemies/apparition.gd`) avec une liste de monstres possibles et une chance d'apparaître. À chaque run, la salle remplace chaque point par un monstre tiré au hasard. Le tirage dépend de la graine du run (`GameState.rng_for()`) : pendant un même run, revenir dans une salle redonne les mêmes monstres.

La barre de vie du boss (en bas de l'écran) et le numéro de salle (« Salle 2/5 », en haut à droite) sont dans le HUD ; `main.gd` les met à jour à chaque changement de salle.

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

- `Eclat` (`scenes/props/eclat.tscn`) : une `Area2D` qui ajoute sa valeur à `GameState.eclats` quand le héros la touche. `Eclat.lacher(salle, position, nombre)` les fait jaillir ; les monstres et la caisse l'appellent en mourant ou en se cassant.
- `Competence` (`scripts/competences/competence.gd`) : une `Resource` maison (identifiant, nom, description, prix, icône). Les trois compétences sont dans `resources/competences/` et se modifient dans l'Inspecteur.
- Le marchand (`scenes/npc/marchand.tscn`) liste dans l'Inspecteur les compétences qu'il vend et ouvre la boutique (`scenes/ui/boutique.tscn`), qui met le jeu en pause.
- `GameState.buy()` vérifie le prix, retire les éclats et émet `competences_changed` ; le héros s'y branche pour appliquer un cœur acheté tout de suite.

| Compétence | Prix | Effet |
| --- | --- | --- |
| Cœur supplémentaire | 6 éclats | +1 cœur |
| Roulade | 10 éclats | Maj, K ou B (manette) : roulade rapide, intouchable |
| Attaque chargée | 15 éclats | garder Attaque enfoncée après un coup, puis relâcher |

Contrôles ajoutés à cette étape : `roll` (Maj, K, bouton B) et `interact` (E, bouton Y).
