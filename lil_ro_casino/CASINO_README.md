# Casino de Prontera (lil_ro_casino)

Un seul mod : **le Croupier**, un NPC à Prontera 156,176 qui ouvre la table
du casino — 6 jeux jouables (dés, machine à sous avec cagnotte, roulette,
blackjack, poker vidéo, hippodrome). L'argent est le zeny local du personnage.

## Installation (2 manipulations)

1. Copier le dossier `lil_ro_casino/` dans le dossier `mods` du jeu
   (ou *Settings → Mods → Add mod from folder…*)
2. Copier `projet/quests.gd` du mod **par-dessus** le `autoload/quests.gd`
   de ton projet Godot (c'est ton fichier + les 4 lignes qui font ouvrir la
   table au clic sur le Croupier — sauvegarde l'original avant)

Redémarrer le jeu, aller à Prontera **156,176**, cliquer sur le **Croupier**.

## Notes

- `projet/quests.gd` est la version du jeu au 3 déc. + les 4 lignes du hook.
  Si tu as modifié ton `quests.gd` depuis, colle plutôt à la main, dans
  `func talk(ui, npc)`, après `var name := npc.display_name` :
  `if name == "Croupier": SlashCommands._open_casino()` + `ui.dialog.finish()` + `return`
- La liste des NPC de mod est remplacée en entier par un mod (limite connue
  de `data/mod_npcs.json`, voir ta doc) : ce mod embarque donc les 41 NPC
  officiels + le Croupier. Si tu utilises aussi `lil_ro_starter` ou
  `lil_ro_runes`, leurs NPC doivent être ajoutés à cette même liste.
- `/casino` marche aussi si tu as gardé le hook dans ton `slash_commands.gd`.
