# L'Éveil des Runes (lil_ro_runes)

Mini-DLC données uniquement, aucun art à fournir. Une boucle de jeu complète :

**Farmer → Forger → S'équiper → Aller plus loin.**

## Contenu

| Élément | Détail |
|---|---|
| **Rune Shard** | Nouvelle monnaie (fragment runique), droppée par 6 monstres |
| **Champs des Runes** | `prt_fild08` devient une zone élite : ~38 monstres lvl 17-52 (Archers Squelettes, Momies, Gargouilles, Minorous). Les Fabres d'origine sont conservés |
| **Forge de Runes** | PNJ à Prontera (146, 232) — échange des fragments contre l'équipement (recettes type `refine`) |
| **Marchand de Runes** | PNJ à Prontera (150, 226) — vend Tonics, Elixirs et fragments contre des zeny (raccourci, plus cher) |
| **Équipement** | Rune Blade (170 atk, lvl 75), Rune Plate (def 14, lvl 70), Rune Mantle (lvl 65), Rune Ring (lvl 65) — tous raffinables, toutes classes |
| **Consommables** | Rune Tonic (soigne 500-800 HP), Rune Elixir (ASPD +30 % pendant 30 min, comme une Potion d'Éveil) |

### Économie

- Drop de fragments : 30-40 % par kill sur les 6 monstres farmables (partout dans le monde) → la zone élite sert à farmer vite et dangereux.
- À la forge : Blade = 60 fragments + 10 000 zeny, Plate = 45 + 8 000, Mantle = 30 + 6 000, Ring = 20 + 5 000.
- Au marchand : fragments 250 zeny (achat rapide), Tonics 1 200, Elixirs 4 000.
- Les fragments se revendent aussi (prix 100) — les zeny comptent autant que le farm.

### Tableau de bord

| Fichier | Fusionné dans |
|---|---|
| `data/db/items.merge.json` | `data/db/items.json` |
| `data/db/item_info.merge.json` | `data/db/item_info.json` |
| `data/db/monsters.merge.json` | `data/db/monsters.json` (clé `drops` seulement, autres stats intactes) |
| `data/exchanges.merge.json` | `data/exchanges.json` (nouvelle entrée `prontera|Forge de Runes`) |
| `data/mod_npcs.merge.json` | `data/mod_npcs.json` (liste `npcs` re-déclarée : les 41 d'origine + 2 — si le jeu ajoute des NPCs, mettre à jour ici) |
| `data/extra_spawns.merge.json` | `data/extra_spawns.json` (`prontera` et `prt_fild08` re-déclarés avec leurs spawns d'origine + les nôtres) |

## Installer

Copier `lil_ro_runes/` dans `user://mods/` (ou *Settings > Mods > Add*), redémarrer.
Le même dossier peut cohabiter avec `lil_ro_starter` (nums d'items disjoints :
910010-910016 ici, 910001-910002 dans le starter).

## Notes techniques

- Nums d'items 910010-910016 : plage réservée aux mods, sans collision.
- Icônes et sprites réutilisés d'items existants via le champ `icon` — aucune ressource à ajouter.
- Le Rune Elixir réutilise le statut `SC_ASPDPOTION1` (Potion d'Éveil) : prouvé, aucun statut custom.
- La Forge est enregistrée comme PNJ d'échange (`exchanges.json`, clé `prontera|Forge de Runes`,
  nom du PNJ identique) : le jeu route le dialogue par `map|nom`. Si jamais elle restait muette
  chez toi, tout reste achetable au Marchand de Runes — et il suffit de retirer
  `mod_npcs.merge.json` puis `exchanges.merge.json` du mod pour revenir à la version boutique seule.
