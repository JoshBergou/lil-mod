# Le hook du Croupier (une seule fois)

Le clic sur un NPC est géré par le code du jeu (`autoload/quests.gd`,
fonction `talk`). Pour que le Croupier ouvre la table :

## Option 1 — fichier prêt (recommandé)

Copier `projet/quests.gd` du mod par-dessus le `autoload/quests.gd` de ton
projet. C'est la version du jeu au 3 déc. + les 9 lignes du hook, rien d'autre.

## Option 2 — 9 lignes à la main

Dans `autoload/quests.gd`, fonction `func talk(ui: UIRoot, npc: Npc)`, coller
juste après la ligne `var name := npc.display_name` :

```gdscript
	if name == "Croupier":
		var c: Script = load("res://autoload/casino_window.gd")
		if c != null and c.can_instantiate():
			var w: Control = c.new()
			ui.add_child(w)
			w.call("open")
		ui.dialog.finish()
		return
```

Les 9 lignes sont **autonomes** : elles ne dépendent ni de `slash_commands.gd`
ni d'aucun autre fichier que la fenêtre elle-même (un nouveau clic pendant que
la table est ouverte remplace l'ancienne fenêtre). Sans ce hook, le Croupier
existe et discute mais n'ouvre pas la fenêtre (aucun plantage).
