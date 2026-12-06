extends SceneTree
## 임시 맵 배경 헤드리스 테스트.
## 실행: godot --headless --path . -s tests/test_background.gd

var failures := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame

	test_layers(main)
	test_markers(main)

	print("RESULT: %s (%d failed)" % ["FAIL" if failures > 0 else "PASS", failures])
	quit(1 if failures > 0 else 0)


func check(name: String, cond: bool, detail := "") -> void:
	if cond:
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, ": ", detail)


func test_layers(main: Node) -> void:
	var far := main.get_node_or_null("FarMountains") as Parallax2D
	var mid := main.get_node_or_null("MidPillars") as Parallax2D
	var sky := main.get_node_or_null("Sky")
	check("far_mountains", far != null and is_equal_approx(far.scroll_scale.x, 0.2) and far.get_child_count() > 0,
		"node=%s" % far)
	check("mid_pillars", mid != null and is_equal_approx(mid.scroll_scale.x, 0.5) and mid.get_child_count() > 0,
		"node=%s" % mid)
	check("sky", sky is CanvasLayer and sky.layer < 0, "node=%s" % sky)


func test_markers(main: Node) -> void:
	var gm := main.get_node_or_null("GroundMarkers")
	if gm == null:
		check("markers", false, "GroundMarkers 없음")
		return
	var labels := gm.find_children("*", "Label", true, false)
	var has_zero := false
	for l in labels:
		if l.text == "0":
			has_zero = true
	check("marker_count", labels.size() == 31, "labels=%d" % labels.size())
	check("marker_zero", has_zero)
