extends CharacterBody2D
## 플레이어 이동 (참고: 카타나 제로 / 나인 솔즈 손맛)
## A/D 좌우 이동, W 또는 Space 점프(짧게 누르면 낮게), 공중에서 S 빠른 낙하.
## 점프는 "높이 + 꼭대기까지 걸리는 시간"으로 튜닝하고, 중력·초속도는 자동 계산된다.

@export_group("Jump")
@export var jump_height: float = 140.0          ## 최고 점프 높이(px)
@export var time_to_apex: float = 0.30          ## 꼭대기까지 걸리는 시간(초)
@export var fall_gravity_multiplier: float = 1.5 ## 하강 중 중력 배율
@export var jump_cut: float = 0.4               ## 상승 중 점프 키를 떼면 상승 속도에 곱함
@export var max_fall_speed: float = 1400.0
@export var fast_fall_multiplier: float = 1.8   ## 공중에서 S를 누를 때 하강 중력 추가 배율
@export var coyote_time: float = 0.1            ## 발판에서 떨어진 직후에도 점프 허용 시간
@export var jump_buffer_time: float = 0.1       ## 착지 직전 점프 입력을 기억하는 시간

@export_group("Run")
@export var move_speed: float = 320.0
@export var acceleration: float = 6000.0
@export var friction: float = 6000.0

var rise_gravity: float:
	get: return 2.0 * jump_height / (time_to_apex * time_to_apex)
var fall_gravity: float:
	get: return rise_gravity * fall_gravity_multiplier
var jump_velocity: float:
	get: return -2.0 * jump_height / time_to_apex

var _coyote_timer := 0.0
var _jump_buffer_timer := 0.0


func _physics_process(delta: float) -> void:
	_apply_gravity(delta)
	_update_timers(delta)
	_handle_jump()
	_handle_horizontal(delta)
	move_and_slide()


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		return
	var g := rise_gravity
	if velocity.y > 0.0:
		g = fall_gravity
		if Input.is_action_pressed("move_down"):
			g *= fast_fall_multiplier
	velocity.y = minf(velocity.y + g * delta, max_fall_speed)


func _update_timers(delta: float) -> void:
	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)

	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)


## 점프 처리. 2단 점프·공중 대시 등은 나중에 이 옆에 추가한다.
func _handle_jump() -> void:
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = jump_velocity
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		# 버퍼 점프가 나갈 때 이미 키를 뗀 상태(짧은 탭)면 바로 낮은 점프로
		if not Input.is_action_pressed("jump"):
			velocity.y *= jump_cut
	elif Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= jump_cut


func _handle_horizontal(delta: float) -> void:
	var dir := Input.get_axis("move_left", "move_right")
	if dir != 0.0:
		velocity.x = move_toward(velocity.x, dir * move_speed, acceleration * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
