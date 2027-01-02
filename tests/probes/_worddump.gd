extends SceneTree
## Dumps every notice string the game can show, as key<TAB>arabic<TAB>english, so the text can be
## checked against the code that is supposed to make it true.
func _initialize() -> void:
	var hud = load('res://src/Hud.gd').new()
	var w: Dictionary = hud.words()
	var keys := w.keys()
	keys.sort()
	for k in keys:
		var pair: Array = w[k]
		var ar: String = String(pair[0]).replace('\n', ' ')
		var en: String = String(pair[1]).replace('\n', ' ') if pair.size() > 1 else ''
		print('%s\t%s\t%s' % [k, ar, en])
	print('== total ', keys.size())
	quit(0)
