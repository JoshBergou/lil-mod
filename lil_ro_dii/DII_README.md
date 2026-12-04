# Dynamic Item Info — port Godot (mod `lil_ro_dii`)

Portage du mod web « Dynamic Item Info » vers ton Ragnarok Godot.
**v1.3.0** — le look DII complet : fenêtre d'objet enrichie, inventaire amélioré, les **7 palettes
de skins DII** (Jour/Minuit) dans Settings et l'inventaire, et les **cadres de fenêtres en
dégradé** — panneau ombré et barre de titre éclairée à la place du cadre plat d'origine
(v1.0.1 : corrige le conflit de nom interne qui empêchait la fenêtre d'objet de compiler).

1. **Fenêtre d'objet** (clic droit sur un objet)
   - l'icône dans un cadre de la couleur du grade (D vert, C bleu, B violet, A or)
   - la statistique principale en grand : ATK (arme), DEF (armure), HP soignés (consommable), bonus de refine inclus
   - des pastilles : `+refine`, grade, type / niveau d'arme, slots, niveau requis, poids, « Equipped » si porté
   - la description qui défile, avec les cartes composées et les options aléatoires (comme avant)
   - les illustrations de cartes et les boîtes d'emplacement, inchangées

2. **Inventaire** (Alt+E)
   - une **recherche** par nom
   - un **sélecteur de skin** (menu déroulant « Window skin » à droite de la recherche)
   - un **tri** : ordre du jeu → par type → par nom (le bouton fait défiler)
   - une **vue liste** compacte (icône + nom + quantité) en plus de la grille
   - une **barre de poids** colorée au-dessus de « Weight / Zeny »
   - tout le reste est intact : onglets Item/Equip/Etc, glisser-déposer, double-clic, ammunition, hotbar

## Les cadres « DII » (nouveau en v1.3.0)

Toutes les fenêtres du jeu (celles d'origine comme celles du mod) adoptent un habillage inspiré du
mod web au lieu du cadre plat :

- **Barre de titre en dégradé** (éclairée en haut, foncée en bas) avec son liseré doré
- **Panneau en dégradé discret** avec un **reflet** sur le bord et une **ombre douce** autour
- Les couleurs suivent **le skin choisi** (d'origine ou DII), le curseur de teinte (Accent) et
  l'opacité — tout change instantanément

## Les skins DII (v1.1.0, étendu en v1.2.0)

Deux endroits au choix :

1. **Échap > Settings > Interface > « Window skin »** : la liste affiche maintenant **tous** les
   skins — les 8 d'origine **plus les 14 palettes DII** (7 villes × Jour/Minuit) : Prontera Royal,
   Payon Sakura, Geffen Arcane, Juno Emeraude, Morocc Braise, Lutie Boreal, Niflheim Spectral.
2. **Inventaire (Alt+E)** : le menu déroulant à droite de la recherche liste les mêmes 22 skins.

- Le changement est **immédiat** sur toutes les fenêtres ouvertes, et **sauvegardé automatiquement**
  (comme un réglage du jeu).
- Pour revenir en arrière : choisis ton skin habituel (par ex. Celestial) dans le même menu.

## Installation (2 étapes)

1. **Remplace l'ancien dossier** `lil_ro_dii/` dans le dossier mods du jeu (ou supprime-le d'abord) :
   `%APPDATA%\Godot\app_userdata\RO Remake (working title)\mods\`
2. Redémarre le jeu. C'est tout — **aucun fichier du projet à modifier**, tout passe par le mod.

Vérification : `%APPDATA%\Godot\app_userdata\RO Remake (working title)\patch_log.txt`
doit lister « Dynamic Item Info » avec 10 fichiers remplacés.
Puis en jeu : Alt+E (barre de poids + boutons Sort/List), clic droit sur une arme (grand ATK, pastilles).

## Désinstallation (sécurité)

Supprime le dossier `lil_ro_dii` dans `mods` et redémarre : le jeu retrouve ses fenêtres d'origine.
Le mod ne touche à **rien** dans ton projet Godot (contrairement à l'ancienne méthode quests.gd).

## Fichiers remplacés

| Fichier dans le mod | Rôle |
|---|---|
| `scripts/ui/item_info_window.gd` | la fenêtre d'objet, look DII |
| `scripts/ui/inventory_window.gd` | l'inventaire avec sa barre d'outils et le sélecteur de skin |
| `scripts/ui/settings_window.gd` | Settings > Interface : la liste « Window skin » liste tous les skins |
| `scripts/ui/ui_theme.gd` | le thème : 14 palettes DII + le chrome dégradé des fenêtres |
| `scripts/ui/game_window.gd` | la base de toutes les fenêtres : applique le chrome dégradé (2 lignes changent) |

Les fichiers `.uid` qui les accompagnent sont les identifiants Godot d'origine, inchangés.
Dans `settings_window.gd`, une seule ligne change par rapport au jeu : la liste de skins est
lue depuis le thème (donc automatiquement à jour si un mod ajoute des palettes).

## Ce qui n'est pas dans cette version

- **`jobs.json`, `refine.json`** (données du mod web) : ton jeu a déjà ses propres tables de refine et
  son système de jobs — rien à porter.
- **Les scripts serveur `.txt`** (rAthena) : ton jeu Godot n'a pas de serveur rAthena, ils ne servent pas ici.

## En cas de pépin

Si Godot affiche une erreur au lancement ou que l'inventaire ne s'ouvre plus : supprime le dossier
`lil_ro_dii` de `mods`, redémarre (tout rentre dans l'ordre), et envoie le **texte exact de l'erreur**
(+ numéro de ligne) pour correction.
