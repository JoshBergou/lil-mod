# Casino de Prontera (lil_ro_casino)

Portage du casino web « Casino de Prontera » dans le jeu Godot, en mod.
Aucun serveur requis : l'argent est le zeny local du personnage
(`PlayerData.pay()` pour la mise, `PlayerData.earn()` pour le gain).

## Contenu (v1)

| Jeu | État |
|---|---|
| **Sept ou rien** (dés) | ✅ jouable — règles strictement identiques au client web (vérifié par énumération des 36 lancers) |
| Roulette, Machines à sous, Blackjack, Poker, Hippodrome | hub « bientôt » — l'architecture est prête, chaque jeu suivra le même chemin |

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
  (classe `GameWindow`, donc draggable, mémorisée, fermeture ×).
- Si le chemin `res://autoload/` du jeu diffère, la commande `/casino`
  répond simplement « table introuvable » : rien ne casse.

## Règles du Sept ou rien (identiques au web)

Mise fixe au choix : 1k / 5k / 10k / 50k / 100k. Deux dés à six faces.
- Moins de 7 : gagne x2 (x3 si double) — 15/36
- Sept exact : gagne x5 — 6/36
- Plus de 7 : gagne x2 (x3 si double) — 15/36

## Portage des autres jeux

Chaque jeu web suit le même schéma : un module JS autonome → un panneau dans
`casino_window.gd` (build + handler), l'argent reste `pay()/earn()`. Les
modules `roulette.js`, `slots.js`, `blackjack.js`, `poker.js`, `hippodrome.js`
portent leur logique de résolution ; l'audio/art web (canvas, voix) se
remplace par les effets du jeu (balloons, sons `sound.gd`).
