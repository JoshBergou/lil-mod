# Modding Ragnarok New Dimensions

*Guide pour les joueurs qui veulent changer ou ajouter au jeu · 3 déc. 2026
(transcription Markdown du PDF original)*

## Qu'est-ce qu'un mod

Un mod est un dossier, ou un fichier `.zip` / `.pck`, que le jeu charge à
chaque démarrage, avant toute donnée de jeu. Ses fichiers remplacent les
fichiers du jeu ou s'y ajoutent : un mod peut donc retoucher des monstres,
réapprovisionner des boutiques, ajouter des spawns et des objets, ou changer
des modèles et textures.

La plupart des mods n'exigent aucun outil : quelques petits fichiers texte
(JSON) dans un dossier suffisent. Seuls les nouveaux graphismes ou le nouveau
code exigent un pack Godot (voir *Remplacer des fichiers entiers et livrer de
l'art*).

Les mods ne touchent jamais les fichiers installés du jeu. Désactiver un mod,
ou le supprimer, remet le jeu exactement en état.

## Installer des mods

Mettre un mod dans le dossier `mods` du jeu, ou l'ajouter depuis
*Settings → Mods*, puis redémarrer le jeu.

*Settings → Mods* liste chaque mod avec son état et propose :

- **Add mod from folder…** et **Add mod file…** copient un mod dans le dossier
  `mods` pour toi.
- Un interrupteur par mod l'active ou le désactive. Le choix est gardé dans un
  fichier `disabled.txt` du dossier `mods`.
- Un bouton ouvre le dossier `mods`, un autre redémarre le jeu pour appliquer.

**Les mods se chargent par ordre de nom**, et le dernier gagne quand deux mods
modifient la même chose. Commence les noms par un nombre pour contrôler
l'ordre : `0100_better_shops` se charge avant `0200_hard_porings`.

| Système | Dossier mods |
|---|---|
| Mac | `~/Library/Application Support/Godot/app_userdata/RO Remake (working title)/mods/` |
| Windows | `%APPDATA%\Godot\app_userdata\RO Remake (working title)\mods\` |

## Ton premier mod, pas à pas

Ce mod renomme Poring et augmente ses HP. Environ cinq minutes.

1. Dans le dossier `mods`, crée un dossier `0100_mega_poring`.
2. Dedans, crée un dossier `data`, puis dedans un dossier `db`.
3. Dans `data/db`, crée un fichier texte `monsters.merge.json` contenant :

   ```json
   {"PORING": {"name": "Mega Poring", "hp": 500}}
   ```

4. Optionnel : ajoute un `patch.json` dans `0100_mega_poring` pour décrire le
   mod (affiché dans *Settings → Mods*) :

   ```json
   {"name": "Mega Poring", "version": "1", "description": "Porings are tougher.", "enabled": true}
   ```

5. Lance le jeu. La fenêtre du patcher au démarrage liste le mod comme chargé.
6. Va dans une plaine de Prontera et vérifie que les Porings s'appellent
   Mega Poring.

Le dossier fini :

```
0100_mega_poring/
  patch.json
  data/
    db/
      monsters.merge.json
```

Les chemins dans un mod copient ceux du jeu : `data/db/monsters.merge.json`
modifie le `data/db/monsters.json` du jeu.

## Fichiers merge

Un fichier nommé `<table>.merge.json` ne change que les entrées que tu y
écris ; tout le reste de la table reste celui du jeu. Préfère les fichiers
merge : ils survivent aux mises à jour du jeu et plusieurs mods peuvent
modifier la même table.

| Tu écris | Effet |
|---|---|
| Une nouvelle clé | Elle est ajoutée à la table |
| Une clé existante avec un objet (`{...}`) | Fusionnée champ par champ, à toute profondeur : les champs omis sont conservés |
| Une clé mise à `null` | Cette entrée ou ce champ est supprimé |
| Une liste (`[...]`) | **Remplace** l'ancienne liste entière ; ce n'est pas un ajout |
| Toute autre valeur (nombre, texte, true/false) | Remplace l'ancienne valeur |

Exemple — change deux stats de Poring et vide sa liste de drops, en laissant
ses autres champs intacts :

```json
{"PORING": {"hp": 500, "stats": {"luk": 60}, "drops": []}}
```

Un fichier **sans** `.merge` dans son nom (`data/shops.json`) remplace
entièrement le fichier du jeu. Ne l'utilise que pour réécrire toute la table.

## Recettes

Chaque recette est un fichier dans ton dossier de mod, au chemin indiqué. Les
noms de monstres, objets et boutiques sont les ids internes du jeu (`PORING`,
`Red_Potion`) ; regarde-les dans les tables du jeu (voir *Référence*).

### Changer un monstre — `data/db/monsters.merge.json`

```json
{"POPORING": {"hp": 2000, "base_exp": 400, "job_exp": 300}}
```

### Changer ce que vend une boutique — `data/shops.merge.json`

La liste `items` remplace toute la liste de la boutique : écris chaque article
qu'elle doit conserver.

```json
{"prt_tool": {"items": ["Red_Potion", "Orange_Potion", "White_Potion", "Wing_Of_Fly", "Wing_Of_Butterfly"]}}
```

### Ajouter des monstres à une carte — `data/extra_spawns.merge.json`

Ces spawns s'ajoutent à ceux de la carte. `n` = nombre ; `x`/`y` à 0 signifie
n'importe où, sinon `x`,`y` est le centre et `xs`,`ys` le rayon autour :

```json
{"prt_fild01": [
  {"mob": "POPORING", "n": 20, "x": 0, "y": 0, "xs": 0, "ys": 0},
  {"mob": "DROPS", "n": 5, "x": 150, "y": 150, "xs": 10, "ys": 10}
]}
```

Une carte déjà listée dans `extra_spawns.json` voit sa liste **remplacée** :
inclue aussi les entrées du jeu pour cette carte.

### Ajouter un objet — `data/custom_items.merge.json`

La clé (`My_Cool_Sword`) est l'id de l'objet ; `num` doit être un nombre qu'
aucun objet n'utilise (commence à 2000001 pour rester loin des objets du jeu) :

```json
{"My_Cool_Sword": {
  "num": 2000001, "name": "Cool Sword", "type": "weapon", "subtype": "1hSword",
  "locations": ["Right_Hand"], "atk": 120, "weight": 800, "price": 5000, "slots": 2,
  "weapon_level": 3, "equip_level": 40, "refineable": true,
  "jobs": ["Swordman", "Knight", "Crusader"],
  "desc": "A sword from my mod."}}
```

Pour le rendre obtenable : ajoute-le aux `items` d'une boutique ou aux `drops`
d'un monstre.

### Ajouter un monstre — `data/custom_monsters.merge.json`

Copie l'entrée complète d'un monstre similaire depuis
`data/db/monsters.json`, donne-lui une nouvelle clé et un nouveau `num`,
modifie ce que tu veux, et mets `look_as` sur le monstre dont il emprunte
l'apparence :

```json
{"KING_PORING": {
  "num": 2000101, "name": "King Poring", "look_as": "PORING",
  "level": 30, "hp": 8000, "base_exp": 900, "job_exp": 700,
  "atk": [80, 120], "def": 10, "mdef": 10,
  "stats": {"str": 20, "agi": 20, "vit": 30, "int": 10, "dex": 40, "luk": 40},
  "size": "Large", "race": "Plant", "element": "Water", "element_level": 1,
  "walk_speed": 300, "attack_delay": 1872, "attack_motion": 672, "class": "Normal",
  "modes": [], "ai": "2",
  "drops": [{"item": "Jellopy", "rate": 10000}, {"item": "My_Cool_Sword", "rate": 100}]}}
```

Puis spawn-le avec une entrée `extra_spawns` (`"mob": "KING_PORING"`). Le
`rate` de drop est sur 10 000 : 100 = 1 % de chances.

## Remplacer des fichiers entiers et livrer de l'art

N'importe quel fichier d'un dossier de mod remplace le fichier du jeu au même
chemin. Ça marche d'emblée pour les tables JSON et le texte brut. Pour les
modèles, textures, sons, scènes ou **scripts**, que Godot doit importer
d'abord, construis un pack (`.pck`).

**Fichiers loose (sans outil) :**

- `data/shops.json` dans ton mod remplace toute la table des boutiques.
- `data/lighting/prontera.tres` remplace l'éclairage de Prontera.

**Packs (exige le projet du jeu et Godot 4.7) :**

1. Mets tes fichiers nouveaux ou modifiés dans le projet aux chemins que le
   jeu utilise, par ex. `game/assets/monsters/my_monster/` et
   `game/data/visuals/monsters/`.
2. Ouvre Godot une fois sur le projet pour qu'il les importe.
3. Lance l'outil de pack depuis le dossier du projet, en nommant le pack et
   les chemins qu'il doit contenir :

   ```
   tools/make_patch.sh 0300_my_monster assets/monsters/my_monster data/visuals/monsters
   ```

4. Il écrit `patches/0300_my_monster.pck`. Copie ce fichier dans le dossier
   `mods`.

Un `.zip` fonctionne comme un `.pck` : il est monté tel quel, ses fichiers
doivent donc être à la racine du zip (`data/...`, pas `my_mod/data/...`), et
les `*.merge.json` dans un zip ou pck ne sont **pas** fusionnés. Partage un
mod à fichiers merge sous forme de dossier (zippé pour l'envoi, dézippé dans
le dossier mods).

L'image d'inventaire d'un nouvel objet vient de `icon` dans son entrée. Le
plus simple est d'emprunter celle d'un autre objet : `"icon": "Sword"`. Pour
une image à toi, mets un PNG dans `assets/icons/<name>.png` **dans un pack**
(un PNG loose n'est pas importé, le jeu ne peut pas le charger) et mets
`"icon": "<name>"`. Sans `icon`, le jeu en montre une générique.

## Référence : les tables qui acceptent les merge

Ces tables acceptent un `*.merge.json` au même chemin. Tout autre fichier du
jeu ne peut être que remplacé entier. Pour connaître les champs d'une entrée,
ouvre la table du jeu et copie une entrée.

| Chemin | Contenu | Clé |
|---|---|---|
| `data/db/monsters.json` | Tous les monstres : stats, élément, race, IA, drops | Id monstre (`PORING`) |
| `data/db/items.json` | Tous les objets : type, poids, prix, ATK/DEF, slots, jobs | Id objet (`Red_Potion`) |
| `data/db/item_info.json` | Descriptions d'objets affichées en jeu | Id objet |
| `data/db/card_names.json` | Préfixes et suffixes de cartes | Numéro de carte (27000) |
| `data/db/skills.json` | Compétences : niveaux, coût SP, cible, armes | Id skill (`SM_BASH`) |
| `data/db/skill_trees.json` | Arbre de compétences et prérequis par job | Job (`Swordman`) |
| `data/db/jobs.json` | Jobs : croissance HP/SP, limite de poids, vitesse d'attaque par arme | Job |
| `data/db/tables.json` | Points de stats par niveau, modificateurs d'élément/taille, taux de refine | Nom de table |
| `data/custom_items.json` | Nouveaux objets du jeu (costumes, gear cosmique) ; tes nouveaux objets vont ici | Id objet |
| `data/custom_monsters.json` | Nouveaux monstres du jeu ; tes nouveaux monstres vont ici | Id monstre |
| `data/shops.json` | Boutiques NPC : articles et prix | Id boutique (`prt_tool`) |
| `data/extra_spawns.json` | Spawns ajoutés à ceux de chaque carte | Id carte (`prt_fild01`) |
| `data/cosmos_shop.json` | Marchandises et prix en jetons du Cosmos Shop | Une liste d'onglets (remplacée entière) |
| `data/item_fixes.json` | Corrections de noms et données d'objets, dans son objet `items` | Id objet |
| `data/item_icons.json` | Icônes pour les objets sans icône, dans son objet `items` | Id objet |
| `data/mod_npcs.json` | NPC ajoutés par les mods portés (boutiques, services) | liste `npcs` (voir *Limites*) |
| `data/grading.json` | Probabilités et coûts d'amélioration de grade | Nom de réglage (`grades`, `steps`) |
| `data/skill_fx.json` | Quel effet montre chaque compétence | Id skill |
| `data/world_density.json` | Combien d'arbres et buissons conservés par carte | Réglage (`tree_keep`) ; valeurs par carte sous `maps` |

Les ids de cartes sont ceux de RO (`prontera`, `prt_fild08`, `pay_dun00`) ;
`/where` dans le chat montre ta carte, la minimap aussi.

## Tester et corriger

Après avoir modifié un mod, **redémarre le jeu** : les mods ne sont lus qu'au
démarrage.

- **A-t-il chargé ?** La fenêtre du patcher au démarrage liste chaque mod
  chargé, ignoré ou en échec. Le même rapport est sauvé dans `patch_log.txt`,
  à côté du dossier `mods`.
- **Est-il activé ?** *Settings → Mods* montre l'état de chaque mod. Un mod
  est ignoré si son nom est dans `disabled.txt` ou si son `patch.json` dit
  `"enabled": false`.
- **Le jeu lui-même va-t-il bien ?** Désactive tous les mods dans
  *Settings → Mods* et redémarre pour comparer. (En lançant le jeu depuis son
  projet, `-- --no-patches` fait pareil.)
- **Tester un mod sans l'installer** (jeu lancé depuis le projet) : ajoute
  `-- --patch-dir=/chemin/du/dossier`, et chaque mod de ce dossier se charge
  comme s'il était dans `mods`.

| Ce que tu vois | Cause probable |
|---|---|
| « is not a JSON object » dans le log | Une faute de frappe dans le JSON (virgule ou guillemet manquant, virgule finale). Colle-le dans un vérificateur JSON. |
| Le mod charge mais rien ne change | Mauvais chemin ou nom : ce doit être `data/db/monsters.merge.json`, pas `monsters.json.merge` ni `data/monsters.merge.json`. |
| Un id de monstre ou d'objet ne fait rien | Les ids sont sensibles à la casse et utilisent l'orthographe du jeu (`PORING`, `Red_Potion`). Copie-les depuis les tables du jeu. |
| Une boutique a perdu la plupart de ses articles | Les listes se remplacent entières : écris chaque article à conserver. |
| Un autre mod annule le tien | Il se charge après. Donne au tien un nombre plus élevé (`0900_...`) pour charger en dernier. |
| Le fichier merge d'un pack est ignoré | Les fichiers merge ne marchent que dans un mod dossier, pas dans un `.zip` ni `.pck`. |

## Limites actuelles, et conseils de partage

Ce que les mods ne savent pas encore faire proprement :

- **Ajouter des NPC.** `data/mod_npcs.json` garde ses NPC dans une seule
  liste, et un merge remplace les listes entières. Un mod qui ajoute un NPC
  doit donc livrer le fichier entier avec son NPC en plus, et deux mods de ce
  genre s'écrasent mutuellement.
- **Ajouter à une liste.** Les articles de boutique, les extra spawns d'une
  carte et les drops d'un monstre sont des listes : deux mods ne peuvent pas
  chacun ajouter une entrée à la même liste.
- **Nouveaux dialogues ou quêtes.** Il n'y a pas encore de format de script
  pour les mods ; changer le comportement d'un NPC signifie remplacer des
  scripts du jeu dans un pack, ce qu'une mise à jour du jeu peut casser.

**Conseils de partage :**

- Préfère les fichiers merge aux remplacements de fichiers entiers : ils
  survivent aux mises à jour des tables du jeu.
- Donne au mod un `patch.json` avec nom, version et description d'une ligne :
  les joueurs les voient dans *Settings → Mods*.
- Garde tes ids à toi : utilise des `num` à partir de 2000001 et un préfixe
  sur les nouveaux ids (`MYMOD_KING_PORING`) pour que les mods ne se
  collisionnent pas.
- Partage les mods dossier zippés ; les joueurs les dézippent dans le dossier
  `mods` (ou passent par *Add mod from folder…*).
- Ne partage que ton propre travail : ne repackage pas l'art ou les fichiers
  du jeu.
