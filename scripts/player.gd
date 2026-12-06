extends CharacterBody2D
## 플레이어 이동: A/D 좌우 이동, W 또는 Space 점프, 공중에서 S 누르면 빠른 낙하.

@export var move_speed: float = 320.0
@export var acceleration: float = 2400.0
@export var friction: float = 2800.0
@export var jump_velocity: float = -620.0
@export var fast_fall_gravity_scale: float = 2.5

var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")


func _physics_process(delta: float) -> void:
	# 중력 (공중에서 S를 누르면 더 빨리 떨어짐)
	if not is_on_floor():
		var g := gravity
		if Input.is_action_pressed("move_down"):
			g *= fast_fall_gravity_scale
		velocity.y += g * delta

	# 점프
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	# 좌우 이동
	var dir := Input.get_axis("move_left", "move_right")
	if dir != 0.0:
		velocity.x = move_toward(velocity.x, dir * move_speed, acceleration * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)

	move_and_slide()
