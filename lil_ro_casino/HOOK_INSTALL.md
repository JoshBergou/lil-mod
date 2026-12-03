# Brancher `/casino` côté jeu (méthode pack, recommandée par la doc officielle)

## Le Croupier NPC (Prontera 156,176)

Le mod ajoute le NPC **Croupier** à Prontera 156,176 (liste complète des 45
NPC de mod dans `data/mod_npcs.merge.json`, pour cohabiter avec les mods
starter et runes). Pour qu'un clic sur le Croupier ouvre la table :

### Option 1 — fichier prêt (le plus simple)

Copier `projet/quests.gd` du mod **par-dessus** le `autoload/quests.gd` de ton
projet (c'est la version du jeu au 3 déc. + les 4 lignes du hook, rien d'autre).
Si tu as modifié ton `quests.gd` après le 3 déc., utilise plutôt l'option 2.

### Option 2 — 4 lignes à la main

Dans `autoload/quests.gd`, fonction `func talk(ui: UIRoot, npc: Npc)`, coller
juste après la ligne `var name := npc.display_name` :

```gdscript
	if name == "Croupier":
		SlashCommands._open_casino()
		ui.dialog.finish()
		return
```

(Le test se fait sur le nom affiché du NPC, donc il marche quelle que soit la
clé interne. Sans le hook, le Croupier existe et discute mais n'ouvre pas la
fenêtre — aucun plantage.)

Astuce de la doc officielle : préfixe les dossiers de mod pour maîtriser
l'ordre (`0100_lil_ro_starter`, `0200_lil_ro_runes`, `0300_lil_ro_casino`) —
le dernier chargé gagne, et celui-ci embarque la liste complète des NPC.

La doc « Modding Ragnarok New Dimensions » est claire : les dossiers de mod
loose ne sont garantis que pour les tables JSON ; **les scripts doivent passer
par un pack `.pck`** (ou être ajoutés directement au projet). Voici les deux
routes, de la plus simple à la plus « mod ».

## Route A — test rapide du mod (2 min, sans outils)

Ré-installer la dernière version du mod (`lil_ro_casino/` dans `user://mods/`),
redémarrer, taper `/casino`. Le mod v2.1.0 dépose le `slash_commands.gd`
modifié sur 7 chemins candidats ; si l'un est le bon et que la build accepte
les scripts loose, ça marche directement. Sinon → Route B.

## Route B — hook dans le projet (garantie, 10 min)

Tu possèdes le projet ro-remake : le plus fiable est d'ajouter la commande
directement dans TON `slash_commands.gd` (son vrai chemin, visible dans Godot).

### 1. Ouvrir `slash_commands.gd` du projet

Dans le `match` des commandes (avec les autres `"/..."`), ajouter :

```gdscript
		"casino":
			_open_casino()
			return
```

### 2. Ajouter la fonction (fin de la classe)

```gdscript
## La table du casino (mod lil_ro_casino) : une seule instance, ouverte ou remise au premier plan.
static func _open_casino() -> void:
	var scr: Script = load("res://autoload/casino_window.gd")
	if scr == null or not scr.can_instantiate():
		say("Casino : la table n'est pas installée (autoload/casino_window.gd introuvable).", Game.COLOR_WARN)
		return
	var ui: Node = Game.main.ui
	for n in ui.get_children():
		var s: Script = n.get_script()
		if s != null and String(s.resource_path).ends_with("casino_window.gd"):
			if n.visible:
				n.call("close")
			else:
				n.call("open")
				(n as Control).move_to_front()
			return
	var w: Control = scr.new()
	ui.add_child(w)
	w.call("open")
```

### 3. Option « projet » (si tu lances le jeu depuis Godot)

- Copier `casino_window.gd` du mod dans `<projet>/autoload/`
- Copier les PNG du mod `assets/casino/` dans `<projet>/assets/casino/`
  (le code charge les PNG en octets bruts : pas besoin d'import pour la fenêtre)
- Lancer le jeu : `/casino` fonctionne.

### 4. Option « pack » (si tu joues à la version exportée)

1. Mettre les fichiers aux chemins du jeu dans le projet
   (`autoload/casino_window.gd` + ton `slash_commands.gd` modifié déjà en place).
2. Ouvrir Godot une fois sur le projet (import).
3. Construire le pack, depuis le dossier du projet :

   ```
   tools/make_patch.sh 0300_casino_de_prontera autoload
   ```

4. Copier `patches/0300_casino_de_prontera.pck` dans le dossier `mods`,
   garder le mod dossier `lil_ro_casino/` à côté (tables + PNG + README),
   redémarrer.

## Ordre de chargement des mods (doc officielle)

Les mods se chargent par ordre alphabétique et le dernier gagne. Pour être
maître de l'ordre, préfixe les dossiers : `0100_lil_ro_starter`,
`0200_lil_ro_runes`, `0300_lil_ro_casino`. Attention (doc, « Limits ») : les
mods qui ajoutent des NPC s'écrasent mutuellement — avec les 3 mods installés,
seuls les NPC du mod chargé en dernier apparaissent. Dis-moi si tu veux que je
concatène les listes d'NPC dans un seul mod.
