extends SceneTree
# Core test runner, no game needed:  godot --headless --script res://tests/run_tests.gd  (cwd = the mod dir).
# Finds tests/test_*.gd, calls every method named test_*, prints one PASS/FAIL line per test, exits 0 only if all pass.


func _init() -> void:
	var dir_path: String = get_script().resource_path.get_base_dir()
	var files: Array[String] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		print("FAIL runner: cannot open ", dir_path)
		quit(1)
		return
	for f in dir.get_files():
		if f.begins_with("test_") and f.ends_with(".gd"):
			files.append(f)
	files.sort()

	var passed := 0
	var failed := 0
	var fail_lines: Array[String] = []
	for f in files:
		var script: Script = load(dir_path.path_join(f))
		if script == null or not script.can_instantiate():
			fail_lines.append("FAIL %s: script does not load" % f)
			print(fail_lines[-1])
			failed += 1
			continue
		var names: Array[String] = []
		for m in script.get_script_method_list():
			if String(m["name"]).begins_with("test_"):
				names.append(m["name"])
		for n in names:
			var t = script.new()
			t.call(n)
			if t.fails.is_empty():
				print("PASS %s::%s  [%s]" % [f, n, "; ".join(t.notes)])
				passed += 1
			else:
				fail_lines.append("FAIL %s::%s  [%s]" % [f, n, "; ".join(t.fails)])
				print(fail_lines[-1])
				failed += 1
	for line in fail_lines:
		print("again ", line)
	print("RESULT: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 or passed == 0 else 0)
