extends SceneTree
## ESC를 누르면 게임이 종료되는지 확인하는 헤드리스 테스트.
## 실행: godot --headless --path . -s tests/test_quit.gd
## 메인 씬이 ESC에 반응해 quit(0)하면 exit 0. 반응이 없으면 시간 초과로 exit 1.


func _initialize() -> void:
	_run()


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame

	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_ESCAPE
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	Input.parse_input_event(ev)

	for i in 30:
		await process_frame
	print("FAIL esc_quits: ESC를 눌러도 종료되지 않음")
	quit(1)
