# Le hook du Croupier (une seule fois)

Le clic sur un NPC est géré par le code du jeu (`autoload/quests.gd`,
fonction `talk`). Pour que le Croupier ouvre la table :

## Option 1 — fichier prêt

Copier `projet/quests.gd` du mod par-dessus le `autoload/quests.gd` de ton
projet. C'est la version du jeu au 3 déc. + les 4 lignes du hook, rien d'autre.

## Option 2 — 4 lignes à la main

Dans `autoload/quests.gd`, fonction `func talk(ui: UIRoot, npc: Npc)`, coller
juste après la ligne `var name := npc.display_name` :

```gdscript
	if name == "Croupier":
		SlashCommands._open_casino()
		ui.dialog.finish()
		return
```

Sans ce hook, le Croupier existe et discute mais n'ouvre pas la fenêtre
(aucun plantage). `/casino` reste disponible si ton `slash_commands.gd`
contient le hook commandé.
