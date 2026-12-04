# Dynamic Item Info — port Godot (mod `lil_ro_dii`)

Portage du mod web « Dynamic Item Info » vers ton Ragnarok Godot.
**v1.0.1** — deux fenêtres du jeu sont refaites dans le look DII (v1.0.1 : corrige le conflit de
nom interne qui empêchait la fenêtre d'objet de compiler et cassait toute l'interface) :

1. **Fenêtre d'objet** (clic droit sur un objet)
   - l'icône dans un cadre de la couleur du grade (D vert, C bleu, B violet, A or)
   - la statistique principale en grand : ATK (arme), DEF (armure), HP soignés (consommable), bonus de refine inclus
   - des pastilles : `+refine`, grade, type / niveau d'arme, slots, niveau requis, poids, « Equipped » si porté
   - la description qui défile, avec les cartes composées et les options aléatoires (comme avant)
   - les illustrations de cartes et les boîtes d'emplacement, inchangées

2. **Inventaire** (Alt+E)
   - une **recherche** par nom
   - un **tri** : ordre du jeu → par type → par nom (le bouton fait défiler)
   - une **vue liste** compacte (icône + nom + quantité) en plus de la grille
   - une **barre de poids** colorée au-dessus de « Weight / Zeny »
   - tout le reste est intact : onglets Item/Equip/Etc, glisser-déposer, double-clic, ammunition, hotbar

## Installation (2 étapes)

1. Copie le dossier `lil_ro_dii/` dans le dossier mods du jeu :
   `%APPDATA%\Godot\app_userdata\RO Remake (working title)\mods\`
2. Redémarre le jeu. C'est tout — **aucun fichier du projet à modifier**, tout passe par le mod.

Vérification : `%APPDATA%\Godot\app_userdata\RO Remake (working title)\patch_log.txt`
doit lister « Dynamic Item Info » avec 4 fichiers remplacés.
Puis en jeu : Alt+E (barre de poids + boutons Sort/List), clic droit sur une arme (grand ATK, pastilles).

## Désinstallation (sécurité)

Supprime le dossier `lil_ro_dii` dans `mods` et redémarre : le jeu retrouve ses fenêtres d'origine.
Le mod ne touche à **rien** dans ton projet Godot (contrairement à l'ancienne méthode quests.gd).

## Fichiers remplacés

| Fichier dans le mod | Rôle |
|---|---|
| `scripts/ui/item_info_window.gd` | la fenêtre d'objet, look DII |
| `scripts/ui/inventory_window.gd` | l'inventaire avec sa barre d'outils |

Les deux fichiers `.uid` qui les accompagnent sont les identifiants Godot d'origine, inchangés.

## Ce qui n'est pas dans cette version

- **Les 7 palettes de skins** de `skins.js` (Prontera Royal, Payon Sakura, Geffen Arcane…) : le jeu a déjà
  8 skins dans Settings > Interface. Les ajouter demanderait de remplacer aussi `ui_theme.gd` et
  `settings_window.gd` — prévu pour la v2 si celle-ci te plaît.
- **`jobs.json`, `refine.json`** (données du mod web) : ton jeu a déjà ses propres tables de refine et
  son système de jobs — rien à porter.
- **Les scripts serveur `.txt`** (rAthena) : ton jeu Godot n'a pas de serveur rAthena, ils ne servent pas ici.

## En cas de pépin

Si Godot affiche une erreur au lancement ou que l'inventaire ne s'ouvre plus : supprime le dossier
`lil_ro_dii` de `mods`, redémarre (tout rentre dans l'ordre), et envoie le **texte exact de l'erreur**
(+ numéro de ligne) pour correction.
