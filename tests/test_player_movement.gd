extends SceneTree
## 플레이어 점프·이동 물리 헤드리스 테스트.
## 실행: godot --headless --path . -s tests/test_player_movement.gd
## 테스트 월드: 바닥 상면 y=0, x -2000..0. x>0 은 낭떠러지.

const ACTIONS := ["move_left", "move_right", "move_down", "jump"]

var p: CharacterBody2D
var failures := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var world := Node2D.new()
	root.add_child(world)

	var ground := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(2000, 100)
	shape.shape = rect
	ground.position = Vector2(-1000, 50)
	ground.add_child(shape)
	world.add_child(ground)

	p = load("res://scenes/player.tscn").instantiate()
	world.add_child(p)

	await test_computed_values()
	await test_full_jump()
	await test_jump_cut()
	await test_no_cut_while_falling()
	await test_hold_no_rejump()
	await test_coyote()
	await test_coyote_expired()
	await test_no_double_via_coyote()
	await test_jump_buffer()
	await test_buffered_tap_is_short()
	await test_max_fall()
	await test_horizontal_snap()

	print("RESULT: %s (%d failed)" % ["FAIL" if failures > 0 else "PASS", failures])
	quit(1 if failures > 0 else 0)


# --- 헬퍼 ---------------------------------------------------------------

func step(n: int) -> void:
	for i in n:
		await physics_frame


func release_all() -> void:
	for a in ACTIONS:
		Input.action_release(a)


## 입력을 풀고 남은 점프 버퍼가 소진될 때까지 대기(이전 테스트의 입력이 새지 않도록).
func drain_input() -> void:
	release_all()
	await step(10)


## 지정 위치에 놓은 뒤 실제로 착지해 안정될 때까지 대기.
func reset(pos := Vector2(-1000, 0)) -> void:
	await drain_input()
	p.global_position = pos
	p.velocity = Vector2.ZERO
	var n := 0
	while not p.is_on_floor() and n < 120:
		await step(1)
		n += 1
	await step(10)


func check(name: String, cond: bool, detail := "") -> void:
	if cond:
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, ": ", detail)


## 지금 프레임에 점프를 누르고(유지), 다시 착지할 때까지 기록. [최고 높이, 체공 초]
func jump_and_measure(release_after := -1) -> Array:
	var start_y := p.global_position.y
	var min_y := start_y
	Input.action_press("jump")
	var frames := 0
	while frames < 180:
		await step(1)
		frames += 1
		if frames == release_after:
			Input.action_release("jump")
		min_y = min(min_y, p.global_position.y)
		if frames > 2 and p.is_on_floor():
			break
	release_all()
	return [start_y - min_y, frames / 60.0]


# --- 테스트 -------------------------------------------------------------

func test_computed_values() -> void:
	var rg = p.get("rise_gravity")
	var jv = p.get("jump_velocity")
	var fg = p.get("fall_gravity")
	check("computed_values",
		rg != null and jv != null and fg != null
		and absf(rg - 3111.1) < 1.0 and absf(jv + 933.3) < 1.0 and absf(fg - 4666.7) < 1.0,
		"rise_gravity=%s jump_velocity=%s fall_gravity=%s" % [rg, jv, fg])


func test_full_jump() -> void:
	await reset()
	var r := await jump_and_measure()
	check("full_jump_height", absf(r[0] - 140.0) <= 8.0, "height=%.1f" % r[0])
	check("full_jump_airtime", absf(r[1] - 0.55) <= 0.05, "airtime=%.3f" % r[1])


func test_jump_cut() -> void:
	await reset()
	var r := await jump_and_measure(3)
	check("jump_cut", r[0] < 70.0, "height=%.1f" % r[0])


func test_no_cut_while_falling() -> void:
	await reset()
	Input.action_press("jump")
	var n := 0
	while p.velocity.y <= 0.0 and n < 60:
		await step(1)
		n += 1
	await step(2)
	var vy_before := p.velocity.y
	Input.action_release("jump")
	await step(2)  # just_released 처리 지연 보정
	check("no_cut_while_falling", vy_before > 0.0 and p.velocity.y >= vy_before,
		"before=%.1f after=%.1f" % [vy_before, p.velocity.y])


func test_hold_no_rejump() -> void:
	await reset()
	Input.action_press("jump")
	var n := 0
	await step(3)
	while not p.is_on_floor() and n < 120:
		await step(1)
		n += 1
	var stayed := true
	for i in 20:
		await step(1)
		if not p.is_on_floor():
			stayed = false
	release_all()
	check("hold_no_rejump", stayed, "점프 키 유지 중 착지 후 다시 떠오름")


## 바닥 끝으로 걸어가 떨어진 뒤 extra 프레임 후 점프를 누름. 누른 다음 프레임의 velocity.y 반환.
func walk_off_and_jump(extra: int) -> float:
	await reset(Vector2(-100, 0))
	Input.action_press("move_right")
	var n := 0
	while p.is_on_floor() and n < 120:
		await step(1)
		n += 1
	await step(extra)
	Input.action_press("jump")
	# 헤드리스 하네스에서 just_pressed는 누른 다음 물리 프레임에 처리됨 → 2프레임 후 확인
	await step(2)
	var vy := p.velocity.y
	release_all()
	return vy


func test_coyote() -> void:
	var vy := await walk_off_and_jump(2)  # 입력 처리 시점 기준 떨어진 지 약 0.07초
	check("coyote", vy < 0.0, "vy=%.1f" % vy)


func test_coyote_expired() -> void:
	var vy := await walk_off_and_jump(9)  # 입력 처리 시점 기준 떨어진 지 약 0.18초
	check("coyote_expired", vy >= 0.0, "vy=%.1f" % vy)


func test_no_double_via_coyote() -> void:
	await reset()
	Input.action_press("jump")
	await step(1)
	Input.action_release("jump")
	await step(1)
	Input.action_press("jump")
	await step(2)  # just_pressed 처리 지연 보정
	var jv = p.get("jump_velocity")
	var ok: bool = jv != null and p.velocity.y > jv * 0.9
	release_all()
	check("no_double_via_coyote", ok, "vy=%.1f jump_velocity=%s" % [p.velocity.y, jv])


func test_jump_buffer() -> void:
	await drain_input()
	p.global_position = Vector2(-1000, -150)
	p.velocity = Vector2.ZERO
	await step(1)
	# 착지까지 약 0.05초 남았을 때 점프 입력
	var n := 0
	while n < 120:
		var dist := -p.global_position.y
		if p.velocity.y > 0.0 and dist <= p.velocity.y * 0.05:
			break
		await step(1)
		n += 1
	var airborne := not p.is_on_floor()
	Input.action_press("jump")
	var jumped := false
	for i in 8:
		await step(1)
		if p.velocity.y < 0.0:
			jumped = true
			break
	release_all()
	check("jump_buffer", airborne and jumped, "airborne=%s jumped=%s" % [airborne, jumped])


## 착지 직전에 짧게 톡 누르고 착지 전에 뗀 경우, 버퍼 점프도 낮은 점프여야 함.
func test_buffered_tap_is_short() -> void:
	await drain_input()
	p.global_position = Vector2(-1000, -150)
	p.velocity = Vector2.ZERO
	await step(1)
	var n := 0
	while n < 120:
		var dist := -p.global_position.y
		if p.velocity.y > 0.0 and dist <= p.velocity.y * 0.06:
			break
		await step(1)
		n += 1
	Input.action_press("jump")
	await step(1)
	Input.action_release("jump")
	# 착지 후 다시 떠올라 최고점에 도달할 때까지 기록
	var landed := false
	var min_y := 0.0
	for i in 90:
		await step(1)
		if p.is_on_floor():
			landed = true
		if landed:
			min_y = min(min_y, p.global_position.y)
	var height := -min_y
	release_all()
	check("buffered_tap_is_short", height > 1.0 and height < 70.0, "height=%.1f" % height)


func test_max_fall() -> void:
	await drain_input()
	p.global_position = Vector2(500, 0)
	p.velocity = Vector2.ZERO
	Input.action_press("move_down")
	await step(120)
	var vy := p.velocity.y
	release_all()
	check("max_fall", vy <= 1400.01, "vy=%.1f" % vy)


func test_horizontal_snap() -> void:
	await reset()
	Input.action_press("move_right")
	await step(4)
	var vx := p.velocity.x
	release_all()
	check("horizontal_snap", absf(vx - 320.0) < 0.01, "vx=%.1f" % vx)
