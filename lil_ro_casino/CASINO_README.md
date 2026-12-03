# Casino de Prontera (lil_ro_casino)

Portage du casino web « Casino de Prontera » dans le jeu Godot, en mod.
Aucun serveur requis : l'argent est le zeny local du personnage
(`PlayerData.pay()` pour la mise, `PlayerData.earn()` pour le gain).

## Contenu (v2) — les 6 jeux sont jouables

| Jeu | Règles (fidèles au client web) |
|---|---|
| **Sept ou rien** (dés) | 2 dés : moins de 7 x2 (double x3), sept x5, plus de 7 x2 (double x3). Vérifié par énumération des 36 lancers. |
| **Machine à sous** | 3 rouleaux, poids 26/21/16/10/6/4, brelans 5/8/15/45/150/400, paire sur les rouleaux 1-2, couronne en 1er x3. Cagnotte : 2 % de chaque mise, remportée par 3 couronnes (mise ≥ 10k), sauvegardée dans `user://casino_jackpot.txt`. |
| **Roulette européenne** | 0-36 : plein x36, douzaine/colonne x3, simples x2. Mises multiples par jeton, Undo/Clear/Rejouer, historique des tirages. |
| **Blackjack** | Sabot 52 (recarté sous 15), naturel 3:2 (x2.5), croupier tire < 17, tirer/doubler/rester, push sur égalité. |
| **Poker vidéo** | Jacks or Better 8/6 : une distribution, garder ce qu'on veut, redistribution. Barème 800/50/25/8/6/4/3/2/1. |
| **Hippodrome** | 6 Peco Peco, cotes pari-mutuel (marge 0.92, plafond x500) recalculées à chaque course. Simple/placé/couplé/trio, animations de course. |

## Installer

Copier `lil_ro_casino/` dans `user://mods/` (ou *Settings > Mods > Add*), redémarrer.
En jeu : **`/casino`** ouvre la table (aussi listé dans `/h`). Cohabite avec
`lil_ro_starter` et `lil_ro_runes`.

## Comment ça marche

- `autoload/slash_commands.gd` — **remplace** le fichier du jeu (même contenu
  + la commande `/casino` qui ouvre la fenêtre). Basé sur la version du dépôt
  au 2026-12-03 : si le jeu évolue, comparer et ré-appliquer les 3 petits
  ajouts (case `casino` dans le `match`, fonction `_open_casino`, ligne `/h`).
- `autoload/casino_window.gd` — **nouveau fichier** : la fenêtre du casino
  (classe `GameWindow`, donc draggable, mémorisée, fermeture ×). Chaque jeu
  est un panneau construit dans `_build_*` avec ses handlers `_x_*`.
- `assets/casino/` — 18 PNG du web (chips, symboles, cadres, felt, logo),
  chargés sans import Godot via `FileAccess.get_file_as_bytes()` +
  `Image.load_png_from_buffer()` (le patcher monte les fichiers bruts).
- Si le chemin `res://autoload/` du jeu diffère, la commande `/casino`
  répond simplement « table introuvable » : rien ne casse.

## Portage (notes)

Chaque module JS web a été porté en gardant la logique de résolution exacte
(poids, barèmes, ordres de tirage) ; seule la présentation change (fenêtre
`GameWindow`, balloons et sons du jeu au lieu du canvas/voix web). Le module
`link.js` (protocole serveur @cmd) est volontairement absent : ici l'argent
est local.
