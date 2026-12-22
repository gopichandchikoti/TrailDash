class_name SaveChecks
extends RefCounted


## With no usable backup either, the player must still be able to keep progress from now on.
static func run(root: Node, check: Callable) -> void:
	for damaged: Array in [["", ".bak"], [""], [".bak"]]:
		var path := "user://test-damaged-%d.json" % Time.get_ticks_usec()
		for suffix: String in damaged:
			var file := FileAccess.open(path + suffix, FileAccess.WRITE)
			file.store_string("{broken")
			file.close()
		var scene: Node = load("res://scenes/Main.tscn").instantiate()
		scene.save = SaveRepository.new(path)
		root.add_child(scene)
		scene.audio.enabled = false
		scene.set_physics_process(false)
		check.call(not scene.save.save(), "damaged save is not overwritten silently")
		check.call(_press(scene, "save.fresh"), "a damaged save offers a new save")
		check.call(not scene.save.issue, "starting a new save clears the warning")
		scene.save.data.best_score = 42
		check.call(scene.save.save(), "progress saves again after starting a new save")
		var reopened := SaveRepository.new(path)
		reopened.load_save()
		check.call(reopened.data.best_score == 42 and not reopened.issue, "the new save survives a restart")
		check.call(clean_up(path) == damaged.size(), "damaged files are kept aside, not deleted")
		scene.free()


static func _press(scene: Node, key: String) -> bool:
	for button: Button in scene.ui.page.find_children("*", "Button", true, false):
		if button.text == scene.ui.content.text(key) and not button.text.is_empty():
			button.pressed.emit()
			return true
	return false


static func clean_up(path: String) -> int:
	var kept := 0
	for name in DirAccess.get_files_at("user://"):
		if name.begins_with(path.get_file()):
			kept += int(name.contains(".rejected-"))
			DirAccess.remove_absolute("user://" + name)
	return kept
